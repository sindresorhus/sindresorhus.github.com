import Foundation
import ImageIO
import Markdown
import RSS
import SiteKit
import SOML

/**
An app, loaded from `content/apps/<slug>/index.md`.
*/
struct App: ContentDocument {
	let markdown: MarkdownDocument
	let decodedFile: DecodedMarkdownFile<Frontmatter>
	let purchase: Purchase
	let pressQuotes: [PressQuote.Resolved]

	/**
	The questions of `content/shared-questions.md` that the app picks, which the build adds to its FAQ section.
	*/
	let sharedQuestions: SharedQuestions

	/**
	Videos (`video*.mp4`) and then screenshots (`screenshot*.png/jpg`) in the page bundle, like `content/apps/<slug>`.
	*/
	let media: [MediaAsset]

	/**
	The rendered `feedbackNote`, for the feedback page, which has it in a template, so its links are checked with the links of the page.
	*/
	let feedbackNote: MarkdownDocument?

	/**
	The rendered `privacyNote`, for the privacy policy of the app. One paragraph of inline Markdown.
	*/
	let privacyNote: MarkdownDocument?

	/**
	The shared shortcuts that the page links to, in a card (``ShortcutCard``) or in a sentence, whose icons the site publishes.
	*/
	let shortcuts: [Shortcut]

	/**
	The `icon.png` of the app, or a placeholder when the app has no icon yet, so a new app can be previewed before its icon is done. `website check` warns about the placeholder.
	*/
	var iconImage: IconImage {
		customIconImage ?? IconImage(path: Self.placeholderIconPath)
	}

	var iconPath: RoutePath {
		iconImage.path
	}

	/**
	The icon as a feed enclosure, with its file size. `nil` when the icon is missing, so the placeholder icon is not an enclosure.
	*/
	var iconEnclosure: Enclosure? {
		icon?.enclosure
	}

	/**
	The app's own icon, for places such as a navigation chip that omit the placeholder.
	*/
	var customIconImage: IconImage? {
		icon?.image
	}

	/**
	The accent of the app: the most common vivid color of the icon, like `#1e88e5`, which the app page uses as its accent (``Color/accent``), for ``Page/tint`` and ``Elementary/HTML/tint(_:)``. `nil` for a gray icon.
	*/
	var tint: Color? {
		icon?.tint
	}

	/**
	The color of the glow below the icon in a row of icons, like on a category page (``CGImage/glowColor``). Unlike ``tint``, a white icon with a colored glyph and a colorful icon have one too. `nil` for an icon without color.
	*/
	var glowColor: Color? {
		icon?.glowColor
	}

	private let icon: Icon?

	/**
	The root frontmatter order follows the declarations, with status first and related facts together. Missing properties stay absent.
	*/
	static var formattingKeys: [Frontmatter.CodingKeys] {
		Frontmatter.CodingKeys.allCases
	}

	static let directory: Project.ContentDirectory = "content/apps"

	// The slug is one component of the path of the page and of the asset directory, so the file cannot be in a subdirectory.
	static let allowsSubdirectories = false

	/**
	An app that reads `content/shared-questions.md` itself when it picks shared questions, like in a test. The site reads the file once for all the apps (``init(file:sharedQuestions:project:)``).
	*/
	init(file: DecodedMarkdownFile<Frontmatter>, project: Project) async throws {
		try await self.init(
			file: file,
			sharedQuestions: file.frontmatter.sharedQuestions.isEmpty ? .empty : SharedQuestions.Library(project: project),
			project: project
		)
	}

