import Foundation
import Markdown
import SiteKit
import SOML
import Synchronization

/**
The plain files for crawlers, AI assistants, and other tools: `robots.txt`, `humans.txt`, `llms.txt`, `llms-full.txt`, the Markdown copies of the pages, `/apps.json`, the previews of links (``LinkPreview``), the index of the search and its description for browsers (``SiteSearch``), WebFinger, and the app site association, and the npm packages and the repos for the buttons of ``ProjectOfTheDay``.
*/
extension Site {
	@RouteBuilder
	var textFileRoutes: [Route] {
		let fullPages = fullTextPages
		let copies = (fullPages + specialPages).compactMap { page in
			page.markdownCopy.map { (path: page.path, copy: $0) }
		}.uniqued { $0.path }
		let copiedPages = MarkdownCopy.Index(copies.map(\.path))
		let exports = copies.map { path, copy in
			(path: path, markdown: RenderedMarkdown {
				copy.markdown(copiedPages)
			})
		}
		let fullPaths = Set(fullPages.map(\.path))
		let fullExports = exports.filter { fullPaths.contains($0.path) }.map(\.markdown)
		let llmsFull = RenderedMarkdown {
			// Render the documents concurrently while keeping their order in the combined file.
			let documents = await fullExports.concurrentMap { await $0.value }
			return (["# \(Self.name)\n\n> \(Self.description)"] + documents).joined(separator: "\n\n---\n\n") + "\n"
		}

		Route.text(#path("/robots.txt")) {
			Self.robots
		}

		Route.text(Self.humansPath) {
			Self.humans
		}

		Route.text(Self.llmsPath) {
			llms(fullTextByteCount: await llmsFull.value.utf8.count, copiedPages: copiedPages)
		}

		Route.text(Self.llmsFullPath) {
			await llmsFull.value
		}

		for (path, markdown) in exports {
			// With a line break at the end, like other text files, so a shell prompt after `curl` starts on its own line.
			Route.text(path.markdownCopy) {
				await markdown.value + "\n"
			}
		}

		Route.file(Self.appsJSONPath) {
			try appsJSON(copiedPages: copiedPages)
		}

		Route.file(LinkPreview.dataPath) {
			LinkPreview.data(for: content)
		}

		Route.file(SiteSearch.indexPath) {
			SiteSearch.index(for: self)
		}

		for (page, announcement) in content.saleAnnouncements {
			Route.text(announcement.calendarPath) {
				announcement.calendarEvent(page: page.path, today: content.today)
			}
			// Two sales that start on the same day have the same path, which the build reports with their files.
			.source(.page(file: page.file.url))
		}

		Route.text(SiteSearch.openSearchPath) {
			SiteSearch.openSearchDescription
		}

		Route.file(#path("/.well-known/webfinger")) {
			Self.webFinger()
		}

		if let sharedPuzzlePage = SharedPuzzlePage(apps: content.apps) {
			Route.file(#path("/.well-known/apple-app-site-association")) {
				sharedPuzzlePage.appSiteAssociation
			}
		}

		// Without projects, the about page has no card for them, so its button needs no file.
		for source in ProjectOfTheDay.Source.allCases {
			let projects = source.projects(in: content)

			if !projects.isEmpty {
				Route.file(source.path) {
					ProjectOfTheDay.listJSON(projects)
				}
			}
		}
	}

	/**
	The file that says who made the site, which the head of each page links to.
	*/
	static let humansPath = #path("/humans.txt")

	static let llmsPath = #path("/llms.txt")

	private static let llmsFullPath = #path("/llms-full.txt")

	/**
	The active apps as data (``appsJSON(copiedPages:)``), which `llms.txt` and the head of the apps page link to.
	*/
	static let appsJSONPath = #path("/apps.json")

	/**
	Every crawler may read every page. The policy for AI is a content signal (`Content-Signal`, which Cloudflare defines), which covers every crawler, not a list of the names of AI crawlers, which would always miss some.
	*/
	private static var robots: String {
		"""
		User-agent: *
		# AI crawlers may use the content, for search and for training.
		Content-Signal: search=yes, ai-input=yes, ai-train=yes
		Allow: /

		Sitemap: \(Sitemap.indexPath.absoluteURL.absoluteString)

		"""
	}

	private static var humans: String {
		"""
		         \\
		          \\
		           \\\\
		            \\\\
		             >\\/7
		         _.-(6'  \\
		        (=___._/` \\
		             )  \\ |
		            /   / |
		           /    > /
		          j    < _\\
		      _.-' :      ``.
		      \\ r=._\\        `.
		     <`\\\\_  \\         .`-.
		      \\ r-7  `-. ._  ' .  `\\
		       \\`,      `-.`7  7)   )
		        \\/         \\|  \\'  / `-._
		                   ||    .'
		                    \\\\  (
		                     >\\  >
		                 ,.-' >.'
		                <.'_.''
		                  <'

		/* TEAM */
		Maker: \(author.name)
		Contact: \(author.email)
		From: Norway
		Site: \(url.absoluteString)

		/* SITE */
		Built with: Swift, Elementary, and swift-markdown
		Source: \(sourceURL.absoluteString)

		"""
	}

	/**
	A summary of the site and every app for AI assistants, following https://llmstxt.org.

	- Parameter fullTextByteCount: The size of `llms-full.txt`, which its link says, as the file does not fit in the context of most AI models, so an assistant reads one page instead.
	*/
	private func llms(fullTextByteCount: Int, copiedPages: MarkdownCopy.Index) -> String {
		var lines = [
			"# \(Self.name)",
			"",
			"> \(HomePage(content: content).metadata.description ?? Self.description)",
			"",
			"## Apps",
			"",
		]

		// The featured apps first, in the order of `content/site.soml`, as they are the main apps.
		let apps = content.activeAppsWithPages.startingWith(content.featuredApps)

		lines += apps.map { content.llmsLine(of: $0, copiedPages: copiedPages) }

		// The archived apps still have their pages, which say why they are no longer available, so assistants do not recommend them.
		lines += ["", "## Archived Apps", ""]
		lines += content.archivedAppsWithPages.map { content.llmsLine(of: $0, copiedPages: copiedPages) }

		lines += ["", "## Pages", ""]
		lines += content.pages.map { page in
			Self.llmsLink(page.title, url: page.llmsURL(copiedPages: copiedPages), description: page.description)
		}

		// The open-source page and the lists of apps have Markdown copies too.
		lines += swiftPages.map { page in
			Self.llmsLink(page.metadata.title, url: (copiedPages[page.path] ?? page.path).absoluteURL, description: page.metadata.description)
		}

		lines += ["", "## Blog", ""]
		// With the year, as a post is advice of its time.
		lines += content.listedPosts.map { post in
			Self.llmsLink(post.title, url: post.llmsURL(copiedPages: copiedPages), description: "\(post.description.map { "\($0) " } ?? "")(\(post.publicationDate.foundationDate.formatted(.site.year())))")
		}

		// A section for each topic, in the order of the list of guides (``GuidesPage``), so an assistant finds the guides of a topic together, like the menu bar guides.
		for group in content.guideTopicGroups {
			lines += ["", "## Guides: \(group.topic.title)", ""]
			lines.append(group.guides.llmsLines(copiedPages: copiedPages))
		}

		// The shared shortcuts that the app pages link to, with their names from iCloud, as the link texts on the pages are often only “Example shortcut”. A shortcut that several pages link to is listed for the first app. A shortcut that still has the default name of the Shortcuts app, like “New Shortcut 22”, is left out, as the name says nothing. By name, as the shortcuts of an app are loaded in no order.
		var listedShortcuts = Set<Shortcut.ID>()
		var shortcutLines = [String]()

		for app in apps {
			for shortcut in app.shortcuts.sorted(using: KeyPathComparator(\.name)) where !shortcut.name.hasPrefix("New Shortcut") && listedShortcuts.insert(shortcut.id).inserted {
				shortcutLines.append(Self.llmsLink(shortcut.name, url: shortcut.id.url, description: "A shortcut for \(app.llmsURL(copiedPages: copiedPages).markdownLink(app.title))."))
			}
		}

		// Without shortcuts, like in a build that did not load them, the section is left out.
		if !shortcutLines.isEmpty {
			lines += ["", "## Shortcuts", ""] + shortcutLines
		}

		// About 4 bytes for each token, which is an estimate, so it is rounded to 10,000.
		let megabytes = (Double(fullTextByteCount) / 1_000_000).formatted(.number.locale(.site).precision(.fractionLength(1)))
		let tokens = (Int((Double(fullTextByteCount) / 40_000).rounded()) * 10_000).formatted(.siteNumber)

		lines += [
			"",
			"## Optional",
			"",
			Self.llmsLink("Everything", url: Self.llmsFullPath.absoluteURL, description: "All the app pages, guides, pages, open-source projects, and blog posts as Markdown, in one file (\(megabytes) MB, about \(tokens) tokens). To read one page, use its link above."),
			Self.llmsLink("Apps as JSON", url: Self.appsJSONPath.absoluteURL, description: "The facts of each app as data, for a tool that filters or shows the apps: the name, the description, the icon, the screenshots, the platforms, the categories, the price, the requirement, the version, the bundle identifier, and the links to the stores, the download, the trial, the older versions, the release notes, and the Markdown copy of the page."),
		]
		return lines.joined(separator: "\n") + "\n"
	}

