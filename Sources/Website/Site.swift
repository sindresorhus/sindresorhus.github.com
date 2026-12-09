import Elementary
import Foundation
import SiteKit

/**
sindresorhus.com: the configuration and the routes of every published file.
*/
public struct Site: Sendable {
	/*
	TODO: Use these browser features all over the website, not only on the 1999 page, when the latest Safari, Chrome, and Firefox all support them:
	- `<dialog closedby="any">`, so a dialog closes on a click outside it, instead of a script that listens for clicks on the backdrop.
	- `using` and `DisposableStack` in scripts, instead of cleanup by hand of listeners, timers, observers, and audio.
	- `interestfor` with a popover, for tooltips and hover cards, instead of `title` and scripts.
	- The customizable `<select>` (`appearance: base-select`), instead of drop-downs made by hand.
	- `focusgroup`, for one Tab stop with arrow keys in a group of controls (like the keys of the TI-83 and the color swatches of the 1999 page), instead of a Tab stop for each control or a roving `tabindex`.
	*/
	static let name = author.name

	/**
	The longest time that a reply to a support message takes, which the feedback form and its message after sending promise. The terms of use (`content/pages/apps/terms.md`) say the same time.
	*/
	static let supportReplyTime = "two weeks"

	public static let url = #URL("https://sindresorhus.com")
	static let origin = SiteOrigin(url)
	static let description = "Full-Time Open-Sourcerer & App Maker"
	static let author = Person.sindreSorhus

	/**
	The provider ID from App Store Connect (App Analytics → Campaigns), which App Store links need for campaign tokens, so App Analytics shows which part of the site brought a download. Campaign tokens are left out while it is `nil`.
	*/
	static let appStoreProviderToken: String? = nil

	/**
	The picture that feed readers show for the site feeds.
	*/
	static let feedImage = Site.author.smallPhotoPath.absoluteURL

	/**
	The source code of the site.
	*/
	static let sourceURL = author.gitHubURL.appending(path: "sindresorhus.github.com")

	let content: SiteContent

	public init(content: SiteContent) {
		self.content = content
	}
}

extension Schema.Person {
	/**
	The author with the profiles that identify him.
	*/
	static let author = Self(
		id: authorID,
		name: Site.author.name,
		givenName: Site.author.givenName,
		familyName: Site.author.familyName,
		alternateName: Site.author.username,
		url: Site.url,
		sameAs: Site.author.sameAs
	)

	/**
	The author by name only, for nested mentions like the seller of an app.
	*/
	static let authorName = Self(id: authorID, name: Site.author.name)

	/**
	The ID of the author in the structured data of all the pages, like the author of an app and of the about page.
	*/
	private static let authorID = #URL("https://sindresorhus.com/#person")

	/**
	The author with the full profile, for the home page and the about page.
	*/
	static let authorProfile = Self(
		id: authorID,
		name: Site.author.name,
		alternateName: Site.author.username,
		url: Site.url,
		image: Site.author.photoPath.absoluteURL,
		jobTitle: Site.description,
		description: "Full-time open-source developer and app maker focused on macOS apps, Node.js packages, and CLI tools.",
		sameAs: Site.author.sameAs,
		knowsAbout: ["Software Development", "Open Source", "Swift", "Node.js", "CLI Tools", "macOS", "iOS"]
	)
}

extension Site {
	/**
	Every published file. Reading the sections below is enough to understand the site map.

	- Parameter includesGallery: Adds the component gallery at `/_gallery`, for the preview server.
	*/
	public func routes(includesGallery: Bool = false) -> [Route] {
		routes(includesGallery: includesGallery, elementScripts: content.project.elementScripts())
	}