	/**
	- Parameter sharedQuestions: The questions of `content/shared-questions.md`, which the app picks from.
	- Parameter appIconCopies: The JPEG XL copies of the icons of the apps (``iconJPEGXLCopies(project:)``), for the icons before the links to other app pages. Without them, like in a test, the icons are only PNG.
	- Parameter videoPublicationDates: The Git dates the site loaded for every video. Without them, an app with videos reads the dates itself.
	- Parameter loadShortcuts: Loads the shared shortcuts that the page links to (``Shortcut``). Without them, like in a test, the links stay links.
	*/
	init(
		file decodedFile: DecodedMarkdownFile<Frontmatter>,
		sharedQuestions library: SharedQuestions.Library,
		project: Project,
		appIconCopies: [RoutePath: JPEGXLCopy] = [:],
		videoPublicationDates: [URL: Date]? = nil,
		loadShortcuts: (Set<Shortcut.ID>) async -> [Shortcut.ID: Shortcut] = { _ in [:] }
	) async throws {
		let file = decodedFile.source
		let frontmatter = decodedFile.frontmatter
		self.decodedFile = decodedFile

		do {
			self.purchase = try frontmatter.purchase
		} catch {
			throw decodedFile.error(at: .gumroad, error.reason)
		}

		self.pressQuotes = try frontmatter.pressQuotes.enumerated().map { index, quote in
			do throws(ContentError) {
				return try quote.resolved
			} catch {
				throw decodedFile.error(at: .pressQuotes, index: index, error.reason)
			}
		}

		self.sharedQuestions = try SharedQuestions(pickedBy: decodedFile, from: library)

		// The shortcuts are loaded before the text is rendered, as the text shows them as cards.
		let shortcuts = await loadShortcuts(file.parsedBody.shortcutIDs)
		self.shortcuts = Array(shortcuts.values)

		let options = MarkdownDocument.Options.appPage(
			file,
			project: project,
			frontmatter: frontmatter,
			sharedQuestions: sharedQuestions,
			shortcuts: shortcuts,
			appIconCopies: appIconCopies
		)
		let parsed = file.parsedMarkdown(options: options)
		let body = parsed.document

		// Before the text is rendered, as a question below a level 2 heading after the FAQ heading is not in the FAQ section, so the build adds a common question with its title again, and the error of the duplicate ID would name a question that is fine.
		if let heading = Array(body.blockChildren).headingEndingFAQSection(before: frontmatter.commonQuestionTitles(sharedQuestions: sharedQuestions)) {
			throw file.error(line: file.line(of: heading), "`\(heading.format().trimmingCharacters(in: .whitespacesAndNewlines))` ends the FAQ section (`\(Section.faq.markdown)`), so the questions below it are not in it. Make it a question (`###`), or move it above the FAQ section.")
		}

		self.markdown = try parsed.rendered()

		// The mistakes of the text are reported together, so an app with two mistakes shows both at once.
		var problems = [ContentError]()

		if let error = markdown.titleHeadingError(in: file) {
			problems.append(error)
		}

		for heading in markdown.headings {
			// The FAQ section is found by its ID, so a FAQ heading without it would silently be a plain section.
			if
				heading.level == .h2,
				heading.text == Section.faq.title,
				heading.id != Section.faq.id
			{
				problems.append(file.error(line: heading.line, "The “\(Section.faq.title)” heading needs the ID `\(Section.faq.id)`: `\(Section.faq.markdown)`."))
			}
		}

		// The shared questions are added to the FAQ section, so an app without one would silently not show them.
		if
			!frontmatter.sharedQuestions.isEmpty,
			!markdown.headings.hasFAQSection
		{
			problems.append(decodedFile.error(at: .sharedQuestions, "The shared questions are added to the FAQ section, but the page has none: `\(Section.faq.markdown)`."))
		}

		// The app page knows the directive, as the picked questions have it, but a question of the file goes where it is written. The picked questions have no lines, so a heading with a line is in the file.
		if let heading = markdown.headings.first(where: { $0.line != nil && $0.contains(SharedQuestions.First.self) }) {
			problems.append(file.error(line: heading.line, "`@\(SharedQuestions.First.name)` is only for the questions in `\(SharedQuestions.path)`. A question of the app goes where it is written."))
		}

		// The feedback page suggests the questions of the FAQ section and the tips with a custom ID (``tipHeadings``), so the directives of another heading would silently do nothing, and so would platforms that the app is not on. The picked shared questions have no lines.
		let questionLines = Set((markdown.headings.faqQuestions + markdown.headings.tips).compactMap(\.line))

		for heading in markdown.headings {
			guard let line = heading.line else {
				continue
			}

			if questionLines.contains(line) {
				// A question of the app is about the app, so a platform that the app is not on is a mistake.
				if
					let questionPlatforms = heading[FAQDirectives.Platforms.self],
					frontmatter.platforms.isDisjoint(with: questionPlatforms)
				{
					problems.append(file.error(line: line, "`@\(FAQDirectives.Platforms.name)` of “\(heading.text)” has none of the platforms of the app. Use the platforms of the app that the question is about."))
				}
			} else if heading.hasFAQDirective {
				problems.append(file.error(line: line, "“\(heading.text)” is not a question of the FAQ section or a tip with a custom ID, so the feedback page does not suggest it, and its directives, like `@\(FAQDirectives.Keywords.name)`, do nothing. Remove them."))
			}
		}

		// The app page shows a chip only for the questions of the FAQ section (``AppPage``), so the directive of a tip would silently do nothing.
		for heading in markdown.headings.tips where heading.contains(FAQDirectives.Compares.self) {
			problems.append(file.error(line: heading.line, "`@\(FAQDirectives.Compares.name)` only works on a question of the FAQ section, which the app page links to. Remove it from the tip “\(heading.text)”."))
		}

		// Two chips with the same name would go to different questions, so a visitor cannot know which one to click. A picked shared question has no line, so the problem is at the question of the app.
		var comparedQuestions = [String: (text: String, line: SiteKit.SourceLocation.Line?)]()

		for heading in markdown.headings.faqQuestions {
			guard let name = heading[FAQDirectives.Compares.self] else {
				continue
			}

			let key = name.lowercased()

			guard let other = comparedQuestions[key] else {
				comparedQuestions[key] = (heading.text, heading.line)
				continue
			}

			problems.append(file.error(line: heading.line ?? other.line, "The questions “\(other.text)” and “\(heading.text)” both compare with “\(name)”, so the page shows two equal chips. Give each question its own name, or keep one."))
		}

		// The questions are level 3 headings, so a level 4 heading would silently be a heading in the answer above it.
		if let heading = markdown.headings.faqSection.first(where: { $0.level > .h3 }) {
			problems.append(file.error(line: heading.line, "The questions of the FAQ section are level 3 headings: `### \(heading.text)`."))
		}

		// A question without an answer would be an empty question on the page, like after a new heading was put above the answer of another question. The shared questions have the same rule in their file (``SharedQuestions``), and the questions that the build adds have no lines. The feedback question can be only a heading, as the build writes its answer.
		let sourceHeadings = body.descendants(of: Markdown.Heading.self)

		for heading in markdown.headings.faqQuestions where heading.id != Section.feedbackQuestion.id {
			guard
				let line = heading.line,
				let sourceHeading = sourceHeadings.first(where: { file.line(of: $0) == line })
			else {
				continue
			}

			// A directive below the question, like `<!-- @faq.keywords … -->`, is not an answer.
			if !sourceHeading.hasSectionContent {
				problems.append(file.missingAnswerError(question: heading.text, line: line))
			}
		}

		// A `@Feature` section with a label has the number on the line of the label, and one without has it above the title, so the sections of a page have one look only when all or none have a label. The build already reports invalid arguments.
		let features = body.blockDirectives.compactMap { directive in
			(try? directive.arguments(for: FeatureArguments.self)).map { (directive: directive, label: $0.label) }
		}

		if
			features.contains(where: { $0.label != nil }),
			let feature = features.first(where: { $0.label == nil })
		{
			problems.append(file.error(line: file.line(of: feature.directive), "The other `@\(FeatureArguments.name)` sections of the page have a `label`. Add one, like `label: \"Browser prompt\"`, or remove all labels."))
		}

		// A note is shown on another page, so its links are resolved and checked like the text of the page. Its problems are reported at its key, as the lines of the SOML value are not the lines of the note.
		func renderedNote(_ note: String?, at key: Frontmatter.CodingKeys, problem: (MarkdownDocument) -> String?) -> MarkdownDocument? {
			guard let note else {
				return nil
			}

			do {
				let document = try MarkdownDocument(parsing: note, at: key, of: decodedFile, project: project)

				if let reason = problem(document) {
					problems.append(decodedFile.error(at: key, reason))
				}

				return document
			} catch {
				problems += error.errors
				return nil
			}
		}

		// The note is a box on the feedback page, so a heading would be larger than the title of the page, and a whole sentence in the list of headings of a screen reader.
		let feedbackNote = renderedNote(frontmatter.feedbackNote, at: .feedbackNote) { document in
			document.headings.first.map { "`feedbackNote` cannot have headings, as it is a box on the feedback page. Write a warning as bold text: `**\($0.text)**`." }
		}

		let privacyNote = renderedNote(frontmatter.privacyNote, at: .privacyNote) { document in
			document.singleInlineParagraph == nil ? "`privacyNote` must be one paragraph of inline Markdown without footnotes or inline notes." : nil
		}

		if
			let script = frontmatter.script,
			project.existingPublicFile(script) == nil
		{
			problems.append(decodedFile.error(at: .script, "The `script` \(script) does not exist in `public` or next to the page."))
		}

		guard problems.isEmpty else {
			throw ContentErrors(problems)
		}

		self.feedbackNote = feedbackNote
		self.privacyNote = privacyNote

		self.media = try await MediaAsset.discover(in: Self.assetDirectory(slug: file.slug), project: project, videoPublicationDates: videoPublicationDates)

		self.icon = try await Icon(path: Self.iconPath(slug: file.slug), project: project)
	}
}

extension App {
	/**
	The primary purchase source, keeping Gumroad separate from App Store and free app metadata. Setapp and download links remain independent.
	*/
	enum Purchase: Sendable {
		case appStore(AppStoreID, isPaid: Bool)
		case gumroad(Gumroad)
		case other(isPaid: Bool)

		/**
		Whether the app requires a purchase, including an App Store in-app purchase.
		*/
		var isPaid: Bool {
			switch self {
			case .appStore(_, let isPaid), .other(let isPaid):
				isPaid
			case .gumroad:
				true
			}
		}

		/**
		The authored Gumroad product and price, available only for that purchase source.
		*/
		var gumroad: Gumroad? {
			guard case .gumroad(let product) = self else {
				return nil
			}

			return product
		}

		/**
		The App Store identity, available only for that purchase source.
		*/
		var appStoreID: AppStoreID? {
			guard case .appStore(let identifier, _) = self else {
				return nil
			}

			return identifier
		}
	}

	/**
	The validated payment requirement, resolved when the app loads.
	*/
	var isPaid: Bool {
		purchase.isPaid
	}

	/**
	The App Store identity belongs to the resolved purchase source, independently of Setapp and download links.
	*/
	var appStoreID: AppStoreID? {
		purchase.appStoreID
	}
}

extension App.Frontmatter {
	/**
	Resolves the primary purchase source without changing the authored frontmatter shape.
	*/
	var purchase: App.Purchase {
		get throws(ContentError) {
			if let gumroad {
				guard appStoreID == nil else {
					throw ContentError(reason: "`gumroad` is only for paid apps that are not on the App Store. App Store apps get their price from the App Store.")
				}

				return .gumroad(gumroad)
			}

			if let appStoreID {
				return .appStore(appStoreID, isPaid: isPaid)
			}

			return .other(isPaid: isPaid)
		}
	}
}

extension App {
	var iconURL: URL {
		iconPath.absoluteURL
	}

	/**
	The JPEG XL copies of the icon and the screenshots, which the build publishes next to them.
	*/
	var jpegXLCopies: [JPEGXLCopy] {
		[customIconImage?.jpegXL].compactMap(\.self) + media.compactMap(\.jpegXL)
	}

	/**
	The screenshots, without the videos, like `screenshot1.png`.
	*/
	var screenshots: [ScreenshotAsset] {
		media.compactMap(\.screenshot)
	}