	/**
	An item of a list of links in `llms.txt`, like `- [Dato](https://sindresorhus.com/dato): Calendar in the menu bar.`, without the colon when there is no description.
	*/
	fileprivate static func llmsLink(_ title: String, url: URL, description: String?) -> String {
		"- \(url.markdownLink(title))\(description.map { ": \($0)" } ?? "")"
	}

	/**
	The indexed pages that are written in Swift, not in Markdown, like the open-source page and the older versions of the apps. The home page is the summary at the top, and the apps, the posts, and the guides have their own sections.
	*/
	private var swiftPages: [any Page] {
		specialPages.filter { $0.path != .root && $0.metadata.isIndexed }
	}

	/**
	The app pages, the archived app pages, the guides, the pages, the open-source projects, and the blog posts, in the order of `llms-full.txt`. Each page makes its own Markdown copy (``Page/markdownCopy``), with links to the copies of all pages, also of the lists of apps. The lists of apps are not in the combined file, as each of their items is already there, at the start of its app page.
	*/
	private var fullTextPages: [any Page] {
		let apps: [any Page] = (content.activeAppsWithPages + content.archivedAppsWithPages).map { AppPage(app: $0, content: content) }
		let guides: [any Page] = content.guides.map { GuidePage(guide: $0, content: content) }
		let posts: [any Page] = content.listedPostsWithPages.map { BlogPostPage(post: $0, content: content) }
		return apps + guides + contentPages + [OpenSourcePage(content: content)] + posts
	}

	/**
	The active apps as JSON, for example for the “More apps” menus in the apps, or a tool that filters the apps, like “paid Mac apps with a trial”. `llms.txt` and the head of the apps page link to it. A value that is unknown or that the app does not have is left out.
	*/
	private func appsJSON(copiedPages: MarkdownCopy.Index) throws -> Data {
		struct AppEntry: Encodable {
			let name: String
			let subtitle: String

			/**
			What the app does in a sentence or two, like the description of the app page in search results.
			*/
			let description: String

			let url: URL

			/**
			The Markdown copy of the app page, or `nil` for an app whose page is on another site.
			*/
			let markdownURL: URL?

			let icon: URL

			/**
			The screenshots in the order of the app page. Empty for an app without screenshots.
			*/
			let screenshots: [URL]

			let platforms: [Platform]

			/**
			The lowest OS version that the app runs on, like `26` or `26.1`, for all its platforms.
			*/
			let minimumOSVersion: OSVersion?

			/**
			The current version, like `1.30.1`.
			*/
			let version: String?

			/**
			The day that the current version was released, like `2026-11-05`.
			*/
			let updated: SOML.Date?

			/**
			The day that the app was released, like `2019-07-13`, like the “Released” fact of the app page.
			*/
			let released: SOML.Date

			/**
			The download size in bytes, of the Mac version for an app on iPhone and Mac.
			*/
			let fileSize: Int64?

			/**
			The download size in bytes of the iPhone and iPad version of an app on iPhone and Mac, which is often another size than the Mac version (``fileSize``). Not there for an app with one version.
			*/
			let iOSFileSize: Int64?

			/**
			The rating that the app page shows (``AppListing/rating(at:)``), like `{"average": 4.9, "count": 7968, "store": "appStore"}`, or on Setapp the percentage of positive ratings, like `{"count": 878, "percentPositive": 99, "store": "setapp"}`.
			*/
			let rating: AppRating?

			let isMenuBarApp: Bool

			/**
			The categories of the apps page that the app is in, like `menu-bar`. Each one is a page, like `/apps/menu-bar`.
			*/
			let categories: [AppCategory]

			let appStoreID: AppStoreID?

			/**
			The bundle identifier of the App Store version, like `com.sindresorhus.Dato`. The Setapp version has another one.
			*/
			let bundleIdentifier: String?

			let appStoreURL: URL?
			let setappURL: URL?
			let gumroadURL: URL?

			/**
			The download of the latest version on GitHub, for an app that is in no store, like App Buddy.
			*/
			let downloadURL: URL?

			/**
			The free older versions for older macOS versions, newest first, like `{"macOS": "15", "url": "…", "version": "2.7.2"}`, like the “Older Versions” section of the app page.
			*/
			let olderVersions: [App.OlderVersion]?

			/**
			The release notes page, for an app that has one.
			*/
			let releaseNotesURL: URL?

			let isPaid: Bool

			/**
			The price, like “$10”, or `nil` when it is free or unknown.
			*/
			let price: String?

			let hasTrial: Bool

			/**
			The link to get the trial: the invitation on TestFlight, or the trial section of the app page.
			*/
			let trialURL: URL?
		}

		let apps = content.activeApps.map { app in
			let listing = content.listing(of: app)

			return AppEntry(
				name: app.title,
				subtitle: app.subtitle,
				description: app.description,
				url: app.absoluteURL,
				markdownURL: copiedPages[app.path]?.absoluteURL,
				icon: app.iconURL,
				screenshots: app.screenshotURLs,
				platforms: app.platforms,
				minimumOSVersion: listing.minimumOSVersion,
				version: listing.version,
				updated: listing.currentVersionDate,
				released: app.publicationDate,
				fileSize: listing.fileSize,
				iOSFileSize: listing.appStoreInfo?.iOSFileSize,
				rating: listing.rating(at: content.buildDate),
				isMenuBarApp: app.frontmatter.isMenuBarApp,
				categories: AppCategory.browsable.filter { $0.includes(app, in: content) },
				appStoreID: app.appStoreID,
				bundleIdentifier: listing.appStoreInfo?.bundleIdentifier,
				appStoreURL: app.appStoreURL,
				setappURL: app.setappURL,
				gumroadURL: app.gumroadURL,
				downloadURL: app.frontmatter.gitHubDownload?.url,
				olderVersions: app.olderVersions.nilIfEmpty,
				releaseNotesURL: app.releaseNotes?.path.absoluteURL,
				isPaid: app.isPaid,
				price: listing.paidPriceText,
				hasTrial: app.hasTrial,
				trialURL: app.trialURL
			)
		}

		let encoder = JSONEncoder()
		encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
		return try encoder.encode(apps)
	}