	@RouteBuilder
	func routes(includesGallery: Bool, elementScripts: [PublishedAsset]) -> [Route] {
		// The page of a content file names the file, so a redirect that writes the same file names both files to change. Only the routes of the content, as a page that the site makes, like `/apps`, has no file, also when a content file has its path by mistake.
		let contentRoutes = (contentPageRoutes + appRoutes + blogRoutes + guideRoutes).map { route in
			guard
				route.source == nil,
				let file = content.contentFile(ofPage: route.path)
			else {
				return route
			}

			return route.source(.page(file: file))
		}

		let routes = specialPageRoutes + contentRoutes + redirectRoutes + feedRoutes + textFileRoutes + assetRoutes(elementScripts: elementScripts)
		routes

		// The 404 page suggests the closest page, so it is made from the other routes: the pages in the sitemap, and the privacy policies, which are not indexed, but visitors guess their paths from the links of the App Store, like `/dato/privacy`. Not the policy of an unlisted app, which the 404 page would announce. Not the topic pages of the guides, like `/guides/menu-bar`, as their last parts are the ones of the category pages, like `/apps/menu-bar`, and a last part of several pages finds none of them, so `/menu-bar` would find `/menu-bar-spacing`.
		let privacyPolicyPaths = Set(content.apps.filter(\.isActive).map(\.privacyPolicyPath))
		let guideTopicPaths = Set(Guide.Topic.allCases.map(\.path))
		NotFoundPage(suggestedPages: routes.filter { ($0.sitemapEntry != nil || privacyPolicyPaths.contains($0.path)) && !guideTopicPaths.contains($0.path) }, content: content)

		if includesGallery {
			GalleryPage(content: content)
		}

		// Only the preview publishes drafts (``SiteContent/drafts``), so this is empty for `website build`.
		draftRoutes
	}

	/**
	The page of each draft, with a “Draft” label, and its files (``DraftPage``), for the preview of `website serve`. The lists, the feeds, the sitemap, and `llms.txt` are made from the other content, so they leave the drafts out. Limitation: a draft guide about a draft app has no page.
	*/
	@RouteBuilder
	var draftRoutes: [Route] {
		if let drafts = content.drafts.preview {
			for app in drafts.apps {
				for copy in app.jpegXLCopies {
					copy.route
				}

				DraftPage(AppPage(app: app, content: content))
					.routes(from: app.file.url)
				OpenGraphCard(app: app, project: content.project, appearance: .dark)
			}

			for post in drafts.posts {
				DraftPage(BlogPostPage(post: post, content: content))
					.routes(from: post.file.url)
			}

			for guide in drafts.guides {
				DraftPage(GuidePage(guide: guide, content: content))
					.routes(from: guide.guide.file.url)
			}
		}
	}

	/**
	The Swift-authored pages, shared by publication and discovery. Content pages and redirects have their own inventories.
	*/
	var specialPages: [any Page] {
		var pages: [any Page] = [
			HomePage(content: content),
			ContactPage(),
			FeedbackPage(
				apps: content.maintainedApps,
				faq: content.page(.faq),
				guides: content.guides.map(\.guide),
				listing: content.listing(of:),
				project: content.project
			),
			FeedsPage(apps: content.maintainedApps),
			OpenSourcePage(content: content),
			GeoCitiesPage(content: content),
			AppsPage(content: content),
			OlderVersionsPage(content: content),
			AppTimelinePage(content: content),
			ReviewsPage(content: content),
			RandomPage(kind: .app, content: content),
			BlogIndexPage(posts: content.listedPosts, project: content.project),
			GuidesPage(content: content),
			RandomPage(kind: .guide, content: content),
		]

		pages += AppCategory.allCases.map { AppCategoryPage(category: $0, content: content) }

		for audience in content.audiencesWithGuides {
			pages.append(AudienceGuidesPage(audience: audience, content: content))
		}

		// A page for each topic that has guides, like a category page of the apps. The most read guides are first, like at the end of an app page, so the page does not start with the first guides of the alphabet.
		for group in Guide.TopicGroup.grouping(content.guidesByVisits, by: \.guide.frontmatter.topic) {
			pages.append(GuideTopicPage(group: group, content: content))
		}

		// The quilt needs the contributions, which need a GitHub token.
		if !content.contributionYears.isEmpty {
			pages.append(CareerQuiltPage(years: content.contributionYears))
		}

		return pages
	}