	/**
	The URLs of the screenshots, without the videos.
	*/
	var screenshotURLs: [URL] {
		screenshots.map(\.path.absoluteURL)
	}

	/**
	The directory with the icon, the screenshots, and the videos of an app, like `/dato`. They are files of its page bundle, so they are next to its page.
	*/
	static func assetDirectory(slug: ContentSlug) -> RoutePath {
		path(slug: slug)
	}

	private static func iconPath(slug: ContentSlug) -> RoutePath {
		assetDirectory(slug: slug).appending("icon.png")
	}

	/**
	The JPEG XL copies of the icons of all the apps, by the path of the icon, like `/dato/icon.png`, for the icons before the links to the app pages (``MarkdownDocument/Options/addAppLinkIcons(project:iconCopies:excluding:shortcuts:)``), as the text of the pages renders while the apps load. An icon that cannot be read, or whose copy is not smaller, has none. Each app makes the copy of its icon again when it loads (``iconImage``), from the cache, and reports the mistakes of its icon.
	*/
	static func iconJPEGXLCopies(project: Project) async -> [RoutePath: JPEGXLCopy] {
		let iconPaths = directory.fileURL(in: project.root).directories.compactMap { try? iconPath(slug: ContentSlug(validating: $0.lastPathComponent)) }

		let copies = await iconPaths.concurrentMap { path in
			(path: path, copy: try? await JPEGXLCopy(of: path, project: project))
		}

		return Dictionary(uniqueKeysWithValues: copies.compactMap { icon in icon.copy.map { (icon.path, $0) } })
	}

	static let placeholderIconPath = #path("/assets/app-icon-placeholder.png")

	var hasPlaceholderIcon: Bool {
		icon == nil
	}

	/**
	Where on the site an App Store link is, for its campaign token, like `web-download-button`, so App Analytics shows which links bring downloads.
	*/
	enum AppStorePlacement: Hashable {
		case downloadButton
		case whatsNew

		/**
		The “Rate or Review” link, which opens the sheet to rate or review the app in the App Store (``queryItems``).
		*/
		case writeReview

		/**
		The store in the source of a review, which opens the list of the reviews of the app (``queryItems``).
		*/
		case reviews

		case qrCode

		/**
		The link in the text of the trial card, for a visitor who tried the app and comes back to buy it.
		*/
		case trial

		/**
		The App Store banner in Safari on iOS.
		*/
		case smartBanner

		/**
		The download button in the box to get the app of the guide with the slug (``AppCallToAction``), so App Analytics shows which guide brings downloads.
		*/
		case guide(ContentSlug)

		/**
		The campaign token, like `web-download-button`, or `guide-convert-video-to-gif-mac` for a guide. Apple allows at most 40 characters, so the slug of a guide is cut.

		Limitation: two guides whose slugs start with the same 34 characters have the same campaign.
		*/
		var campaign: String {
			switch self {
			case .downloadButton:
				"web-download-button"
			case .whatsNew:
				"web-whats-new"
			case .writeReview:
				"web-write-review"
			case .reviews:
				"web-reviews"
			case .qrCode:
				"web-qr-code"
			case .trial:
				"web-trial"
			case .smartBanner:
				"web-smart-banner"
			case .guide(let slug):
				String("guide-\(slug.value)".prefix(40))
			}
		}

		/**
		The provider token and the campaign, or empty without the provider token.
		*/
		var campaignQueryItems: [URLQueryItem] {
			Site.appStoreProviderToken.map { [URLQueryItem(name: "pt", value: $0), URLQueryItem(name: "ct", value: campaign)] } ?? []
		}

		/**
		The query of the App Store link: the campaign, for ``writeReview``, the action that Apple documents to open the review sheet at once (`action=write-review`), and for ``reviews``, the parameter that opens the list of the reviews (`see-all=reviews`), like the link to it on the App Store.
		*/
		var queryItems: [URLQueryItem] {
			let viewQueryItems = switch self {
			case .writeReview:
				[URLQueryItem(name: "action", value: "write-review")]
			case .reviews:
				[URLQueryItem(name: "see-all", value: "reviews")]
			case .downloadButton, .whatsNew, .qrCode, .trial, .smartBanner, .guide:
				[URLQueryItem]()
			}

			return viewQueryItems + campaignQueryItems
		}
	}

	/**
	The App Store link for this placement. Without a provider token, the link keeps its review action but omits the campaign.
	*/
	func appStoreURL(placement: AppStorePlacement) -> URL? {
		appStoreID?.url(placement: placement)
	}

	/**
	The App Store link for a QR code, which opens the App Store page on an iPhone (``Platform/installsFromPhone``).
	*/
	var qrCodeURL: URL? {
		guard frontmatter.platforms.contains(where: \.installsFromPhone) else {
			return nil
		}

		return appStoreURL(placement: .qrCode)
	}

	/**
	The campaign of the App Store banner in Safari on iOS, for the `affiliate-data` of the `apple-itunes-app` meta tag.
	*/
	static var appStoreBannerCampaign: String? {
		AppStorePlacement.smartBanner.campaignQueryItems.nilIfEmpty?.formEncodedQuery
	}

	var appStoreURL: URL? {
		appStoreID?.url
	}

	/**
	The ID of the app in the structured data of its page, like `https://sindresorhus.com/supercharge#app`, so the structured data of another page can refer to it, like a guide (``Schema/Reference``).
	*/
	var structuredDataID: URL {
		LinkDestination.fragment("app").absoluteURL(on: path)
	}

	/**
	The App Store link that opens the sheet to rate or review the app, for the “Rate or Review” links. `nil` for an archived app, which is no longer available.
	*/
	var writeReviewURL: URL? {
		frontmatter.isArchived ? nil : appStoreURL(placement: .writeReview)
	}

	/**
	The reviews of the app in the store, for the source of a review: the list of the reviews on the App Store, or the product on Gumroad. `nil` for an archived app, which is no longer available.

	Limitation: The App Store shows the reviews of the country of the visitor, and a review on the site can be from another country.
	*/
	func reviewsURL(on store: StoreRating.Store) -> URL? {
		guard !frontmatter.isArchived else {
			return nil
		}

		return switch store {
		case .appStore:
			appStoreURL(placement: .reviews)
		case .gumroad:
			purchase.gumroad?.id.url
		}
	}

	/**
	The page that sharing the app shares: the app page, also for an app on the App Store, so the link shows the card that the share dialog shows, and the page has all the places to get the app. The QR code opens the App Store instead (``qrCodeURL``), as it is to install the app on an iPhone. `nil` for an archived app, which is no longer available, so its page has no sharing and no QR code.
	*/
	var sharedPage: SharedPage? {
		guard !frontmatter.isArchived else {
			return nil
		}

		return SharedPage(title: frontmatter.title, url: path.absoluteURL)
	}

	/**
	The Gumroad page of the app, which opens the checkout (`wanted=true`).
	*/
	var gumroadURL: URL? {
		purchase.gumroad?.checkoutURL
	}

	var setappURL: URL? {
		frontmatter.setappURL
	}

	/**
	The release notes page and feed. Archived apps and apps without a releases repo have none.
	*/
	var releaseNotes: ReleaseNotes? {
		guard
			!frontmatter.isArchived,
			let repository = frontmatter.releasesRepository
		else {
			return nil
		}

		return ReleaseNotes(repository: repository, appPath: path, title: frontmatter.title)
	}

	var privacyPolicyPath: RoutePath {
		path.appending("privacy-policy")
	}

	/**
	The feedback form with the app selected.
	*/
	var feedbackURL: LinkDestination {
		Self.feedbackURL(appTitle: frontmatter.title)
	}

	/**
	Where on the site a link to the feedback form is, for the `referrer` that the form sends along, like `Website-FAQ`.
	*/
	enum FeedbackReferrer: String, CaseIterable {
		/**
		The feedback question in the FAQ section of an app page.
		*/
		case faq = "Website-FAQ"

		/**
		The list of apps on the feedback page.
		*/
		case appPicker = "Website-Feedback"
	}