	/**
	WebFinger for the Mastodon account, so searching for `@sindre@sindresorhus.com` (any name) finds it. A static file answers every query with the same account.
	*/
	private static func webFinger() -> Data {
		let handle = author.fediverseHandle

		struct Resource: Encodable {
			struct Link: Encodable {
				let rel: String
				var type: String?
				var href: String?
				var template: String?
			}

			let subject: String
			let aliases: [String]
			let links: [Link]
		}

		let profile = handle.profileURL.absoluteString
		let actor = handle.actorURL.absoluteString

		let resource = Resource(
			subject: "acct:\(handle.account)",
			aliases: [profile, actor],
			links: [
				.init(rel: "http://webfinger.net/rel/profile-page", type: "text/html", href: profile),
				.init(rel: "self", type: "application/activity+json", href: actor),
				.init(rel: "http://ostatus.org/schema/1.0/subscribe", template: "\(handle.server.absoluteString)/authorize_interaction?uri={uri}"),
			]
		)

		return Data(JSONEncoder.pageJSON(resource).utf8)
	}
}

extension SiteContent {
	/**
	The item of an app in `llms.txt`, with its subtitle, its facts (``AppListing/llmsFacts``), and its rating (``AppListing/ratingSentence(at:)``), like `- [Zone Bar](https://sindresorhus.com/zone-bar.md): World clocks in your menu bar. Price: $4, one-time purchase. …`. The Markdown copies of a guide and of a list of apps have the same item for each of their apps. An archived app has its description instead of the facts, as it is no longer available.
	*/
	fileprivate func llmsLine(of app: App, copiedPages: MarkdownCopy.Index) -> String {
		let url = app.llmsURL(copiedPages: copiedPages)

		guard !app.isArchived else {
			return Site.llmsLink(app.title, url: url, description: app.description)
		}

		let appListing = listing(of: app)
		let facts = [appListing.llmsFacts, appListing.ratingSentence(at: buildDate)].compactMap(\.self).joined(separator: " ")
		return Site.llmsLink(app.title, url: url, description: "\(app.subtitle). \(facts)")
	}
}

extension Guide {
	/**
	The item of a guide in `llms.txt`, with its short answer, like in the list of the guides of an app in its Markdown copy.
	*/
	fileprivate func llmsLine(copiedPages: MarkdownCopy.Index) -> String {
		Site.llmsLink(self.title, url: llmsURL(copiedPages: copiedPages), description: self.description)
	}
}

extension [Guide] {
	/**
	The list of the items of the guides in `llms.txt`.
	*/
	fileprivate func llmsLines(copiedPages: MarkdownCopy.Index) -> String {
		map { $0.llmsLine(copiedPages: copiedPages) }.joined(separator: "\n")
	}
}

extension [Guide.Resolved] {
	/**
	The same guide list for topic and audience pages, which also have the apps of each guide.
	*/
	fileprivate func llmsLines(copiedPages: MarkdownCopy.Index) -> String {
		map(\.guide).llmsLines(copiedPages: copiedPages)
	}
}

extension AppPage {
	/**
	The text of the page, after the subtitle and the facts of the app (``AppListing/llmsFacts`` and ``AppListing/pageFacts``), and the press quotes, the reviews, and the guides of the app, which the page shows. An archived app says that it is no longer available instead of the facts. An unlisted app has no copy, as `llms.txt` does not list it either.
	*/
	var markdownCopy: MarkdownCopy? {
		guard app.isListed else {
			return nil
		}

		return MarkdownCopy { copiedPages in
			let listing = content.listing(of: app)

			guard !app.isArchived else {
				return app.exportedMarkdown(
					body: app.fullMarkdown(project: content.project),
					introduction: "\(app.subtitle). The app is archived, so it is no longer available.",
					project: content.project,
					copiedPages: copiedPages
				) + app.pressQuotesSection + listing.reviewsSection
			}

			let facts = [listing.llmsFacts, listing.pageFacts, listing.versionSentence, listing.ratingSentence(at: content.buildDate), listing.appStoreStorySentence, listing.terminalInstallSentence, listing.bundleIdentifierSentence].compactMap(\.self).joined(separator: " ")

			// The announcement that the page shows as a banner, like a bundle with a discount, with its link.
			let announcement = app.frontmatter.announcement.map { announcement in
				"\n\n\(announcement.text)." + (announcement.link.map { " \($0.url.absoluteURL(on: app.path).markdownLink($0.text))" } ?? "")
			}

			// The guides of the app, which the page lists at its end (``AppFooterLinks``), with the links of their Markdown copies, like in `llms.txt`.
			let guides = content.guides(about: app)
			let guidesSection = guides.isEmpty ? "" : "\n\n## \(App.Section.guides.title)\n\n\(guides.llmsLines(copiedPages: copiedPages))"

			return app.exportedMarkdown(
				body: app.fullMarkdown(project: content.project),
				introduction: "\(app.subtitle). \(facts)\(announcement ?? "")",
				project: content.project,
				copiedPages: copiedPages
			) + app.pressQuotesSection + listing.reviewsSection + guidesSection
		}
	}
}

extension GuidePage {
	/**
	The steps of the guide, after the date that the page shows, as a guide is only useful while its steps are right, and the item of each of its apps in `llms.txt`, with the facts of the app, like on the app page, as the guide recommends them all.
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { copiedPages in
			let appLines = apps.map { content.llmsLine(of: $0, copiedPages: copiedPages) }.joined(separator: "\n")

			return guide.exportedMarkdown(
				body: guide.file.plainMarkdown(project: content.project),
				introduction: "\(guide.updateDate == nil ? "Published" : "Updated"): \(guide.lastModified.foundationDate.formatted(.siteDay))\n\n\(appLines)",
				project: content.project,
				copiedPages: copiedPages
			)
		}
	}
}

extension BlogPostPage {
	/**
	The text of the post, after its description and the month that it was published, like below the title of the page. An unlisted post has no copy, as `llms.txt` does not list it either.
	*/
	var markdownCopy: MarkdownCopy? {
		guard post.isListed else {
			return nil
		}

		return MarkdownCopy { copiedPages in
			post.exportedMarkdown(
				body: post.file.plainMarkdown(project: content.project),
				introduction: [post.description, "Published: \(post.publicationDate.foundationDate.formatted(.siteMonth))"].compactMap(\.self).joined(separator: "\n\n"),
				project: content.project,
				copiedPages: copiedPages
			)
		}
	}
}

extension MarkdownPage {
	/**
	The copy of a page of `content/pages` that is only its text (``fullMarkdown(today:project:)``), like the FAQ page.
	*/
	fileprivate func textCopy(content: SiteContent) -> MarkdownCopy {
		MarkdownCopy { copiedPages in
			exportedMarkdown(
				body: fullMarkdown(today: content.today, project: content.project),
				project: content.project,
				copiedPages: copiedPages
			)
		}
	}
}

extension MarkdownContentPage {
	var markdownCopy: MarkdownCopy? {
		page.textCopy(content: content)
	}
}

extension FAQPage {
	var markdownCopy: MarkdownCopy? {
		page.textCopy(content: content)
	}
}

