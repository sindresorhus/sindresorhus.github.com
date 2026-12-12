import CoreGraphics
import Elementary
import Foundation
import ImageIO
import Markdown
import RegexBuilder
import SiteKit
import SOML
import TestSupport
import Testing
import UniformTypeIdentifiers
@testable import Website

/**
Renders every page of the site from the real content, without the network: there is no App Store or GitHub data.
*/
struct PageTests {
	@Test
	func `the app download box adapts its trial action and requirements to the page`() async throws {
		func listing(trialURL: String) async throws -> AppListing {
			AppListing(
				app: try await App(
					platforms: [.macOS, .iOS],
					frontmatter: "appStoreID: 123\nisPaid: true\nminimumOSVersion: '26'\ntrial: {url: '\(trialURL)'}"
				)
			)
		}

		let download = try await listing(trialURL: "https://example.com/App-trial.zip")
		let testFlight = try await listing(trialURL: "https://testflight.apple.com/join/fJGUrsZx")
		let guide = try await Guide(markdown: Guide.testMarkdown(), slug: "mac-guide")
		let iPhoneGuide = try await Guide(
			markdown: Guide.testMarkdown().replacing("How to Test", with: "How to Test on iPhone"),
			slug: "iphone-guide"
		)
		let appHTML = AppCallToAction(listing: download, buildDate: .now, location: .appPage).render()
		let guideHTML = AppCallToAction(listing: download, buildDate: .now, location: .guide(guide)).render()
		let iPhoneHTML = AppCallToAction(listing: download, buildDate: .now, location: .guide(iPhoneGuide)).render()
		let testFlightHTML = AppCallToAction(listing: testFlight, buildDate: .now, location: .guide(iPhoneGuide)).render()

		#expect(appHTML.contains(#"popovertarget="trial-dialog""#))
		#expect(appHTML.contains("macOS or iOS 26 or later"))
		#expect(appHTML.contains(">Released</dt>"))
		#expect(guideHTML.contains(#"href="/test#trial""#))
		#expect(!guideHTML.contains("popovertarget"))
		#expect(!guideHTML.contains(">Released</dt>"))
		#expect(iPhoneHTML.contains("iOS 26 or later"))
		#expect(!iPhoneHTML.contains("macOS or iOS"))
		#expect(!iPhoneHTML.contains("Free Trial"))
		#expect(iPhoneHTML.contains(#"href="https://apps.apple.com/app/id123"#))
		#expect(testFlightHTML.contains(#"href="/test#trial""#))
	}

	@Test(arguments: [false, true])
	func `screenshot rendering keeps dimensions alternatives and its loading policy`(loadsImmediately: Bool) throws {
		let size = try #require(PixelSize(width: 640, height: 480))
		let asset = ScreenshotAsset(
			path: #path("/test/screenshot1.png"),
			number: 1,
			size: size,
			jpegXL: nil
		)
		let html = ScreenshotImage(asset: asset, alternativeText: "A result & its settings", loadsImmediately: loadsImmediately) {
			$0.style(AppMedia.Styles.media)
		}.render()

		#expect(html.contains("src=\"/test/screenshot1.png\""))
		#expect(html.contains("width=\"640\" height=\"480\""))
		#expect(html.contains("alt=\"A result &amp; its settings\""))
		#expect(html.contains("decoding=\"async\""))
		#expect(html.contains("loading=\"lazy\"") == !loadsImmediately)
		#expect(!html.contains("<picture"))
	}