	/**
	The feedback form with the app selected, and where the visitor came from.
	*/
	static func feedbackURL(appTitle: String, referrer: FeedbackReferrer? = nil) -> LinkDestination {
		var query = [URLQueryItem(name: FeedbackPage.Parameters.product.rawValue, value: appTitle)]

		if let referrer {
			query.append(URLQueryItem(name: FeedbackPage.Parameters.referrer.rawValue, value: referrer.rawValue))
		}

		return .path(.feedback, query: query)
	}

	/**
	For search results and link previews: the custom description, which fits a snippet (``SnippetText``), or the introduction, shortened to 160 characters. The title of the page already has the subtitle, so the description does not begin with it.
	*/
	var description: String {
		frontmatter.description ?? (markdown.introduction ?? frontmatter.subtitle).shortenedForSnippet
	}

	/**
	The title of the demo videos of the app, like “Gifski demo”, in the video sitemap and the structured data.
	*/
	var demoVideoTitle: String {
		"\(frontmatter.title) demo"
	}

	/**
	The subtitle as the pages show it, like in the hero, on app cards, and on the App Timeline: the names of places on Apple devices, “Home Screen”, “Lock Screen”, and “menu bar”, have a no-break space, so a line does not break inside them, like “Home” at the end of a line and “Screen” on the next.
	*/
	var displaySubtitle: String {
		frontmatter.subtitle.replacing(placeName) { match in
			match.output.withNoBreakSpaces
		}
	}

	/**
	The Sparkle appcast that the app checks for updates, in the GitHub Pages of its releases repo or of the repo of its download, like `https://sindresorhus.com/quickgpt-meta/appcast.xml`, which is the `SUFeedURL` of the app. Only for apps that are not on the App Store, not archived, and not a redirect to a page elsewhere, as the others have none. The pages of a repo are on the domain of the site, so it assumes a repo of Sindre.
	*/
	var appcastURL: URL? {
		guard
			appStoreID == nil,
			!frontmatter.isArchived,
			!isRedirect,
			let repository = frontmatter.releasesRepository ?? frontmatter.gitHubDownload?.repository
		else {
			return nil
		}

		return Site.url.appending(path: "\(repository.name)/appcast.xml")
	}

	/**
	Whether one purchase on the App Store is for the app on the Mac and on iPhone, iPad, or Apple Vision. An app on several platforms with one App Store ID is one app on the App Store, so it is bought once.
	*/
	var isUniversalPurchase: Bool {
		isPaid
			&& appStoreID != nil
			&& platforms.contains(.macOS)
			&& platforms.contains(where: \.hasAppStoreBanner)
	}

	/**
	What the app collects or sends, without the crash reports, as a sentence, for the privacy policy: the text of the `privacyNote` without its links, or that it collects no data, and for an app without network access (`hasNoNetworkAccess`), that it cannot connect.
	*/
	var privacyStatement: String {
		if let privacyNote = privacyNote?.introduction {
			return privacyNote
		}

		if frontmatter.hasNoNetworkAccess {
			// Short, as the description of the privacy policy has it too. The policy and the Markdown copies say why (``noNetworkAccessSentence``).
			return "No data or personal information is collected by this app, which cannot connect to the internet."
		}

		return frontmatter.hasSentry ? "No personal information is collected by this app." : "No data or personal information is collected by this app."
	}

	/**
	What an app without network access (`hasNoNetworkAccess`) cannot do, for the Markdown copies.
	*/
	static let noNetworkAccessSentence = "The app cannot connect to the internet. \(noNetworkPermissionSentence)"

	/**
	Why an app without network access (`hasNoNetworkAccess`) cannot connect, for the privacy policy, before how to check it, and the Markdown copies (``noNetworkAccessSentence``).
	*/
	static let noNetworkPermissionSentence = "It has no network permission, so the macOS app sandbox stops all its connections."

	/**
	The privacy in a few words, for the link to the privacy policy in the hero and the facts of the app, like “No data collected”, or “No network access” for an app that cannot connect (`hasNoNetworkAccess`). An app with a `privacyNote` sends some data, which needs the whole sentence, so the link only says that the policy has the details.
	*/
	var privacySummary: String {
		guard frontmatter.privacyNote == nil else {
			return "Privacy details"
		}

		if frontmatter.hasNoNetworkAccess {
			return "No network access"
		}

		return frontmatter.hasSentry ? "No personal data collected" : "No data collected"
	}

	/**
	Whether the app page shows the App Store banner (``Platform/hasAppStoreBanner``).
	*/
	var showsAppStoreBanner: Bool {
		!frontmatter.isArchived && frontmatter.platforms.contains(where: \.hasAppStoreBanner)
	}

	/**
	Whether the page has a trial section (`trial`), which the download buttons link to. An archived app has no trial.
	*/
	var hasTrial: Bool {
		!frontmatter.isArchived && frontmatter.trial != nil
	}

	/**
	The most characters of the introduction, which the hero of the app page shows under the name, so it is at most two lines.
	*/
	static let maximumIntroductionLength = 160

	/**
	The first OS version that all the platforms share, as Apple gave them the same version numbers from 26, so one `minimumOSVersion` is enough for all of them.
	*/
	static let firstSharedOSVersion = 26

	/**
	Whether the app was published in the last 30 days.

	A day in frontmatter is midnight UTC, and the site is often built from a timezone ahead of UTC, which is hours before the publication day starts. The site shows the app at any date, so it is new from the moment the site shows it, not only from its publication day.

	Do not add a lower bound to the range, like `(.zero..<Duration.days(30))`: then an app has no badge for the first hours of its launch day, when the build runs between local midnight and UTC midnight.
	*/
	func isNew(at date: Date) -> Bool {
		date.duration(since: frontmatter.publicationDate.foundationDate) < .days(30)
	}

	/**
	Whether the app is listed and maintained. Archived apps are still shown in the archive.
	*/
	var isActive: Bool {
		isListed && !frontmatter.isArchived
	}

}

extension App {
	/**
	The number of apps in “You Might Also Like”.
	*/
	static let relatedAppCount = 4

	/**
	The four most similar apps: the apps of `relatedApps` in the frontmatter first, in their order, then the apps of a shared hand-picked category, then by shared platforms, menu bar, and price. Many apps are equally similar, so a daily shuffle picks among them, not the publication date, which would show the same few newest apps on most pages. The shuffle changes daily, but builds on the same day are the same.
	*/
	func relatedApps(from candidates: [App], on date: Date) -> [App] {
		struct Candidate {
			let app: App
			let score: Int
		}

		let pickedApps = frontmatter.relatedApps.compactMap { slug in
			candidates.first { $0.slug == slug }
		}

		var generator = SeededRandomNumberGenerator.daily(slug.value, on: date)

		// The sort is stable, so equally similar apps keep the shuffled order.
		let scoredApps: [App] = candidates
			.filter { $0.slug != slug && !$0.isRedirect && !frontmatter.relatedApps.contains($0.slug) }
			.shuffled(using: &generator)
			.map { candidate in
				var score = candidate.platforms.count(where: frontmatter.platforms.contains) * 3

				if
					candidate.isMenuBarApp,
					frontmatter.isMenuBarApp
				{
					score += 2
				}

				if candidate.isPaid == isPaid {
					score += 1
				}

				// More than all the other points together, so an app of the same hand-picked category, like another browser app, comes before the apps that only share the platforms, the menu bar, and the price, also when they share more platforms.
				if candidate.categories.contains(where: frontmatter.categories.contains) {
					score += 100
				}

				return Candidate(app: candidate, score: score)
			}
			.sorted(using: KeyPathComparator(\.score, order: .reverse))
			.map(\.app)

		return Array((pickedApps + scoredApps).prefix(Self.relatedAppCount))
	}
}

extension App {
	@Frontmatter
	struct Frontmatter: PublishedFrontmatter {
		@TrueOrAbsent var isDraft = false
		@TrueOrAbsent var isUnlisted = false
		@TrueOrAbsent var isArchived = false
		@PlainText var title: String