extension AboutPage {
	/**
	The text of the page and the numbers of all the years (``numbersMarkdown``), after what I am working on now, as plain text, like the card of the page.
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { copiedPages in
			let nowStatus = content.now?.status?.introduction.map { "\((copiedPages[.now] ?? .now).absoluteURL.markdownLink("Now")): \($0)" }

			return page.exportedMarkdown(
				body: "\(page.fullMarkdown(today: content.today, project: content.project))\n\n\(numbersMarkdown)",
				introduction: nowStatus,
				project: content.project,
				copiedPages: copiedPages
			)
		}
	}
}

extension NowPage {
	/**
	What the page shows (``plainMarkdown(body:)``), after the day of its last change.
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { copiedPages in
			page.exportedMarkdown(
				body: plainMarkdown(body: page.fullMarkdown(today: content.today, project: content.project)),
				introduction: lastChange.map { "Updated: \($0.foundationDate.formatted(.siteDay))" },
				project: content.project,
				copiedPages: copiedPages
			)
		}
	}
}

extension OpenSourcePage {
	/**
	The projects of the page, grouped like on the page (``plainMarkdown``).
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { _ in
			plainMarkdown
		}
	}
}

extension AppsPage {
	var markdownCopy: MarkdownCopy? {
		// The featured apps first, like `llms.txt`, as the page shows other featured apps each day.
		// The sets of the page after the apps, as a heading between them would put the other apps below it.
		appListCopy(of: content.activeApps.startingWith(content.featuredApps), content: content) { copiedPages in
			let sets = AppSet.available(in: content).map { set, apps in
				"- \(set.title): \(set.summary). \(apps.map { $0.llmsURL(copiedPages: copiedPages).markdownLink($0.title) }.joined(separator: ", "))"
			}

			return sets.isEmpty ? nil : "## \(AppSet.sectionTitle)\n\n\(sets.joined(separator: "\n"))"
		}
	}
}

extension AppCategoryPage {
	// The featured apps first, like the page, but in the order of the site settings, not of the day, so the copy does not change each day.
	var markdownCopy: MarkdownCopy? {
		appListCopy(of: category.apps(in: content).startingWith(content.featuredApps), content: content) { _ in
			switch category {
			case .free:
				"\(Self.reviewInvitationQuestion) \(Self.reviewInvitationText)"
			case .paid:
				// The links go to sections of the FAQ and to the older versions, which are HTML pages.
				"## Buying the Apps\n\n" + Self.purchaseFacts
					.map { Site.llmsLink($0.title, url: $0.destination.absoluteURL(on: path), description: $0.description) }
					.joined(separator: "\n")
			default:
				nil
			}
		}
	}
}

extension GuidesPage {
	/**
	The introduction and the item of each guide in `llms.txt`, below the title of its topic, so an assistant that reads the page finds the guide for a question (``SiteSearch/Config/assistantPrompt``).
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { [self] copiedPages in
			let topics = content.guideTopicGroups.map { group in
				"## \(group.topic.title)\n\n\(group.guides.llmsLines(copiedPages: copiedPages))"
			}

			return markdownCopyText(Self.intro, topics.joined(separator: "\n\n").nilIfEmpty)
		}
	}
}

extension AudienceGuidesPage {
	/**
	The introduction, the sentence below the drawing of the keys (``Guide/Audience/keyboardNote``), the table without the syntax of the site, like the Mac names of the things that Windows users know (``Guide/Audience/presentation(guides:)``), with its guides as links to their Markdown copies or the sections of their pages, and the item of each guide in `llms.txt`, in the groups of the page (``Guide/Audience/Presentation/guideGroups``), as the page is only a list. A table with a row for each guide is the list, like on the page.
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { [self] copiedPages in
			let presentation = presentation
			let table = presentation.tableMarkdown.map { markdown in
				Document(parsing: markdown, options: .parseBlockDirectives).plainMarkdown(
					source: markdown,
					project: content.project,
					linkDestination: { (try? publishedGuideReference(to: $0))?.markdownHref(copiedPages: copiedPages) ?? $0 }
				)
			}

			// Like the page, a table with a row for each guide is the list, and a long list is in groups by topic.
			let guides = presentation.guideList.map { guides in
				let list = presentation.guideGroups.map { groups in
					groups.map { "### \($0.topic?.title ?? "Other Guides")\n\n\($0.guides.llmsLines(copiedPages: copiedPages))" }.joined(separator: "\n\n")
				} ?? guides.llmsLines(copiedPages: copiedPages)

				return "## Guides\n\n" + list
			}

			return markdownCopyText(audience.intro, audience.keyboardNote, table, guides)
		}
	}
}

extension GuideTopicPage {
	/**
	The title and the item of each guide in `llms.txt`, as the page is only a list.
	*/
	var markdownCopy: MarkdownCopy? {
		MarkdownCopy { [self] copiedPages in
			markdownCopyText(group.guides.llmsLines(copiedPages: copiedPages))
		}
	}
}

extension Page {
	/**
	The text of the Markdown copy of a page that is not a content file, like a list of apps or guides: its title, its URL, and the parts, with a blank line between them. A part that is `nil` is left out.
	*/
	func markdownCopyText(_ parts: String?...) -> String {
		(["# \(metadata.title)", "URL: \(path.absoluteURL.absoluteString)"] + parts.compactMap(\.self)).joined(separator: "\n\n")
	}

	/**
	The copy of a list of apps, like the apps page and the pages of its categories, with the item of each app in `llms.txt`, like the open-source page (``OpenSourcePage/plainMarkdown``), as the pages are only cards.

	- Parameter ending: The text of the page after the apps, like the facts about buying the paid apps, if any.
	*/
	fileprivate func appListCopy(
		of apps: [App],
		content: SiteContent,
		ending: @escaping @Sendable (_ copiedPages: MarkdownCopy.Index) -> String?
	) -> MarkdownCopy {
		MarkdownCopy { [self] copiedPages in
			let lines = apps.map { content.llmsLine(of: $0, copiedPages: copiedPages) }
			return markdownCopyText(metadata.description, lines.joined(separator: "\n"), ending(copiedPages))
		}
	}
}

/**
A page of the site as Markdown (``Page/markdownCopy``), for `llms-full.txt` and for its own file next to the page, like `/dato.md` (``RoutePath/markdownCopy``), as the llms.txt proposal suggests, so an assistant can read one page without the whole `llms-full.txt`.
*/
struct MarkdownCopy: Sendable {
	/**
	Makes the Markdown with the pages that have a Markdown copy, as a link to one of them goes to its copy (``MarkdownFile/withAbsoluteLinks(_:page:project:copiedPages:)``).
	*/
	let markdown: @Sendable (_ copiedPages: Index) -> String

	/**
	The Markdown routes planned for a build, keyed by their pages.
	*/
	struct Index: Sendable {
		private let pages: Set<RoutePath>

		init(_ pages: some Sequence<RoutePath>) {
			self.pages = Set(pages)
		}

		subscript(page: RoutePath) -> RoutePath? {
			pages.contains(page) ? page.markdownCopy : nil
		}
	}
}

/**
A Markdown export shared by the routes of one build. The first route that needs it starts the render, and the other routes await the same result.
*/
private final class RenderedMarkdown: Sendable {
	private let render: @Sendable () async -> String
	private let task = Mutex<Task<String, Never>?>(nil)

	init(_ render: @escaping @Sendable () async -> String) {
		self.render = render
	}

	var value: String {
		get async {
			let render = render
			let current = task.withLock { task in
				if let task {
					return task
				}

				let started = Task { await render() }
				task = started
				return started
			}
			return await current.value
		}
	}
}