	@RouteBuilder
	private var specialPageRoutes: [Route] {
		for page in specialPages {
			page
		}
	}

	/**
	The page of each content file in `content/pages`, by its kind, for its route and its Markdown copy.
	*/
	var contentPages: [any Page] {
		content.pages.map { page -> any Page in
			switch page.kind {
			case .about:
				AboutPage(page: page, content: content)
			case .now(let now):
				NowPage(page: page, now: now, content: content)
			case .faq:
				FAQPage(page: page, content: content)
			case .standard:
				MarkdownContentPage(page: page, content: content)
			}
		}
	}

	@RouteBuilder
	private var contentPageRoutes: [Route] {
		for page in contentPages {
			page
		}
	}

	/**
	The old paths of the apps, posts, guides, and pages.
	*/
	@RouteBuilder
	private var redirectRoutes: [Route] {
		for document in content.documents {
			for oldPath in document.redirectFrom {
				Route.redirect(oldPath, to: document.path)
					.source(document.redirectSource)
			}
		}
	}

	@RouteBuilder
	private var appRoutes: [Route] {
		for app in content.apps {
			// The app lists show the icon also of an app with a page elsewhere.
			for copy in app.jpegXLCopies {
				copy.route
			}

			// An app with a page elsewhere has no page here. Its other pages stay, as the App Store links to the privacy policy.
			if let redirectURL = app.redirectURL {
				Route.redirect(app.path, to: .url(redirectURL))
			} else {
				AppPage(app: app, content: content)
				// The share dialog of the page shows it in dark mode (``AppHero``).
				OpenGraphCard(app: app, project: content.project, appearance: .dark)
			}

			if !app.isArchived {
				PrivacyPolicyPage(app: app)
			}

			if let releaseNotes = app.releaseNotes {
				let releases = content.listing(of: app).releases
				ReleaseNotesPage(
					app: app,
					releaseNotes: releaseNotes,
					releases: releases,
					project: content.project
				)
				releaseNotes.feedRoute(for: app, releases: releases)
			}
		}

		if let sharedPuzzlePage = SharedPuzzlePage(apps: content.apps) {
			sharedPuzzlePage
		}
	}

	@RouteBuilder
	private var blogRoutes: [Route] {
		// A post on another site has no page. Its URL sends visitors there, as it was published as a page before. An unlisted post keeps its page, as its URL may already be shared.
		for post in content.posts {
			if let redirectURL = post.redirectURL {
				Route.redirect(post.path, to: .url(redirectURL))
			} else {
				BlogPostPage(post: post, content: content)
			}
		}
	}

	/**
	The guides are not in the blog or its feed, so they have their own list.
	*/
	@RouteBuilder
	private var guideRoutes: [Route] {
		for guide in content.guides {
			GuidePage(guide: guide, content: content)
		}
	}

	@RouteBuilder
	private var feedRoutes: [Route] {
		for feed in SiteFeed.allCases {
			feed.route(content: content)
		}
	}

	/**
	The site social card, the stylesheet, the icons, and the scripts of the elements. Pages with their own social card publish it with the page.
	*/
	@RouteBuilder
	private func assetRoutes(elementScripts: [PublishedAsset]) -> [Route] {
		OpenGraphCard.site(project: content.project)

		Route.text(Stylesheet.sitePath) {
			Stylesheet.site.css
		}

		Route.text(Icon.spritePath) {
			Icon.sprite
		}

		// The icons of the shortcut cards, as their links on iCloud expire. Also for drafts, which only the preview has. A shortcut on two pages is published once.
		let shortcuts = (content.apps + (content.drafts.preview?.apps ?? [])).flatMap(\.shortcuts).uniqued(by: \.id)

		for shortcut in shortcuts {
			Route.file(shortcut.iconPath) {
				shortcut.icon
			}

			if let copy = shortcut.iconJPEGXL {
				copy.route
			}
		}

		// Published unchanged, as the build read them for their hashes (``Scripts``). Each one defines its element itself.
		for asset in elementScripts {
			Route.file(asset.path) {
				@TaskLocalValue(requiring: Scripts.$published) var scripts
				return try scripts.elementScript(at: asset.path)
			}
		}
	}
}