		/**
		Has no ending punctuation, because `llms.txt` and `llms-full.txt` add a period after it.
		*/
		@PlainText var subtitle: String

		/**
		For search results and link previews. Defaults to the introduction, as the title already has the subtitle.
		*/
		@Snippet var description: String?

		/**
		The calendar date when the app was published.
		*/
		var publicationDate: SOML.Date
		static let publicationDateKey = CodingKeys.publicationDate

		var platforms: Set<Platform>

		// TODO: When all apps require version 27, remove the text about Apple silicon Macs from the app pages, like in `any-text`, `memo-widget`, `photo-widget`, `ai-actions`, `amazing-ai`, and `imago`, as macOS 27 only runs on Apple silicon.

		/**
		The lowest OS version that the app runs on, like `'26'` for “Requires macOS 26 or later”, or `'26.1'`. All the platforms have the same version numbers from 26, so one version is enough, and it must be 26 or later. Only for an app whose version the build cannot get (``AppListing/minimumOSVersion``): an app that is not on the App Store and has no appcast, like an iOS app that is not released yet, or an App Store app while the App Store has no version of 26 or later for it, like before it is released. The other apps get it from the App Store or from their appcast, and `website check` warns when they have it.
		*/
		var minimumOSVersion: OSVersion?

		/**
		The size in bytes of the model that the app downloads at its first launch, like `16_000_000_000` for the 16 GB model of Imago, as the size of the App Store has only the app. The Size fact of the page and the Markdown copy add it below the size of the app (``AppListing/sizeLines``). Not for an app that has the model in its download, like Aiko.
		*/
		var downloadedModelSize: SafeInteger?

		// Compatibility limits, like Menu Bar Spacing not working on macOS 27, are documented in the app page content.

		/**
		Whether the app is paid: `isPaid: true`, or sold on Gumroad (``gumroad``), so a Gumroad app does not need to repeat it.
		*/
		var isPaid: Bool {
			writtenIsPaid || gumroad != nil
		}

		@Key("isPaid") @TrueOrAbsent private var writtenIsPaid = false

		@TrueOrAbsent var isMenuBarApp = false
		var appStoreID: AppStoreID?
		var setappID: SetappID?

		/**
		The product of a paid app that is not on the App Store on Gumroad, where it is sold, like `{id: 'shortcutie', price: 10}`. The page gets a “Buy” button and the price. App Store apps get their price from the App Store.
		*/
		var gumroad: Gumroad?

		/**
		A file of the latest release of a GitHub repo, for a free app that is downloaded there. The page gets a “Download” button.
		*/
		var gitHubDownload: GitHubDownload?

		/**
		The public beta of the app on TestFlight, like `https://testflight.apple.com/join/fJGUrsZx`. The page links to it.
		*/
		@Key("testFlightURL") var testFlight: TestFlightInvitation?

		var repositoryURL: AbsoluteURL?

		/**
		The GitHub repo with the release notes, like `sindresorhus/dato-meta`.
		*/
		var releasesRepository: GitHubRepositoryName?

		var downloadCount: SafeInteger?
		@TrueOrAbsent var hasSentry = false

		/**
		Whether the Mac app has no network permission (`com.apple.security.network.client`), so the macOS app sandbox stops all its connections. The privacy of the app page and the privacy policy say it, as a visitor can check it with `codesign`. Only set it after you check the entitlements of the released version, like with `codesign -d --entitlements - "/Applications/Day Progress.app"`.
		*/
		@TrueOrAbsent var hasNoNetworkAccess = false

		/**
		A script for the app page, like a demo, as the path of a file in `public` or of the page bundle, like `/googly-eyes/eyes.js`.
		*/
		var script: RoutePath?

		/**
		Hand-picked categories, like `shortcuts` (``HandPickedCategory``). The other categories come from fields, like `isPaid`, `platforms`, and `isMenuBarApp`, so the type has no case for them.
		*/
		var categories = [HandPickedCategory]()

		/**
		The slugs of the apps that the page recommends first in “You Might Also Like”, in this order, like `['menu-bar-spacing']`, at most ``App/relatedAppCount``. The scored picks of the day fill the other places (``App/relatedApps(from:on:)``). Each must be another active app with its own page.
		*/
		var relatedApps = [ContentSlug]()

		var links = OrderedMapping<AbsoluteURL>()
		var overflowLinks = OrderedMapping<AbsoluteURL>()

		/**
		Makes the app link to another page, like a GitHub repo, instead of having a page.
		*/
		var redirectURL: AbsoluteURL?

		/**
		Old paths of the app page, like `/old-name`. They redirect to the app page.
		*/
		var redirectFrom = [RoutePath]()
		static let redirectFromKey = CodingKeys.redirectFrom

		/**
		The other names that the app sends to the feedback page, like `['Color Picker']`, so the page finds the app. The apps send their name (`CFBundleDisplayName`, or else `CFBundleName`), which can be shorter than the title, like “Color Picker” for “System Color Picker”. The page also finds the app by its title and its slug, so only a name that differs from the title belongs here. A name of another app, its title, slug, or one of its `feedbackNames`, in any case, is an error, as the page would open one app for both.
		*/
		var feedbackNames = [String]()

		/**
		A free version of the app for people who cannot use the App Store, which the build adds as the “Non-App Store Version” section near the end of the page, before “Older Versions”.
		*/
		var nonAppStoreVersion: NonAppStoreVersion?

		/**
		The trial of the app, like `{url: 'https://example.com/App-trial.zip'}`, which the build adds as the “Trial” section before the first level-2 heading of the page, with the standard text of a trial. The “Free Trial” button links to it. An archived app has no trial.
		*/
		var trial: Trial?

		var announcement: Announcement?

		/**
		The IDs of the questions in `content/shared-questions.md` that the app has, like `suggested-filenames` for apps that save files. The build adds them to the FAQ section (``App/SharedQuestions``).
		*/
		var sharedQuestions = [ElementID]()

		/**
		Free older versions for older macOS versions, newest first, which the app page shows in an “Older Versions” section, like `[{version: '1.2.0', macOS: '13', url: '…'}]`.
		*/
		var olderVersions = [OlderVersion]()

		var pressQuotes = [PressQuote]()

		/**
		The story of the App Store that features the app, like `https://apps.apple.com/story/id1547490016`, as the hero shows “Featured by Apple” with a link to it. Only add a story that names the app.
		*/
		var appStoreStory: AppStoreStory?

		/**
		What the app sends to other services, like the text sent to an AI service. The privacy policy shows it instead of saying that no data is collected. One paragraph of inline Markdown, so it can link to the policy of the service.
		*/
		@NonEmpty var privacyNote: String?

		/**
		Markdown shown in the notes of the feedback page when the app is selected. Each paragraph is an item of the list of notes, and a list stays in the item of the paragraph above it.
		*/
		var feedbackNote: String?

		// The title is a name, and the press quotes are the words of other people, so they are not checked. The notes are Markdown, so they are checked with the text of the content.
		var proseTexts: [ProseText] {
			[
				(subtitle, [CodingKeys.subtitle]),
				(description, [CodingKeys.description]),
				(trial?.limitations, [CodingKeys.trial, Trial.CodingKeys.limitations]),
				(announcement?.text, [CodingKeys.announcement, Announcement.CodingKeys.text]),
				(announcement?.link?.text, [CodingKeys.announcement, Announcement.CodingKeys.link, Announcement.Link.CodingKeys.text]),
			]
		}