extension RoutePath {
	/**
	The path of the Markdown copy of the page, like `/dato.md` for `/dato`. The extension is added, not replaced, so `/blog/macos-13.1` has `/blog/macos-13.1.md`.
	*/
	var markdownCopy: Self {
		Self("\(self).md")
	}
}

extension ContentDocument {
	/**
	The link of the document in `llms.txt`: its published Markdown copy, or its canonical URL.
	*/
	fileprivate func llmsURL(copiedPages: MarkdownCopy.Index) -> URL {
		copiedPages[path]?.absoluteURL ?? absoluteURL
	}
}

extension AppListing {
	/**
	The facts of the app for `llms.txt` and `llms-full.txt`, like “Price: Free. Platforms: macOS, iOS. Get it from: [App Store](https://apps.apple.com/app/id1519522160). Free trial: [download](https://sindresorhus.com/dato#trial). Requires macOS or iOS 26 or later. Size: 18 MB. Free older versions for macOS 15 and 14: [download](https://sindresorhus.com/dato#older-versions).”, as assistants otherwise quote wrong facts from other sites. An app without network access (`hasNoNetworkAccess`) also says that it cannot connect, as assistants are asked whether an app sends data. The stores, the trial, and the older versions are links, so an assistant can give the link without the page, and does not say that the app cannot run on an older macOS version. An app that is in no store links to its download on GitHub, like App Buddy. The price is left out when it is unknown, like for a paid app when the App Store did not answer.
	*/
	fileprivate var llmsFacts: String {
		// The places in the order of the buttons of the page, like Gumroad before Setapp for an app that is not on the App Store, so the first link is the one-time purchase of the price, not the subscription of Setapp.
		let stores = app.downloadOptions.compactMap(\.llmsLink)
		let olderMacOSVersions = app.olderVersions.map(\.macOS.rawValue).formattedList(.and)

		return [
			priceText.map { "Price: \($0)." },
			"Platforms: \(app.operatingSystems).",
			stores.isEmpty ? nil : "Get it from: \(stores.joined(separator: ", ")).",
			app.trialURL.map { url in
				let name = if case .testFlight = app.frontmatter.trial?.delivery { "TestFlight" } else { "download" }
				return "Free trial: \(url.markdownLink(name))."
			},
			requirement.map { "\($0.sentence)." },
			sizeLines.isEmpty ? nil : "Size: \(sizeLines.joined(separator: ", ")).",
			app.olderVersions.isEmpty ? nil : "Free older versions for macOS \(olderMacOSVersions): \(LinkDestination.section(.olderVersions).absoluteURL(on: app.path).markdownLink("download")).",
			app.frontmatter.hasNoNetworkAccess ? App.noNetworkAccessSentence : nil,
		]
		.compactMap(\.self)
		.joined(separator: " ")
	}

	/**
	The facts of the box to get the app on its page that `llms.txt` leaves out (``llmsFacts``), for the Markdown copy of the page, like “Privacy: [No data collected](https://sindresorhus.com/dato/privacy). Family Sharing: up to 6 people. First released: July 2019. App Store category: Productivity.”, as assistants are asked if an app collects data or can be shared with a family. The privacy is the summary of the box, with a link to the privacy policy, which has the details of an app that sends some data.
	*/
	fileprivate var pageFacts: String {
		[
			"Privacy: \(app.privacyPolicyPath.absoluteURL.markdownLink(app.privacySummary)).",
			hasFamilySharing ? "Family Sharing: up to 6 people." : nil,
			// A purchase on Gumroad is for all the Macs of the buyer, which the App Store limits to 5.
			app.purchase.gumroad == nil ? nil : "License: all your Macs.",
			app.releaseNotes.flatMap { releaseNotes in
				freeUpdateCount.map { "Free updates: \($0.formatted(.siteNumber)) (\(releaseNotes.path.absoluteURL.markdownLink("release notes")))." }
			},
			"First released: \(app.publicationDate.foundationDate.formatted(.siteMonth)).",
			appStoreInfo?.primaryGenreName.map { "App Store category: \($0)." },
		]
		.compactMap(\.self)
		.joined(separator: " ")
	}
}

extension DownloadOption {
	/**
	The link of a place to get the app for the facts of the app (``AppListing/llmsFacts``), named by the place, like `[Gumroad](https://sindresorhus.gumroad.com/l/supercharge?wanted=true)`, not by the text of its button, like “Buy”. The App Store link has no campaign, as the link is not on a page of the site. `nil` for the source code, which is not a place to get the app (``isPlaceToGet``), and for the trial, which has its own sentence.
	*/
	fileprivate var llmsLink: String? {
		switch self {
		case .appStore(let id, _):
			id.url.markdownLink("App Store")
		case .setapp(let id):
			id.referralURL.markdownLink("Setapp")
		case .gumroad(let url):
			url.markdownLink("Gumroad")
		case .gitHubDownload(let url):
			url.markdownLink("download")
		case .website(let url):
			url.value.markdownLink("website")
		case .sourceCode, .trial:
			nil
		}
	}
}

extension AppListing {
	/**
	The current version and when it was released, like “Version 5.8.4, released November 5, 2026.”, for the Markdown copy of the app page, as assistants are asked for the latest version and whether the app is maintained. Not in `llms.txt`, which would then change with each release. `nil` without a known version.
	*/
	fileprivate var versionSentence: String? {
		guard let version else {
			return nil
		}

		return "Version \(version)\(currentVersionDate.map { ", released \($0.foundationDate.formatted(.siteDay))" } ?? "")."
	}

	/**
	The rating that the facts of the app page show (``rating(at:)``), like “Setapp rating: 99% positive (878 ratings).”, for the Markdown copy of the app page and the item of the app in `llms.txt` (``SiteContent/llmsLine(of:copiedPages:)``), as assistants are asked whether an app is good. `nil` when the page shows no rating.

	- Parameter date: The day of the build, as an app shows a rating only after its first year.
	*/
	fileprivate func ratingSentence(at date: Date) -> String? {
		rating(at: date).map { "\($0.source.label): \($0.value)." }
	}

	/**
	How to install a Mac app on the App Store from the terminal with mas, and with a Brewfile of Homebrew Bundle, for the Markdown copy of the app page, as an assistant that sets up a Mac cannot click the App Store button. `mas get` gets an app that is free to download, and `mas install` only installs an app that the Apple Account already bought, as mas cannot buy apps. `nil` for an app that the App Store does not list for the Mac, like an iPad app that also runs on Apple silicon Macs, which mas cannot install, or when the price is unknown, as then the command is unknown.
	*/
	fileprivate var terminalInstallSentence: String? {
		guard
			let appStoreInfo,
			appStoreInfo.listedPlatforms.contains(.macOS),
			let price
		else {
			return nil
		}

		let appStoreID = appStoreInfo.id
		let (start, command) = price.isFree ? ("Install", "get") : ("After you buy it on the App Store, install", "install")

		return "\(start) it from the terminal with [mas](https://github.com/mas-cli/mas): `mas \(command) \(appStoreID)`, or with this line in a Brewfile: `mas \"\(app.title)\", id: \(appStoreID)`."
	}

	/**
	The bundle identifier of the App Store version (``AppStoreInfo/bundleIdentifier``), like “Bundle identifier of the App Store version: `com.sindresorhus.Dato`.”, for the Markdown copy of the app page, as scripts, `tccutil`, and device management need it, and it cannot be guessed. The Setapp version has another one.
	*/
	fileprivate var bundleIdentifierSentence: String? {
		appStoreInfo?.bundleIdentifier.map { "Bundle identifier of the App Store version: `\($0)`." }
	}