/**
The paths of the pages that code links to. Apps and posts have their paths on their models, like `App.path`.
*/
extension RoutePath {
	/**
	The npm packages for the button of ``ProjectOfTheDay``.
	*/
	static let npmPackages = #path("/npm-packages.json")

	/**
	The repos for the button of ``ProjectOfTheDay``.
	*/
	static let repositories = #path("/repos.json")

	static let apps = #path("/apps")
	static let randomApp = #path("/apps/random")
	static let olderVersions = #path("/apps/older-versions")
	static let appTimeline = #path("/apps/timeline")

	/**
	The general FAQ for the apps.
	*/
	static let faq = #path("/apps/faq")

	static let terms = #path("/apps/terms")

	/**
	The privacy policy of the website. Each app has its own (`App.privacyPolicyPath`).
	*/
	static let privacy = #path("/privacy")

	static let affiliates = #path("/apps/affiliates")
	static let tinyApps = #path("/tiny-apps")
	static let openSource = #path("/open-source")
	static let discounts = #path("/apps/discounts")

	/**
	The wall of love: press quotes and reviews of the apps.
	*/
	static let reviews = #path("/apps/reviews")

	static let about = #path("/about")
	static let donate = #path("/donate")
	static let supporters = #path("/supporters")
	static let blog = #path("/blog")

	/**
	The how-to guides, like `/guides/convert-video-to-gif-mac`.
	*/
	static let guides = #path("/guides")

	/**
	Redirects to a random guide (``RandomPage``), like the random app.
	*/
	static let randomGuide = #path("/guides/random")

	static let contact = #path("/contact")
	static let feedback = #path("/feedback")
	static let feeds = #path("/feeds")
	static let notFound = #path("/404")
	static let now = #path("/now")

	/**
	One GitHub contribution calendar for each year since 2010. It exists only when the build has a GitHub token.
	*/
	static let careerQuilt = #path("/quilt")

	/**
	The home page and the about page as a personal home page from 1999.
	*/
	static let geoCities = #path("/1999")
}

/**
The questions of the general FAQ that code links to. The link check finds a question that no longer has the ID.
*/
extension LinkDestination {
	static let crashReportQuestion = path(.faq, fragment: "crash-report")
	static let refundQuestion = path(.faq, fragment: "refund")
	static let familySharingQuestion = path(.faq, fragment: "family-sharing")
	static let deviceLimitQuestion = path(.faq, fragment: "device-limit")
	static let resetPermissionsQuestion = path(.faq, fragment: "mac-reset-permissions")
	static let menuBarQuestion = path(.faq, fragment: App.Section.menuBarQuestion.id)
}

extension RoutePath {
	/**
	The whole URL of the path on the site, like `https://sindresorhus.com/apps`, for places outside the page, like feeds and structured data.
	*/
	var absoluteURL: URL {
		absoluteURL(site: Site.origin)
	}
}

extension LinkDestination {
	/**
	The whole URL on the site, like `https://sindresorhus.com/feedback?product=Dato`, with a fragment resolved against the current page.
	*/
	func absoluteURL(on page: RoutePath) -> URL {
		absoluteURL(site: Site.origin, page: page)
	}
}

extension FormatStyle where Self == Date.FormatStyle {
	/**
	Dates in English, the Gregorian calendar, and UTC, so the output does not depend on the build machine, like a Mac set to the Buddhist calendar.
	*/
	static var site: Self {
		Date.FormatStyle(locale: .site, calendar: .site, timeZone: .gmt)
	}

	/**
	A month and a year, like “June 2024”.
	*/
	static var siteMonth: Self {
		site.month(.wide).year()
	}

	/**
	A full date, like “June 5, 2024”.
	*/
	static var siteDay: Self {
		site.month(.wide).day().year()
	}

	/**
	A date without the year, like “June 5”, for dates in the current year.
	*/
	static var siteDayWithoutYear: Self {
		site.month(.wide).day()
	}
}