		func validate(into problems: inout FrontmatterProblems<Self>) {
			validatePublicationDate(into: &problems)

			if
				let last = subtitle.last,
				".!?".contains(last)
			{
				problems.add("`subtitle` must not end with punctuation, because the default description adds a period after it.", at: .subtitle)
			}

			if platforms.isEmpty {
				problems.add("`platforms` must have at least one platform.", at: .platforms)
			}

			do {
				_ = try purchase
			} catch {
				problems.add(error.reason, at: .gumroad)
			}

			problems.validate(pressQuotes, at: .pressQuotes)

			// An article about the app is not older than the app, so an earlier year is likely the year of another article.
			for (index, pressQuote) in pressQuotes.enumerated() {
				if
					let year = pressQuote.year,
					year < publicationDate.year
				{
					problems.add("The quote of \(pressQuote.source) in `pressQuotes` has the year \(year), which is before the app was published in \(publicationDate.year).", at: .pressQuotes, index: index)
				}

				// Like the App Store reviews of a paid app (``AppListing/reviews``), as it would confuse visitors about the price.
				if
					isPaid,
					pressQuote.quote.callsAppFree
				{
					problems.add("The quote of \(pressQuote.source) in `pressQuotes` calls the app free, but the app is paid. Cut those words with `[…]`, or use another quote.", at: .pressQuotes, index: index)
				}
			}
			problems.addRepeatedItems(of: sharedQuestions, at: .sharedQuestions)
			problems.addRepeatedItems(of: relatedApps, at: .relatedApps)

			for (index, slug) in relatedApps.enumerated().dropFirst(App.relatedAppCount) {
				problems.add("“You Might Also Like” shows at most \(App.relatedAppCount) apps. Remove `\(slug)` or another app.", at: .relatedApps, index: index)
			}

			// In any case, as the feedback page finds the app by a name in any case.
			problems.addRepeatedItems(of: feedbackNames.map(\.feedbackLookupKey), at: .feedbackNames)

			if feedbackNames.contains(where: { $0.feedbackLookupKey == title.feedbackLookupKey }) {
				problems.add("`feedbackNames` has the title, which the feedback page already finds the app by.", at: .feedbackNames)
			}

			// The app page lists the older versions in the order of the frontmatter, so a new version at the end would silently break the order.
			let macOSVersions = olderVersions.map(\.macOS)

			if macOSVersions != MacOSVersion.allCases.reversed().filter(macOSVersions.contains) {
				problems.add("`olderVersions` must be newest first, with one version for each macOS version.", at: .olderVersions)
			}

			if
				let minimumOSVersion,
				minimumOSVersion.major < App.firstSharedOSVersion
			{
				problems.add("`minimumOSVersion` must be \(App.firstSharedOSVersion) or later, as the platforms only share their version numbers from \(App.firstSharedOSVersion), got \(minimumOSVersion).", at: .minimumOSVersion)
			}

			// The name is the text of the link in the header, so an empty name gives a link that is not visible and has no name for screen readers.
			for (key, mapping) in [(CodingKeys.links, links), (.overflowLinks, overflowLinks)] {
				for name in mapping.map(\.key) {
					do {
						_ = try PlainTextString(validating: name)
					} catch {
						problems.add("A link in `\(key.stringValue)` needs a name, like `'Website'`, as plain text. The name “\(name)”: \(error.reason)", at: key)
					}
				}
			}

			// Crash reports and the data of a `privacyNote` go over the network, and iOS has no network permission.
			if hasNoNetworkAccess {
				if hasSentry {
					problems.add("`hasNoNetworkAccess` cannot go with `hasSentry`, as the app sends crash reports over the network.", at: .hasNoNetworkAccess)
				}

				if privacyNote != nil {
					problems.add("`hasNoNetworkAccess` cannot go with `privacyNote`, which says what the app sends.", at: .hasNoNetworkAccess)
				}

				if platforms != [.macOS] {
					problems.add("`hasNoNetworkAccess` is only for an app that is only on macOS, as only the Mac has a network permission.", at: .hasNoNetworkAccess)
				}
			}

			// Both are usually from a copied frontmatter, and the site would list the app with the menu bar apps, or show a trial of a free app.
			if
				isMenuBarApp,
				!platforms.contains(.macOS)
			{
				problems.add("`isMenuBarApp` needs `macOS` in `platforms`, as only the Mac has a menu bar.", at: .isMenuBarApp)
			}

			if
				trial != nil,
				!isPaid
			{
				problems.add("A free app needs no `trial`. Remove `trial`, or make the app paid with `isPaid` or `gumroad`.", at: .trial)
			}

			problems.validate(nonAppStoreVersion, at: .nonAppStoreVersion)
			problems.validate(trial, at: .trial)
			problems.validate(announcement, at: .announcement)

			if
				nonAppStoreVersion != nil,
				appStoreID == nil
			{
				problems.add("`nonAppStoreVersion` is for apps on the App Store, for people who cannot use it.", at: .nonAppStoreVersion)
			}
		}
	}

	/**
	A free version of an app outside the App Store, which does not update by itself.
	*/
	@Frontmatter
	struct NonAppStoreVersion {
		/**
		The version of the app, like `1.2.0`.
		*/
		var version: NonEmptyString

		/**
		The oldest macOS version that the app version supports, like `26`.

		It is an `Int` on purpose, not a ``MacOSVersion`` like in `olderVersions`. The non-App Store version is always for macOS 26 or later, which has whole version numbers, so the frontmatter is a plain number, like `macOS: 26`. Do not change it to `MacOSVersion`.
		*/
		var macOS: Int

		/**
		The download, usually a zip file.
		*/
		var url: AbsoluteURL

		func validate(into problems: inout FrontmatterProblems<Self>) {
			if macOS < App.firstSharedOSVersion {
				problems.add("`nonAppStoreVersion.macOS` must be \(App.firstSharedOSVersion) or later, got \(macOS). An older version goes in `olderVersions`.", at: .macOS)
			}
		}
	}

	/**
	The trial of an app: a zip file, or a link to TestFlight. The build renders its metadata and standard text as the “Trial” section.
	*/
	@Frontmatter
	struct Trial {
		/**
		The download, like a zip file, or the TestFlight link, like `https://testflight.apple.com/join/…`.
		*/
		@Key("url") var delivery: Delivery

		/**
		The oldest macOS version that the trial runs on, like `'26'` or `'26.4'`, which the trial shows next to its button. Only for a trial that needs a newer version than the app, like a trial of a version that is not on the App Store yet. Without it, the trial has the requirement of the app, which the hero shows, and the trial dialog, which covers the hero (``AppListing/trialCard``). `website check` warns when it is the version of the app.
		*/
		var macOS: OSVersion?

		/**
		The features that the trial limits, like `'The keyboard shortcut inspector works 4 times'`, which the standard text of the trial lists after the limits of every trial, so the trial does not promise more than it gives. Only for a trial that is not on TestFlight, as a TestFlight trial is the full app.
		*/
		@PlainText var limitations: String?

		func validate(into problems: inout FrontmatterProblems<Self>) {
			if
				case .testFlight = delivery,
				limitations != nil
			{
				problems.add("`trial.limitations` is only for a trial that is not on TestFlight, as a TestFlight trial is the full app.", at: .limitations)
			}

			// The standard text of the trial shows it as an item of the list of limits, like the other items, which have no period (``App/Frontmatter/trialText(of:)``).
			if
				let limitations,
				limitations.hasSuffix(".")
			{
				problems.add("Do not end `trial.limitations` with a period, as the trial text shows it as an item of the list of limits.", at: .limitations)
			}
		}

		/**
		What the trial is, like ``App/Purchase`` for the purchase.
		*/
		enum Delivery: ValidatedValue, Sendable {
			/**
			The full app for a limited time, which has its own text and button title.
			*/
			case testFlight(TestFlightInvitation)

			/**
			A download, like a zip file, which can limit some features (``App/Trial/limitations``).
			*/
			case download(AbsoluteURL)

			/**
			Resolves a link on TestFlight to an invitation. Invalid invitations would otherwise get the text and the button of a zip file.
			*/
			init(validating url: AbsoluteURL) throws(ContentError) {
				if let invitation = try TestFlightInvitation.matching(url) {
					self = .testFlight(invitation)
				} else {
					self = .download(url)
				}
			}

			var url: AbsoluteURL {
				switch self {
				case .testFlight(let invitation):
					invitation.destination
				case .download(let url):
					url
				}
			}
		}