	/**
	The story of the App Store that features the app (`appStoreStory`), like “Featured by Apple in a [story of the App Store](https://apps.apple.com/story/id1547490016).”, for the Markdown copy of the app page, like the “Featured by Apple” fact of the hero.
	*/
	fileprivate var appStoreStorySentence: String? {
		app.frontmatter.appStoreStory.map { "Featured by Apple in a \($0.url.markdownLink("story of the App Store"))." }
	}
}

extension App {
	/**
	The quotes from the press and from people that the page shows, with their sources (``App/PressQuote/Resolved/markdown``), as a section at the end of the Markdown copy of the page, as assistants are asked what others say about an app. Empty without quotes.
	*/
	fileprivate var pressQuotesSection: String {
		guard !pressQuotes.isEmpty else {
			return ""
		}

		return "\n\n## What People Say\n\n\(pressQuotes.map(\.markdown).joined(separator: "\n\n"))"
	}

	/**
	The link to get the trial: the invitation on TestFlight, or the trial section of the app page. `nil` without a trial.
	*/
	fileprivate var trialURL: URL? {
		switch frontmatter.trial?.delivery {
		case .testFlight(let invitation):
			invitation.url
		case .download:
			LinkDestination.section(.trial).absoluteURL(on: path)
		case nil:
			nil
		}
	}

	/**
	The Markdown of the page with what the build adds from the facts of the app, like the common and shared questions and the older versions, where the page shows them (``App/Frontmatter/addingGeneratedSections(to:sharedQuestions:faqIntroduction:renderComponent:)``), without the syntax of the site (``Markdown/Document/plainMarkdown(source:project:blockDirective:)``).
	*/
	fileprivate func fullMarkdown(project: Project) -> String {
		namingShortcuts(in: documentWithGeneratedSections.plainMarkdown(source: file.body, project: project))
	}

	/**
	The parsed Markdown of the page with what the build adds from the facts of the app, like the common and shared questions and the older versions, where the page shows them (``App/Frontmatter/addingGeneratedSections(to:sharedQuestions:faqIntroduction:renderComponent:)``).
	*/
	var documentWithGeneratedSections: Document {
		frontmatter.addingGeneratedSections(to: file.parsedBody, sharedQuestions: sharedQuestions)
	}

	/**
	The Markdown with the name of each shared shortcut after its link, like `[this (iOS)](https://www.icloud.com/shortcuts/…) (shortcut “Transcribe multiple files to Notes (iOS)”)`, when the text of the link does not have the name, as an assistant cannot open the page on iCloud to see what the link adds. The page shows the name on a card or in a preview (``Shortcut``).
	*/
	private func namingShortcuts(in markdown: String) -> String {
		let shortcuts = shortcuts.keyed(by: \.id)

		guard !shortcuts.isEmpty else {
			return markdown
		}

		// Each name goes at the end of its link, so the edit is an empty range there.
		let names = Document(parsing: markdown, options: .parseBlockDirectives).descendants(of: Markdown.Link.self).compactMap { link -> (range: SourceRange, text: String)? in
			guard
				let end = link.range?.upperBound,
				let shortcut = link.shortcutID.flatMap({ shortcuts[$0] }),
				!link.plainText.removingSmartPunctuation.contains(shortcut.name)
			else {
				return nil
			}

			return (end..<end, " (shortcut “\(shortcut.name)”)")
		}

		return markdown.replacingSource(names, range: \.range) { name, _ in
			name.text
		}
	}
}

extension AppListing {
	/**
	The reviews that the page shows (``newestReviews``), on the App Store or on Gumroad, as a section after the press quotes (``App/pressQuotesSection``), like on the page, as assistants are asked what people think of an app. Empty without reviews.
	*/
	fileprivate var reviewsSection: String {
		guard !newestReviews.isEmpty else {
			return ""
		}

		return "\n\n## What Users Say\n\n\(newestReviews.map(\.markdown).joined(separator: "\n\n"))"
	}
}

extension StoreReview {
	/**
	The review as a block quote, with its title in bold above its text, and its source below it, like the card of the page (``QuoteFigure``): “> **Essential for my work life**”, “>”, “> I use this app every day…”, “>”, and “> In the black, App Store, October 2026”.
	*/
	fileprivate var markdown: String {
		let quote = [displayTitle.map { "**\($0)**" }, displayText].compactMap(\.self).joined(separator: "\n\n")
		let quoteLines = quote.split(separator: "\n", omittingEmptySubsequences: false).map { $0.isEmpty ? ">" : "> \($0)" }
		return "\(quoteLines.joined(separator: "\n"))\n>\n> \(author), \(store.title), \(SOML.Date(date).foundationDate.formatted(.siteMonth))"
	}
}

extension Document {
	/**
	The Markdown of the document without the syntax of the site, like block directives, keyboard shortcuts, and heading IDs (``PlainMarkdownRewriter``), as the file is read outside the site. The blocks without it keep their source, and the others, and the blocks that the build added, are formatted.

	The parser resolves reference links and drops their definitions. If the source can contain definitions, format blocks containing links and images from their parsed markup so the copy keeps their destinations. Footnote definitions are best-effort because the parser reads directive bodies separately and leaves out definitions without a reference.

	- Parameter source: The Markdown that the document was parsed from.
	- Parameter project: Names the tags of guides with the tasks of their guides (``PlainMarkdownRewriter/site(project:linkDestination:blockDirective:)``).
	- Parameter linkDestination: Resolves the destinations of links, like a guide by its slug in Markdown of code, which has no file to resolve its links.
	*/
	fileprivate func plainMarkdown(
		source: String,
		project: Project,
		linkDestination: ((String) -> String)? = nil,
		blockDirective: @escaping (BlockDirective) -> [any BlockMarkup] = { $0.plainBlocks }
	) -> String {
		let lines = source.split(separator: "\n", omittingEmptySubsequences: false)
		let mayContainLinkDefinitions = source.utf8.firstRange(of: "]:".utf8) != nil

		return blockChildren.compactMap { block -> String? in
			var rewriter = PlainMarkdownRewriter.site(project: project, linkDestination: linkDestination, blockDirective: blockDirective)

			// The rewriter changes the children of the document it gets, so a block directive at the top can be several blocks.
			guard let plainBlock = rewriter.visit(Document(block)) else {
				return nil
			}

			// Inline source positions can point into a definition or drift after an escaped table pipe.
			let mayUseLinkDefinitions = mayContainLinkDefinitions && (
				!block.descendants(of: Markdown.Link.self).isEmpty || !block.descendants(of: Markdown.Image.self).isEmpty
			)

			guard
				!rewriter.didChange,
				// Raw HTML is formatted as it is written, and the parser ends the range of an HTML comment of several lines a line early.
				!(block is HTMLBlock),
				// The added blocks have no range, or the source of their own file, like the shared questions.
				let range = block.range,
				range.lowerBound.source == nil
			else {
				let markdown = plainBlock.formattedForExport(escapingText: mayUseLinkDefinitions)
				return markdown.allSatisfy(\.isWhitespace) ? nil : markdown
			}

			// A top-level block has whole lines. The parser can include the next block's first line in a setext heading's range.
			var lastLine = range.upperBound.line
			if
				block is Markdown.Heading,
				let next = block.nextSibling?.range?.lowerBound,
				next.source == nil,
				next.line > range.lowerBound.line
			{
				lastLine = min(lastLine, next.line - 1)
			}

			let original = lines[(range.lowerBound.line - 1)..<lastLine].joined(separator: "\n")

			guard mayUseLinkDefinitions else {
				return original
			}

			// An isolated parse preserves inline links but loses references whose definitions are elsewhere.
			if
				original.utf8.firstRange(of: "]:".utf8) == nil,
				Document(block).hasSameStructure(as: Document(parsing: original, options: .parseBlockDirectives))
			{
				return original
			}

			return plainBlock.formattedForExport(escapingText: true)
		}
		// Raw HTML ends with its line break, and the range of a list has the blank line after it.
		.lazy.map { $0.trimmingCharacters(in: .newlines) }
		.joined(separator: "\n\n")
	}
}