	@Test(.temporaryDirectory)
	func `narrower app media does not exceed the natural height of the first image`() async throws {
		let project = try Project.testSite(files: ["content/apps/test/index.md": App.testMarkdown()])
		let directory = project.root.appending(path: "content/apps/test")

		for (index, dimensions) in [(800, 400), (400, 800), (1200, 400)].enumerated() {
			let context = try #require(CGContext(
				data: nil,
				width: dimensions.0,
				height: dimensions.1,
				bitsPerComponent: 8,
				bytesPerRow: 0,
				space: CGColorSpaceCreateDeviceRGB(),
				bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
			))
			let image = try #require(context.makeImage())
			let file = directory.appending(path: "screenshot\(index + 1).png")
			let destination = try #require(CGImageDestinationCreateWithURL(
				file as CFURL,
				UTType.png.identifier as CFString,
				1,
				nil
			))
			CGImageDestinationAddImage(destination, image, nil)
			try #require(CGImageDestinationFinalize(destination))
		}

		let app = try await App(project: project)
		let resources = PageResources()
		let html = try resources.collect {
			AppMedia(app: app).render()
		}
		let css = Stylesheet { resources.elementStyleNodes }.css

		#expect(html.contains("src=\"/test/screenshot2.png\""))
		// On a 900-pixel carousel, the portrait image must stay at most 200 pixels wide, so it is no taller than the 400-pixel first image.
		#expect(css.contains("--max-width: min(25%, 200px);"))
		#expect(css.contains("--max-width: min(100%, 800px);"))
		// A wider image keeps its own natural size, and phone sizing keeps the original 640-pixel height limit.
		#expect(css.contains("--max-width: min(100%, 1200px);"))
		#expect(css.contains("--phone-width: min(85vw, 30vw, 35svh, 320px);"))
	}

	@Test
	func `button appearance stays available on links and buttons`() {
		let link = a(.href("/apps")) {
			"Apps"
		}.buttonStyle(.secondary, size: .small).render()
		let button = Elementary.button(.type(.submit)) {
			"Send"
		}.buttonStyle(.secondary, size: .small).render()

		for html in [link, button] {
			#expect(html.contains(ButtonStyles.root.className))
			#expect(html.contains(ButtonStyles.secondary.className))
			#expect(html.contains(ButtonStyles.small.className))
		}
		#expect(button.contains("type=\"submit\""))
	}

	@Test
	func `an app review section owns visibility and wall link eligibility`() async throws {
		let app = try await App(title: "A reviewable app")
		#expect(AppReviews(listing: AppListing(app: app)) == nil)

		let rating = try #require(SetappRating(ratingValue: 99, bestRating: 100, count: 30))
		#expect(AppReviews(listing: AppListing(app: app, setappRating: rating)) == nil)

		let review = StoreReview(title: "Useful", text: "Works well.", author: "A reader", rating: .five, date: .now)
		// The wall of love has more only when the app has more reviews than the page shows.
		let fewReviews = try #require(AppReviews(listing: AppListing(app: app, storeReviews: [review])))
		#expect(!fewReviews.hasMoreOnWallOfLove)
		#expect(!fewReviews.render().contains("Wall of Love"))

		let reviews = try #require(AppReviews(listing: AppListing(app: app, storeReviews: Array(repeating: review, count: 5))))
		#expect(reviews.hasMoreOnWallOfLove)
		#expect(reviews.render().contains("Wall of Love"))

		let archived = try await App(frontmatter: "isArchived: true")
		let archivedReviews = try #require(AppReviews(listing: AppListing(app: archived, storeReviews: Array(repeating: review, count: 5))))
		#expect(!archivedReviews.hasMoreOnWallOfLove)
		#expect(!archivedReviews.render().contains("Wall of Love"))
	}

	@Test
	func `reviews link to the reviews in the store and to rate the app`() async throws {
		let review = StoreReview(title: "Useful", text: "Works well.", author: "A reader", rating: .five, date: .now)

		let app = try await App(frontmatter: "appStoreID: 123")
		let html = try #require(AppReviews(listing: AppListing(app: app, storeReviews: [review]))).render()
		#expect(html.contains("/id123?see-all=reviews"))
		#expect(html.contains("/id123?action=write-review"))

		let archived = try await App(frontmatter: "isArchived: true\nappStoreID: 123")
		let archivedHTML = try #require(AppReviews(listing: AppListing(app: archived, storeReviews: [review]))).render()
		#expect(!archivedHTML.contains("apps.apple.com"))
	}

	@Test
	func `an app set keeps its order and requires every app to have an active page`() async throws {
		let apps = try await [App(slug: "zone-bar"), App(slug: "dato"), App(slug: "camera-preview")]
		#expect(AppSet.meetings.apps(in: .test(apps: apps))?.map(\.slug) == ["dato", "camera-preview", "zone-bar"])
		#expect(AppSet.meetings.apps(in: .test(apps: Array(apps.dropLast()))) == nil)
	}

	@Test
	func `category reviews need three different apps with a suitable review`() async throws {
		func app(_ title: String, id: Int) async throws -> App {
			try await App(title: title, frontmatter: "appStoreID: \(id)\ncategories: ['notes']", slug: title.lowercased())
		}

		func review(_ title: String) -> StoreReview {
			StoreReview(title: title, text: String(repeating: "A helpful app. ", count: 8), author: "A reader", rating: .five, date: .now)
		}

		let apps = [try await app("First", id: 1), try await app("Second", id: 2), try await app("Third", id: 3)]
		var reviews: [AppStoreID: [StoreReview]] = [1: [review("First review"), review("Another review")], 2: [review("Second review")]]
		let tooFew = SiteContent.test(apps: apps, appData: .init(appStoreReviews: reviews))
		#expect(try !AppCategoryPage(category: .notes, content: tooFew).renderedHTML().contains("What Users Say"))

		reviews[3] = [review("Third review")]
		let content = SiteContent.test(apps: apps, appData: .init(appStoreReviews: reviews))
		let html = try AppCategoryPage(category: .notes, content: content).renderedHTML()
		#expect(html.contains("First review") != html.contains("Another review"))
		#expect(html.contains("Second review"))
		#expect(html.contains("Third review"))
	}

	@Test
	func `press presentation changes only press quotes while reviews retain cards`() async throws {
		let app = try await App(frontmatter: "pressQuotes: [{quote: 'A useful app', source: 'Publication'}]")
		let quote = try #require(app.pressQuotes.first)
		let card = QuoteFigure(kind: .press(quote)).render()
		let pullQuote = QuoteFigure(kind: .press(quote, presentation: .pullQuote)).render()
		let review = StoreReview(title: "Useful", text: "Works well.", author: "A reader", rating: .five, date: .now)
		let reviewCard = QuoteFigure(kind: .review(review)).render()

		#expect(card.contains(QuoteFigure.Styles.card.className))
		#expect(!pullQuote.contains(QuoteFigure.Styles.card.className))
		#expect(pullQuote.contains(QuoteFigure.Styles.quotationMark.className))
		#expect(reviewCard.contains(QuoteFigure.Styles.card.className))
	}

	@Test
	func `app prose headings and optional back links identify the same app`() async throws {
		let app = try await App(title: "Named App", slug: "named-app")
		let linked = ProsePage(app: app, title: "Privacy") {
			"Policy."
		}.render()
		let unlinked = ProsePage(app: app, title: "Privacy", linksBack: false) {
			"Policy."
		}.render()
		let guide = ProsePage(title: .plain("A guide", intro: "Steps"), backLink: BackLink(app: app)) {
			"Content."
		}.render()

		for html in [linked, unlinked] {
			#expect(html.contains("Privacy"))
			#expect(html.contains("for Named App"))
		}
		#expect(linked.contains("href=\"/named-app\""))
		#expect(!unlinked.contains("href=\"/named-app\""))
		#expect(guide.contains("A guide"))
		#expect(guide.contains("Steps"))
		#expect(guide.contains("href=\"/named-app\""))
	}

	@Test
	func `category cards show a free trial only where it is a way to try the apps of the page`() async throws {
		func showsTrial(url: String, in category: AppCategory?) async throws -> Bool {
			let app = try await App(platforms: [.macOS, .watchOS], frontmatter: "isPaid: true\ntrial: {url: '\(url)'}")
			return AppCard(app: app, isNew: false, category: category).render().contains("Free Trial")
		}

		let macTrial = "https://example.com/App-trial.zip"
		let testFlightTrial = "https://testflight.apple.com/join/fJGUrsZx"

		#expect(try await showsTrial(url: macTrial, in: nil))
		#expect(try await showsTrial(url: macTrial, in: .macOS))
		#expect(try await showsTrial(url: macTrial, in: .paid))
		#expect(try await !showsTrial(url: macTrial, in: .watchOS))
		#expect(try await !showsTrial(url: macTrial, in: .setapp))
		#expect(try await showsTrial(url: testFlightTrial, in: .watchOS))
		#expect(try await !showsTrial(url: testFlightTrial, in: .setapp))
	}

	@Test
	func `app grid new badges use the supplied build date`() async throws {
		let app = try await App(publicationDate: "2026-01-01")
		let recent = try Date("2026-01-15T00:00:00Z", strategy: .iso8601)
		let later = try Date("2026-02-15T00:00:00Z", strategy: .iso8601)

		#expect(AppGrid(apps: [app], buildDate: recent).render().contains(">New</span>"))
		#expect(!AppGrid(apps: [app], buildDate: later).render().contains(">New</span>"))
	}

	@Test
	func `day text formats the normalized UTC day for people and machines`() throws {
		let day = SOML.Date(try Date("2026-03-01T00:30:00+02:00", strategy: .iso8601))
		let html = DateText(day: day, format: .siteDay).render()

		#expect(html == #"<time datetime="2026-02-28">February 28, 2026</time>"#)
	}

	private static func site() async throws -> Site {
		try await Site(content: .website)
	}

	@Test(arguments: try await RenderedPage.website)
	func `the page has one h1 and a short description`(page: RenderedPage) {
		// The content of a template is not part of the page until a script uses it.
		let document = page.html.replacing(/<template[\s>].*?<\/template>/.dotMatchesNewlines(), with: "")
		let hasOneHeading = document.matches(of: /<h1[\s>]/).count == 1
		#expect(hasOneHeading, "The page must have one <h1>.")

		let description = page.html.firstMatch(of: /<meta name="description" content="([^"]*)">/).map { String($0.1).replacing("&amp;", with: "&").replacing("&quot;", with: "\"").replacing("&lt;", with: "<").replacing("&gt;", with: ">") }
		// The frontmatter checks the descriptions of the content (`SnippetText`), so this catches the descriptions that code makes, like the one of a privacy policy.
		let hasShortDescription = (description?.count ?? 0) <= SnippetText.maximumLength
		#expect(hasShortDescription, "The description is longer than \(SnippetText.maximumLength) characters.")

		if !hasOneHeading || !hasShortDescription {
			Attachment.record(page.html, named: "\(page.route.outputFile.description.replacing("/", with: "_"))")
		}
	}

	/**
	A look belongs in a style (the “Styles” section of AGENTS.md), also in the Markdown of the content. A value of the build, like the accent of an app, is a custom property in a style of the element (``ElementStyle``), like `tint(_:)`.
	*/
	@Test(arguments: try await RenderedPage.website)
	func `the page has no style attributes`(page: RenderedPage) {
		// The text of a script is not markup.
		let markup = page.html.replacing(/<script\b.*?<\/script>/.dotMatchesNewlines(), with: "")
		let attributes = markup.matches(of: /<[a-zA-Z][^>]*?\sstyle="[^"]*"/).map { String($0.output) }
		#expect(attributes.isEmpty, "\(attributes.joined(separator: "\n"))")
	}

	/**
	ARIA does not allow a name on an element whose role cannot have one, like a `div`, a `span`, a `p`, or a `pre` without a role, so screen readers do not say it. Such an element needs a role, like `group`.
	*/
	@Test(arguments: try await RenderedPage.website)
	func `the page names only elements with a role that can have a name`(page: RenderedPage) {
		let elements = page.html
			.matches(of: /<(?:div|span|p|pre)\b((?:[^>"']|"[^"]*"|'[^']*')*)>/)
			.filter { $0.1.contains(/\saria-label(?:ledby)?="/) && !$0.1.contains(/\srole="/) }
			.map { String($0.output.0) }
		#expect(elements.isEmpty, "\(elements.joined(separator: "\n"))")
	}

	/**
	Elementary does not check how elements nest, and raw HTML in content is not checked either.
	*/
	@Test(arguments: try await RenderedPage.website)
	func `the page nests elements like the HTML parser does`(page: RenderedPage) {
		let errors = Self.nestingErrors(in: page.html)
		#expect(errors.isEmpty, "\(errors.joined(separator: "\n"))")
	}

	@Test
	func `the nesting check finds elements that the HTML parser moves`() {
		#expect(Self.nestingErrors(in: #"<a href="/"><button>Go</button></a>"#) == ["<button> inside <a>"])
		#expect(Self.nestingErrors(in: #"<p>Text<ul><li>Item</li></ul></p>"#) == ["<ul> inside <p>", "</p> without <p>"])
		#expect(Self.nestingErrors(in: #"<div><span></div></span>"#) == ["</div> closes <span>", "</span> without <span>"])
		#expect(Self.nestingErrors(in: #"<button><textarea>Text</textarea></button><p><li>Item</li></p><section>"#) == ["<textarea> inside <button>", "<li> inside <p>", "</p> without <p>", "<section> without </section>"])
		#expect(Self.nestingErrors(in: #"<a href="/"><a href="/about">About</a></a><form><form></form></form>"#) == ["<a> inside <a>", "<form> inside <form>"])

		// A button starts a new scope, so a block in it does not close the paragraph around it.
		#expect(Self.nestingErrors(in: #"<p><button><div>Go</div></button></p>"#).isEmpty)

		// A hidden input is not interactive, a template has its own content, and the content of a script is text.
		#expect(Self.nestingErrors(in: #"<button><input type="hidden"></button><p><template><div></div></template></p><a><script>"<a>"</script></a>"#).isEmpty)

		// An attribute can contain `>`, a comment can look like a tag, and an SVG element can close itself.
		#expect(Self.nestingErrors(in: #"<a title="a > b"><!-- <button> --></a><svg><path d="M0 0"/></svg>"#).isEmpty)
	}

	/**
	Where the HTML nests elements in a way that the HTML spec does not allow, like a button in a link, which assistive technologies handle badly, or a list in a paragraph, which the HTML parser moves out of the paragraph. It also finds closing tags that do not match.
	*/
	private static func nestingErrors(in html: String) -> [String] {
		// Elements that a link or a button must not contain. A hidden input is not interactive.
		let interactiveElements: Set = ["a", "button", "details", "embed", "iframe", "input", "label", "select", "textarea"]

		// Elements that close an open paragraph in the HTML parser.
		let paragraphClosingElements: Set = ["address", "article", "aside", "blockquote", "dd", "details", "dialog", "div", "dl", "dt", "fieldset", "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "header", "hgroup", "hr", "li", "main", "menu", "nav", "ol", "p", "pre", "search", "section", "summary", "table", "ul"]

		// Elements that start a new scope, so the elements outside do not matter.
		let scopeElements: Set = ["button", "caption", "math", "object", "svg", "table", "td", "template", "th"]

		let voidElements: Set = ["area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"]

		// The content of comments and raw text elements can look like tags. The raw text elements stay, as a text area is interactive.
		let markup = html
			.replacing(/<!--.*?-->/.dotMatchesNewlines(), with: "")
			.replacing(/<(script|style|textarea|title)\b(?:[^>"']|"[^"]*"|'[^']*')*>.*?<\/\1>/.dotMatchesNewlines()) { "<\($0.1)></\($0.1)>" }

		var errors = [String]()
		var openElements = [String]()

		for match in markup.matches(of: /<(\/?)([a-zA-Z][a-zA-Z0-9-]*)((?:[^>"']|"[^"]*"|'[^']*')*)>/) {
			let name = match.2.lowercased()

			guard match.1.isEmpty else {
				guard let index = openElements.lastIndex(of: name) else {
					errors.append("</\(name)> without <\(name)>")
					continue
				}

				if index != openElements.indices.last {
					errors.append("</\(name)> closes <\(openElements[index + 1])>")
				}

				openElements.removeSubrange(index...)
				continue
			}

			let ancestors = openElements.reversed().prefix { $0 != "template" && $0 != "svg" && $0 != "math" }
			let isInteractive = interactiveElements.contains(name) && !(name == "input" && match.3.contains(/type="hidden"/))

			if
				isInteractive,
				let ancestor = ancestors.first(where: { $0 == "a" || $0 == "button" })
			{
				errors.append("<\(name)> inside <\(ancestor)>")
			}

			if
				paragraphClosingElements.contains(name),
				openElements.reversed().prefix(while: { !scopeElements.contains($0) }).contains("p"),
				let paragraphIndex = openElements.lastIndex(of: "p")
			{
				errors.append("<\(name)> inside <p>")

				// The HTML parser closes the paragraph here, so the elements after it are not in it.
				openElements.removeSubrange(paragraphIndex...)
			}

			if
				name == "form",
				ancestors.contains("form")
			{
				errors.append("<form> inside <form>")
			}

			guard
				!voidElements.contains(name),
				!match.3.hasSuffix("/")
			else {
				continue
			}

			openElements.append(name)
		}

		return errors + openElements.map { "<\($0)> without </\($0)>" }
	}

	/**
	Without the headings, what I am working on now, the numbers, and the projects are at the end of the page.
	*/
	@Test
	func `the about page has the headings that the now card, the numbers, and the popular projects are above`() async throws {
		let content = try await SiteContent.website
		let page = try #require(content.page(.about))

		#expect(page.markdown.contentSeparated(beforeHeadings: [AboutPage.nowNextHeadingID, AboutPage.numbersNextHeadingID, AboutPage.projectsNextHeadingID]) != nil)
	}

	/**
	Without the network, the numbers section has the numbers that the build does not get, like the years, and both cards.
	*/
	@Test
	func `the about page has the numbers without the network`() async throws {
		let content = try await SiteContent.website
		let page = try #require(content.page(.about))

		let html = try AboutPage(page: page, content: content).renderedHTML()
		let parts = html.split(separator: #"id="\#(AboutPage.numbersID)""#)
		try #require(parts.count == 2)
		let numbers = try #require(parts[1].split(separator: #"id="\#(AboutPage.numbersNextHeadingID)""#).first)

		#expect(numbers.contains("Apps</h3>"))
		#expect(numbers.contains("years of craft"))
		#expect(numbers.contains("Open Source</h3>"))
		#expect(numbers.contains("years of open source"))
	}

	/**
	The status of the now page is a card that links to it, at the end of the introduction.
	*/
	@Test
	func `the about page shows the status of the now page before the first section`() async throws {
		let content = try await SiteContent.website
		let page = try #require(content.page(.about))
		let status = try #require(content.now?.status?.introduction)

		let html = try AboutPage(page: page, content: content).renderedHTML()
		let parts = html.split(separator: #"id="\#(AboutPage.nowNextHeadingID)""#)
		try #require(parts.count == 2)
		let introduction = parts[0]
		let card = try #require(introduction.split(separator: #"<a href="/now""#).last)

		#expect(card.contains(status))
		#expect(!card.contains("]("))
	}

	/**
	The descriptions count the apps that a visitor can get, like the list of the apps page, not the archived apps, which the stats count.
	*/
	@Test
	func `the descriptions of the home and apps pages count the active apps`() async throws {
		let content = SiteContent.test(apps: [try await App(title: "Active", slug: "active"), try await App(title: "Old", frontmatter: "isArchived: true", slug: "old")])

		#expect(HomePage(content: content).metadata.description?.contains(": 1 app for Mac") == true)
		#expect(AppsPage(content: content).metadata.description?.hasPrefix("1 app for Mac") == true)
	}

	/**
	The numbers below the title are also in the numbers section, with the others.
	*/
	@Test
	func `the about page has the numbers below the title in the numbers section too`() async throws {
		let loadedContent = try await SiteContent.website
		let repositoryCount = 1144
		let content = SiteContent.test(
			apps: loadedContent.apps,
			posts: loadedContent.posts,
			pages: loadedContent.pages,
			gitHubAccount: GitHub.Account(
				repositoryCount: repositoryCount,
				followerCount: 84_740,
				starCount: 1_099_747,
				maintenance: GitHub.Maintenance(closedIssueCount: 22_815, mergedPullRequestCount: 13_831),
				appleReportCount: 324,
				repositories: []
			),
			buildDate: loadedContent.buildDate,
			project: .website
		)
		let page = try #require(content.page(.about))

		let html = try AboutPage(page: page, content: content).renderedHTML()
		let parts = html.split(separator: #"id="\#(AboutPage.numbersID)""#)
		try #require(parts.count == 2)
		let top = parts[0]
		let numbers = try #require(parts[1].split(separator: #"id="\#(AboutPage.numbersNextHeadingID)""#).first)

		#expect(top.contains(">\(repositoryCount.approximateCount) repos</span>"))
		#expect(top.contains("years of craft"))
		#expect(numbers.contains(#">\#(repositoryCount.approximateCount)</span> <span class="\#(StatCard.Styles.label.className)">repos</span>"#))
		#expect(numbers.contains("years of craft"))
		#expect(numbers.contains(">22K+</span> <span class=\"\(StatCard.Styles.label.className)\">issues closed</span>"))
		#expect(numbers.contains(">13K+</span> <span class=\"\(StatCard.Styles.label.className)\">pull requests merged from others</span>"))
		#expect(numbers.contains(#">324</span> <span class="\#(StatCard.Styles.label.className)"><a href="https://github.com/search?q="#))
		#expect(numbers.contains(">reports to Apple in public</a></span>"))
	}

	/**
	The busiest weekday has its short name, like “Thu” for the Thursday of 2026-01-01.
	*/
	@Test
	func `the about page shows the busiest weekday by its full name`() async throws {
		let loadedContent = try await SiteContent.website
		let page = try #require(loadedContent.page(.about))
		let json = #"{"totalContributions": 13, "weeks": [{"contributionDays": [{"date": "2026-01-01", "contributionCount": 9}, {"date": "2026-01-02", "contributionCount": 4}]}]}"#
		let calendar = try ContributionCalendar(json: json)
		let year = ContributionYear(
			year: 2026,
			calendar: calendar,
			totals: .zero,
			until: try Date("2026-12-31T12:00:00Z", strategy: .iso8601)
		)
		let content = SiteContent.test(
			apps: loadedContent.apps,
			posts: loadedContent.posts,
			pages: loadedContent.pages,
			contributionYears: [year],
			buildDate: loadedContent.buildDate,
			project: .website
		)

		let html = try AboutPage(page: page, content: content).renderedHTML()
		#expect(html.contains(#">Thursday</span> <span class="\#(StatCard.Styles.label.className)">busiest weekday</span>"#))
	}

	/**
	The number of the most-downloaded packages on npm that are mine is left out when it is zero, like the other numbers.
	*/
	@Test
	func `the about page shows how many of the most-downloaded npm packages are mine only when some are`() async throws {
		let loadedContent = try await SiteContent.website
		let page = try #require(loadedContent.page(.about))

		func html(mostDownloadedPackageNames: [String]) throws -> String {
			var npmStatistics = NPMStatistics()
			npmStatistics.search = .complete(total: 1, packages: [NPMStatistics.Package(
				name: "chalk",
				version: "6.0.0",
				description: nil,
				date: .now,
				weeklyDownloads: 1000,
				dependentCount: nil,
				repository: #repository("chalk/chalk")
			)])
			npmStatistics.mostDownloadedPackageNames = mostDownloadedPackageNames
			let content = SiteContent.test(
				apps: loadedContent.apps,
				posts: loadedContent.posts,
				pages: loadedContent.pages,
				npmStatistics: npmStatistics,
				buildDate: loadedContent.buildDate,
				project: .website
			)
			return try AboutPage(page: page, content: content).renderedHTML()
		}

		let label = "of the top 10 packages"
		#expect(try html(mostDownloadedPackageNames: ["semver", "chalk"]).contains(#">1</span> <span class="\#(StatCard.Styles.label.className)">\#(label)</span>"#))
		#expect(try !html(mostDownloadedPackageNames: ["semver"]).contains(label))
	}

	/**
	The packages of the day leave out packages without a description, with fewer than 100 downloads a week, of the Yeoman and imagemin organizations, and with an archived repo. The repos of the day leave out repos with fewer than 50 stars, forks, archived repos, repos for settings, and the repos of npm packages. The link of a package can have capitals, and it is still the same repo.
	*/
	@Test
	func `the projects of the day leave out the packages and repos that are not worth finding`() throws {
		func package(
			_ name: String,
			description: String? = "Does a thing",
			weeklyDownloads: Int = 100,
			repository: GitHubRepositoryName?
		) -> NPMStatistics.Package {
			NPMStatistics.Package(
				name: name,
				version: "1.0.0",
				description: description,
				date: .now,
				weeklyDownloads: weeklyDownloads,
				dependentCount: nil,
				repository: repository
			)
		}

		var npmStatistics = NPMStatistics()
		npmStatistics.search = .complete(total: 7, packages: [
			// The link of a package can have capitals, like `SindreSorhus/Ky`, and it is the same repo.
			package("ky", repository: #repository("SindreSorhus/Ky")),
			package("no-description", description: nil, repository: #repository("sindresorhus/no-description")),
			package("yeoman-environment", repository: #repository("yeoman/environment")),
			package("imagemin-svgo", repository: #repository("imagemin/imagemin-svgo")),
			package("old-thing", repository: #repository("sindresorhus/Old-Thing")),
			package("no-repo", repository: nil),
			package("rarely-used", weeklyDownloads: 99, repository: nil),
		])

		let repositories = try ["Defaults", "ky", "old-thing", "forked", ".github", "few-stars"].map { name in
			let stars = name == "few-stars" ? 49 : 50
			let isArchived = name == "old-thing"
			let isFork = name == "forked"
			return try GitHubRepository(json: #"{"name": "\#(name)", "full_name": "sindresorhus/\#(name)", "description": "Does a thing", "html_url": "https://github.com/sindresorhus/\#(name)", "created_at": "2020-01-01T00:00:00Z", "archived": \#(isArchived), "fork": \#(isFork), "stargazers_count": \#(stars), "language": "Swift"}"#)
		}

		let account = GitHub.Account(
			repositoryCount: repositories.count,
			followerCount: 1,
			starCount: 1,
			maintenance: GitHub.Maintenance(closedIssueCount: 1, mergedPullRequestCount: 1),
			appleReportCount: 1,
			repositories: repositories
		)
		let content = SiteContent.test(gitHubAccount: account, npmStatistics: npmStatistics)

		#expect(content.discoverablePackages.map(\.name) == ["ky", "no-repo"])
		#expect(content.discoverableRepositories.map(\.name) == ["Defaults"])
	}

	@Test
	func `every page has a unique title`() async throws {
		var pathsByTitle = [String: RoutePath]()

		for page in try await RenderedPage.website {
			let path = page.route.path
			let title = try #require(page.html.firstMatch(of: /<title>([^<]*)<\/title>/)?.1, "\(path) has no <title>.")
			#expect(pathsByTitle[String(title)] == nil, "\(path) has the same title as \(pathsByTitle[String(title)]?.description ?? ""): \(title)")
			pathsByTitle[String(title)] = path
		}

		#expect(pathsByTitle.count > 100)
	}

	/**
	A page that search engines must not index, like the random app page, would otherwise be in the sitemap, which asks them to index it.
	*/
	@Test
	func `a page is in the sitemap exactly when search engines may index it`() async throws {
		var pageCount = 0

		for page in try await RenderedPage.website {
			let isNotIndexed = page.html.contains(#"<meta name="robots" content="noindex">"#)
			#expect(isNotIndexed == (page.route.sitemapEntry == nil), "\(page.route.path)")
			#expect(page.html.contains(#"<meta name="robots" content="max-image-preview:large">"#) == !isNotIndexed, "\(page.route.path)")
			pageCount += 1
		}

		#expect(pageCount > 100)
	}

	/**
	The real content may have no unlisted post with a page of its own, so the test above may not cover it.
	*/
	@Test
	func `an unlisted post is not in the sitemap and not indexed`() async throws {
		let post = try await BlogPost(markdown: "---\nisUnlisted: true\ntitle: 'Hidden'\npublicationDate: 2026-01-01\n---\n\nText.", slug: "hidden")
		let page = BlogPostPage(
			post: post,
			content: SiteContent.test(posts: [post])
		)

		#expect(page.route.sitemapEntry == nil)
		#expect(try page.renderedHTML().contains(#"<meta name="robots" content="noindex">"#))
	}

	/**
	The real posts all have a description, and a post on another site has no text here to read.
	*/
	@Test
	func `a blog post row leaves out a missing description and the reading time of a post on another site`() async throws {
		let post = try await BlogPost(markdown: "---\ntitle: 'Elsewhere'\npublicationDate: 2026-01-01\nredirectURL: 'https://example.com/post'\n---\n", slug: "elsewhere")
		let html = ArticleRow(.post(post)).render()

		#expect(!html.contains("<p"))
		#expect(!html.contains("min read"))
		#expect(html.contains(#"<time datetime="2026-01-01">January 2026</time>"#))
	}

	/**
	Sighted visitors see the new tab open, so only screen readers get the text.
	*/
	@Test
	func `a link that opens in a new tab says so to screen readers`() {
		let newTabLink = Link("crash report", destination: .crashReportQuestion, opensInNewTab: true).render()
		let link = Link("crash report", destination: .crashReportQuestion).render()

		#expect(newTabLink.contains(#"target="_blank""#))
		#expect(newTabLink.contains(#"<span class="visually-hidden"> (opens in a new tab)</span></a>"#))
		#expect(!link.contains("new tab"))
	}

	/**
	The “Code” button of the home page and “popular projects” on the about page go to the Open Source page, which links to my GitHub profile and to the repos of its projects.
	*/
	@Test
	func `the home page and the about page link to the open source page, which links to the GitHub profile`() async throws {
		let pages = try await RenderedPage.website
		let html = { (path: RoutePath) in try #require(pages.first { $0.route.path == path }).html }
		let openSourceLink = #"href="\#(RoutePath.openSource)""#

		#expect(try html(.root).contains(openSourceLink))
		#expect(try html(.about).contains(openSourceLink))
		#expect(try html(.openSource).contains(#"href="\#(Site.author.gitHubURL)""#))

		for project in try await SiteContent.website.openSourceProjects.all {
			#expect(project.repository.isOwners, "\(project.name) is not a repo of my account or my organizations.")
			#expect(try html(.openSource).contains(#"href="\#(project.repository.url)""#))
		}
	}

	@Test
	func `no open source project is on the page twice`() async throws {
		let repositories = try await SiteContent.website.openSourceProjects.all.map(\.repository)
		let duplicates = Dictionary(grouping: repositories, by: \.self).filter { $0.value.count > 1 }.keys
		#expect(duplicates.isEmpty, "\(duplicates.map(\.description)) are repeated in the catalog.")
	}

	@Test
	func `the open source catalog excludes Plash and the cross platform wallpaper package`() async throws {
		let catalog = try await SiteContent.website.openSourceProjects
		let macProjects = catalog.projects(of: .mac)
		#expect(!catalog.projects(of: .apps).contains { $0.name == "Plash" })
		#expect(!macProjects.contains { $0.name == "wallpaper" })
		#expect(macProjects.contains { $0.name == "macos-wallpaper" })
	}

	/**
	The profile card has the contributions of the last year, with their number as text, as screen readers skip the heatmap. Without a GitHub token, the build has no contributions, so the card leaves them out.
	*/
	@Test
	func `the open source page shows the contributions only when the build has them`() async throws {
		let json = #"{"totalContributions": 13, "weeks": [{"contributionDays": [{"date": "2026-01-01", "contributionCount": 9}, {"date": "2026-01-02", "contributionCount": 4}]}]}"#
		var activity = RecentActivity()
		activity.profile = try GitHub.Profile(contributions: ContributionCalendar(json: json), sponsorCount: 0, commentCount: 0)
		let withContributions = try OpenSourcePage(content: SiteContent.test(recentActivity: activity)).renderedHTML()
		let withoutContributions = try OpenSourcePage(content: SiteContent.test()).renderedHTML()
		let cell = ContributionHeatmap.Styles.cells.className

		#expect(withContributions.contains(cell))
		#expect(withContributions.contains("13 contributions on GitHub in the last year."))
		#expect(!withoutContributions.contains(cell))
		#expect(!withoutContributions.contains("contributions on GitHub"))
	}

	/**
	The quote in the footer is from Apple, so its credit is in its tooltip.
	*/
	@Test
	func `the quote in the footer is credited`() {
		#expect(SiteFooter().render().contains(#"<q title="Apple, “Think Different” (1997)""#))
	}

	/**
	On an app page and a guide, the “Feedback & Support” link of the footer opens the form for the app, so the visitor does not pick the app again. Other pages link to the picker.
	*/
	@Test
	func `the footer of an app page links to the feedback form of the app`() async throws {
		let pages = try await RenderedPage.website
		let appPage = try #require(pages.first { $0.route.path == #path("/dato") }).html
		let guidePage = try #require(pages.first { $0.route.path == Guide.path(slug: "convert-video-to-gif-mac") }).html
		let otherPage = try #require(pages.first { $0.route.path == .root }).html

		#expect(appPage.contains(#"<a href="/feedback?product=Dato" class="site-footer-link">Feedback &amp; Support</a>"#))
		#expect(guidePage.contains(#"<a href="/feedback?product=Gifski" class="site-footer-link">Feedback &amp; Support</a>"#))
		#expect(otherPage.contains(#"<a href="/feedback" class="site-footer-link">Feedback &amp; Support</a>"#))
	}

	/**
	The 404 page suggests the closest page to a mistyped path, so it must only suggest pages that exist and that visitors look for.
	*/
	@Test
	func `the 404 page suggests only indexed pages, without the home page and old paths`() async throws {
		let page = try #require(try await RenderedPage.website.first { $0.route.path == .notFound })

		let json = try #require(page.html.scriptTags.first { $0.id == "not-found-data" }?.body)
		struct NotFoundData: Decodable {
			struct Page: Decodable {
				let path: String
			}

			let pages: [Page]
		}

		let paths = try JSONDecoder().decode(NotFoundData.self, from: Data(json.utf8)).pages.map(\.path)
		let oldPaths = Set(try await SiteContent.website.documents.flatMap(\.redirectFrom).map(\.description))

		#expect(paths.contains(RoutePath.apps.description))
		#expect(paths.contains(App.path(slug: "lungo").description))
		#expect(!paths.contains("/"))
		#expect(!paths.contains(RoutePath.notFound.description))
		#expect(!paths.contains(RoutePath.randomApp.description))
		#expect(oldPaths.isDisjoint(with: paths))
	}

	/**
	Google asks a page that links to the pages of its items to give each item only its position and URL, as each app page has the full structured data of its app.
	*/
	@Test
	func `the structured data of the apps page is a list of links to the app pages`() async throws {
		let page = try #require(try await RenderedPage.website.first { $0.route.path == RoutePath.apps })
		let json = try #require(page.html.scriptTags.first { $0.type == "application/ld+json" }?.body)
		let list = try #require(try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
		let items = try #require(list["itemListElement"] as? [[String: Any]])
		let apps = try await SiteContent.website.activeAppsWithPages

		#expect(items.count == apps.count)
		#expect(items.allSatisfy { Set($0.keys) == ["@type", "position", "url"] })
		#expect(items.first?["url"] as? String == apps.first?.path.absoluteURL.absoluteString)
	}

	/**
	Search results can show the trail of the breadcrumb of the footer (``Page/parents``) instead of the path of the URL.
	*/
	@Test
	func `an app page has the breadcrumb of its footer as structured data`() async throws {
		let page = try #require(try await RenderedPage.website.first { $0.route.path == App.path(slug: "dato") })
		let lists = try page.html.scriptTags
			.filter { $0.type == "application/ld+json" }
			.compactMap { try JSONSerialization.jsonObject(with: Data($0.body.utf8)) as? [String: Any] }
			.filter { $0["@type"] as? String == "BreadcrumbList" }
		#expect(lists.count == 1)

		let items = try #require(lists.first?["itemListElement"] as? [[String: Any]])
		#expect(items.map { $0["name"] as? String } == ["Apps", "Dato"])
		#expect(items.first?["item"] as? String == RoutePath.apps.absoluteURL.absoluteString)
		#expect(items.last?["item"] == nil)
	}

	/**
	An archived app is below the list of archived apps, where the apps page lists it, and a list of guides for an audience is below the list of guides.
	*/
	@Test
	func `the breadcrumb of an archived app and of a list of guides for an audience`() async throws {
		let content = try await SiteContent.website
		let archivedApp = try #require(content.apps.first { $0.isArchived })
		let app = try #require(content.apps.first { !$0.isArchived })
		let menuBarGuides = try #require(content.guideTopicGroups.first { $0.topic == .menuBar })

		#expect(AppPage(app: archivedApp, content: content).parents.map(\.title) == ["Apps", "Archived Apps"])
		#expect(AppPage(app: app, content: content).parents.map(\.title) == ["Apps"])
		#expect(AudienceGuidesPage(audience: .newMacOwners, content: content).parents.map(\.title) == ["Guides"])
		#expect(GuideTopicPage(group: menuBarGuides, content: content).parents.map(\.title) == ["Guides"])
	}

	@Test(arguments: [("mac", "Mac"), ("iphone", "Apple Watch")])
	func `more guides prioritizes backlinks then the same device and skips links already in the guide`(topic: String, device: String) async throws {
		let app = try await App()

		func guide(_ slug: String, task: String, link: String = "") async throws -> Guide.Resolved {
			let markdown = Guide.testMarkdown(body: Guide.testBody + link)
				.replacing("How to Test", with: "How to \(task)")
				.replacing("topic: 'mac'", with: "topic: '\(topic)'")
			let guide = try await Guide(markdown: markdown, slug: slug)
			return try #require(Guide.Resolved(guide: guide, apps: [app]))
		}

		let current = try await guide("current", task: "Rename Files on \(device)", link: " See [another guide](/guides/linked).")
		let guides = try await [
			current,
			guide("linked", task: "Rename Documents on \(device)"),
			guide("phone", task: "Rename Files on iPhone"),
			guide("same-device", task: "Sort Folders on \(device)"),
			guide("backlink", task: "Organize Photos on iPhone", link: " See [the steps](/guides/current#without-an-app)."),
		]
		let page = GuidePage(guide: current, content: .test(apps: [app], guides: guides))
		let html = try page.renderedHTML()
		let heading = try #require(html.range(of: ">More Guides</h2>"))
		let destinations = HTMLFragment(rawValue: String(html[heading.upperBound...])).anchorLinks.filter { $0.hasPrefix("/guides/") }

		#expect(Array(destinations.prefix(3)) == ["/guides/backlink", "/guides/same-device", "/guides/phone"])
		#expect(!destinations.contains("/guides/linked"))
	}

	@Test
	func `guide topics keep the same membership and order in pages and Markdown`() async throws {
		let app = try await App(slug: "test")

		func guide(_ slug: String, topic: Guide.Topic) async throws -> Guide.Resolved {
			let markdown = Guide.testMarkdown().replacing("topic: 'mac'", with: "topic: '\(topic.rawValue)'")
			let guide = try await Guide(markdown: markdown, slug: slug)
			return try #require(Guide.Resolved(guide: guide, apps: [app]))
		}

		let guides = try await [guide("first", topic: .mac), guide("second", topic: .menuBar), guide("third", topic: .mac)]
		let content = SiteContent.test(apps: [app], guides: guides)
		let site = Site(content: content)
		let topicPages = site.specialPages.compactMap { $0 as? GuideTopicPage }

		#expect(topicPages.map(\.path) == [Guide.Topic.menuBar.path, Guide.Topic.mac.path])
		#expect(topicPages.map { $0.group.guides.map(\.guide.slug) } == [["second"], ["first", "third"]])

		let html = try GuidesPage(content: content).renderedHTML()
		let menuBar = try #require(html.range(of: #"id="menu-bar""#))
		let mac = try #require(html.range(of: #"id="mac""#))
		#expect(menuBar.lowerBound < mac.lowerBound)
		#expect(!html.contains(#"id="finder-and-desktop""#))

		let index = try #require(site.textFileRoutes.first { $0.path == Site.llmsPath })
		let markdown = String(decoding: try await index.renderedFile(), as: UTF8.self)
		#expect(markdown.split(separator: "\n").filter { $0.hasPrefix("## Guides: ") } == ["## Guides: Menu Bar", "## Guides: More for the Mac"])

		let copy = try #require(site.textFileRoutes.first { $0.path == RoutePath.guides.markdownCopy })
		let copyMarkdown = String(decoding: try await copy.renderedFile(), as: UTF8.self)
		#expect(copyMarkdown.split(separator: "\n").filter { $0.hasPrefix("## ") } == ["## Menu Bar", "## More for the Mac"])
		#expect(copyMarkdown.contains("/guides/second.md): Use Test."))
	}

	/**
	The table above the guides of an audience is Markdown of code, so its links to guides by their slugs, like `<guide:cut-and-paste-files-mac>`, are checked here, not by the build of a content file.
	*/
	@Test
	func `the tables of the lists of guides for an audience link to published guides`() async throws {
		let content = try await SiteContent.website

		for audience in content.audiencesWithGuides {
			let page = AudienceGuidesPage(audience: audience, content: content)
			let table = page.presentation.tableMarkdown.map(page.renderedTable)
			#expect(table?.problems.map(\.reason) ?? [] == [], "\(audience)")
		}

		let windowsPage = AudienceGuidesPage(audience: .windowsUsers, content: content)
		let windowsTable = windowsPage.renderedTable(try #require(windowsPage.presentation.tableMarkdown))
		#expect(windowsTable.links.map(\.destination).contains("/guides/cut-and-paste-files-mac"))

		let wholeGuide = try windowsPage.publishedGuideReference(to: "guide:cut-and-paste-files-mac")
		let section = try windowsPage.publishedGuideReference(to: "guide:cut-and-paste-files-mac#without-an-app")
		let copiedPages = MarkdownCopy.Index([#path("/guides/cut-and-paste-files-mac")])
		#expect(wholeGuide?.markdownHref(copiedPages: copiedPages) == "https://sindresorhus.com/guides/cut-and-paste-files-mac.md")
		#expect(wholeGuide?.markdownHref(copiedPages: .init([])) == "https://sindresorhus.com/guides/cut-and-paste-files-mac")
		#expect(section?.href == "/guides/cut-and-paste-files-mac#without-an-app")
		#expect(section?.markdownHref(copiedPages: copiedPages) == "https://sindresorhus.com/guides/cut-and-paste-files-mac#without-an-app")
		#expect(throws: ContentError.self) {
			try windowsPage.publishedGuideReference(to: "guide:unpublished-guide")
		}
	}

	@Test
	func `the Windows table can render before optional guides are published`() throws {
		let table = try #require(Guide.Audience.windowsUsers.presentation(guides: []).tableMarkdown)
		#expect(table.contains("| File Explorer | Finder |"))
		#expect(table.contains("| Ctrl+Alt+Delete to force quit | ++Option+Command+Esc++ |"))
		#expect(table.contains("<guide:cut-and-paste-files-mac>"))
	}

	@Test(arguments: [
		(audience: Guide.Audience.windowsUsers, showsTable: true, showsList: true),
		(audience: Guide.Audience.newMacOwners, showsTable: false, showsList: true),
		(audience: Guide.Audience.keyboardShortcuts, showsTable: true, showsList: false),
		(audience: Guide.Audience.annoyances, showsTable: false, showsList: true),
	])
	func `audience guide pages show the same sections in HTML and Markdown`(audience: Guide.Audience, showsTable: Bool, showsList: Bool) async throws {
		let content = try await SiteContent.website
		let page = AudienceGuidesPage(audience: audience, content: content)
		let html = try page.renderedHTML()
		let copy = try #require(page.markdownCopy).markdown(.init(content.guides.map(\.guide.path)))

		#expect(html.contains("<table") == showsTable)
		#expect(!Document(parsing: copy).descendants(of: Markdown.Table.self).isEmpty == showsTable)
		#expect(html.contains("class=\"\(ArticleRow.Styles.iconRow.className)\"") == showsList)
		#expect(copy.contains("\n## Guides\n") == showsList)
	}

	/**
	The lists of guides, like the page of a topic, are next to the guides, at `/guides/…`, so a guide with the same slug, or an old path of a page, would replace one.
	*/
	@Test
	func `no guide has the path of a list of guides`() async throws {
		let content = try await SiteContent.website
		let listPaths = Set(Guide.Topic.allCases.map(\.path) + Guide.Audience.allCases.map(\.path) + [RoutePath.randomGuide])

		#expect(listPaths.isDisjoint(with: content.guides.map(\.guide.path) + content.documents.flatMap(\.redirectFrom)))
	}

	/**
	“All 92 Supercharge Guides” at the end of a guide opens the row with the guides that do not show at first on the app page, not 8 guides and a closed row.
	*/
	@Test
	func `the link to all the guides of an app with many guides opens the row of the other guides`() async throws {
		let pages = try await RenderedPage.website
		let appPage = try #require(pages.first { $0.route.path == App.path(slug: "supercharge") })

		#expect(appPage.html.contains(#"<details id="more-guides""#))
		#expect(pages.contains { $0.html.contains(#"href="/supercharge#more-guides""#) })
	}

	/**
	The whole build, like `website build`, but offline: it publishes every route and checks the links.
	*/
	@Test(.temporaryDirectory)
	func `the site builds without broken links`() async throws {
		let output = try URL.temporaryDirectory().appending(path: "dist")
		let report = try await Site.build(project: .website, output: output, externalData: .none, isPreview: false)

		#expect(report.brokenLinks == [])
		#expect(report.warnings == [])
		#expect(report.routes.count > 200)

		// The files that every page loads have their content hash in the URL, so they can be cached for a year.
		let home = try String(contentsOf: output.appending(path: "index.html"), encoding: .utf8)
		#expect(home.contains(#"href="/assets/site.css?v="#))
		#expect(home.contains(#"src="/scripts/site.js?v="#))
		#expect(home.contains(#"href="/assets/icons.svg?v="#))

		// Also in Markdown, which renders before the pages, like the icons of the copy button of a code block.
		let appPage = try String(contentsOf: output.appending(path: "lungo.html"), encoding: .utf8)
		#expect(appPage.contains(#"class="code-block""#))
		#expect(!appPage.contains(#"href="/assets/icons.svg#"#))

		// An element loads its published script file once, like the copy button.
		let contact = try String(contentsOf: output.appending(path: "contact.html"), encoding: .utf8)
		#expect(contact.ranges(of: "/scripts/elements/CopyButton.js?v=").count == 1)
		#expect(output.appending(path: "scripts/elements/CopyButton.js").exists)

		// Every social card is a 1200×630 image. Only the header of each file is read.
		let cards = try output.appending(path: "og").filesRecursively()
		#expect(cards.count > 50)

		for card in cards {
			let properties = CGImageSourceCreateWithURL(card as CFURL, nil).flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] }
			let hasCardSize = properties?[kCGImagePropertyPixelWidth] as? Int == 1200 && properties?[kCGImagePropertyPixelHeight] as? Int == 630
			#expect(hasCardSize, "\(card.lastPathComponent) is not a 1200×630 image.")
		}

		// Each page has at most one import map, with only the scripts that its scripts import, before its module scripts, as browsers only use an import map that comes first, and every script in it is published with the hash it maps to.
		for page in try output.filesRecursively() where page.pathExtension == "html" {
			let html = try String(contentsOf: page, encoding: .utf8)

			// Not the files that are published unchanged from `public`.
			guard
				!Project.website.publicDirectory.appending(path: page.path(relativeTo: output)).isFile,
				html.contains(#"type="module""#)
			else {
				continue
			}

			// Every script that the page loads from `/scripts` has its hash, also the scripts of the elements, which the build finds in the `Scripts` folders.
			let scripts = html.scriptTags
			for source in scripts.compactMap(\.source) where source.hasPrefix("/scripts/") {
				#expect(source.contains("?v="), "\(page.lastPathComponent) loads \(source) without its hash.")
			}

			let importMaps = scripts.filter { $0.type == "importmap" }
			try #require(importMaps.count <= 1, "\(page.lastPathComponent) must have at most one import map.")

			// A page whose scripts import nothing has none.
			guard let importMap = importMaps.first else {
				continue
			}

			let firstModule = try #require(scripts.first { $0.type == "module" }?.range)
			#expect(importMap.range.upperBound <= firstModule.lowerBound, "The import map of \(page.lastPathComponent) must come before its module scripts.")

			let imports = try JSONDecoder().decode(Site.Scripts.ImportMap.self, from: Data(importMap.body.utf8)).imports

			if page.lastPathComponent == "1999.html" {
				#expect(imports.keys.contains("/scripts/geocities-element.js"))
			}

			// Every script that a script of the page imports is in the map, so it loads with its hash.
			for source in scripts.compactMap(\.source) where source.hasPrefix("/scripts/") {
				let path = source.prefix { $0 != "?" }
				let script = try String(contentsOf: output.appending(path: String(path.dropFirst())), encoding: .utf8)

				for imported in script.matches(of: /^import\b[^;'\n]*'(\/scripts\/[^']+)'/.anchorsMatchLineEndings()) {
					#expect(imports.keys.contains(String(imported.1)), "The import map of \(page.lastPathComponent) does not have \(imported.1), which \(path) imports.")
				}
			}

			for (path, url) in imports {
				#expect(url.hasPrefix(path + "?v="), "The import map of \(page.lastPathComponent) maps \(path) to \(url).")
				#expect(output.appending(path: String(path.dropFirst())).isFile, "The import map of \(page.lastPathComponent) has \(path), which is not published.")
			}
		}
	}

	/**
	A class without a rule does nothing, and a rule without a class is dead code. Each page has its component styles in a `<style>` element, and the shared rules are in the stylesheet that every page links to.
	*/
	@Test
	func `every class has a rule, and every shared rule has a class`() async throws {
		let sharedClasses = Self.classNames(inCSS: Stylesheet.site.css)
		var usedClasses = Set<String>()

		for page in try await RenderedPage.website {
			let pageClasses = Set(page.html.matches(of: /\sclass="([^"]*)"/).flatMap { $0.1.split(separator: " ").map(String.init) })
			let definedClasses = page.embeddedStyles.reduce(into: sharedClasses) { $0.formUnion(Self.classNames(inCSS: String($1))) }
			let undefinedClasses = pageClasses.subtracting(definedClasses).filter { !Self.classesWithoutRules.contains($0) && !$0.hasPrefix("language-") }

			#expect(undefinedClasses.isEmpty, "\(page.route.path) uses classes without rules: \(undefinedClasses.sorted())")
			usedClasses.formUnion(pageClasses)
		}

		#expect(sharedClasses.subtracting(usedClasses).sorted() == [], "The shared stylesheet has rules for classes that no page uses.")
	}

	/**
	Classes without rules of their own:
	- `icon`, which components use to style the icons inside them.
	*/
	private static let classesWithoutRules: Set = ["icon"]

	/**
	The class names in the selectors of the CSS, like `prose` for `.prose :where(p)`. View transition classes, like `*.app-icon`, are not element classes, and neither are quoted attribute values, like `png` in `[src$='/icon.png']`. A class in `:has()`, like `.card:has(> .link-card-title)`, only says when the rule applies, so it is not a rule of that class, like the title of a link card whose style set the page did not collect.
	*/
	private static func classNames(inCSS css: String) -> Set<String> {
		// Before the loop, as Swift parses a regex literal each time the code runs.
		let quotedValue = /'[^']*'|"[^"]*"/
		let hasCondition = /:has\([^)]*\)/
		let className = /\.([a-z][a-z0-9-]*)/

		return Set(css.split(separator: "\n").filter { $0.hasSuffix("{") && !$0.contains("view-transition") }.flatMap { line in
			line.replacing(quotedValue, with: "").replacing(hasCondition, with: "").matches(of: className).map { String($0.1) }
		})
	}

	/**
	With reduced motion, nothing moves by itself (“Motion” in `AGENTS.md`), as `animation()` writes the animation in `@media (prefers-reduced-motion: no-preference)`. The exceptions are the essential animations, and the scroll-driven animations, which follow the scrolling of the visitor and have their `animation-timeline` on the next line.
	*/
	@Test
	func `animations only run for visitors who allow motion`() async throws {
		let essentialAnimations = ProseAnimations.allCases.map(\.name)
		// Before the loops, as Swift parses a regex literal each time the code runs.
		let animationDeclaration = /animation: (.+);/
		var stylesheets = [Stylesheet.site.css]
		var animationCount = 0

		for page in try await RenderedPage.website {
			stylesheets += page.embeddedStyles.map(String.init)
		}

		for css in stylesheets {
			let lines = css.split(separator: "\n").map { $0.trimmingPrefix(while: \.isWhitespace) }
			var preludes = [Substring]()

			for (index, line) in lines.enumerated() {
				if line.hasSuffix("{") {
					preludes.append(line)
					continue
				}

				if line == "}" {
					preludes.removeLast()
					continue
				}

				guard
					let value = line.wholeMatch(of: animationDeclaration)?.1,
					value != "none"
				else {
					continue
				}

				animationCount += 1

				let isAllowed = preludes.contains { $0.contains("prefers-reduced-motion: no-preference") }
					|| essentialAnimations.contains { value.hasPrefix("\($0) ") }
					|| lines.indices.contains(index + 1) && lines[index + 1].hasPrefix("animation-timeline:")

				#expect(isAllowed, "The animation also runs with reduced motion: \(value)")
			}
		}

		#expect(animationCount > 0)
	}

	@Test
	func `the shared stylesheet defines each class once`() {
		// Top-level rules in the layers are indented once.
		let selectors = Stylesheet.site.css.split(separator: "\n").compactMap { line in
			line.wholeMatch(of: /\t(\.[a-z0-9-]+) \{/).map { String($0.1) }
		}

		#expect(!selectors.isEmpty)
		#expect(Dictionary(grouping: selectors, by: \.self).filter { $0.value.count > 1 }.keys.sorted() == [])
	}

	/**
	Markdown renders before the pages, so the page gets the script of the copy buttons of the code blocks from the resources of the document.
	*/
	@Test
	func `code blocks in Markdown are highlighted, and the page gets the script of their copy button once`() async throws {
		let html = try #require(try await RenderedPage.website.first { $0.route.path == #path("/_gallery") }).html
		#expect(html.contains(#"<code class="code-block-code"><span class="code-block-attribute">@MainActor</span>"#))
		#expect(html.contains(#"<code class="code-block-code"><span class="code-block-comment"># Every kind of highlighted token.</span>"#))
		#expect(html.ranges(of: "/scripts/elements/CopyButton.js").count == 1)
	}

	/**
	The icons have the hash of the sprite wherever they render, also outside a build, like Markdown that renders while the content loads.
	*/
	@Test
	func `icons have the hash of the sprite without a build`() {
		let html = CodeBlock(source: "ls\n", language: .console).render()

		#expect(html.contains(/href="\/assets\/icons\.svg\?v=[0-9a-f]+#/))
	}

	/**
	The bar shows the name of the language, so a typo has no name.
	*/
	@Test
	func `a code block with an unknown language is a problem`() {
		let document = MarkdownDocument(parsing: "Text.\n\n```swfit\nlet a = 1\n```", options: .gallery)

		#expect(document.problems.map(\.line) == [3])
		#expect(document.problems.first?.reason.hasPrefix("The code block is invalid: Must be one of `applescript`, `console`,") == true)
		#expect(document.problems.first?.reason.hasSuffix("or `yaml`, not “swfit”. Did you mean `swift`?") == true)
	}

	@Test(arguments: ["file:///tmp/test", "http://localhost:4321/test", "javascript:alert(1)"])
	func `code file and bundle links follow the same rules as prose links`(link: String) {
		let code = MarkdownDocument(parsing: "text\n\n```swift Test.swift \(link)\nlet a = 1\n```", options: .gallery)
		let bundle = MarkdownDocument(parsing: "@Bundle(apps: \"/dato /aiko\", link: \"\(link)\") {\nTwo apps.\n}", options: .gallery)

		#expect(code.problems.map(\.line) == [3])
		#expect(bundle.problems.map(\.line) == [1])
	}

	@Test
	func `a bundle must contain distinct apps`() {
		let document = MarkdownDocument(parsing: "@Bundle(apps: \"/dato /aiko /dato\", link: \"https://example.com/bundle\") {\nTwo apps.\n}", options: .gallery)
		#expect(document.problems.map(\.line) == [1])
		#expect(document.problems.first?.reason.contains("/dato") == true)
	}

	@Test
	func `code file names keep spaces with or without a link`() {
		let document = MarkdownDocument(parsing: "```swift My File.swift  https://example.com/file\nlet a = 1\n```\n\n```swift My File.swift\nlet b = 2\n```", options: .gallery)

		#expect(document.problems.isEmpty)
		#expect(document.html.rawValue.contains(#"href="https://example.com/file""#))
		#expect(document.links.map(\.destination) == ["https://example.com/file"])
		#expect(document.links.map(\.line) == [1])
		#expect(document.html.rawValue.ranges(of: "My File.swift").count == 2)

		let file = MarkdownDocument(parsing: "```swift Snapshot 12:30.swift\nlet a = 1\n```", options: .gallery)
		#expect(file.problems.isEmpty)
		#expect(file.html.rawValue.contains("Snapshot 12:30.swift"))
	}

	@Test(arguments: ["x-apple.systempreferences", "X-Apple.SystemPreferences"])
	func `the settings button preserves the query of the first settings link`(scheme: String) {
		let link = "\(scheme):com.apple.Keyboard-Settings.extension?first=1&second=2"
		let html = MarkdownDocument(parsing: "@QuickAnswer {\nOpen [Keyboard](\(link)).\n}", options: .gallery).html.rawValue

		#expect(html.contains("Open Keyboard Settings"))
		#expect(html.ranges(of: "first=1&amp;second=2").count == 2)
	}

	@Test
	func `the bar shows the name of the language, and the long lines of a console block and of a block without a language wrap`() {
		let console = CodeBlock(source: "ls\n", language: .console).render()
		let plain = CodeBlock(source: "https://example.com\n", language: nil).render()
		let swift = CodeBlock(source: "let a = 1\n", language: .swift).render()

		#expect(console.contains(">Terminal</span>"))
		#expect(plain.contains(#"<code class="code-block-code code-block-wrapped">https://<wbr>example<wbr>.com"#))
		#expect(swift.contains(#"<code class="code-block-code">"#))
	}

	@Test
	func `a code block with the name of its file shows the name above the code`() {
		let html = CodeBlock(source: "let a = 1\n", language: .swift, fileName: "Badge.swift").render()

		#expect(html.contains(#"<div class="code-block code-block-titled"><div class="code-block-file-name">Badge.swift</div>"#))
		#expect(!CodeBlock(source: "let a = 1\n", language: .swift).render().contains("code-block-file-name"))
		// The extension already says the language.
		#expect(!html.contains("code-block-language"))
		#expect(CodeBlock(source: "let a = 1\n", language: .swift, fileName: "Example").render().contains("code-block-language"))
	}

	@Test(arguments: [(CodeBlock.Language.diffJS, "JavaScript"), (.diffTS, "TypeScript")])
	func `a highlighted diff has the language name and keeps its markers`(language: Website.CodeBlock.Language, title: String) {
		let html = CodeBlock(source: "-const a = 1;\n+const b = 1;\n", language: language).render()

		#expect(html.contains(">\(title)</span>"))
		#expect(html.contains(#"<span class="code-block-removed"><span class="code-block-marker">-</span><span class="code-block-changed-code"><span class="code-block-keyword">const</span>"#))
		#expect(html.contains(#"<span class="code-block-added"><span class="code-block-marker">+</span><span class="code-block-changed-code"><span class="code-block-keyword">const</span>"#))
	}

	@Test
	func `a long word of a console command can break between its words and at its parameters`() {
		let html = CodeBlock(source: "defaults write NSShowAppCentric -bool\n", language: .console).render()

		#expect(html.contains("<span>NSShow<wbr>App<wbr>Centric</span>"))

		// A long last word, like a URL, is inline, so it starts on the line of its command.
		let url = "'velja://open?url=https%3A%2F%2Fexample.com%2Fa%2Fvery%2Flong%2Fpath&browser=com.apple.Safari'"
		#expect(CodeBlock(source: "open \(url)\n", language: .console).render().contains(#"<span class="code-block-long-word">"#))
		#expect(!html.contains("code-block-long-word"))
	}

	@Test
	func `each line and each word of a console code block is an element, for the prompt and the line breaks of the styles`() {
		let html = CodeBlock(source: "open -g 'a<b'\n\nls\n", language: .console).render()

		#expect(html.contains(#"<code class="code-block-code code-block-wrapped code-block-console"><span><span>open</span> <span>-g</span> <span><span class="code-block-string">'a&lt;b'</span></span></span>\#n\#n<span><span>ls</span></span>\#n</code>"#))

		// When some lines start with `$ `, only they are commands, and the other lines are what the commands print, which is not copied.
		let withOutput = CodeBlock(source: "$ ls\nfile.txt\n$ pwd\n", language: .console).render()

		#expect(withOutput.contains(#"<span><span>ls</span></span>\#n<samp class="code-block-output">file.txt</samp>\#n<span><span>pwd</span></span>"#))
		#expect(withOutput.contains(#"text="ls\#npwd""#))
	}

	@Test
	func `guide search takes command names from the shell and not from strings, comments, or output`() {
		let source = #"""
		$ defaults write Dock '{a=b; c=d}' && killall Dock
		this is output
		$ sudo\#tprintf "%s|%s" a b | sort # ; ignored
		$ printf %s \; escaped \| operator;# ; ignored
		"""#

		#expect(CodeBlock(source: source, language: .console).commandNames == ["defaults", "killall", "printf", "sort", "printf"])
	}

	@Test
	func `llms-full.txt has the older versions, the shared questions, and the sponsors from the frontmatter`() async throws {
		let route = try #require(try await Self.site().routes().first { $0.path == #path("/llms-full.txt") })
		let text = String(decoding: try await route.renderedFile(), as: UTF8.self)
		#expect(text.contains("## Older Versions\n\n- ["))
		#expect(text.contains("### Why does it not show week 53?\n\nYou are probably expecting"))
		#expect(text.contains("- [GitHub](https://github.com)"))
		#expect(!text.contains("@Sponsors"))
	}

	/**
	The blocks of the file keep their source, and the build only adds blocks and joins a list item with its description line, except for the feedback question, which gets its ID. Lines with links, also the tags of guides, sections, and sources (`<guide:slug>`, `<section:id>`, and `<source:url>`), are left out, as the links are absolute. A block with the syntax of the site is formatted without it, so its lines with the syntax, indented lines, and table rows are left out, and so is the first line of an alert with a title, like `> [!NOTE] Update`, which has its title in bold in a paragraph of its own, and smart punctuation makes its quotes typographic. HTML comments are removed, and so are the drawings, the HTML blocks with a `<style>`.
	*/
	@Test
	func `llms-full.txt has each line of the app files`() async throws {
		let route = try #require(try await Self.site().routes().first { $0.path == #path("/llms-full.txt") })
		let lines = Set(String(decoding: try await route.renderedFile(), as: UTF8.self).replacing("’", with: "'").split(separator: "\n"))

		for app in try await SiteContent.website.activeAppsWithPages {
			let body = app.file.body
				.replacing(/(?s)<!--.*?-->/, with: "")
				.replacing(/(?s)<div>\n\t<style>.*?\n<\/div>/, with: "")

			let bodyLines = body.split(separator: "\n", omittingEmptySubsequences: false)

			// A list item with a description line (`: `) below it is one line in the file, like “- Name: Description”.
			for (line, nextLine) in zip(bodyLines, bodyLines.dropFirst() + [""]) where !line.allSatisfy(\.isWhitespace) && !line.contains("](") && !LinkTagScheme.allCases.contains(where: { line.contains("<\($0.rawValue):") }) && !line.contains(#"="/"#) && !line.hasPrefix("### \(App.Section.feedbackQuestion.title)") && line.firstMatch(of: /^[\s|}@]|^> \[![A-Za-z]+\] \S|\+\+|\^\[|\{#/) == nil && !nextLine.trimmingPrefix(while: \.isWhitespace).hasPrefix(": ") {
				#expect(lines.contains(Substring(line.replacing("’", with: "'"))), "\(app.file.slug): \(line)")
			}
		}
	}

	/**
	The file is for readers outside the site, so it has none of the syntax of the site, like block directives, keyboard shortcuts, inline notes, heading IDs, and heading directives.
	*/
	@Test
	func `llms-full.txt has no syntax of the site`() async throws {
		let route = try #require(try await Self.site().routes().first { $0.path == #path("/llms-full.txt") })
		let text = String(decoding: try await route.renderedFile(), as: UTF8.self)
		#expect(BlockDirectiveName.allCases.allSatisfy { name in text.firstMatch(of: Regex { "@\(name.rawValue)"; Anchor.wordBoundary }) == nil })
		#expect(text.firstMatch(of: /\+\+[A-Z]\w*\+/) == nil)
		// Not `^[[`, which is a bracket expression at the start of a pattern in code, like `grep -v '^[[:space:]]*$'`.
		#expect(text.firstMatch(of: /\^\[[^\[]/) == nil)
		// Only headings, as a code block can have the syntax of an app, like `[Ana]{#00ff00}` for colored text.
		#expect(text.firstMatch(of: /^#{1,6} .*\{#[\w-]+\}$/.anchorsMatchLineEndings()) == nil)
		#expect(!text.contains("<!-- @"))
		#expect(!text.contains("<source:"))
		#expect(text.contains("[Apple’s instructions](https://support.apple.com/"))
		#expect(text.contains("## Rules: Open each link in the right place\n"))
		#expect(text.contains("Shift+Command+N"))
		#expect(text.contains("## Copy URL\n\nAdds copy functionality to browser picker apps.\n\n"))
		#expect(text.firstMatch(of: /\*Requires macOS [\d.]+ or later\*/) != nil)

		// Each guide has its date and the facts of each of its apps, like in llms.txt.
		for resolved in try await SiteContent.website.guides {
			let guide = resolved.guide
			let appLines = resolved.apps.map { "- [\($0.title)](\($0.path.markdownCopy.absoluteURL.absoluteString)): \($0.subtitle). " }
			#expect(text.contains("# \(guide.title)\n\n\(guide.lastModified == guide.publicationDate ? "Published" : "Updated"): \(guide.lastModified.foundationDate.formatted(.siteDay))\n\n\(appLines[0])"))
			#expect(appLines.allSatisfy { text.contains("\n\($0)") })
			#expect(text.contains("\nURL: \(guide.path.absoluteURL.absoluteString)\n\n"))
		}
	}

	/**
	Mastodon finds the account by the WebFinger file, so searching for an account on the domain of the site finds the Mastodon account.
	*/
	@Test
	func `WebFinger points to the Mastodon account`() async throws {
		struct Resource: Decodable {
			struct Link: Decodable {
				let rel: String
				let href: String?
				let template: String?
			}

			let subject: String
			let aliases: [String]
			let links: [Link]
		}

		let route = try #require(try await Self.site().routes().first { $0.path == #path("/.well-known/webfinger") })
		let resource = try JSONDecoder().decode(Resource.self, from: try await route.renderedFile())

		#expect(resource.subject == "acct:sindresorhus@mastodon.social")
		#expect(resource.aliases == ["https://mastodon.social/@sindresorhus", "https://mastodon.social/users/sindresorhus"])
		#expect(resource.links.first { $0.rel == "self" }?.href == "https://mastodon.social/users/sindresorhus")
		#expect(resource.links.first { $0.rel == "http://ostatus.org/schema/1.0/subscribe" }?.template == "https://mastodon.social/authorize_interaction?uri={uri}")
	}

	/**
	A tool that must give the download for an older Mac reads the older versions of an app in `apps.json`, and an app without them has no key.
	*/
	@Test
	func `apps.json has the description, the screenshots, the older versions, and the release notes of an app`() async throws {
		struct Entry: Decodable {
			struct OlderVersion: Decodable {
				let macOS: String
				let version: String
				let url: URL
			}

			let name: String
			let description: String
			let screenshots: [URL]
			let olderVersions: [OlderVersion]?
			let releaseNotesURL: URL?
		}

		let route = try #require(try await Self.site().routes().first { $0.path == Site.appsJSONPath })
		let entries = try JSONDecoder().decode([Entry].self, from: try await route.renderedFile())
		let content = try await SiteContent.website
		let appBuddy = try #require(content.activeApps.first { $0.file.slug == "app-buddy" })
		let entry = try #require(entries.first { $0.name == appBuddy.title })

		#expect(entry.description == appBuddy.description)
		#expect(entry.screenshots == appBuddy.screenshotURLs)
		#expect(entry.olderVersions?.map(\.macOS) == appBuddy.olderVersions.map(\.macOS.rawValue))
		#expect(entry.olderVersions?.map(\.version) == appBuddy.olderVersions.map(\.version.value))
		#expect(entry.olderVersions?.map(\.url) == appBuddy.olderVersions.map(\.url.value))
		#expect(entry.releaseNotesURL == appBuddy.releaseNotes?.path.absoluteURL)
		#expect(entries.contains { $0.olderVersions == nil && $0.releaseNotesURL == nil })
	}

	@Test
	func `older downloads and search share the published macOS sections`() async throws {
		let app = try await App(frontmatter: """
		minimumOSVersion: '26'
		olderVersions: [
			{version: '2.0.0', macOS: '15', url: 'https://example.com/new.zip'},
			{version: '1.0.0', macOS: '10.15', url: 'https://example.com/old.zip'},
		]
		""")
		let unlisted = try await App(frontmatter: """
		isUnlisted: true
		olderVersions: [{version: '1.0.0', macOS: '13', url: 'https://example.com/unlisted.zip'}]
		""", slug: "unlisted")
		let content = SiteContent.test(apps: [app, unlisted])
		let html = try OlderVersionsPage(content: content).renderedHTML()
		let index = SiteSearch.Index(site: Site(content: content))
		let sections = try #require(index.groups.first { $0.kind == .sections })
		let searchLinks = sections.entries.filter { $0.title.hasPrefix("Older Versions for macOS ") }.map(\.url.description)

		#expect(searchLinks == ["/apps/older-versions#macos-15", "/apps/older-versions#macos-10-15"])

		for fragment in ["macos-15", "macos-10-15"] {
			#expect(html.contains(#"id="\#(fragment)""#))
			#expect(html.contains("href=\"#\(fragment)\""))
		}

		#expect(!html.contains(#"id="macos-13""#))

		// The feedback lookup uses the visitor’s macOS version even when the download was authored for an older version.
		let feedback = try JSONEncoder().encode(FeedbackData(listings: [content.listing(of: app)]))
		let object = try #require(try JSONSerialization.jsonObject(with: feedback) as? [String: Any])
		let apps = try #require(object["apps"] as? [[String: Any]])
		let downloads = try #require(apps.first?["olderVersions"] as? [[String: String]])
		#expect(downloads.contains(["macOS": "14", "version": "1.0.0", "url": "https://example.com/old.zip"]))
	}

	@Test
	func `apps.json has the correct score field and count for each rating source`() async throws {
		let appStoreApp = try await App(
			title: "App Store App",
			publicationDate: "2020-01-01",
			frontmatter: "appStoreID: 123",
			slug: "app-store-app"
		)
		let gumroadApp = try await App(
			title: "Gumroad App",
			publicationDate: "2020-01-01",
			frontmatter: "gumroad: {id: 'gumroad-app', price: 10}",
			slug: "gumroad-app"
		)
		let setappApp = try await App(title: "Setapp App", publicationDate: "2020-01-01", frontmatter: "setappID: 42", slug: "setapp-app")
		let data = SiteContent.AppData(
			appStoreInfo: [123: try AppStoreInfo(json: #"{"trackId":123,"averageUserRating":4.5623,"userRatingCount":1563}"#)],
			gumroadProducts: [try GumroadProductID(validating: "gumroad-app"): try GumroadProduct(json: #"{"price_cents":1000,"ratings":{"count":26,"average":4.86}}"#)],
			setappRatings: [try SetappID(validating: 42): try #require(SetappRating(ratingValue: 98.6, bestRating: 100, count: 877))]
		)
		let content = SiteContent.test(apps: [appStoreApp, gumroadApp, setappApp], appData: data)
		let route = try #require(Site(content: content).textFileRoutes.first { $0.path == Site.appsJSONPath })
		let encoded = try await route.renderedFile()
		let entries = try #require(try JSONSerialization.jsonObject(with: encoded) as? [[String: Any]])
		let expected: [(app: App, rating: [String: Any])] = [
			(appStoreApp, ["store": "appStore", "average": 4.6, "count": 1563]),
			(gumroadApp, ["store": "gumroad", "average": 4.9, "count": 26]),
			(setappApp, ["store": "setapp", "percentPositive": 99, "count": 877]),
		]

		for (app, expectedRating) in expected {
			let entry = try #require(entries.first { $0["name"] as? String == app.title })
			let rating = try #require(entry["rating"] as? [String: Any])
			#expect(NSDictionary(dictionary: rating).isEqual(to: expectedRating), "\(app.title)")
		}
	}

	/**
	Assistants quote the facts of llms.txt, so each app has them, and the featured apps come first.
	*/
	@Test
	func `llms.txt has the facts of each app, with the featured apps first`() async throws {
		let route = try #require(try await Self.site().routes().first { $0.path == #path("/llms.txt") })
		let lines = String(decoding: try await route.renderedFile(), as: UTF8.self).split(separator: "\n")
		let content = try await SiteContent.website
		let appLines = lines.filter { line in content.activeAppsWithPages.contains { line.hasPrefix("- [\($0.title)](\($0.path.absoluteURL.absoluteString).md)") } }

		#expect(appLines.count == content.activeAppsWithPages.count)
		#expect(appLines.allSatisfy { $0.contains(" Platforms: ") })
		#expect(zip(appLines, content.featuredApps).allSatisfy { line, app in line.hasPrefix("- [\(app.title)]") })
		#expect(!content.featuredApps.isEmpty)
		let gifski = try #require(content.activeAppsWithPages.first { $0.file.slug == "gifski" })
		#expect(appLines.contains { $0.hasPrefix("- [Gifski]") && $0.contains("Price: Free. Platforms: \(gifski.operatingSystems). Get it from: [App Store](\(gifski.appStoreURL?.absoluteString ?? "")).") })
		#expect(appLines.contains { $0.hasPrefix("- [Dato]") && $0.contains(" Free trial: [download](https://sindresorhus.com/dato#trial).") && $0.contains(" Free older versions for macOS ") && $0.hasSuffix(": [download](https://sindresorhus.com/dato#older-versions).") })
		// The tests have no App Store data and no appcasts, so only the apps with `minimumOSVersion` have a requirement.
		#expect(content.activeAppsWithPages.allSatisfy { app in
			appLines.contains { $0.hasPrefix("- [\(app.title)]") && $0.contains(". Requires ") == (content.listing(of: app).minimumOSVersion != nil) }
		})

		for guide in content.guides.map(\.guide) {
			#expect(lines.contains("- [\(guide.title)](\(guide.path.absoluteURL.absoluteString).md): \(guide.description)"))
		}
	}

	@Test
	func `export links use published copies and fall back to canonical redirect destinations`() async throws {
		struct AppEntry: Decodable {
			let name: String
			let url: URL
			let markdownURL: URL?
		}

		let app = try await App(title: "Native App", slug: "native")
		let redirect = try await App(title: "External App", frontmatter: "redirectURL: 'https://example.com/app'", slug: "external")
		let post = try await BlogPost(markdown: "---\ntitle: 'Elsewhere'\npublicationDate: 2026-01-01\nredirectURL: 'https://example.com/post'\n---\n", slug: "elsewhere")
		let routes = Site(content: .test(apps: [app, redirect], posts: [post])).textFileRoutes
		let json = try #require(routes.first { $0.path == Site.appsJSONPath })
		let entries = try JSONDecoder().decode([AppEntry].self, from: try await json.renderedFile())
		let nativeEntry = try #require(entries.first { $0.name == app.title })
		let nativeCopy = try #require(routes.first { $0.path == app.path.markdownCopy })
		let externalEntry = try #require(entries.first { $0.name == redirect.title })

		#expect(nativeEntry.markdownURL == nativeCopy.path.absoluteURL)
		#expect(externalEntry.url == #URL("https://example.com/app"))
		#expect(externalEntry.markdownURL == nil)
		#expect(!routes.contains { $0.path == redirect.path.markdownCopy || $0.path == post.path.markdownCopy })

		let appsRoute = try #require(routes.first { $0.path == RoutePath.apps.markdownCopy })
		let appList = String(decoding: try await appsRoute.renderedFile(), as: UTF8.self)
		#expect(appList.contains("[Native App](https://sindresorhus.com/native.md)"))
		#expect(appList.contains("[External App](https://example.com/app)"))

		let index = try #require(routes.first { $0.path == Site.llmsPath })
		let llms = String(decoding: try await index.renderedFile(), as: UTF8.self)
		#expect(llms.contains("[Elsewhere](https://example.com/post)"))
	}

	/**
	Assistants find the pages of the site in llms.txt, so it has every indexed page, also the pages that are written in Swift, like the open-source page, and the Markdown copy of each page that has one, like `/dato.md`. The privacy policies and the release notes are left out, as the app pages have the facts, and the home page, as it is the summary at the top.
	*/
	@Test
	func `llms.txt has every indexed page, and llms-full.txt the open-source projects`() async throws {
		let routes = try await Self.site().routes()
		let content = try await SiteContent.website
		let llms = String(decoding: try #require(try await routes.first { $0.path == #path("/llms.txt") }?.renderedFile()), as: UTF8.self)
		let leftOut = Set(content.apps.map(\.privacyPolicyPath) + content.apps.compactMap(\.releaseNotes?.path) + [.root])
		let routePaths = Set(routes.map(\.path))

		for route in routes where route.sitemapEntry != nil && !leftOut.contains(route.path) {
			let url = route.path.absoluteURL.absoluteString
			#expect(llms.contains("](\(url))") || llms.contains("](\(url).md)"), "\(route.path) is not in llms.txt.")
		}

		// Each Markdown copy that llms.txt links to is published.
		for match in llms.matches(of: /\]\(https:\/\/sindresorhus\.com(\/[^)]+\.md)\)/) {
			#expect(routePaths.contains(RoutePath(String(match.1))), "\(match.1) is not published.")
		}

		let llmsFull = String(decoding: try #require(try await routes.first { $0.path == #path("/llms-full.txt") }?.renderedFile()), as: UTF8.self)
		#expect(llmsFull.contains("## Promises and Async\n\nSmall packages for async code in JavaScript.\n\n- [p-limit](https://github.com/sindresorhus/p-limit): Run promise-returning and async functions with limited concurrency. (JavaScript)"))
	}

	/**
	An assistant can read one page without the whole `llms-full.txt`, so each document has a Markdown copy next to it, which is its section of the file. The lists of apps have copies too, but stay out of the combined file, where the apps already have their facts. An archived app says that it is no longer available, and a post has its date, as it is advice of its time.
	*/
	@Test
	func `the Markdown copies preserve document sections and publish app lists separately`() async throws {
		let routes = try await Self.site().routes()

		func text(_ path: RoutePath) async throws -> String {
			String(decoding: try await #require(routes.first { $0.path == path }).renderedFile(), as: UTF8.self)
		}

		let datoFile = try await text(#path("/dato.md"))
		#expect(datoFile.hasSuffix("\n"))
		#expect(!datoFile.hasSuffix("\n\n"))
		let dato = datoFile.dropLast()
		let fullText = try await text(#path("/llms-full.txt"))
		#expect(fullText.contains("\n\n---\n\n\(dato)\n\n---\n\n"))
		#expect(dato.hasPrefix("# Dato\n\n"))
		#expect(dato.contains(" Free trial: [download](https://sindresorhus.com/dato#trial)."))
		#expect(try await text(#path("/jiffy.md")).contains("The app is archived, so it is no longer available."))
		#expect(try await text(#path("/blog/small-focused-modules.md")).contains("Published: October 2018"))
		#expect(try await text(#path("/llms.txt")).contains("](https://sindresorhus.com/blog/small-focused-modules.md): Why I make small Node.js modules: each one hides complexity like a Lego block, and a fix in one helps every project that uses it. (2018)"))

		for path in [RoutePath.apps] + AppCategory.allCases.map(\.path) {
			let copy = try await text(path.markdownCopy)
			let source = "\nURL: \(path.absoluteURL.absoluteString)\n"
			#expect(copy.contains(source))
			#expect(!fullText.contains(source))
		}

		// The parts of the pages after the cards of the apps.
		#expect(try await text(#path("/apps.md")).contains("\n\n## Better Together\n\n- For Meetings: Meeting alerts, a camera check, and time zones. [Dato](https://sindresorhus.com/dato.md), "))
		#expect(try await text(#path("/apps/paid.md")).contains("\n- [Pay once](https://sindresorhus.com/apps/faq#purchases): "))
		#expect(try await text(#path("/apps/free.md")).contains("\n\nLike one of the apps? A rating or a review "))

		let about = try await text(#path("/about.md"))
		#expect(about.contains("](https://sindresorhus.com/dato.md)"))
		#expect(about.contains("](https://sindresorhus.com/apps.md)"))
		#expect(about.contains("](https://sindresorhus.com/apps/paid.md)"))

		// The table of the page for Windows users, without the syntax of the site, and with its tags of guides as links to the copies of the guides.
		let windows = try await text(Guide.Audience.windowsUsers.path.markdownCopy)
		#expect(windows.contains("](https://sindresorhus.com/guides/cut-and-paste-files-mac.md)"))
		#expect(windows.contains("Shift+Command+5"))
		#expect(!windows.contains("++"))
		#expect(!windows.contains("guide:"))

		// A page for each topic, with the item of each guide in `llms.txt`.
		let menuBar = try await text(Guide.Topic.menuBar.path.markdownCopy)
		#expect(menuBar.hasPrefix("# \(Guide.Topic.menuBar.guidesTitle)\n"))
		#expect(menuBar.contains("](https://sindresorhus.com/guides/show-time-zones-menu-bar-mac.md)"))
		#expect(try await text(#path("/llms.txt")).contains("](https://sindresorhus.com/guides/from-windows.md)"))
	}

	/**
	A named sale is announced before its first day, shows its content through its last day, and disappears afterwards, both on the page and in its Markdown copy.
	*/
	@Test(arguments: [
		(lastDay: "2026-11-30", day: "2026-11-26", announcement: Optional("November 27 to November 30"), showsContent: false),
		(lastDay: "2026-11-30", day: "2026-11-27", announcement: nil, showsContent: true),
		(lastDay: "2026-11-30", day: "2026-11-30", announcement: nil, showsContent: true),
		(lastDay: "2026-11-30", day: "2026-12-01", announcement: nil, showsContent: false),
		(lastDay: "2026-11-27", day: "2026-11-26", announcement: Optional("November 27"), showsContent: false),
		(lastDay: "2026-11-27", day: "2026-11-27", announcement: nil, showsContent: true),
		(lastDay: "2026-11-27", day: "2026-11-28", announcement: nil, showsContent: false),
		// A sale that ends in a later year has the year of its last day.
		(lastDay: "2027-01-02", day: "2026-11-26", announcement: Optional("November 27 to January 2, 2027"), showsContent: false),
	])
	func `sale announcements and content follow the same boundaries in HTML and Markdown`(
		lastDay: String,
		day: String,
		announcement: String?,
		showsContent: Bool
	) async throws {
		let day = try #require(SOML.Date(day))
		let file = try MarkdownFile(
			contents: """
			---
			title: 'Discounts'
			---

			Outside the sale.

			@Scheduled(from: 2026-11-27, until: \(lastDay), sale: "Summer Sale") {
			Secret discount.
			}
			""",
			url: Project.empty.root.appending(path: "content/pages/discounts.md")
		)
		let page = try MarkdownPage(file: file.decoded(), project: .empty, today: day)
		let content = SiteContent.test(pages: [page], buildDate: day.foundationDate)
		let route = try #require(Site(content: content).routes().first { $0.path == page.path.markdownCopy })
		let markdown = String(decoding: try await route.renderedFile(), as: UTF8.self)

		for text in [page.markdown.html.rawValue, markdown] {
			#expect(text.contains("Outside the sale."))
			#expect(text.contains("Secret discount.") == showsContent)

			if let announcement {
				// The dates are the title of the alert, or in bold before the sentence in the Markdown copy.
				#expect(text.contains("\(announcement)</p>") || text.contains("**\(announcement):**"))
				#expect(text.contains(SaleAnnouncement.message))
			} else {
				#expect(!text.contains(SaleAnnouncement.message))
			}

			// The page never shows the name of the sale, as a heading above the block usually has it.
			#expect(!text.contains("Summer Sale"))
		}
	}

	/**
	The file is read outside the site, so a link to another page, like `donate.md` on the about page, is an absolute URL, to the Markdown copy of the page when it has one, like the paid apps, and else to the page, like the feedback form.
	*/
	@Test
	func `llms-full.txt has absolute links`() async throws {
		let route = try #require(try await Self.site().routes().first { $0.path == #path("/llms-full.txt") })
		let text = String(decoding: try await route.renderedFile(), as: UTF8.self)
		#expect(!text.contains("](donate.md)"))
		#expect(!text.contains("](../"))
		#expect(text.contains("](https://sindresorhus.com/supporters.md)"))
		#expect(text.contains("](https://sindresorhus.com/donate.md)"))
		#expect(text.contains("](https://sindresorhus.com/apps/paid.md)"))
		#expect(text.contains("](https://sindresorhus.com/feedback)"))
		#expect(text.firstMatch(of: /(src|href)="\//) == nil)
	}

	/**
	Compact link previews, like in Messages, show only the title and the domain, so the title of an app has its subtitle.
	*/
	@Test
	func `the social title of an app page has the subtitle`() async throws {
		let page = try #require(try await RenderedPage.website.first { $0.route.path == #path("/dato") })
		let app = try #require(try await SiteContent.website.apps.first { $0.slug == "dato" })
		#expect(page.html.contains(#"<meta property="og:title" content="\#(app.title): \#(app.subtitle)">"#))
	}

	/**
	Feed readers know the items by their GUIDs, so the GUIDs of redirect posts and of the launch of Super Menu must not change. The real content has no listed redirect posts, and Super Menu is a draft.
	*/
	@Test
	func `the blog feed keeps the GUIDs of redirect posts and of the launch of Super Menu`() async throws {
		let post = try await BlogPost(markdown: "---\ntitle: 'Elsewhere'\npublicationDate: 2026-01-01\nredirectURL: 'https://example.com/post'\n---\n", slug: "elsewhere")
		let app = try await App(title: "Super Menu", publicationDate: "2026-01-02", slug: "super-menu")
		let content = SiteContent.test(apps: [app], posts: [post])
		let xml = String(decoding: try await SiteFeed.blog.route(content: content).renderedFile(), as: UTF8.self)

		#expect(xml.contains(#"<guid isPermaLink="false">https://sindresorhus.com/blog/elsewhere</guid>"#))
		#expect(xml.contains(#"<guid isPermaLink="false">https://sindresorhus.com/super-menu#launch</guid>"#))
	}
}

/**
Small layout components that can be rendered without loading every page.
*/
struct PageComponentTests {
	@Test
	func `app chips show their app icon and omit placeholders`() async throws {
		let content = try await SiteContent.website
		let app = try #require(content.apps.first { $0.slug == "dato" })
		let placeholder = try await App(title: "Placeholder App", slug: "placeholder-app")
		let links = [app, placeholder].map { LabeledLink($0.title, destination: $0.url, iconOf: $0) }
		let html = ChipNavigation(label: "Apps", links: links).render()

		#expect(html.contains(#"src="/dato/icon.png""#))
		#expect(html.contains(#"href="/placeholder-app""#))
		#expect(!html.contains(App.placeholderIconPath.description))

		if let copy = app.customIconImage?.jpegXL {
			#expect(html.contains(#"srcset="\#(copy.path)""#))
		}
	}

	@Test(arguments: SiteSearch.Index.Symbol.allCases)
	func `search result symbols encode the name of their rendered part`(symbol: SiteSearch.Index.Symbol) throws {
		let encoded = try JSONEncoder().encode(symbol)
		#expect(try JSONDecoder().decode(String.self, from: encoded) == symbol.part.rawValue)
	}

	@Test
	func `page slices retain their specialized social card route expansion`() {
		struct CardPage: Page {
			let path: RoutePath
			let metadata = PageMetadata(title: "Card page")

			var socialImage: SocialImage {
				.card(OpenGraphCard(path: path.appending("card.jpg"), title: "Card", subtitle: "", artwork: .icons([]), description: "Card"))
			}

			var body: some HTML {
				EmptyHTML()
			}
		}

		let pages = [CardPage(path: #path("/first")), CardPage(path: #path("/second"))]
		@RouteBuilder
		var routes: [Route] {
			pages[1...]
		}
		#expect(routes.map(\.path) == [#path("/second"), #path("/second/card.jpg")])
	}

	@Test
	func `schema objects own JSON-LD keywords, and only the top level has the context`() throws {
		let person = Schema.Person(id: #URL("https://example.com/#person"), name: "Author")
		let html = JSONScript(schema: Schema.ProfilePage(mainEntity: person)).render()
		let json = try #require(html.firstMatch(of: /<script type="application\/ld\+json">(.*)<\/script>/)?.1)
		let object = try #require(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
		#expect(object["@context"] as? String == "https://schema.org")
		#expect(object["@type"] as? String == "ProfilePage")
		#expect(object["type"] == nil)
		let author = try #require(object["mainEntity"] as? [String: Any])
		#expect(author["@type"] as? String == "Person")
		#expect(author["@id"] as? String == "https://example.com/#person")
		#expect(author["id"] == nil)
		#expect(author["@context"] == nil)
	}

	@Test(arguments: [false, true])
	func `a custom link name preserves the notice when it opens a new tab`(opensInNewTab: Bool) {
		var link = LabeledLink("Read", destination: .path(.about))
		link.accessibilityLabel = "Read about Sindre"
		let html = Link(link, opensInNewTab: opensInNewTab).render()
		let notice = opensInNewTab ? " (opens in a new tab)" : ""

		#expect(html.contains("aria-label=\"Read about Sindre\(notice)\""))
		#expect(html.contains("target=\"_blank\"") == opensInNewTab)
	}

	@Test
	func `an empty custom link name leaves its visible text accessible`() {
		var link = LabeledLink("Read about Sindre", destination: .path(.about))
		link.accessibilityLabel = ""
		let html = Link(link, opensInNewTab: true).render()

		#expect(!html.contains("aria-label="))
		#expect(html.contains("Read about Sindre"))
		#expect(html.contains(" (opens in a new tab)"))
	}

	@Test
	func `the app hero preserves the semantics of its list of facts`() async throws {
		let app = try await App(title: "A useful app")
		let html = AppHero(listing: AppListing(app: app), hasGuides: false).render()

		#expect(html.contains(#"<ul role="list" class="app-hero-facts">"#))
		#expect(html.contains("<li class=\"app-hero-fact\">"))
	}

	@Test
	func `the toy shelf remains an accessible image`() throws {
		let html = GeoCitiesKinderEgg().render()
		let shelf = try #require(html.firstMatch(of: /<canvas\b[^>]*data-part="shelf"[^>]*>/)?.output)

		#expect(shelf.contains(#"role="img""#))
		#expect(!shelf.contains(#"role="group""#))
		#expect(shelf.contains("aria-label="))
	}

	@Test
	func `a diff copies the new code with its context indentation and blank lines`() {
		let source = " let greeting = \"Hello\"\n-print(greeting)\n+print(\"🦄\")\n \tprint(greeting)\n+\n"
		let html = CodeBlock(source: source, language: .diff).render()

		// Without the newline at the end of the source. The newline that stays is the added blank line.
		#expect(html.contains("text=\"let greeting = &quot;Hello&quot;\nprint(&quot;🦄&quot;)\n\tprint(greeting)\n\""))
		#expect(html.contains(#"<span class="code-block-removed"><span class="code-block-marker">-</span>print(greeting)</span>"#))
		#expect(html.contains(#"<span class="code-block-added"><span class="code-block-marker">+</span>print("🦄")</span>"#))
		// The marker is in the space at the side of the code, so a line that did not change has no space at its start.
		#expect(html.contains(#"code-block-diff">let greeting"#))
	}

	@Test
	func `a diff copies unmarked context without dropping its first character`() {
		for language in [CodeBlock.Language.diff, .diffJS, .diffTS] {
			let html = CodeBlock(source: "-old\n+new\nconst x = 1;\n  indented\n", language: language).render()
			#expect(html.contains("text=\"new\nconst x = 1;\n indented\""))
		}
	}

	@Test
	func `a diff that starts with a removed line copies the new code without the empty line after it`() {
		let source = "-import {Buffer} from 'node:buffer';\n\n-export function getSize(input: string | Buffer) {}\n+export function getSize(input: string | Uint8Array) {}\n"
		let html = CodeBlock(source: source, language: .diff).render()

		#expect(html.contains(#"text="export function getSize(input: string | Uint8Array) {}""#))
	}

	@Test
	func `a JPEG XL picture without a copy renders its image with its attributes`() {
		let html = JPEGXLPicture(copy: nil) {
			img(.src("/image.png"), .alt("An image"), .width(40), .height(30))
		}.render()

		#expect(html == #"<img src="/image.png" alt="An image" width="40" height="30">"#)
	}

	private struct MetadataPage: Page {
		let path = RoutePath.root
		let metadata = PageMetadata(title: "Test")

		var body: some HTML {
			EmptyHTML()
		}
	}

	@Test
	func `a page title adds the site name unless the title names the page alone`() {
		#expect(PageMetadata(title: "Apps").documentTitle == "Apps — Sindre Sorhus")
		#expect(PageMetadata(title: "Dato", isTitleStandalone: true).documentTitle == "Dato")
		#expect(PageMetadata(title: "Sindre Sorhus", isTitleStandalone: true).documentTitle == "Sindre Sorhus")
	}

	@Test
	func `typed speculation predicates retain their JSON`() throws {
		let html = try Site.Scripts.$published.withValue(.website) {
			SiteLayout(
				page: MetadataPage(),
				bodyHTML: try RenderedHTML {
					EmptyHTML()
				}
			)
			.head
			.render()
		}
		let json = try #require(html.firstMatch(of: /<script type="speculationrules">(.*?)<\/script>/)?.1)
		#expect(String(json) == #"{"prefetch":[{"eagerness":"moderate","where":{"and":[{"href_matches":"/*"},{"not":{"href_matches":["/*.*","/1999"]}},{"not":{"selector_matches":"a[href*=\":~:\"]"}}]}}],"prerender":[{"eagerness":"conservative","where":{"and":[{"href_matches":"/*"},{"not":{"href_matches":["/*.*","/1999","/apps/random","/guides/random","/feedback"]}},{"not":{"selector_matches":"a[href*=\":~:\"]"}}]}}]}"#)
	}

	@Test
	func `guide previews include links with sections and queries but leave out unreferenced guides`() async throws {
		let app = try await App(body: "[Built-in way](/guides/linked#without-an-app) and [another guide](/guides/with-query?source=test).")
		var guides = [Guide]()

		for slug in ["linked", "with-query", "unreferenced"] {
			guides.append(try await Guide(markdown: Guide.testMarkdown(), slug: slug))
		}
		let content = SiteContent.test(apps: [app], guides: try guides.map { try #require(Guide.Resolved(guide: $0, apps: [app])) })
		let previews = try JSONDecoder().decode([String: [String: String]].self, from: LinkPreview.data(for: content))

		for path in ["/guides/linked", "/guides/with-query"] {
			#expect(previews[path]?["name"] == "How to Test")
			#expect(previews[path]?["icon"] == app.iconPath.description)
			#expect(previews[path]?["facts"] == "Guide")
		}

		#expect(previews["/guides/unreferenced"] == nil)
	}

	@Test
	func `FAQ previews match automatic and generated heading IDs to the right answer`() async throws {
		let app = try await App(
			frontmatter: "appStoreID: 1",
			body: """
			[First answer](#how-do-i-use-it) and [second answer](/test?source=faq#how-do-i-use-it-1).

			[Free answer](#why-is-this-free-without-ads) and [localization answer](#can-you-localize-the-app-into-my-language).

			## Frequently Asked Questions {#faq}

			### How do I use it?

			**macOS**

			- First answer

			### How do I use it?

			Second answer.
			"""
		)
		let content = SiteContent.test(apps: [app])
		let data = LinkPreview.data(for: content)
		let previews = try JSONDecoder().decode([String: [String: String]].self, from: data)

		#expect(previews["/test#how-do-i-use-it"]?["subtitle"] == "First answer.")
		#expect(previews["/test#how-do-i-use-it-1"]?["subtitle"] == "Second answer.")
		#expect(previews["/test#why-is-this-free-without-ads"]?["subtitle"] == "I just enjoy making apps. Consider leaving a nice review on the App Store.")
		#expect(previews["/test#can-you-localize-the-app-into-my-language"]?["subtitle"] == "I don’t plan to localize the app.")

		let index = SiteSearch.Index(site: Site(content: content))
		let questions = try #require(index.groups.first { $0.kind == .questions })
		let entry = questions.entries.first { $0.url.description == "/test#how-do-i-use-it" }
		#expect(entry?.source == "Test")
		#expect(entry?.detail == "First answer.")
	}

	@Test
	func `general FAQ search includes questions even when no link preview is needed`() async throws {
		let faq = try await MarkdownPage(
			markdown: """
			---
			title: 'FAQ'
			---

			[Billing](#billing)

			## Purchases

			### How does billing work? {#billing}

			The receipt has the purchase details.

			### Can I pay in another currency? {#currency}

			The store sets the currency.
			""",
			slug: "apps/faq"
		)
		let content = SiteContent.test(pages: [faq])
		let previews = try JSONDecoder().decode([String: [String: String]].self, from: LinkPreview.data(for: content))
		let index = SiteSearch.Index(site: Site(content: content))
		let questions = try #require(index.groups.first { $0.kind == .questions })

		#expect(previews["/apps/faq#billing"]?["subtitle"] == "The receipt has the purchase details.")
		#expect(previews["/apps/faq#currency"] == nil)
		let currency = questions.entries.first { $0.url.description == "/apps/faq#currency" }
		#expect(currency?.source == "General FAQ")
		#expect(currency?.detail == "The store sets the currency.")
	}
}