		/**
		The text of the button of the trial.
		*/
		var buttonTitle: String {
			switch delivery {
			case .testFlight:
				"Try on TestFlight"
			case .download:
				"Download Free Trial"
			}
		}

		/**
		The notes that the trial card shows below its button: for TestFlight, what to do when it asks for a code, and that its number of days is for the build. They are below the button, so a visitor reads about the app and the button first, and the notes about problems after.
		*/
		var notes: [String] {
			switch delivery {
			case .testFlight:
				[
					"If TestFlight asks for a code, click the button here again.",
					"The number of days in TestFlight is for the build, not for your trial.",
				]
			case .download:
				[]
			}
		}

		/**
		The requirement that the trial shows next to its button, like “Requires macOS 26 or later”, or `nil` without `macOS`, as the requirement of the app is in the hero.
		*/
		var requirement: OSRequirement? {
			macOS.map(OSRequirement.macOS)
		}

		/**
		Whether the trial is only for the Mac: a download, like a zip file. A trial on TestFlight is also for the other platforms of the app.
		*/
		var isMacOnly: Bool {
			switch delivery {
			case .testFlight:
				false
			case .download:
				true
			}
		}
	}

	/**
	A file of the latest release of a GitHub repo, like `App.Buddy.zip` of `sindresorhus/app-buddy-meta`.
	*/
	@Frontmatter
	struct GitHubDownload {
		var repository: GitHubRepositoryName
		var file: GitHubReleaseAssetName

		/**
		The link that always downloads the file of the latest release.
		*/
		var url: URL {
			repository.url.appending(path: "releases/latest/download/\(file.value)")
		}
	}

	/**
	A free older version of an app, for users of an older macOS version.
	*/
	@Frontmatter
	struct OlderVersion: Encodable {
		/**
		The version of the app, like `1.2.0`.
		*/
		var version: NonEmptyString

		/**
		The oldest macOS version that the app version supports, like `15`.
		*/
		var macOS: MacOSVersion

		/**
		The download, usually a zip file.
		*/
		var url: AbsoluteURL
	}

	/**
	A product on Gumroad and its price.
	*/
	@Frontmatter
	struct Gumroad {
		/**
		The product, like `shortcutie` in `https://sindresorhus.gumroad.com/l/shortcutie`.
		*/
		var id: GumroadProductID

		/**
		The price in US dollars, like `20` or `4.99`, which the page shows. `website check` warns when Gumroad has another price.
		*/
		var price: Price

		/**
		The page of the product, which opens the checkout (`wanted=true`).
		*/
		var checkoutURL: URL {
			id.url.appending(queryItems: [URLQueryItem(name: "wanted", value: "true")])
		}
	}

	@Frontmatter
	struct PressQuote {
		@PlainText var quote: String

		/**
		The publication or the person, like `MacStories`, without the language of a translated quote (``translatedFrom``).
		*/
		@PlainText var source: String

		var url: AbsoluteURL?
		@TrueOrAbsent var isStarRating = false

		/**
		The year of the article, like `2021`, which the source shows.
		*/
		var year: Int?

		/**
		The award that the article gives the app, like `Best Mac App Runner-Up`, which the source shows with the year in place of the year alone, like “Best Mac App Runner-Up 2025”, so a visitor sees it near the top of the page. The `url` goes to the award, like the section of the app in a list of awards. Only for a quote of an article.
		*/
		@PlainText var award: String?

		/**
		The language of the article, like `German`, when the quote is translated to English.
		*/
		var translatedFrom: Language?

		/**
		The key phrase of a long quote, like `Dato has stuck around because of its flexibility`, which is marked in the quote, so a reader who skims gets the point. It must be in the quote. Use it rarely, as a page with many marks has none that stands out.
		*/
		@PlainText var highlight: String?

		/**
		Whether the quote is a review of a buyer on Gumroad, which is by a person, like a quote without a link, not an article of a site.
		*/
		var isBuyerReview: Bool {
			url?.value.host() == GumroadProduct.storeURL.host()
		}

		/**
		The quote ready for display, with typographic quotes and apostrophes, and with an article's required date carried by its attribution.
		*/
		var resolved: Resolved {
			get throws(ContentError) {
				let attribution: Attribution

				if let url {
					if isBuyerReview {
						attribution = .buyer(source: source, url: url, year: year)
					} else {
						guard let year else {
							throw ContentError(reason: "The quote of \(source) in `pressQuotes` has a `url`, but no `year`. Add the year of the article.")
						}

						attribution = .article(source: source, url: url, year: year)
					}
				} else {
					attribution = .person(source: source, year: year)
				}

				// A quote copied from an article can have straight quotes and apostrophes, like “Let's”, so the page shows typographic ones, like the App Store reviews. The highlight is changed the same way, so it is still in the quote.
				var typographicQuote = self
				typographicQuote.quote = quote.typographicPunctuation
				typographicQuote.highlight = highlight?.typographicPunctuation

				return Resolved(quote: typographicQuote, attribution: attribution)
			}
		}

		func validate(into problems: inout FrontmatterProblems<Self>) {
			// The real year, not the year of the build, which the tests fix.
			if
				let year,
				!(2000...Date.now.siteYear).contains(year)
			{
				problems.add("`pressQuotes` has the year \(year), which is not the year of an article.", at: .year)
			}

			// A quote copied with its marks would show them twice, as the page adds them.
			if
				let first = quote.first,
				let last = quote.last,
				first.isQuotationMark,
				last.isQuotationMark
			{
				problems.add("The quote of \(source) in `pressQuotes` starts and ends with a quotation mark. Remove them, as the page adds them.", at: .quote)
			}

			// The page shows the language after the year, like “2023 · Translated from German”.
			if
				source.localizedStandardContains("translated")
					|| Language.allCases.contains(where: { source.contains("(\($0.rawValue))") })
			{
				problems.add("The `source` “\(source)” in `pressQuotes` has the language of the article. Remove it, and use `translatedFrom`, like `translatedFrom: 'German'`.", at: .source)
			}

			// A link to an article dates it, so the page can show its year, which many links have too, like `https://9to5mac.com/2020/01/09/plash/`. A link to Gumroad is a review of a buyer, which has no year, like a quote from a person.
			if
				let year,
				let url,
				!isBuyerReview,
				let urlYear = url.value.pathComponents.lazy.compactMap({ Int($0) }).first(where: { (2000...2100).contains($0) }),
				urlYear != year
			{
				problems.add("The quote of \(source) in `pressQuotes` has the year \(year), but its `url` has the year \(urlYear).", at: .year)
			}

			do {
				_ = try resolved
			} catch {
				problems.add(error.reason, at: .url)
			}

			// An award is given by a publication in an article, which the source links to, not by a person.
			if
				award != nil,
				url == nil || isBuyerReview
			{
				problems.add("The quote of \(source) in `pressQuotes` has an `award`, but it is not a quote of an article. Add the `url` and the `year` of the article, or remove the `award`.", at: .award)
			}

			// The page finds the highlight in the quote with typographic quotes (``resolved``), and an apostrophe can become another quote mark in the highlight alone, like “'s go” in “Let's go”.
			if
				let highlight,
				!quote.typographicPunctuation.contains(highlight.typographicPunctuation)
			{
				problems.add("The `highlight` of the `pressQuotes` quote from \(source) is not in its quote.", at: .highlight)
			}
		}

		/**
		The language of a translated article.
		*/
		enum Language: String, ContentEnum {
			case german = "German"
			case french = "French"
		}

		/**
		An article has a publication year; a buyer or an unlinked person may have one.
		*/
		enum Attribution: Sendable {
			case article(source: String, url: AbsoluteURL, year: Int)
			case buyer(source: String, url: AbsoluteURL, year: Int?)
			case person(source: String, year: Int?)
		}

		/**
		A quote whose source-specific requirements were resolved before rendering.
		*/
		struct Resolved: Sendable {
			let quote: PressQuote
			let attribution: Attribution
		}
	}