extension MarkdownFile {
	/**
	The Markdown of the file without the syntax of the site (``Markdown/Document/plainMarkdown(source:project:blockDirective:)``).
	*/
	fileprivate func plainMarkdown(project: Project) -> String {
		Document(parsing: body, options: .parseBlockDirectives).plainMarkdown(source: body, project: project)
	}

	/**
	The Markdown with the destinations of its links and images, and the root-relative URLs of its raw HTML, as absolute URLs, as the file is read outside the site. A link to a content file, like `donate.md`, goes to its page. A link to a page that has a Markdown copy, like `/menu-drop`, goes to the copy (`https://sindresorhus.com/menu-drop.md`), as the copy is much smaller than the HTML of the page. A link to a section of a page, like `/supercharge#trial`, or with a query, goes to the page, as the copy has no sections.

	Limitation: a link to a page without a leading slash, like `donate`, a full link to the site, like `https://sindresorhus.com/dato`, and a link in raw HTML go to the page.

	- Parameter copiedPages: The pages that have a Markdown copy.
	*/
	fileprivate func withAbsoluteLinks(
		_ markdown: String,
		page: URL,
		project: Project,
		copiedPages: MarkdownCopy.Index
	) -> String {
		let document = Document(parsing: markdown, options: .parseBlockDirectives)
		let escapedPipeLines = markdown.split(separator: "\n", omittingEmptySubsequences: false).enumerated().compactMap { index, line in
			line.utf8.firstRange(of: #"\|"#.utf8).map { _ in index + 1 }
		}
		let replacements = Array(document.blockChildren.flatMap { block -> [Replacement] in
			// cmark removes escaped pipes before parsing table cells. Use the enclosing block's range so its list or quote prefixes stay intact.
			if
				let range = block.range,
				escapedPipeLines.contains(where: { (range.lowerBound.line...range.upperBound.line).contains($0) }),
				block is Table || !block.descendants(of: Table.self).isEmpty
			{
				var rewriter = PlainMarkdownRewriter.site(project: project, linkDestination: absoluteDestination)

				guard let rewritten = rewriter.visit(Document(block)), rewriter.didChange else {
					return []
				}

				return [Replacement(range: range, replacementText: rewritten.formattedForExport(escapingText: true).trimmingCharacters(in: .newlines))]
			}

			return block.linkReplacements { markup in
				var rewriter = PlainMarkdownRewriter.site(project: project, linkDestination: absoluteDestination)
				guard let rewritten = rewriter.visit(markup), rewriter.didChange else {
					return nil
				}

				// Formatting an inline replacement must not inherit its surrounding list’s indentation.
				return rewritten.markdownForExport
			}
		})

		func absoluteDestination(_ destination: String) -> String {
			let destination = (try? resolvingLink(destination, project: project)) ?? destination

			guard
				case .path(let path, let query, nil)? = try? LinkDestination(validating: destination),
				query.isEmpty,
				let copy = copiedPages[path]
			else {
				return URL(string: destination, relativeTo: page)?.absoluteString ?? destination
			}

			return copy.absoluteURL.absoluteString
		}
		let resolved = markdown.replacingSource(replacements, range: \.range) { replacement, _ in
			replacement.replacementText
		}

		// Most files have no HTML, so avoid parsing them again just to find its links.
		guard resolved.contains("<") else {
			return resolved
		}

		// Only actual HTML, so an HTML example in inline code or a code block stays as written.
		let htmlDocument = Document(parsing: resolved)
		let htmlRanges = (htmlDocument.descendants(of: InlineHTML.self).compactMap(\.range)
			+ htmlDocument.descendants(of: HTMLBlock.self).compactMap(\.range))
			.sorted(using: KeyPathComparator(\.lowerBound))

		return resolved.replacingSource(htmlRanges, range: \.self) { _, htmlBytes in
			HTMLFragment(rawValue: String(decoding: htmlBytes, as: UTF8.self)).resolvingRootRelativeLinks(site: Site.origin).rawValue
		}
	}
}

extension SiteContent {
	/**
	The sales that a page announces before their first day, with the page, for the files of their calendar events.
	*/
	fileprivate var saleAnnouncements: [(page: MarkdownPage, announcement: SaleAnnouncement)] {
		pages.flatMap { page in
			page.file.parsedBody.blockDirectives.compactMap { directive in
				guard case .saleAnnouncement(let announcement) = directive.scheduled?.display(on: today) else {
					return nil
				}

				return (page: page, announcement: announcement)
			}
		}
	}
}

extension MarkdownPage {
	/**
	The Markdown of the page with the sponsors from the frontmatter, where the page shows them, without the syntax of the site. The parsed `@Sponsors` directive places its tiers, so code examples remain literal. A `@Scheduled` block is only its content, and only when the page shows it, or before the first day of a sale, its dates, a sentence, and a link to its calendar event. A level 1 heading at the start, like “Thanks! 🙌”, is left out, as the copy starts with the title of the page (``ContentDocument/exportedMarkdown(body:introduction:project:copiedPages:)``), and a second title would start a new document.

	- Parameter today: The day of the build, which decides what `@Scheduled` shows.
	*/
	fileprivate func fullMarkdown(today: SOML.Date, project: Project) -> String {
		var blocks = Array(file.parsedBody.blockChildren)

		if
			let firstVisible = blocks.firstIndex(where: { !$0.isCommentOnly }),
			(blocks[firstVisible] as? Markdown.Heading)?.level == 1
		{
			blocks.remove(at: firstVisible)
		}

		// The blocks keep their source ranges, so the other blocks keep their source text.
		return Document(blocks).plainMarkdown(source: file.body, project: project, blockDirective: { directive in
			switch directive.siteName {
			case .sponsors:
				let sponsors = frontmatter.sponsorTiers.map(\.markdown).joined(separator: "\n\n")
				return Array(Document(parsing: sponsors).blockChildren)
			case .scheduled:
				// The build already reported invalid arguments.
				guard let arguments = directive.scheduled else {
					return []
				}

				switch arguments.display(on: today) {
				case .content:
					return Array(directive.blockChildren)
				case .saleAnnouncement(let announcement):
					// The dates of the sale in bold, as the copy has no title of an alert.
					return [
						Paragraph(
							Strong(Text("\(announcement.dates):")),
							Text(" \(SaleAnnouncement.message) "),
							Markdown.Link(destination: .url(announcement.calendarPath.absoluteURL), text: "Add to Calendar")
						),
					]
				case .hidden:
					return []
				}
			default:
				return directive.plainBlocks
			}
		})
	}
}

extension MarkdownPage.SponsorTier {
	/**
	The tier as a heading and a list of its sponsors, like on the page.
	*/
	fileprivate var markdown: String {
		let sponsors = sponsors.map { sponsor in
			sponsor.url.map { "- \($0.value.markdownLink(sponsor.name))" } ?? "- \(sponsor.name)"
		}

		return "## \(title) \(price)\n\n\(sponsors.joined(separator: "\n"))"
	}
}

extension ContentDocument {
	/**
	Frames a document export with its canonical identity, keeping type-specific introductions and bodies at the call site.

	- Parameter copiedPages: The pages that have a Markdown copy, which the links of the body go to (``MarkdownFile/withAbsoluteLinks(_:page:project:copiedPages:)``).
	*/
	fileprivate func exportedMarkdown(
		body: String,
		introduction: String? = nil,
		project: Project,
		copiedPages: MarkdownCopy.Index
	) -> String {
		let introduction = introduction.map { "\($0)\n\n" } ?? ""
		let body = file.withAbsoluteLinks(
			body,
			page: absoluteURL,
			project: project,
			copiedPages: copiedPages
		)

		return "# \(frontmatter.title)\n\n\(introduction)URL: \(absoluteURL.absoluteString)\n\n\(body)"
	}
}

extension Markup {
	/**
	The outermost parsed link and image edits. A replacement includes any nested images so the source ranges never overlap.
	*/
	fileprivate func linkReplacements(_ replacementText: (any Markup) -> String?) -> [Replacement] {
		if
			self is Markdown.Link || self is Markdown.Image,
			let range,
			let replacementText = replacementText(self)
		{
			return [Replacement(range: range, replacementText: replacementText)]
		}

		return children.flatMap { $0.linkReplacements(replacementText) }
	}
}

extension Markup {
	/**
	Formats markup with complete link syntax and authored list starts. The formatter indents the blank lines in a list item, like the line before a description (``ListLineMarker``), so strip spaces from blank lines.
	*/
	fileprivate func formattedForExport(escapingText: Bool) -> String {
		preservingMarkdownSyntax(escapingText: escapingText)
			.format()
			.split(separator: "\n", omittingEmptySubsequences: false)
			.map { $0.allSatisfy(\.isWhitespace) ? "" : $0 }
			.joined(separator: "\n")
	}