	@Frontmatter
	struct Announcement {
		/**
		Plain text, not Markdown.
		*/
		@PlainText var text: String

		var link: Link?

		func validate(into problems: inout FrontmatterProblems<Self>) {
			// The Markdown copy of the page adds a period after the text (``TextFiles``).
			if
				let last = text.last,
				".!?".contains(last)
			{
				problems.add("`announcement.text` must not end with punctuation, because the Markdown copy of the page adds a period after it.", at: .text)
			}
		}

		/**
		The button of an announcement, like `{url: 'https://example.com/bundle', text: 'Get the Bundle'}`.
		*/
		@Frontmatter
		struct Link {
			var url: LinkDestination
			@NonEmpty var text = "Learn More"
		}
	}
}

extension App {
	/**
	Where the release notes of an app are published.
	*/
	struct ReleaseNotes {
		/**
		The GitHub repo with the releases.
		*/
		let repository: GitHubRepositoryName

		let path: RoutePath
		let feed: FeedLink

		/**
		Derives the page and feed from the app’s route so their destinations cannot disagree.
		*/
		init(repository: GitHubRepositoryName, appPath: RoutePath, title: String) {
			self.repository = repository
			self.path = appPath.appending("release-notes")
			self.feed = FeedLink(title: "\(title) Release Notes", path: appPath.appending("rss.xml"))
		}

		/**
		The release on the release notes page, which has the version as the ID of its heading.
		*/
		func destination(of release: GitHubRelease) -> LinkDestination {
			.path(path, fragment: release.version)
		}
	}
}

extension App {
	/**
	The platforms in the order of ``Platform``, like macOS before iOS, whatever the order of the frontmatter.
	*/
	var platforms: [Platform] {
		Platform.allCases.filter(frontmatter.platforms.contains)
	}

	/**
	The platforms, like “macOS, iOS”.
	*/
	var operatingSystems: String {
		platforms.map(\.rawValue).joined(separator: ", ")
	}
}

extension App.Frontmatter {
	/**
	The Setapp page of the app, with the referral of the vendor program. The trial of the app page links to it too, so it is on the frontmatter, which the Markdown options have.
	*/
	var setappURL: URL? {
		setappID?.referralURL
	}
}

extension Character {
	/**
	Whether the character is a quotation mark, like `"`, `“`, or `«` (the Unicode property `Quotation_Mark`).
	*/
	fileprivate var isQuotationMark: Bool {
		unicodeScalars.allSatisfy(\.properties.isQuotationMark)
	}
}

/**
The name of one GitHub release asset, preserving spaces and Unicode while rejecting path components.
*/
struct GitHubReleaseAssetName: PlainValidatedValue, Hashable, Sendable {
	let value: String

	init(validating value: String) throws(ContentError) {
		_ = try NonEmptyString(validating: value)

		guard
			!value.contains("/"),
			value != ".",
			value != ".."
		else {
			throw ContentError(reason: "Must be one release asset filename, without slashes or dot segments.")
		}

		self.value = value
	}
}

/**
A public TestFlight invitation, validated before it becomes a link on an app page.
*/
struct TestFlightInvitation: ValidatedValue, Hashable, Sendable {
	let destination: AbsoluteURL

	var url: URL {
		destination.value
	}

	private init(destination: AbsoluteURL) {
		self.destination = destination
	}

	/**
	Creates an invitation from an HTTPS join link on TestFlight.
	*/
	init(validating url: URL) throws(ContentError) {
		guard let invitation = try Self.matching(AbsoluteURL(validating: url)) else {
			throw Self.invalidInvitation(url)
		}

		self = invitation
	}

	/**
	Returns an invitation for a TestFlight link or `nil` for another host. A malformed invitation is a content error.
	*/
	fileprivate static func matching(_ destination: AbsoluteURL) throws(ContentError) -> Self? {
		let url = destination.value

		guard url.host()?.lowercased() == "testflight.apple.com" else {
			return nil
		}

		guard
			url.scheme?.lowercased() == "https",
			url.pathComponents.count == 3,
			url.pathComponents[1] == "join"
		else {
			throw Self.invalidInvitation(url)
		}

		return Self(destination: destination)
	}

	private static func invalidInvitation(_ url: URL) -> ContentError {
		ContentError(reason: "Must be a link to join a beta, like `https://testflight.apple.com/join/fJGUrsZx`, got \(url).")
	}
}

/**
A story of the App Store, where its editors feature apps, validated before it becomes a link on an app page.
*/
struct AppStoreStory: ValidatedValue, Hashable {
	let url: URL

	/**
	Creates a story from an HTTPS link to a story on the App Store, without a storefront, like `us`, so Apple shows the story of the storefront of the visitor, in their language.
	*/
	init(validating url: URL) throws(ContentError) {
		guard
			url.scheme == "https",
			url.host() == "apps.apple.com",
			url.pathComponents.count == 3,
			url.pathComponents[1] == "story",
			url.pathComponents[2].wholeMatch(of: /id\d+/) != nil
		else {
			throw ContentError(reason: "Must be a link to a story of the App Store, like `https://apps.apple.com/story/id1547490016`, got \(url).")
		}

		self.url = url
	}
}

extension App {
	/**
	An app icon with its published image path and its optional smaller JPEG XL copy.
	*/
	struct IconImage: Hashable, Sendable {
		let path: RoutePath

		/**
		The JPEG XL copy of the icon, when available.
		*/
		let jpegXL: JPEGXLCopy?

		/**
		The published icon or the placeholder when the Markdown renders before the app loads.
		*/
		init(slug: ContentSlug, project: Project, iconCopies: [RoutePath: JPEGXLCopy]) {
			let iconPath = App.iconPath(slug: slug)
			let path = project.existingPublicFile(iconPath) == nil ? App.placeholderIconPath : iconPath
			self.init(path: path, iconCopies: iconCopies)
		}

		/**
		The icon at the path with its own copy, so the two are always of the same app.
		*/
		init(path: RoutePath, iconCopies: [RoutePath: JPEGXLCopy]) {
			self.init(path: path, jpegXL: iconCopies[path])
		}

		init(path: RoutePath, jpegXL: JPEGXLCopy? = nil) {
			self.path = path
			self.jpegXL = jpegXL
		}
	}

	/**
	The icon of the app and the assets derived from it. `nil` when the app has no icon yet, so its page shows the placeholder.
	*/
	private struct Icon: Sendable {
		let image: IconImage
		let enclosure: Enclosure?
		let tint: Color?
		let glowColor: Color?

		/**
		Loads the icon and its derivatives once. A missing icon is `nil`, so a placeholder has no feed enclosure or JPEG XL copy.
		*/
		init?(path: RoutePath, project: Project) async throws {
			guard let file = project.existingPublicFile(path) else {
				return nil
			}

			let fileSize = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize
			self.image = IconImage(path: path, jpegXL: try await JPEGXLCopy(ofFile: file, publishedAt: path, project: project))
			self.enclosure = fileSize.flatMap { Enclosure(url: path.absoluteURL, length: $0, mimeType: "image/png") }
			self.tint = await file.cachedValue(using: .iconAccentColor)
			self.glowColor = await file.cachedValue(using: .iconGlowColor)
		}
	}
}

extension FileRead where Value == Color?, Failure == Never {
	/**
	The accent derived from the icon, shared by all uses of a version of the image.
	*/
	fileprivate static var iconAccentColor: Self {
		Self("iconAccentColor") { CGImage.read($0)?.accentColor }
	}

	/**
	The color of the glow below the icon, shared by all uses of a version of the image.
	*/
	fileprivate static var iconGlowColor: Self {
		Self("iconGlowColor") { CGImage.read($0)?.glowColor }
	}
}

/**
The names of places on Apple devices that a line must not break inside (``App/displaySubtitle``).
*/
private nonisolated(unsafe) let placeName = /\b(?:(?:Home|Lock) Screen|menu bar)\b/.ignoresCase()