	/**
	Writes a link or image replacement with its title and an escaped destination, including images inside the label of a link.
	*/
	fileprivate var markdownForExport: String? {
		let container: any InlineContainer
		let destination: String
		let title: String?
		let marker: String

		switch self {
		case let link as Markdown.Link:
			container = link
			destination = link.destination ?? ""
			title = link.title
			marker = ""
		case let image as Markdown.Image:
			container = image
			destination = image.source ?? ""
			title = image.title
			marker = "!"
		default:
			return nil
		}

		// Keep the label on one source line so it can be inserted inside a list or quote without adding a container prefix.
		let label = Paragraph(container.inlineChildren)
			.withUncheckedChildren(container.children.map { $0.preservingMarkdownSyntax(escapingText: true) })
			.format()
			.replacing("  \n", with: "<br>")
			.replacing("\n", with: " ")
		let escapedDestination = destination.escapedMarkdownLinkField
		let target = destination.unicodeScalars.contains(where: { $0.properties.isWhitespace || $0 == "(" || $0 == ")" }) ? "<\(escapedDestination)>" : escapedDestination
		let titleSuffix = title.map { " \"\($0.escapedMarkdownLinkField)\"" } ?? ""
		return "\(marker)[\(label)](\(target)\(titleSuffix))"
	}

	/**
	Supplies the formatter with the Markdown of links and images because it drops link titles and does not escape their destinations. Decoded text in a synthetic label or reformatted reference block needs its escapes back, while actual markup keeps its syntax.

	The formatter uses one start number for all lists and assumes that a nested ordered list needs three spaces of indentation. Format lists separately when they or an enclosing list use a start other than 1. Inserting the formatted list as a literal block lets the enclosing formatter add the correct indentation and quote prefixes, with a blank line before it when it follows another block.
	*/
	fileprivate func preservingMarkdownSyntax(escapingText: Bool, orderedListStart: UInt = 1) -> any Markup {
		if let markdownForExport {
			return InlineHTML(markdownForExport)
		}

		if let cell = self as? Table.Cell {
			let text = Paragraph(cell.inlineChildren)
				.withUncheckedChildren(cell.children.map { $0.preservingMarkdownSyntax(escapingText: true) })
				.format()
				.replacing("\n", with: " ")
				.replacing("|", with: #"\|"#)
			return cell.withUncheckedChildren([InlineHTML(text)])
		}

		if let code = self as? InlineCode, code.code.utf8.contains(UInt8(ascii: "`")) {
			let fence = String(repeating: "`", count: code.code.utf8.count { $0 == UInt8(ascii: "`") } + 1)
			return InlineHTML("\(fence) \(code.code) \(fence)")
		}

		if
			escapingText,
			let text = self as? Markdown.Text
		{
			let markerIndex: Int? = if
				text.parent is Paragraph,
				text.indexInParent == 0 || text.previousSibling is SoftBreak || text.previousSibling is LineBreak
			{
				text.string.utf8.prefix { (48...57).contains($0) }.count
			} else {
				nil
			}
			let escaped = text.string.unicodeScalars.enumerated().map { index, scalar in
				if index == markerIndex, "#+-=.)".unicodeScalars.contains(scalar) {
					return "\\\(scalar)"
				}

				switch scalar {
				case "\\", "[", "]", "&", "<", ">", "`", "*", "_", "~", "!":
					return "\\\(scalar)"
				case "|":
					return "&#124;"
				default:
					return String(scalar)
				}
			}.joined()
			return Markdown.Text(escaped)
		}

		guard childCount > 0 else {
			return self
		}

		let listStart = (self as? OrderedList)?.startIndex
		let rewritten = withUncheckedChildren(children.map {
			$0.preservingMarkdownSyntax(escapingText: escapingText, orderedListStart: listStart ?? orderedListStart)
		})

		guard
			let listStart,
			listStart != 1 || orderedListStart != 1
		else {
			return rewritten
		}

		return HTMLBlock(rewritten.detachedFromParent.format(options: .init(orderedListNumerals: .allSame(listStart))))
	}
}

extension String {
	/**
	Escapes a parsed Markdown link destination or title for a new link without adding a source line or letting the next parse interpret its literal text.
	*/
	fileprivate var escapedMarkdownLinkField: String {
		unicodeScalars.map { scalar in
			switch scalar {
			case "&":
				"&amp;"
			case "\\":
				"\\\\"
			case "<":
				"&lt;"
			case ">":
				"&gt;"
			case "\"":
				"&quot;"
			case "|":
				"&#124;"
			case "\n":
				"&#10;"
			case "\r":
				"&#13;"
			default:
				String(scalar)
			}
		}.joined()
	}

	/**
	Applies edits at parser-owned UTF-8 ranges from last to first, giving each edit its exact source bytes and preserving every byte outside the changed nodes, including authored list numbers and container prefixes.
	*/
	fileprivate func replacingSource<Edit>(
		_ edits: [Edit],
		range: KeyPath<Edit, SourceRange>,
		replacementText: (Edit, ArraySlice<UInt8>) -> String
	) -> String {
		guard !edits.isEmpty else {
			return self
		}

		var bytes = Array(utf8)
		var lineOffsets = [0]

		for (index, byte) in bytes.enumerated() where byte == 10 {
			lineOffsets.append(index + 1)
		}

		for edit in edits.reversed() {
			let sourceRange = edit[keyPath: range]
			let lower = lineOffsets[sourceRange.lowerBound.line - 1] + sourceRange.lowerBound.column - 1
			let upper = lineOffsets[sourceRange.upperBound.line - 1] + sourceRange.upperBound.column - 1
			let replacement = replacementText(edit, bytes[lower..<upper])
			bytes.replaceSubrange(lower..<upper, with: replacement.utf8)
		}

		return String(decoding: bytes, as: UTF8.self)
	}
}
