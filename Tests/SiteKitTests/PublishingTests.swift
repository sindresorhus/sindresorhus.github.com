import Elementary
import Foundation
import ImageIO
import SOML
import Synchronization
import TestSupport
import Testing
import UniformTypeIdentifiers
@testable import SiteKit

struct PublishingTests {
	private let site = SiteOrigin(#URL("https://example.com"))

	@Test
	func `missing file suggestions belong to their problem and preserve diagnostic identity`() {
		let problem = LinkValidator.BrokenLink.Problem.missingFile("/apps/dato", suggestion: "/dato")
		let link = LinkValidator.BrokenLink(page: .root, problem: problem)
		let fragment = LinkValidator.BrokenLink(page: .root, problem: .missingFragment("/dato#missing"))

		#expect(link.suggestion == "/dato")
		#expect(link.link == "/apps/dato")
		#expect(link.destination == "/apps/dato")
		#expect(link.description == "/: /apps/dato (did you mean /dato?)")
		#expect(fragment.suggestion == nil)
		#expect(fragment.description == "/: /dato#missing (missing fragment)")
		#expect(LinkValidator.BrokenLink(page: .root, problem: .missingFragment("/apps/faq#refnd", suggestion: "#refund")).description == "/: /apps/faq#refnd (missing fragment, did you mean #refund?)")
		#expect(Set([problem, .missingFile("/apps/dato", suggestion: "/dato"), .missingFile("/apps/dato")]).count == 2)
	}

	@Test
	func `route builders accept slices and consume single-pass sequences once`() {
		let pages = [
			Route.page(#path("/first")) {
				"First"
			},
			Route.page(#path("/second")) {
				"Second"
			},
			Route.page(#path("/third")) {
				"Third"
			},
		]
		let iterator = AnyIterator(pages.dropFirst().makeIterator())

		@RouteBuilder
		var routes: [Route] {
			pages.prefix(1)
			AnySequence { iterator }
		}

		#expect(routes.map(\.path) == [#path("/first"), #path("/second"), #path("/third")])
		#expect(iterator.next() == nil)
	}

	@Test
	func `route outputs render pages redirects and binary files without a publisher`() async throws {
		let page = Route.page(#path("/hello")) { "<p>Héllo</p>" }
		let file = Route.file(#path("/data.bin")) { Data([0, 255, 1]) }
		let redirect = Route.redirect(#path("/old"), to: RedirectDestination.path(#path("/new"), query: [URLQueryItem(name: "q", value: "a+b&c")]))

		#expect(try await page.output.render(site: site) == Data("<p>Héllo</p>".utf8))
		#expect(try await file.output.render(site: site) == Data([0, 255, 1]))
		let html = String(decoding: try await redirect.output.render(site: site), as: UTF8.self)
		#expect(html.contains(#"href="/new?q=a%2Bb%26c""#))
		#expect(html.contains(#"rel="canonical" href="https://example.com/new?q=a%2Bb%26c""#))
	}

	@Test
	func `output rendering preserves failures for the publisher to contextualize`() async {
		let page = Route.page(#path("/broken")) { throw CocoaError(.fileReadCorruptFile) }
		await #expect(throws: CocoaError.self) {
			try await page.output.render(site: site)
		}
	}

	@Test
	func `published assets retain their site path source and exact output file`() {
		let source = URL(filePath: "/project/public/images/logo.png")
		let asset = PublishedAsset(path: #path("/images/logo.png"), source: source)
		#expect(asset.source == source)
		#expect(asset.path == #path("/images/logo.png"))
		#expect(asset.outputFile == PublishedFilePath("images/logo.png"))
	}

	@Test
	func `an isolated sitemap page stays unlinked despite redirects and metadata that point to it`() async throws {
		let redirect = Route.redirect(#path("/old"), to: .path(#path("/alone")))
		let routes = [
			Route.page(.root) { "" },
			Route.page(#path("/linked")) { "" },
			Route.page(#path("/alone")) { "" },
			Route.page(#path("/hidden"), sitemapEntry: nil) { "" },
			redirect,
		]
		let published = PublishedSite(
			routeFiles: [
				"index.html": Data(#"<a href="/linked#top">Linked</a> <a href="/">Home</a> <a href="/old">Old</a>"#.utf8),
				"linked.html": Data(#"<link rel="alternate" href="/alone"><meta property="og:url" content="/alone"><a href="/">Home</a><img src="/alone"><a href="/alone.html">File alias</a><!-- <a href="/alone">Commented out</a> -->"#.utf8),
				"alone.html": Data(#"<link rel="canonical" href="https://example.com/alone">"#.utf8),
				"hidden.html": Data("".utf8),
				redirect.outputFile: try await redirect.output.render(site: site),
			],
			publicFiles: []
		)

		#expect(await LinkValidator(site: site).unlinkedPages(in: routes, published: published) == [#path("/alone")])
	}

	/**
	A rebuild of `website serve` reuses the pages that did not change since the previous check, so a page that changed must be read again.
	*/
	@Test
	func `a second check sees a fragment that a changed page no longer has`() async {
		let link = #"<a href="/other#x">A</a>"#
		let routes = [Route.page(.root) { link }, Route.page(#path("/other")) { "" }]

		let before = PublishedSite(routeFiles: ["index.html": Data(link.utf8), "other.html": Data(#"<p id="x"></p>"#.utf8)], publicFiles: [])
		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: before).isEmpty)

		let after = PublishedSite(routeFiles: ["index.html": Data(link.utf8), "other.html": Data(#"<p id="y"></p>"#.utf8)], publicFiles: [])
		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: after).map(\.problem) == [.missingFragment("/other#x", suggestion: "#y")])
	}

	@Test
	func `cached markup resolves relative links from the current route`() async {
		let html = Data(#"<a href="target">Target</a>"#.utf8)
		let firstPage = Route.page(#path("/first/page")) { "" }
		let secondPage = Route.page(#path("/second/page")) { "" }
		let target = Route.page(#path("/first/target")) { "" }
		let validator = LinkValidator(site: site)
		let before = PublishedSite(routeFiles: [firstPage.outputFile: html, target.outputFile: Data()], publicFiles: [])
		#expect(await validator.brokenLinks(in: [firstPage, target], published: before).isEmpty)

		let after = PublishedSite(routeFiles: [firstPage.outputFile: html, secondPage.outputFile: html, target.outputFile: Data()], publicFiles: [])
		let problems = await validator.brokenLinks(in: [firstPage, secondPage, target], published: after)
		#expect(problems.map(\.page) == [secondPage.path])
		#expect(problems.map(\.destination) == ["target"])
	}

	@Test
	func `links in templates are checked like navigation links`() async {
		let routes = [Route.page(.root) { "" }, Route.page(#path("/other")) { "" }]
		let template = #"<template><a href="/other#answer"></a><a href="/other#missing"></a><a href="/missing"></a><a href="https://elsewhere.com/missing"></a></template>"#
		let published = PublishedSite(routeFiles: ["index.html": Data(template.utf8), "other.html": Data(#"<p id="answer"></p>"#.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.problem) == [.missingFile("/missing"), .missingFragment("/other#missing")])
		#expect(problems.allSatisfy { $0.page == .root })
	}

	@Test
	func `document ID lookups exclude nested template contents`() async {
		let html = ##"""
		<template id="card-template">
			<template><span id="live-target"></span><button aria-controls="only-in-parent">Missing local target</button></template>
			<template><span id="live-target"></span><button aria-controls="live-target">Local target</button></template>
			<!-- </template> -->
			<script type="text/plain"> </template> </script>
			<span id="only-in-parent"></span>
			<label for="template-field">Template field</label>
			<input id="template-field">
			<span id="duplicate-in-template"></span><span id="duplicate-in-template"></span>
		</TEMPLATE >
		<div id="live-target"></div>
		<a href="#card-template">Template element</a>
		<a href="#live-target">Live target</a>
		<a href="#template-field">Missing target</a>
		<label for="template-field">Missing field</label>
		"""##
		let root = Route.page(.root) { "" }
		let other = Route.page(#path("/other")) { "" }
		let crossPageLink = ##"<a href="/#template-field">Missing cross-page target</a>"##
		let published = PublishedSite(routeFiles: [root.outputFile: Data(html.utf8), other.outputFile: Data(crossPageLink.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: [root, other], published: published)

		#expect(problems.filter { $0.page == root.path }.map(\.link) == ["#duplicate-in-template", "#template-field", #"aria-controls="only-in-parent""#, #"for="template-field""#])
		#expect(problems.filter { $0.page == other.path }.map(\.link) == ["/#template-field"])
	}

	@Test
	func `video posters are checked as resources`() async {
		let html = #"<video poster="/poster.png"></video><video poster="/missing.png"></video><div poster="/ignored.png"></div>"#
		let routes = [Route.page(.root) { html }, Route.file(#path("/poster.png")) { Data() }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8), "poster.png": Data()], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.problem) == [.missingFile("/missing.png")])
	}

	@Test
	func `a differently capitalized site host still gets its links checked`() async {
		let html = #"<a href="https://EXAMPLE.COM/missing">Missing</a><a href="https://OTHER.COM/missing">Other site</a>"#
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.link) == ["https://EXAMPLE.COM/missing"])
	}

	@Test
	func `responsive image candidates are checked as resources`() async {
		let html = #"<picture><source srcset="/available.png 1x, /missing.jxl 2x"><img src="/available.png" srcset="data:image/png;base64,abc 1x, /also-missing.png 2x"></picture>"#
		let routes = [Route.page(.root) { html }, Route.file(#path("/available.png")) { Data() }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8), "available.png": Data()], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.problem) == [.missingFile("/also-missing.png"), .missingFile("/missing.jxl")])
	}

	@Test
	func `responsive image URL tokens keep internal commas and accept candidates without descriptors`() async {
		let html = #"<picture><source srcset="/local,file.webp, /unknown-path.svg"><source srcset="/local,file.webp 320w, /long-unavailable-name.jpg 960w"><img src="/local,file.webp"></picture><div srcset="/ignored.png"></div>"#
		let routes = [Route.page(.root) { html }, Route.file(#path("/local,file.webp")) { Data() }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8), "local,file.webp": Data()], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.problem) == [.missingFile("/long-unavailable-name.jpg"), .missingFile("/unknown-path.svg")])
	}

	/**
	The build gives the links of the Markdown of a page too, as a page does not show a `@Scheduled` block before its first day, and a wrong link in it must not first fail the build of that day.
	*/
	@Test
	func `additional links of a page are checked like its navigation links`() async {
		let routes = [Route.page(.root) { "" }, Route.page(#path("/other")) { "" }]
		let published = PublishedSite(routeFiles: ["index.html": Data("<p></p>".utf8), "other.html": Data(#"<p id="answer"></p>"#.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published, additionalLinks: [.root: ["/other#answer", "/other#missing", "/missing", "https://elsewhere.com/missing"]])

		#expect(problems.map(\.problem) == [.missingFile("/missing"), .missingFragment("/other#missing")])
		#expect(problems.allSatisfy { $0.page == .root })
	}

	@Test(arguments: [
		#"<meta property="og:image" content="/missing.png">"#,
		#"<META property="og:image" content="/missing.png">"#,
		#"<meta content="/missing.png" property="og:image">"#,
		#"<meta property="og:url" data-note="x" content="/missing.png">"#,
		#"<meta property="og:image" data-note=">" content="/missing.png">"#,
	])
	func `open graph links are checked regardless of attribute order`(html: String) async {
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.problem) == [.missingFile("/missing.png")])
	}

	@Test(arguments: [
		#"<meta property="og:image"><div content="/unrelated"></div>"#,
		#"<div property="og:image" content="/unrelated"></div>"#,
		#"<metadata property="og:image" content="/unrelated"></metadata>"#,
	])
	func `non-meta content is not an open graph link`(html: String) async {
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test(arguments: ["og:image", "og:url"])
	func `open graph links retain navigation fragment checks`(property: String) async {
		let html = #"<meta content="/other#missing" property="\#(property)">"#
		let routes = [Route.page(.root) { html }, Route.page(#path("/other")) { "" }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8), "other.html": Data()], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.problem) == [.missingFragment("/other#missing")])
	}

	@Test(arguments: IDReferenceAttribute.allCases)
	func `every supported ID reference attribute is checked`(attribute: IDReferenceAttribute) async {
		let html = #"<div \#(attribute.rawValue)="missing"></div>"#
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)
		#expect(problems.map(\.problem) == [.missingReference(attribute: attribute, id: "missing")])
		#expect(problems.map(\.link) == [#"\#(attribute.rawValue)="missing""#])
	}

	@Test(arguments: [IDReferenceAttribute.for, .list, .popoverTarget, .commandFor])
	func `single ID reference attributes cannot refer to a whitespace separated list`(attribute: IDReferenceAttribute) async {
		let html = #"<div id="first"></div><div id="second"></div><div \#(attribute.rawValue)="first second"></div>"#
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)
		#expect(problems.map(\.link) == [#"\#(attribute.rawValue)="first second""#])
	}

	/**
	A broken link says the closest published path, so the writer sees why it is broken: a trailing slash, another case, or another folder. The one path with the same last part wins over a path that is only near in letters, like `/gifski` over `/apps/gifts` for `/apps/gifski`, but not a file name that many folders have, like `icon.png`.
	*/
	@Test
	func `a link to a missing file suggests the closest published path`() async {
		let html = #"<a href="/dato/">A</a><a href="/apps/FAQ">B</a><a href="/apps/gifski">C</a><img src="/dato/Screenshot1.jpg"><img src="/datto/icon.png"><a href="/something-else-entirely">D</a>"#
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(
			routeFiles: ["index.html": Data(html.utf8), "dato.html": Data(), "gifski.html": Data(), "apps/faq.html": Data(), "apps/gifts.html": Data(), "apps/index.html": Data()],
			publicFiles: [
				PublishedAsset(path: #path("/dato/screenshot1.jpg"), source: URL(filePath: "/public/dato/screenshot1.jpg")),
				PublishedAsset(path: #path("/aiko/icon.png"), source: URL(filePath: "/public/aiko/icon.png")),
				PublishedAsset(path: #path("/dato/icon.png"), source: URL(filePath: "/public/dato/icon.png")),
			]
		)
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.description) == [
			"/: /apps/FAQ (did you mean /apps/faq?)",
			"/: /apps/gifski (did you mean /gifski?)",
			"/: /dato/ (did you mean /dato?)",
			"/: /dato/Screenshot1.jpg (did you mean /dato/screenshot1.jpg?)",
			"/: /datto/icon.png (did you mean /dato/icon.png?)",
			"/: /something-else-entirely",
		])
	}

	/**
	The host also serves a page at the name of its file, but that is a second URL of the page, so a link to it is reported with the path of the page. A public HTML file is at the name of its file.
	*/
	@Test
	func `a link to the HTML file of a page suggests the path of the page`() async {
		let html = #"<a href="/dato.html">A</a><a href="/index.html#top">B</a><a href="/dato">C</a><a href="/demo.html">D</a>"#
		let routes = [Route.page(.root) { html }, Route.page(#path("/dato")) { "" }]
		let published = PublishedSite(
			routeFiles: ["index.html": Data(html.utf8), "dato.html": Data()],
			publicFiles: [PublishedAsset(path: #path("/demo.html"), source: URL(filePath: "/public/demo.html"))]
		)
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.description) == [
			"/: /dato.html (did you mean /dato?)",
			"/: /index.html#top (did you mean /?)",
		])
	}

	@Test
	func `links to HTML file routes keep their exact path and page suggestions use the declared path`() async {
		let html = #"<a href="/text.html#answer">Text</a><a href="/file.html#answer">File</a><a href="/blog/index.html#answer">Page</a><a href="/named.html#answer">Named page</a><a href="/named.html.html#answer">Named page file</a>"#
		let targetHTML = #"<p id="answer">Answer</p>"#
		let routes = [
			Route.page(.root) { html },
			Route.text(#path("/text.html")) { targetHTML },
			Route.file(#path("/file.html")) { Data(targetHTML.utf8) },
			Route.page(#path("/blog/index")) { targetHTML },
			Route.page(#path("/named.html")) { targetHTML },
		]
		let published = PublishedSite(
			routeFiles: ["index.html": Data(html.utf8), "text.html": Data(targetHTML.utf8), "file.html": Data(targetHTML.utf8), "blog/index.html": Data(targetHTML.utf8), "named.html.html": Data(targetHTML.utf8)],
			publicFiles: []
		)
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.description) == ["/: /blog/index.html#answer (did you mean /blog/index?)", "/: /named.html.html#answer (did you mean /named.html?)"])
	}

	/**
	A fragment link breaks most often when an ID is mistyped or a question is reworded, so the broken link says the closest ID of the target page.
	*/
	@Test
	func `a link to a missing fragment suggests the closest ID of the target page`() async {
		let html = #"<a href="/faq#refnd">A</a><a href="/faq#something-else">B</a>"#
		let routes = [Route.page(.root) { html }, Route.page(#path("/faq")) { "" }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8), "faq.html": Data(#"<h3 id="refund"></h3><h3 id="trial"></h3>"#.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.map(\.description) == [
			"/: /faq#refnd (missing fragment, did you mean #refund?)",
			"/: /faq#something-else (missing fragment)",
		])
	}

	@Test
	func `served file candidates reject encoded traversal and NUL before reaching the filesystem`() {
		#expect("/a/%2e%2e/private".servedFileCandidates.isEmpty)
		#expect("/a%00b".servedFileCandidates.isEmpty)
		#expect("/a/./b/".servedFileCandidates == [PublishedFilePath("a/b/index.html")])
		#expect("/a%20b".servedFileCandidates == [PublishedFilePath("a b"), PublishedFilePath("a b.html"), PublishedFilePath("a b/index.html")])
	}

	@Test
	func `pixel geometry handles portrait landscape and small source images`() throws {
		let landscape = try #require(PixelSize(width: 2048, height: 1280))
		let portrait = try #require(PixelSize(width: 800, height: 1600))
		let small = try #require(PixelSize(width: 300, height: 200))
		#expect(landscape.displayWidth(maximumHeight: 640) == 1024)
		#expect(landscape.retinaWidth(maximumHeight: 640, maximumWidth: 1024) == 2048)
		#expect(portrait.retinaWidth(maximumHeight: 640, maximumWidth: 1024) == 640)
		#expect(small.displayWidth(maximumHeight: 640) == 300)
		#expect(!small.isSharpOnRetina(maximumHeight: 640, maximumWidth: 1024))
		#expect(landscape.isSharpOnRetina(maximumHeight: 640, maximumWidth: 1024))
		let threshold = try #require(PixelSize(width: 1946, height: 1216))
		#expect(threshold.isSharpOnRetina(maximumHeight: 640, maximumWidth: 1024))
		#expect(!threshold.isSharpOnRetina(maximumHeight: 640, maximumWidth: 1024, tolerance: 1))
	}

	@Test
	func `absolute destinations retain validated URL payloads and support non-HTTP schemes`() throws {
		let absolute = try AbsoluteURL(validating: #URL("mailto:hello@example.com"))
		let destination = LinkDestination.url(absolute)
		#expect(destination.description == "mailto:hello@example.com")
		#expect(destination.absoluteURL(site: site, page: .root) == absolute.value)
		#expect(RedirectDestination.url(absolute).absoluteURL(site: site) == absolute.value)
		#expect(LinkDestination.url(absolute.value) == destination)
	}

	@Test
	func `code-owned absolute destination conveniences reject relative URLs`() async {
		await #expect(processExitsWith: .failure) {
			_ = LinkDestination.url(URL(string: "relative")!)
		}
		await #expect(processExitsWith: .failure) {
			_ = RedirectDestination.url(URL(string: "relative")!)
		}
	}

	@Test(arguments: [ElementID?.none, ElementID("a&b")])
	func `optional attributes omit absent values and keep present values escaped`(id: ElementID?) {
		let html = input(.type(.email))
			.attributes(optional: id.map { .id($0) })
			.attributes(.required)
			.render()

		#expect(html == (id == nil ? #"<input type="email" required>"# : #"<input type="email" id="a&amp;b" required>"#))
	}

	@Test(arguments: ["", "two ids", "a\tb", "a\nb", "a\rb", "a\u{C}b", " \u{301}"])
	func `element IDs reject empty text and ASCII whitespace`(text: String) {
		#expect(throws: ContentError.self) {
			try ElementID(validating: text)
		}
	}

	@Test(arguments: ["1.2.0", "a&b", "a%20b", "æøå", "a\u{A0}b"])
	func `element IDs preserve valid opaque tokens`(text: String) throws {
		#expect(try ElementID(validating: text) == ElementID(text))
		#expect(ElementID(text).rawValue == text)
	}

	@Test
	func `invalid code-owned element IDs stop the build`() async {
		await #expect(processExitsWith: .failure) {
			_ = ElementID("two ids")
		}
	}

	@Test(arguments: [
		"file:///tmp/site",
		"ftp://example.com",
		"https://user@example.com",
		"https://user:password@example.com",
		"https://example.com/prefix",
		"https://example.com/?query=value",
		"https://example.com/#fragment",
		"https://example.com/?",
		"https://example.com/#",
	])
	func `site origins reject URLs that are not root HTTP origins`(value: String) throws {
		let url = try #require(URL(string: value))
		#expect(throws: ContentError.self) {
			try SiteOrigin(validating: url)
		}
	}

	@Test
	func `site origins normalize root slashes and preserve ports in route URLs`() throws {
		let origin = try SiteOrigin(validating: #URL("https://EXAMPLE.com:8443/"))
		#expect(origin == SiteOrigin(#URL("https://example.com:8443")))
		#expect(RoutePath.root.absoluteURL(site: origin).absoluteString == "https://example.com:8443/")
		#expect(LinkDestination.path(#path("/apps"), query: [URLQueryItem(name: "name", value: "a+b")], fragment: "details").absoluteURL(site: origin, page: .root).absoluteString == "https://example.com:8443/apps?name=a%2Bb#details")
	}

	@Test
	func `typed element IDs retain their values in labels ARIA references popovers and JSON scripts`() {
		let control = ElementID("email")
		let hint = ElementID("email-hint")
		let error = ElementID("email-error")
		let popover = ElementID("details")
		let suggestions = ElementID("email&suggestions")
		let labelHTML = label(.for(control)) {
			"Email"
		}.render()
		let buttonHTML = button(.popoverTarget(popover)) {
			"Details"
		}.render()
		let escapedLabelHTML = label(.for(ElementID("a&b"))) {
			"Label"
		}.render()

		#expect(labelHTML == #"<label for="email">Email</label>"#)
		#expect(input(.id(control), .list(id: suggestions), .ariaDescribedBy(hint, error), .ariaLabelledBy(hint, error), .ariaControls(popover, suggestions)).render() == #"<input id="email" list="email&amp;suggestions" aria-describedby="email-hint email-error" aria-labelledby="email-hint email-error" aria-controls="details email&amp;suggestions">"#)
		#expect(buttonHTML == #"<button popovertarget="details">Details</button>"#)
		#expect(escapedLabelHTML == #"<label for="a&amp;b">Label</label>"#)
		#expect(LinkDestination.fragment(control).description == "#email")
		#expect(JSONScript(id: ElementID("data"), ["value": 1]).render() == #"<script type="application/json" id="data">{"value":1}</script>"#)
		#expect("#\(control)" == "#email")
	}

	@Test(.temporaryDirectory)
	func `a JPEG XL copy of an image is made once and then read from the cache`() async throws {
		let directory = try URL.temporaryDirectory()
		let image = directory.appending(path: "image.png")
		let context = try #require(CGContext(
			data: nil,
			width: 256,
			height: 256,
			bitsPerComponent: 8,
			bytesPerRow: 0,
			space: CGColorSpace(name: CGColorSpace.sRGB)!,
			bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
		))

		// Stripes, so the image has some detail.
		for row in 0..<256 {
			context.setFillColor(
				red: Double(row) / 255,
				green: 0.5,
				blue: 1 - Double(row) / 255,
				alpha: 1
			)
			context.fill(
				CGRect(
					x: 0,
					y: row,
					width: 256,
					height: 1
				)
			)
		}

		let destination = try #require(CGImageDestinationCreateWithURL(
			image as CFURL,
			UTType.png.identifier as CFString,
			1,
			nil
		))
		CGImageDestinationAddImage(destination, try #require(context.makeImage()), nil)
		#expect(CGImageDestinationFinalize(destination))

		let cache = directory.appending(path: "cache")
		let copy = try #require(try await image.jpegXLVersion(cacheDirectory: cache))
		let signature = try Data(contentsOf: copy).prefix(2)

		// A JPEG XL codestream starts with `FF 0A`, and the container with a box of 12 bytes.
		#expect(signature == Data([0xFF, 0x0A]) || signature == Data([0x00, 0x00]))
		#expect(try copy.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? .max < image.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
		#expect(try await image.jpegXLVersion(cacheDirectory: cache) == copy)
		#expect(cache.files.map(\.lastPathComponent) == [copy.lastPathComponent])
	}

	@Test(.temporaryDirectory)
	func `an image with the extension of the other format is an error before the JPEG XL conversion`() async throws {
		let directory = try URL.temporaryDirectory()
		let image = directory.appending(path: "icon.png")
		try Data([0xFF, 0xD8, 0xFF, 0xE0]).write(to: image)

		let error = try await #require(throws: ContentError.self) {
			try await image.jpegXLVersion(cacheDirectory: directory.appending(path: "cache"))
		}

		#expect(error.reason == "The image is a JPEG, but its extension is `.png`. Export it again as a PNG, or rename it to `icon.jpg` where the page allows a JPEG.")
	}

	@Test(.temporaryDirectory)
	func `a failed JPEG XL conversion leaves no cached image or success marker`() async throws {
		let directory = try URL.temporaryDirectory(files: ["image.png": "This is not a PNG image."])
		let cache = directory.appending(path: "cache")

		await #expect(throws: ContentError.self) {
			try await directory.appending(path: "image.png").jpegXLVersion(cacheDirectory: cache)
		}

		#expect(cache.files.isEmpty)
	}

	@Test
	func `route paths drop extra slashes, and compare and append whole components`() throws {
		#expect(RoutePath("/apps/") == #path("/apps"))
		// All trailing slashes, as a path with one left, like `/old/`, writes a hidden file, `old/.html`.
		#expect(RoutePath("/old//") == #path("/old"))

		// Repeated slashes inside, as `/blog//post` writes the same file as `/blog/post`, and `//example.com` in a link goes to another host.
		#expect(RoutePath("/blog//post") == #path("/blog/post"))
		#expect(try RoutePath(validating: "//example.com") == #path("/example.com"))
		#expect(RoutePath("//") == .root)
		#expect(Route.redirect(RoutePath("/old//"), to: .root).outputFile == "old.html")
		#expect(RoutePath("/blog/post").starts(with: #path("/blog")))
		#expect(RoutePath("/blog").starts(with: #path("/blog")))
		#expect(!RoutePath("/blogroll").starts(with: #path("/blog")))
		#expect(RoutePath("/apps").starts(with: .root))
		#expect(RoutePath.root.appending("blog").appending("post") == #path("/blog/post"))
		#expect(RoutePath.root.appending(path: "blog/post") == #path("/blog/post"))
		#expect(RoutePath("/blog").appending(path: "/post//images/") == #path("/blog/post/images"))
		#expect(RoutePath("/blog").appending(path: "") == #path("/blog"))
		#expect(RoutePath.root.appending(path: "/") == .root)
	}

	@Test
	func `the rest of a route path after another path`() {
		#expect(RoutePath("/blog/post/image.png").relative(to: #path("/blog")) == "post/image.png")
		#expect(RoutePath("/dato/icon.png").relative(to: .root) == "dato/icon.png")
		#expect(RoutePath("/blog").relative(to: #path("/blog")) == "")
		#expect(RoutePath.root.relative(to: .root) == "")
		#expect(RoutePath("/blogroll").relative(to: #path("/blog")) == nil)
	}

	@Test
	func `route and output paths treat slash as a separator before combining marks`() throws {
		let name = "\u{301}example.txt"
		let rootFile = try RoutePath(validating: "/\(name)")
		#expect(rootFile.relativePath == name)
		#expect(rootFile.percentEncodedPath == "/%CC%81example.txt")
		#expect(RoutePath.root.appending(name) == rootFile)
		#expect(try LinkDestination(validating: "/\(name)") == .path(rootFile))

		let nested = try RoutePath(validating: "/folder//\(name)/")
		let folder = #path("/folder")
		#expect(nested.description == "/folder/\(name)")
		#expect(nested.parent == folder)
		#expect(nested.starts(with: folder))
		#expect(nested.relative(to: folder) == name)
		#expect(nested.replacingPathExtension("jpg").description == "/folder/\u{301}example.jpg")
		let unicodeParent = try RoutePath(validating: "/café")
		let unicodeChild = try RoutePath(validating: "/cafe\u{301}/\(name)")
		#expect(unicodeChild.relative(to: unicodeParent) == name)

		#expect(throws: ContentError.self) {
			try PublishedFilePath(validating: "/\(name)")
		}
		#expect("/%CC%81example.txt".servedFileCandidates.map(\.description) == [name, "\(name).html", "\(name)/index.html"])
		#expect("/directory\u{600}/".servedFileCandidates.map(\.description) == ["directory\u{600}/index.html"])
	}

	@Test
	func `a route path with another extension changes only its last component`() {
		#expect(RoutePath("/dato/screenshot1.png").replacingPathExtension("jxl") == #path("/dato/screenshot1.jxl"))
		#expect(RoutePath("/v1.0/file").replacingPathExtension("jxl") == #path("/v1.0/file.jxl"))
		#expect(RoutePath("/a.tar.gz").replacingPathExtension("zip") == #path("/a.tar.zip"))
		#expect(RoutePath("/.htaccess").replacingPathExtension("txt") == #path("/.htaccess.txt"))
	}

	@Test(arguments: [
		(Route.page(.root) { "" }, "index.html"),
		(Route.page(#path("/apps")) { "" }, "apps.html"),
		(Route.page(RoutePath("/apps/")) { "" }, "apps.html"),
		(Route.page(#path("/blog/macos-13.1")) { "" }, "blog/macos-13.1.html"),
		(Route.redirect(#path("/v1.0"), to: .root), "v1.0.html"),
		(Route.text(#path("/dato/rss.xml")) { "" }, "dato/rss.xml"),
	])
	func `the route kind decides the output file`(route: Route, outputFile: String) {
		#expect(route.outputFile == PublishedFilePath(outputFile))
	}

	@Test(arguments: ["", "/index.html", "a/", "a//b", ".", "..", "a/../b", "a/./b", "a\0b"])
	func `published file paths reject absolute empty and traversing paths`(path: String) {
		#expect(throws: ContentError.self) {
			try PublishedFilePath(validating: path)
		}
	}

	@Test(arguments: ["index.html", ".nojekyll", "blog/a.b.html", "images/100% ready #1.png", "æøå.txt"])
	func `published file paths preserve relative filenames when resolving their URL`(path: String) throws {
		let file = try PublishedFilePath(validating: path)
		let directory = URL(filePath: "/site")

		#expect(file.description == path)
		#expect(file.fileURL(in: directory).path(percentEncoded: false) == "/site/\(path)")
		#expect(file == PublishedFilePath(path))
	}

	@Test
	func `invalid route paths stop the build`() async {
		await #expect(processExitsWith: .failure) {
			_ = RoutePath("apps")
		}

		await #expect(processExitsWith: .failure) {
			_ = RoutePath.root.appending("a/b")
		}

		await #expect(processExitsWith: .failure) {
			_ = Route.file(.root) { Data() }
		}
	}

	@Test
	func `route paths make absolute URLs`() {
		#expect(RoutePath.root.absoluteURL(site: site).absoluteString == "https://example.com/")
		#expect(RoutePath("/apps").absoluteURL(site: site).absoluteString == "https://example.com/apps")
		#expect(LinkDestination.path(#path("/dato/release-notes"), fragment: "1.2.0").absoluteURL(site: site, page: #path("/other")).absoluteString == "https://example.com/dato/release-notes#1.2.0")
	}

	@Test
	func `link destinations encode their query, also a plus, which forms read as a space`() {
		let destination = LinkDestination.path(.root.appending("feedback"), query: [URLQueryItem(name: "product", value: "A & B+C")], fragment: "form")

		#expect(destination.description == "/feedback?product=A%20%26%20B%2BC#form")
		#expect(destination.absoluteURL(site: site, page: #path("/other")).absoluteString == "https://example.com/feedback?product=A%20%26%20B%2BC#form")
	}

	@Test(arguments: [RoutePath.root, #path("/apps/dato")])
	func `fragment destinations resolve against the current page`(page: RoutePath) {
		let destination = LinkDestination.fragment("some section")
		#expect(destination.absoluteURL(site: site, page: page).absoluteString == "\(page.absoluteURL(site: site).absoluteString)#some%20section")
		#expect(LinkDestination.url(#URL("https://elsewhere.com/post?q=a+b#section")).absoluteURL(site: site, page: page).absoluteString == "https://elsewhere.com/post?q=a+b#section")
	}

	@Test(arguments: [
		("", ""),
		("some section", "some%20section"),
		("100%", "100%25"),
		("literal%20text", "literal%2520text"),
		("æøå", "%C3%A6%C3%B8%C3%A5"),
		("a#b", "a%23b"),
	])
	func `fragment values are decoded text and encode once when serialized`(fragment: String, encoded: String) throws {
		let local = LinkDestination.fragment(fragment)
		let otherPage = LinkDestination.path(#path("/other"), fragment: fragment)

		#expect(local.description == "#\(encoded)")
		#expect(otherPage.description == "/other#\(encoded)")
		#expect(try LinkDestination(validating: local.description) == local)
		#expect(try LinkDestination(validating: otherPage.description) == otherPage)
		#expect(local.absoluteURL(site: site, page: #path("/current")).absoluteString == "https://example.com/current#\(encoded)")
		#expect(otherPage.absoluteURL(site: site, page: .root).absoluteString == "https://example.com/other#\(encoded)")
		#expect(try JSONEncoder().encode(local) == JSONEncoder().encode("#\(encoded)"))
	}

	@Test(arguments: ["literal%20text", "æøå", "a#b"])
	func `serialized typed fragments resolve to the exact element ID`(text: String) async throws {
		let id = try ElementID(validating: text)
		let html = div {
			span(.id(id)) {
				"Section"
			}
			a(.href(.fragment(id))) {
				"Open section"
			}
		}.render()
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test
	func `absent fragments stay distinct from empty fragments`() throws {
		#expect(LinkDestination.fragment("").description == "#")
		#expect(LinkDestination.path(#path("/other"), fragment: "").description == "/other#")
		#expect(LinkDestination.path(#path("/other")).description == "/other")
		#expect(try LinkDestination(validating: "/other#") == .path(#path("/other"), fragment: ""))
		#expect(try LinkDestination(validating: "#") == .fragment(""))
	}

	@Test
	func `file paths encode their punctuation independently of query and fragment values`() {
		let path = RoutePath("/shots/a#b?.png")
		let destination = LinkDestination.path(path, query: [URLQueryItem(name: "q", value: "A+B")], fragment: "section name")

		#expect(destination.description == "/shots/a%23b%3F.png?q=A%2BB#section%20name")
		#expect(destination.absoluteURL(site: site, page: .root).absoluteString == "https://example.com/shots/a%23b%3F.png?q=A%2BB#section%20name")
	}

	@Test(arguments: [
		("/", "/"),
		("/a b.png", "/a%20b.png"),
		("/100%.png", "/100%25.png"),
		("/literal%20text.png", "/literal%2520text.png"),
		("/æøå.png", "/%C3%A6%C3%B8%C3%A5.png"),
		("/a#b?.png", "/a%23b%3F.png"),
	])
	func `file paths serialize consistently in links images redirects and absolute URLs`(text: String, encoded: String) {
		let path = RoutePath(text)
		let destination = LinkDestination.path(path)

		#expect(path.percentEncodedPath == encoded)
		#expect(destination.description == encoded)
		#expect(ImageSource.path(path).description == encoded)
		#expect(RedirectDestination.path(path).description == encoded)
		#expect(destination.absoluteURL(site: site, page: .root) == path.absoluteURL(site: site))
	}

	@Test
	func `direct route attributes and CSS URLs encode file names`() {
		let path = RoutePath("/shots/a#b?.png")
		let encoded = "/shots/a%23b%3F.png"
		let link = a(.href(path)) {
			"Image"
		}.render()
		let movie = video(.poster(path)) {
		}.render()

		#expect(link == "<a href=\"\(encoded)\">Image</a>")
		#expect(img(.src(path)).render() == "<img src=\"\(encoded)\">")
		#expect(source(.srcset(path)).render() == "<source srcset=\"\(encoded)\">")
		#expect(movie == "<video poster=\"\(encoded)\"></video>")
		#expect(CSSImage.url(path).description == "url(\"\(encoded)\")")
		#expect(CSSValue.url(path).description == "url(\"\(encoded)\")")
	}

	@Test
	func `encoded file links and image sources resolve to the original published file`() async {
		let path = RoutePath("/shots/a#b?.png")
		let html = div {
			a(.href(.path(path))) {
				"Open image"
			}
			img(.src(.path(path)), .alt("Example"))
		}.render()
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(
			routeFiles: ["index.html": Data(html.utf8)],
			publicFiles: [PublishedAsset(path: path, source: URL(filePath: "/public/shots/a#b?.png"))]
		)

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test
	func `link delimiters stay separate from a following combining mark`() throws {
		let mark = "\u{301}"
		let query = [URLQueryItem(name: "\(mark)key", value: "value")]

		#expect(try LinkDestination(validating: "#\(mark)heading") == .fragment("\(mark)heading"))
		#expect(try LinkDestination(validating: "/sample#\(mark)heading") == .path(#path("/sample"), fragment: "\(mark)heading"))
		#expect(try LinkDestination(validating: "/sample?\(mark)key=value") == .path(#path("/sample"), query: query))

		for delimiter in ["?", "#", "%", " "] {
			#expect(throws: ContentError.self) {
				try RoutePath(validating: "/sample\(delimiter)\(mark)path")
			}
		}
	}

	@Test
	func `redirect destinations retain their site paths and encoded queries`() {
		let destination = RedirectDestination.path(#path("/feedback"), query: [URLQueryItem(name: "product", value: "A & B+C")])
		#expect(destination.absoluteURL(site: site).absoluteString == "https://example.com/feedback?product=A%20%26%20B%2BC")
	}

	@Test
	func `a path from content keeps its query and fragment out of the route path`() throws {
		#expect(try LinkDestination(validating: "/apps/faq#refund") == .path(#path("/apps/faq"), fragment: "refund"))
		#expect(try LinkDestination(validating: "/feedback?product=Dato") == .path(#path("/feedback"), query: [URLQueryItem(name: "product", value: "Dato")]))
		#expect(try LinkDestination(validating: "#faq") == .fragment("faq"))
		#expect(try LinkDestination(validating: "/a#a%20b").description == "/a#a%20b")
		#expect(try LinkDestination(validating: "mailto:a@example.com") == .url(#URL("mailto:a@example.com")))
		#expect(throws: ContentError.self) {
			try LinkDestination(validating: "apps/faq")
		}
	}

	@Test(.temporaryDirectory)
	func `publishes routes, assets, redirects, and the sitemap`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": "User-agent: *"])
		let output = project.root.appending(path: "dist")

		let image = #URL("https://example.com/a.png")

		try await Publisher(site: site, project: project, output: output).publish(
			[
				.page(#path("/")) { "<a href=\"/about\">About</a>" },
				.page(#path("/about"), sitemapEntry: SitemapEntry(images: [AbsoluteURL(image)])) { "<h1 id=\"top\">About</h1>" },
				.page(#path("/hidden"), sitemapEntry: nil) { "Hidden" },
				.text(#path("/feed.xml")) { "<rss/>" },
				.redirect(#path("/old"), to: #path("/about")),
			]
		)

		#expect(try String(contentsOf: output.appending(path: "about.html"), encoding: .utf8) == "<h1 id=\"top\">About</h1>")
		#expect(output.appending(path: "robots.txt").exists)
		#expect(try String(contentsOf: output.appending(path: "old.html"), encoding: .utf8).contains(#"<link rel="canonical" href="https://example.com/about">"#))

		let sitemap = try String(contentsOf: output.appending(path: "sitemap-0.xml"), encoding: .utf8)
		#expect(sitemap.contains("<url><loc>https://example.com/</loc></url><url><loc>https://example.com/about</loc><image:image><image:loc>https://example.com/a.png</image:loc></image:image></url></urlset>"))
	}

	@Test
	func `a link from content cannot go to another host, and a plus in its query stays a plus`() throws {
		// `//example.com` is a link to another host, not a path of the site.
		#expect(throws: ContentError.self) {
			try LinkDestination(validating: "//example.com/a")
		}

		#expect(throws: ContentError.self) {
			try LinkDestination(validating: "example.com")
		}

		#expect(throws: ContentError.self) {
			try RoutePath(validating: "apps")
		}

		#expect(try LinkDestination(validating: "/feedback?product=A+B").description == "/feedback?product=A%2BB")
	}

	@Test
	func `links and paths encode as the text of an href, for scripts`() throws {
		let data = try JSONEncoder().encode(["link": LinkDestination.path(#path("/apps/faq"), fragment: "refund"), "fragment": .fragment("top")])
		#expect(try JSONDecoder().decode([String: String].self, from: data) == ["link": "/apps/faq#refund", "fragment": "#top"])
		#expect(try JSONDecoder().decode([String].self, from: JSONEncoder().encode([RoutePath("/apps/")])) == ["/apps"])
	}

	@Test(.temporaryDirectory)
	func `a redirect page escapes its destination, and search engines do not index it`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let destination = RedirectDestination.path(#path("/feedback"), query: [URLQueryItem(name: "product", value: "A"), URLQueryItem(name: "referrer", value: "B")])

		try await Publisher(site: site, project: project, output: output).publish([
			.page(#path("/feedback")) { "" },
			// A path with a query, passed to the redirect factory, for the escaping.
			Route.redirect(#path("/old"), to: destination),
			.redirect(#path("/elsewhere"), to: #URL("https://elsewhere.com/a?b=1&c=2")),
		])

		let html = try String(contentsOf: output.appending(path: "old.html"), encoding: .utf8)
		#expect(html.contains(#"<meta name="robots" content="noindex">"#))
		#expect(html.contains(#"<meta http-equiv="refresh" content="0; url=/feedback?product=A&amp;referrer=B">"#))
		#expect(html.contains(#"<link rel="canonical" href="https://example.com/feedback?product=A&amp;referrer=B">"#))
		#expect(html.contains(#"<a href="/feedback?product=A&amp;referrer=B">"#))
		#expect(!html.contains("&referrer"))

		let external = try String(contentsOf: output.appending(path: "elsewhere.html"), encoding: .utf8)
		#expect(external.contains(#"<link rel="canonical" href="https://elsewhere.com/a?b=1&amp;c=2">"#))
		#expect(external.contains(#"content="0; url=https://elsewhere.com/a?b=1&amp;c=2""#))
	}

	@Test(.temporaryDirectory)
	func `the sitemap has the day of the last change in UTC, and its index points to it`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")

		// The next day in time zones east of UTC, like in Norway.
		let lastModified = try Date("2024-06-05T23:30:00Z", strategy: .iso8601)

		try await Publisher(site: site, project: project, output: output).publish(
			[
				.page(#path("/b"), sitemapEntry: SitemapEntry(lastModified: SOML.Date(lastModified))) { "" },
				.page(#path("/a")) { "" },
			]
		)

		let sitemap = try String(contentsOf: output.appending(path: "sitemap-0.xml"), encoding: .utf8)
		#expect(sitemap.contains("<url><loc>https://example.com/a</loc></url><url><loc>https://example.com/b</loc><lastmod>2024-06-05</lastmod></url>"))

		let index = try String(contentsOf: output.appending(path: "sitemap-index.xml"), encoding: .utf8)
		#expect(index.contains("<sitemap><loc>https://example.com/sitemap-0.xml</loc></sitemap>"))
	}

	@Test(.temporaryDirectory)
	func `the published video sitemap keeps text and drops controls forbidden by XML`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let video = SitemapEntry.Video(
			title: "New\u{B} & familiar features",
			description: "Short\u{1F} demo: <today>\u{FFFE}",
			thumbnail: AbsoluteURL(#URL("https://example.com/poster.jpg")),
			content: AbsoluteURL(#URL("https://example.com/demo.mp4"))
		)
		let routes: [Route] = [.page(#path("/app"), sitemapEntry: SitemapEntry(videos: [video])) { "" }]
		try await Publisher(site: site, project: project, output: output).publish(routes)
		let sitemap = try String(contentsOf: output.appending(path: "sitemap-0.xml"), encoding: .utf8)
		let document = try XMLDocument(xmlString: sitemap)

		#expect(try Sitemap.pagePaths(inXML: sitemap) == [#path("/app")])
		#expect(try document.nodes(forXPath: "//*[local-name()='title']").first?.stringValue == "New & familiar features")
		#expect(try document.nodes(forXPath: "//*[local-name()='description']").first?.stringValue == "Short demo: <today>")
	}

	@Test
	func `sitemap page paths include the root and decoded names but exclude images`() throws {
		let xml = """
		<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">
			<url><loc>https://example.com</loc></url>
			<url><loc>https://example.com/caf%C3%A9</loc><image:image><image:loc>https://example.com/photo.jpg</image:loc></image:image></url>
		</urlset>
		"""

		#expect(try Sitemap.pagePaths(inXML: xml) == [.root, RoutePath("/café")])
	}

	@Test
	func `sitemap parsing rejects malformed XML and unrelated documents`() {
		for xml in ["<urlset>", "<html>Gateway Error</html>", "<urlset xmlns=\"https://example.com/unrelated\"/>"] {
			#expect(throws: ContentError.self) {
				try Sitemap.pagePaths(inXML: xml)
			}
		}
	}

	@Test(arguments: ["<urlset/>", "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\"/>"])
	func `an empty sitemap is valid`(xml: String) throws {
		#expect(try Sitemap.pagePaths(inXML: xml).isEmpty)
	}

	@Test
	func `a sitemap without a namespace lists its pages`() throws {
		let xml = "<urlset><url><loc>https://example.com/page</loc></url></urlset>"
		#expect(try Sitemap.pagePaths(inXML: xml) == [#path("/page")])
	}

	@Test
	func `sitemap namespaces keep page locations separate from image locations`() throws {
		let xml = """
		<s:urlset xmlns:s="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">
			<s:url><s:loc>https://example.com/page</s:loc><image:image><image:loc>https://example.com/image.png</image:loc></image:image></s:url>
		</s:urlset>
		"""
		#expect(try Sitemap.pagePaths(inXML: xml) == [#path("/page")])
	}

	@Test(arguments: ["<urlset><url/></urlset>", "<urlset><url><loc>/relative</loc></url></urlset>", "<urlset><url><loc>mailto:someone@example.com</loc></url></urlset>", "<urlset><url><loc>https:/no-host</loc></url></urlset>"])
	func `a sitemap page requires an absolute location`(xml: String) {
		#expect(throws: ContentError.self) {
			try Sitemap.pagePaths(inXML: xml)
		}
	}

	@Test(.temporaryDirectory)
	func `sitemap parsing never loads external entities`() throws {
		let directory = try URL.temporaryDirectory(files: ["location.txt": "https://example.com/secret"])
		let externalURL = directory.appending(path: "location.txt").absoluteString
		let xml = """
		<!DOCTYPE urlset [<!ENTITY external SYSTEM "\(externalURL)">]>
		<urlset><url><loc>&external;</loc></url></urlset>
		"""
		#expect(throws: ContentError.self) {
			try Sitemap.pagePaths(inXML: xml)
		}
	}

	@Test
	func `bytes become lowercase hexadecimal digits`() {
		#expect([0, 10, 255].hexString == "000aff")
		#expect([UInt8]().hexString == "")
	}

	@Test
	func `typewriter punctuation becomes typographic`() {
		#expect(#"She said "it's fine" ('really')."#.typographicPunctuation == "She said “it’s fine” (‘really’).")
		#expect(#""Great app""#.typographicPunctuation == "“Great app”")
		#expect(#""'Nested'" quotes"#.typographicPunctuation == "“‘Nested’” quotes")
		#expect("Typographic “quotes” stay".typographicPunctuation == "Typographic “quotes” stay")
		// A dash opens a quote, like a space.
		#expect(#"Simple—"really" simple"#.typographicPunctuation == "Simple—“really” simple")
		// A hyphen with a space on both sides is a dash, but a hyphen in a word stays.
		#expect("Simple to use - exactly as expected -- pre-select works...".typographicPunctuation == "Simple to use – exactly as expected – pre-select works…")
	}

	/**
	The class names of element styles and the order of seeded shuffles come from the hash, so a different hash in another process would change the output of every build.
	*/
	@Test
	func `the stable hash is FNV-1a`() {
		#expect("".stableHash == 0xCBF2_9CE4_8422_2325)
		#expect("a".stableHash == 0xAF63_DC4C_8601_EC8C)
		#expect("foobar".stableHash == 0x8594_4171_F739_67E8)
	}

	@Test(.temporaryDirectory)
	func `publishing again only writes changes and removes stale files`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": "User-agent: *"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)

		try await publisher.publish([.page(#path("/a")) { "A" }, .page(#path("/b/c")) { "C" }])
		let date = try output.appending(path: "a.html").resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
		try await Task.sleep(for: .milliseconds(20))

		try await publisher.publish([.page(#path("/a")) { "A" }])

		#expect(try output.appending(path: "a.html").resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate == date)
		#expect(!output.appending(path: "b/c.html").exists)
		#expect(!output.appending(path: "b").exists)
		#expect(output.appending(path: "robots.txt").isFile)
	}

	@Test(.temporaryDirectory)
	func `a failed render leaves the previous publication intact`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": "Old asset"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		try await publisher.publish([.page(.root) { "Old home" }, .page(#path("/old")) { "Old page" }])

		try Data("New asset".utf8).write(to: project.publicDirectory.appending(path: "robots.txt"))
		let error = try await #require(throws: PublishingError.self) {
			try await publisher.publish([.page(.root) { "New home" }, .page(#path("/broken")) { throw CocoaError(.fileReadCorruptFile) }])
		}

		guard case .renderFailed(#path("/broken"), _) = error else {
			Issue.record("Expected a render error for /broken, got \(error)")
			return
		}

		#expect(try String(contentsOf: output.appending(path: "index.html"), encoding: .utf8) == "Old home")
		#expect(try String(contentsOf: output.appending(path: "old.html"), encoding: .utf8) == "Old page")
		#expect(try String(contentsOf: output.appending(path: "robots.txt"), encoding: .utf8) == "Old asset")
	}

	@Test(.temporaryDirectory)
	func `an asset removed during rendering leaves the previous publication intact`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": "Old asset", "other.txt": "Other old asset"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		try await publisher.publish([.page(.root) { "Old home" }, .page(#path("/old")) { "Old page" }])

		let removedAsset = project.publicDirectory.appending(path: "robots.txt")
		try Data("New content for the other asset".utf8).write(to: project.publicDirectory.appending(path: "other.txt"))
		await #expect(throws: PublishingError.self) {
			try await publisher.publish([
				.page(.root) { "New home" },
				.file(#path("/render.bin")) {
					try removedAsset.removeIfExists()
					return Data([1])
				},
			])
		}

		#expect(!removedAsset.exists)
		#expect(try String(contentsOf: output.appending(path: "index.html"), encoding: .utf8) == "Old home")
		#expect(try String(contentsOf: output.appending(path: "old.html"), encoding: .utf8) == "Old page")
		#expect(try String(contentsOf: output.appending(path: "robots.txt"), encoding: .utf8) == "Old asset")
		#expect(try String(contentsOf: output.appending(path: "other.txt"), encoding: .utf8) == "Other old asset")
	}

	@Test(.temporaryDirectory, arguments: [
		("public/images/asset.png", "images/asset.png"),
		("content/page/asset.png", "page/asset.png"),
	])
	func `a broken source asset link stops publishing and keeps the previous output`(sourcePath: String, publishedPath: String) async throws {
		let root = try URL.temporaryDirectory(files: ["content/page/index.md": "Old page", "public/images/.keep": "", "shared/asset.png": "Old asset"])
		let project = Project(root: root)
		let output = root.appending(path: "dist")
		let target = root.appending(path: "shared/asset.png")
		let link = root.appending(path: sourcePath)
		try FileManager().createSymbolicLink(at: link, withDestinationURL: target)
		let publisher = Publisher(site: site, project: project, output: output)
		let source = Route.Source.page(file: root.appending(path: "content/page/index.md"))
		try await publisher.publish([Route.page(#path("/page")) { "Old page" }.source(source)])
		#expect(try String(contentsOf: output.appending(path: publishedPath), encoding: .utf8) == "Old asset")

		try target.removeIfExists()
		let error = try await #require(throws: PublishingError.self) {
			try await publisher.publish([Route.page(#path("/page")) { "New page" }.source(source)])
		}
		guard case .fileSystem = error else {
			Issue.record("Expected a source asset file error, got \(error)")
			return
		}

		#expect(try String(contentsOf: output.appending(path: publishedPath), encoding: .utf8) == "Old asset")
		#expect(try String(contentsOf: output.appending(path: "page.html"), encoding: .utf8) == "Old page")
	}

	@Test(.temporaryDirectory)
	func `a cancelled render cannot publish its completed result`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		try await publisher.publish([.page(.root) { "Old home" }])

		let started = AsyncStream<Void>.makeStream()
		let gate = AsyncStream<Void>.makeStream()
		let task = Task {
			defer { started.continuation.finish() }
			return try await publisher.publish([
				.page(.root) { "New home" },
				.file(#path("/render.bin")) {
					started.continuation.yield(())
					for await _ in gate.stream {}
					return Data([1])
				},
			])
		}

		var starts = started.stream.makeAsyncIterator()
		try #require(await starts.next() != nil)
		task.cancel()
		gate.continuation.finish()
		let error = try await #require(throws: PublishingError.self) {
			try await task.value
		}

		guard case .cancelled = error else {
			Issue.record("Expected a cancellation, got \(error)")
			return
		}

		#expect(try String(contentsOf: output.appending(path: "index.html"), encoding: .utf8) == "Old home")
		#expect(!output.appending(path: "render.bin").exists)
	}

	@Test(.temporaryDirectory)
	func `publishing checks that the output is still safe after rendering`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let unrelatedFile = output.appending(path: "notes.txt")
		try output.createDirectory()

		let publisher = Publisher(site: site, project: project, output: output)
		let error = try await #require(throws: PublishingError.self) {
			try await publisher.publish([.file(#path("/render.bin")) {
				try Data("Keep this file".utf8).write(to: unrelatedFile)
				return Data([1])
			}])
		}

		guard case .notSiteOutput = error else {
			Issue.record("Expected an unsafe output error, got \(error)")
			return
		}

		#expect(try String(contentsOf: unrelatedFile, encoding: .utf8) == "Keep this file")
		#expect(!output.appending(path: "render.bin").exists)
	}

	@Test(.temporaryDirectory)
	func `missing directories are errors`() async throws {
		let project = Project(root: try URL.temporaryDirectory())

		let publishingError = try await #require(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([])
		}

		guard case .fileSystem(let error) = publishingError else {
			Issue.record("Expected a file system error, got \(publishingError)")
			return
		}

		#expect((error as? CocoaError)?.code == .fileReadNoSuchFile)
		#expect(publishingError.description.contains(project.publicDirectory.lastPathComponent))
	}

	@Test(.temporaryDirectory)
	func `publishing returns the content of the file of each route, without the public files`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let published = try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([.page(#path("/a")) { "A" }])

		#expect(published.routeFiles["a.html"] == Data("A".utf8))
		#expect(published.routeFiles["robots.txt"] == nil)
		#expect(published.files.isSuperset(of: ["a.html", "robots.txt"]))
	}

	@Test(.temporaryDirectory)
	func `link validation uses the published snapshot after the output changes`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		let routes: [Route] = [
			.page(.root) { #"<a href="/about#present">Present</a><a href="/about#missing">Missing</a><a href="/robots.txt">Robots</a>"# },
			.page(#path("/about")) { #"<h1 id="present">About</h1>"# },
		]
		let published = try await publisher.publish(routes)

		// A later build removes the original target page and changes the HTML of the referring page.
		try await publisher.publish([.page(.root) { "New build" }])

		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: routes, published: published)
		#expect(brokenLinks.map(\.description) == ["/: /about#missing (missing fragment)"])
	}

	@Test(.temporaryDirectory)
	func `served files resolve like GitHub Pages and stay inside the directory`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		try await Publisher(site: site, project: project, output: output).publish([.page(#path("/")) { "" }, .page(#path("/blog")) { "" }, .page(#path("/blog/post")) { "" }])
		try Data().write(to: project.root.appending(path: "dist.html"))

		#expect(output.servedFile(forPath: "/")?.lastPathComponent == "index.html")
		#expect(output.servedFile(forPath: "/blog")?.lastPathComponent == "blog.html")
		#expect(output.servedFile(forPath: "/blog/post")?.lastPathComponent == "post.html")
		#expect(output.servedFile(forPath: "/robots.txt")?.lastPathComponent == "robots.txt")
		#expect(output.servedFile(forPath: "/blog/") == nil)
		#expect(output.servedFile(forPath: "/../dist.html") == nil)
		#expect(output.servedFile(forPath: "/%2e%2e/dist.html") == nil)
		#expect("/apps".servedFileCandidates == ["apps", "apps.html", "apps/index.html"])
		#expect("/blog/".servedFileCandidates == ["blog/index.html"])
		#expect("/".servedFileCandidates == ["index.html"])
	}

	@Test(.temporaryDirectory)
	func `refuses an output directory that would delete the project`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])

		for output in [project.root, project.root.deletingLastPathComponent(), project.publicDirectory.appending(path: "dist")] {
			await #expect(throws: PublishingError.self) {
				try await Publisher(site: site, project: project, output: output).publish([])
			}
		}

		#expect(project.publicDirectory.appending(path: "robots.txt").exists)
	}

	/**
	The default disk of macOS ignores case, so the project root in other case is the same directory.
	*/
	@Test(.temporaryDirectory)
	func `refuses the project as the output directory in other case`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = URL(filePath: project.root.path(percentEncoded: false).uppercased(), directoryHint: .isDirectory)
		try #require(output.isDirectory)

		await #expect(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: output).publish([.page(#path("/a")) { "A" }])
		}

		#expect(project.publicDirectory.appending(path: "robots.txt").exists)
	}

	@Test(.temporaryDirectory)
	func `refuses a symlink to the project as the output directory`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let link = try URL.temporaryDirectory().appending(path: "site-link")
		try FileManager.default.createSymbolicLink(at: link, withDestinationURL: project.root)

		await #expect(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: URL(filePath: link.path(percentEncoded: false), directoryHint: .isDirectory)).publish([.page(#path("/a")) { "A" }])
		}

		#expect(!project.root.appending(path: "a.html").exists)
	}

	/**
	HTML writes `&` as `&amp;` in attributes, so a link to a file with `&` in its name has `&amp;` in its `href`.
	*/
	@Test(.temporaryDirectory)
	func `a link with an escaped ampersand in its path is not broken`() async throws {
		let project = try makeProject(publicFiles: ["files/a&b.pdf": ""])
		let output = project.root.appending(path: "dist")
		let routes: [Route] = [.page(.root) { #"<a href="/files/a&amp;b.pdf">PDF</a>"# }]
		let published = try await Publisher(site: site, project: project, output: output).publish(routes)

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test
	func `link checks decode numeric HTML references exactly once`() async {
		let html = ##"<div id='fish&#x2d;finder'></div><div id='&amp;#45;'></div><a href='#fish&#45;finder'>Find</a><a href='#%26%2345%3B'>Literal reference</a>"##
		let route = Route.page(.root) { html }
		let published = PublishedSite(routeFiles: [route.outputFile: Data(html.utf8)], publicFiles: [])

		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: [route], published: published)
		#expect(brokenLinks.isEmpty)
	}

	/**
	An `id` is literal text, so `a%20b` is the ID itself. Only the fragment of a link is percent-decoded, so `#a%2520b` links to it.
	*/
	@Test(.temporaryDirectory)
	func `an ID with a percent sign is compared as written`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let routes: [Route] = [.page(.root) { ##"<label for="a%20b">A</label><input id="a%20b"> <a href="#a%2520b">Field</a>"## }]
		let published = try await Publisher(site: site, project: project, output: output).publish(routes)

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test(arguments: [
		(id: "a:~:b", expectedBroken: false),
		(id: "a", expectedBroken: true),
	])
	func `an encoded fragment directive delimiter is compared as part of the literal ID`(id: String, expectedBroken: Bool) async {
		let html = ##"<p id="\##(id)">Target</p><a href="#a%3A~%3Ab">Target</a>"##
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(brokenLinks.isEmpty == !expectedBroken)
	}

	/**
	Only the directories of the path are resolved, as resolving the symlink itself gives the path of its target, which can be outside the public directory.
	*/
	@Test(.temporaryDirectory)
	func `a symlinked public file keeps its path`() throws {
		let outside = try URL.temporaryDirectory(files: ["font.woff2": "font"])
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let fonts = project.publicDirectory.appending(path: "fonts")
		try fonts.createDirectory()
		try FileManager.default.createSymbolicLink(at: fonts.appending(path: "font.woff2"), withDestinationURL: outside.appending(path: "font.woff2"))

		#expect(try project.publicFiles().map(\.path).contains(#path("/fonts/font.woff2")))
	}

	/**
	A browser scrolls to the top for `#top` when no element has that ID, like the empty fragment.
	*/
	@Test(.temporaryDirectory)
	func `a link to the top fragment is not broken`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let routes: [Route] = [.page(.root) { ##"<a href="#top">Top</a> <a href="/#TOP">Top</a>"## }]
		let published = try await Publisher(site: site, project: project, output: output).publish(routes)

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	/**
	The target is published, as a copy of the link itself would not resolve from the output directory.
	*/
	@Test(.temporaryDirectory)
	func `a public file that is a relative symlink is published as its target`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let shared = project.root.appending(path: "shared")
		try shared.createDirectory()
		try Data("font".utf8).write(to: shared.appending(path: "font.woff2"))
		try FileManager.default.createSymbolicLink(atPath: project.publicDirectory.appending(path: "font.woff2").path(percentEncoded: false), withDestinationPath: "../shared/font.woff2")
		let output = try URL.temporaryDirectory().appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)

		try await publisher.publish([])
		#expect(try String(contentsOf: output.appending(path: "font.woff2"), encoding: .utf8) == "font")
		await #expect(throws: Never.self) {
			try await publisher.publish([])
		}
	}

	/**
	A broken symbolic link from an earlier build is replaced or removed, so the output has exactly the published files.
	*/
	@Test(.temporaryDirectory)
	func `broken symbolic links in the output are replaced and removed`() async throws {
		let project = try makeProject(publicFiles: ["font.woff2": "font"])
		let output = try URL.temporaryDirectory().appending(path: "dist")
		try output.createDirectory()
		try FileManager.default.createSymbolicLink(atPath: output.appending(path: "font.woff2").path(percentEncoded: false), withDestinationPath: "missing.woff2")
		try FileManager.default.createSymbolicLink(atPath: output.appending(path: "old.txt").path(percentEncoded: false), withDestinationPath: "missing.txt")

		try await Publisher(site: site, project: project, output: output).publish([])
		#expect(try String(contentsOf: output.appending(path: "font.woff2"), encoding: .utf8) == "font")
		#expect((try? FileManager.default.destinationOfSymbolicLink(atPath: output.appending(path: "old.txt").path(percentEncoded: false))) == nil)
	}

	/**
	The file is published at the place of the link, so a link to it in the page resolves to that place.
	*/
	@Test(.temporaryDirectory)
	func `a symlinked page bundle file has the public path of the link`() throws {
		let outside = try URL.temporaryDirectory(files: ["icon.png": "icon"])
		let project = try Project(root: URL.temporaryDirectory(files: ["content/apps/dato/index.md": "Text.", "public/robots.txt": ""]))
		let link = project.contentDirectory.appending(path: "apps/dato/icon.png")
		try FileManager.default.createSymbolicLink(at: link, withDestinationURL: outside.appending(path: "icon.png"))

		#expect(try project.publicFiles().map(\.path).contains(#path("/apps/dato/icon.png")))
		#expect(project.publicPath(ofContentFile: link) == #path("/apps/dato/icon.png"))
	}

	@Test(.temporaryDirectory, arguments: ["notes.txt", "\u{301}notes.txt"])
	func `an output file cannot also contain another file`(filename: String) async throws {
		let project = try makeProject(publicFiles: ["Releases": "Public file"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		try await publisher.publish([.page(#path("/old")) { "Keep the old page" }])

		let path = RoutePath("/releases/\(filename)")
		let error = try await #require(throws: PublishingError.self) {
			try await publisher.publish([.text(path) { "Release notes" }])
		}

		#expect(error.description.contains("public/Releases"))
		#expect(error.description.contains(path.description))
		#expect(try String(contentsOf: output.appending(path: "old.html"), encoding: .utf8) == "Keep the old page")
	}

	@Test(.temporaryDirectory)
	func `rejects routes that write the same file`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let publisher = Publisher(site: site, project: project, output: project.root.appending(path: "dist"))

		await #expect(throws: PublishingError.self) {
			try await publisher.publish([.page(#path("/a")) { "" }, .text(#path("/a.html")) { "" }])
		}

		await #expect(throws: PublishingError.self) {
			try await publisher.publish([.text(#path("/robots.txt")) { "" }])
		}
	}

	@Test(.temporaryDirectory)
	func `finds broken links and fragments`() async throws {
		let project = try makeProject(publicFiles: ["image.png": ""])
		let output = project.root.appending(path: "dist")

		let routes: [Route] = [
			.page(#path("/")) {
				#"<a href="/about">Fine</a> <a href="/about#top">Fine</a> <img src="/image.png"> <a href="https://example.com/about">Fine</a> <a href="https://elsewhere.com/missing">External</a> <a href="/missing">Broken</a> <a href="/about#missing">Broken</a> <a href="/about/">Broken</a> <div data-id="missing"></div>"#
			},
			.page(#path("/about")) { ##"<h1 id="top">About</h1> <a href="#top">Fine</a> <a href="#nope">Broken</a> <p id="top">Duplicate</p> <meta property="og:image" content="https://example.com/missing.png">"## },
		]

		let published = try await Publisher(site: site, project: project, output: output).publish(routes)
		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(brokenLinks.map(\.description) == [
			"/: /about#missing (missing fragment)",
			"/: /about/ (did you mean /about?)",
			"/: /missing",
			"/about: #nope (missing fragment)",
			"/about: #top (duplicate ID)",
			"/about: https://example.com/missing.png",
		])
	}

	@Test
	func `ID references preserve nonbreaking spaces within a valid element ID`() async throws {
		let identifier = try ElementID(validating: "a\u{A0}b")
		let description = ElementID("description")
		let html = div {
			span(.id(identifier)) {
				"Title"
			}
			span(.id(description)) {
				"Description"
			}
			button(.ariaLabelledBy(identifier), .ariaDescribedBy(identifier, description)) {
				"Action"
			}
		}.render()
		let routes = [Route.page(.root) {
			html
		}]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test(arguments: ["\t", "\n", "\r", "\u{C}"])
	func `ID references split on ASCII whitespace`(separator: String) async {
		let html = #"<div><span id="a"></span><span id="b"></span><button aria-describedby="a\#(separator)b">Action</button></div>"#
		let routes = [Route.page(.root) {
			html
		}]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		#expect(await LinkValidator(site: site).brokenLinks(in: routes, published: published).isEmpty)
	}

	@Test(.temporaryDirectory)
	func `finds references to IDs that are not on the page`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")

		let routes: [Route] = [
			.page(#path("/")) {
				#"<dialog aria-labelledby="title" aria-describedby="text missing-text"><h2 id="title">Title</h2><p id="text">Text</p></dialog> <label for="name">Name</label> <input id="name" list="missing-list"> <button popovertarget="menu">Menu</button> <span aria-label="Fine" data-for="ignored"></span>"#
			},
		]

		let published = try await Publisher(site: site, project: project, output: output).publish(routes)
		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(brokenLinks.map(\.description) == [
			#"/: aria-describedby="missing-text" (missing ID)"#,
			#"/: list="missing-list" (missing ID)"#,
			#"/: popovertarget="menu" (missing ID)"#,
		])
	}

	/**
	The quotes of text are not escaped, so an HTML code sample has text that looks like attributes.
	*/
	@Test(.temporaryDirectory)
	func `the text of code blocks is not checked, but the attributes of the code block are`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")

		let routes: [Route] = [
			.page(#path("/")) {
				##"<!-- <pre> --> <a href="/dangling">Broken</a> <pre title='Code with > and href="/just-text"' id="sample" tabindex="0"><code>&lt;a href="/missing"&gt;&lt;p id="sample" aria-labelledby="nope"&gt;</code></pre> <a href="#sample">Fine</a> <pre aria-labelledby="missing-label">Text</pre>"##
			},
		]

		let published = try await Publisher(site: site, project: project, output: output).publish(routes)
		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(brokenLinks.map(\.description) == [
			"/: /dangling",
			#"/: aria-labelledby="missing-label" (missing ID)"#,
		])
	}

	@Test(.temporaryDirectory)
	func `the files of page bundles are published at their path in the content directory`() async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/robots.txt": "",
					"content/apps/dato/index.md": "Dato",
					"content/apps/dato/icon.png": "icon",
					"content/apps/dato/notes.md": "",
					"content/spelling.txt": "",
				]
			)
		)
		let output = project.root.appending(path: "dist")

		let route = Route.page(#path("/apps/dato")) { "" }
			.source(.page(file: project.contentDirectory.appending(path: "apps/dato/index.md")))
		let files = try await Publisher(site: site, project: project, output: output).publish([route]).files

		#expect(files.isSuperset(of: ["robots.txt", "apps/dato/icon.png"]))
		#expect(!files.contains("apps/dato/index.md"))
		#expect(!files.contains("apps/dato/notes.md"))
		#expect(!files.contains("spelling.txt"))
		#expect(try String(contentsOf: output.appending(path: "apps/dato/icon.png"), encoding: .utf8) == "icon")
		#expect(project.publicFile(#path("/apps/dato/icon.png")) == project.contentDirectory.appending(path: "apps/dato/icon.png"))
		#expect(project.publicFile(#path("/robots.txt")) == project.publicDirectory.appending(path: "robots.txt"))
	}

	/**
	A content directory with a page route publishes the files of its page bundles next to the pages, like `/dato/icon.png` for apps at `/dato`, and finds them by that path. A page can still be a single Markdown file.
	*/
	@Test(.temporaryDirectory)
	func `the files of page bundles are published next to their pages`() async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/robots.txt": "",
					"content/apps/dato/index.md": "Dato",
					"content/apps/dato/icon.png": "icon",
					"content/apps/gifski.md": "Gifski",
					"content/blog/post/index.md": "Post",
					"content/blog/post/image.png": "image",
					"content/blog/other.md": "Other",
				]
			),
			pageRoutes: ["content/apps": .root, "content/blog": #path("/blog")]
		)
		let output = project.root.appending(path: "dist")

		let routes = [
			// A canonical redirect still owns the icon displayed in the apps list.
			Route.redirect(#path("/dato"), to: #path("/elsewhere"))
				.source(.page(file: project.contentDirectory.appending(path: "apps/dato/index.md"))),
			Route.page(#path("/blog/post")) { "" }
				.source(.page(file: project.contentDirectory.appending(path: "blog/post/index.md"))),
		]
		let files = try await Publisher(site: site, project: project, output: output).publish(routes).files

		#expect(files.isSuperset(of: ["robots.txt", "dato/icon.png", "blog/post/image.png"]))
		#expect(!files.contains("apps/dato/icon.png"))
		#expect(project.publicFile(#path("/dato/icon.png")) == project.contentDirectory.appending(path: "apps/dato/icon.png"))
		#expect(project.publicFile(#path("/dato")) == project.contentDirectory.appending(path: "apps/dato"))
		#expect(project.publicFile(#path("/blog/post/image.png")) == project.contentDirectory.appending(path: "blog/post/image.png"))
		// The old path, at the content directory, is not published, so it is not found.
		#expect(project.publicFile(#path("/apps/dato/icon.png")) == project.publicDirectory.appending(path: "apps/dato/icon.png"))
		#expect(project.publicPath(ofContentFile: project.contentDirectory.appending(path: "blog/post/image.png")) == #path("/blog/post/image.png"))
	}

	/**
	A draft has no page, so the images of an app before its launch are not published either.
	*/
	@Test(.temporaryDirectory, arguments: [false, true])
	func `the files of a page bundle without its own page are not published`(hasUnrelatedPage: Bool) async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/robots.txt": "",
					"content/apps/draft/index.md": "Draft",
					"content/apps/draft/icon.png": "icon",
					"content/pages/draft/index.md": "Unrelated page at the same path",
				]
			),
			pageRoutes: ["content/apps": .root, "content/pages": .root]
		)

		let routes = hasUnrelatedPage ? [
			Route.page(#path("/draft")) { "" }
				.source(.page(file: project.contentDirectory.appending(path: "pages/draft/index.md"))),
		] : []
		let published = try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish(routes)

		#expect(published.files.contains("robots.txt"))
		#expect(!published.files.contains("draft/icon.png"))
		// The checks of the published site read this list, so they do not check the files of the draft either.
		#expect(published.publicFiles.map(\.outputFile) == ["robots.txt"])
	}

	@Test(.temporaryDirectory)
	func `a public file and a page bundle file with the same path are a collision`() async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/apps/dato/icon.png": "",
					"content/apps/dato/index.md": "",
					"content/apps/dato/icon.png": "",
				]
			)
		)

		let route = Route.page(#path("/apps/dato")) { "" }
			.source(.page(file: project.contentDirectory.appending(path: "apps/dato/index.md")))
		await #expect(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([route])
		}
	}

	/**
	A redirect is often a key in the frontmatter of another file, so the message names both files, relative to the project, also when the build runs in another directory.
	*/
	@Test(.temporaryDirectory)
	func `a collision names where each route comes from`() async throws {
		let project = try Project(root: URL.temporaryDirectory(files: ["public/robots.txt": ""]))
		let routes = [
			Route.redirect(#path("/lungo"), to: #path("/dato")).source(.redirect(key: "redirectFrom", file: project.root.appending(path: "content/apps/dato/index.md"))),
			Route.page(#path("/lungo")) { "" }.source(.page(file: project.root.appending(path: "content/apps/lungo/index.md"), line: 3)),
		]

		let error = try await #require(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish(routes)
		}

		#expect(error.description == "Two sources write lungo.html: `redirectFrom` of content/apps/dato/index.md and the page of content/apps/lungo/index.md:3. Change one of them.")
	}

	@Test(.temporaryDirectory)
	func `a redirect that a page file shadows names both sources`() async throws {
		let project = try Project(root: URL.temporaryDirectory(files: ["public/robots.txt": ""]))
		let routes = [
			Route.page(#path("/dato")) { "" }.source(.page(file: project.root.appending(path: "content/apps/dato/index.md"))),
			Route.redirect(#path("/dato.html"), to: #path("/dato")).source(.redirect(key: "redirectFrom", file: project.root.appending(path: "content/apps/dato/index.md"), line: 12)),
		]

		let error = try await #require(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish(routes)
		}

		#expect(error.description == "The URL /dato.html of `redirectFrom` of content/apps/dato/index.md:12 is also served from dato.html, the page of content/apps/dato/index.md, so the host may serve that file instead. Change one of them.")
	}

	@Test(arguments: ["/../escape", "/a/./b", "/a/../../b", "/a\0b"])
	func `link destinations validate their route paths`(path: String) {
		#expect(throws: ContentError.self) {
			try LinkDestination(validating: path)
		}
	}

	@Test(arguments: ["/a b", "/a?b", "/a%20b"])
	func `route paths reject characters that a link must encode`(path: String) {
		#expect(throws: ContentError.self) {
			try RoutePath(validating: path)
		}
	}

	@Test
	func `decoded paths reject NUL before they can become output files`() {
		#expect(throws: ContentError.self) {
			try RoutePath(validatingDecodedPath: "/a\0b")
		}
	}

	@Test(.temporaryDirectory)
	func `a public file at the path of a page shadows it`() async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/apps": "",
				]
			)
		)

		do {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([.page(#path("/apps")) { "Apps" }])
			Issue.record("The publisher accepted a file that answers the URL of a page.")
		} catch {
			#expect("\(error)" == "The URL /apps of the route /apps is also served from apps, the file public/apps, so the host may serve that file instead. Change one of them.")
		}
	}

	@Test(.temporaryDirectory)
	func `a public file with a space in its name is published`() async throws {
		// A screenshot has a space in its name, which is fine in a file name and encoded in the link.
		let file = "Screenshot 2026-10-21 at 10.00.00.png"
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/\(file)": "",
				]
			)
		)

		let files = try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([]).files
		#expect(files.contains(PublishedFilePath(file)))
	}

	@Test(.temporaryDirectory)
	func `a file at the path with index.html does not shadow the page`() async throws {
		// `/feedback` is served from `feedback.html`, so a page of a file at `/feedback/` is a different URL.
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/feedback/index.html": "",
				]
			)
		)

		let files = try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([.page(#path("/feedback")) { "Feedback" }]).files
		#expect(files.contains("feedback.html"))
	}

	@Test(.temporaryDirectory)
	func `refuses to publish into a git checkout`() async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/robots.txt": "",
					"dist/.git/HEAD": "",
				]
			)
		)

		let error = try await #require(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "dist")).publish([.page(#path("/")) {
				throw CocoaError(.fileReadCorruptFile)
			}])
		}

		guard case .repositoryOutput = error else {
			Issue.record("Expected a repository output error, got \(error)")
			return
		}
	}

	@Test(.temporaryDirectory, arguments: ["todo.txt", ".env"])
	func `refuses to publish into a directory with files that is not a build of the site`(fileName: String) async throws {
		let project = try Project(
			root: URL.temporaryDirectory(
				files: [
					"public/robots.txt": "",
					"notes/\(fileName)": "Keep me",
				]
			)
		)

		let error = try await #require(throws: PublishingError.self) {
			try await Publisher(site: site, project: project, output: project.root.appending(path: "notes")).publish([.page(#path("/")) { "Home" }])
		}

		guard case .notSiteOutput = error else {
			Issue.record("Expected an output that is not a build of the site, got \(error)")
			return
		}

		#expect(try String(contentsOf: project.root.appending(path: "notes/\(fileName)"), encoding: .utf8) == "Keep me")
	}

	@Test(.temporaryDirectory)
	func `publishes into a directory containing only Finder metadata`() async throws {
		let project = try Project(
			root: URL.temporaryDirectory(files: ["public/robots.txt": "", "dist/.DS_Store": "Finder metadata"])
		)
		let output = project.root.appending(path: "dist")
		try await Publisher(site: site, project: project, output: output).publish([.page(.root) { "Home" }])

		#expect(try String(contentsOf: output.appending(path: "index.html"), encoding: .utf8) == "Home")
		#expect(!output.appending(path: ".DS_Store").exists)
	}

	@Test
	func `form queries round trip special characters without inventing parameters`() throws {
		let query = "Swift + C# & Rust? a=b"
		let items = [URLQueryItem(name: "q", value: query)]
		let url = #URL("https://example.com/search").appending(formQueryItems: items)
		let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: true))
		#expect(components.queryItems == items)
		#expect(!items.formEncodedQuery.contains("+"))
		#expect(url.absoluteString.contains("%2B"))
		#expect(#URL("https://example.com").appending(formQueryItems: []) == #URL("https://example.com"))
	}

	@Test
	func `form queries keep the query that the URL already has`() {
		let url = #URL("https://example.com/search?q=a+b#top").appending(formQueryItems: [URLQueryItem(name: "tag", value: "c+d")])
		#expect(url.absoluteString == "https://example.com/search?q=a+b&tag=c%2Bd#top")
	}

	@Test(.temporaryDirectory)
	func `served files cannot follow symlinks outside the site`() throws {
		let outside = try URL.temporaryDirectory(files: ["secret.txt": "private"])
		let output = try URL.temporaryDirectory(files: ["index.html": "Home"])
		try FileManager.default.createSymbolicLink(at: output.appending(path: "secret.txt"), withDestinationURL: outside.appending(path: "secret.txt"))
		try FileManager.default.createSymbolicLink(at: output.appending(path: "escape"), withDestinationURL: outside)
		#expect(output.servedFile(forPath: "/secret.txt") == nil)
		#expect(output.servedFile(forPath: "/escape/secret.txt") == nil)
		#expect(output.servedFile(forPath: "/") != nil)
	}

	@Test(.temporaryDirectory)
	func `publishing removes output symlinks without modifying their targets`() async throws {
		let project = try makeProject(publicFiles: ["asset.txt": "Asset"])
		let outside = try URL.temporaryDirectory(files: ["keep.txt": "Keep", "index.html": "Private"])
		let output = try URL.temporaryDirectory(files: ["old.txt": "Old"])
		try FileManager.default.createSymbolicLink(at: output.appending(path: "nested"), withDestinationURL: outside)
		try FileManager.default.createSymbolicLink(at: output.appending(path: "index.html"), withDestinationURL: outside.appending(path: "index.html"))
		try await Publisher(site: site, project: project, output: output).publish([.page(.root) { "Home" }, .page(#path("/nested/new")) { "New" }])
		#expect(try String(contentsOf: outside.appending(path: "keep.txt"), encoding: .utf8) == "Keep")
		#expect(try String(contentsOf: outside.appending(path: "index.html"), encoding: .utf8) == "Private")
		#expect(!outside.appending(path: "new.html").exists)
		#expect(try String(contentsOf: output.appending(path: "nested/new.html"), encoding: .utf8) == "New")
	}

	private func makeProject(publicFiles: [String: String]) throws -> Project {
		try Project(root: URL.temporaryDirectory(files: Dictionary(uniqueKeysWithValues: publicFiles.map { ("public/\($0.key)", $0.value) })))
	}

	@Test(.temporaryDirectory)
	func `public files are updated and removed when they change`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": "v1"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		let source = project.publicDirectory.appending(path: "robots.txt")

		try await publisher.publish([.page(#path("/a")) { "A" }])
		try Data("v2, longer".utf8).write(to: source)
		try await publisher.publish([.page(#path("/a")) { "A" }])
		#expect(try String(contentsOf: output.appending(path: "robots.txt"), encoding: .utf8) == "v2, longer")

		try source.removeIfExists()
		try await publisher.publish([.page(#path("/a")) { "A" }])
		#expect(!output.appending(path: "robots.txt").exists)
	}

	@Test(.temporaryDirectory)
	func `a public file renamed only in case is published with the new name`() async throws {
		let project = try makeProject(publicFiles: ["Logo.txt": "Logo"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)

		try await publisher.publish([.page(#path("/a")) { "A" }])
		try FileManager.default.moveItem(at: project.publicDirectory.appending(path: "Logo.txt"), to: project.publicDirectory.appending(path: "logo.txt"))
		try await publisher.publish([.page(#path("/a")) { "A" }])

		#expect(try FileManager.default.contentsOfDirectory(atPath: output.path(percentEncoded: false)).contains("logo.txt"))
	}

	@Test(arguments: ["/../escape", "/a/../../b", "/./a"])
	func `decoded paths cannot leave the output directory`(path: String) {
		#expect(throws: DecodingError.self) {
			try JSONDecoder().decode(RoutePath.self, from: Data("\"\(path)\"".utf8))
		}
	}

	@Test(.temporaryDirectory)
	func `links that differ in case from the file are broken`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")

		let routes: [Route] = [
			.page(#path("/")) { #"<a href="/About">About</a> <a href="/about">About</a>"# },
			.page(#path("/about")) { "About" },
		]

		let published = try await Publisher(site: site, project: project, output: output).publish(routes)
		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: routes, published: published)
		#expect(brokenLinks.map(\.link) == ["/About"], "\(brokenLinks)")
	}

	@Test
	func `links use the published file's exact Unicode spelling`() async {
		let source = #"<img src="/caf%C3%A9.png"><img src="/cafe%CC%81.png">"#
		let route = Route.page(.root) { source }
		let published = PublishedSite(routeFiles: ["index.html": Data(source.utf8), "caf\u{E9}.png": Data()], publicFiles: [])

		let brokenLinks = await LinkValidator(site: site).brokenLinks(in: [route], published: published)
		#expect(brokenLinks.map(\.link) == ["/cafe%CC%81.png"])
	}

	@Test
	func `JSON in a script has no less-than sign, so it cannot end the script element or keep it open with a comment`() throws {
		let text = "Great </script><b> <!--<script> app"
		let html = JSONScript(id: ElementID("data"), ["text": text]).render()
		let json = try #require(html.firstMatch(of: /<script[^>]*>(.*)<\/script>/)?.1)
		#expect(!json.contains("<"))
		#expect(try JSONDecoder().decode([String: String].self, from: Data(json.utf8)) == ["text": text])
	}

	/**
	`website serve` reads a value of a file, like the size of an image, only again when the file changed.
	*/
	@Test(.temporaryDirectory)
	func `a cached value of a file is read again only when the file changes`() async throws {
		let file = try URL.temporaryDirectory(files: ["file.txt": "old"]).appending(path: "file.txt")
		let readCount = Mutex(0)
		let operation = FileRead<Int?, Never>("test") { _ in
			readCount.withLock { $0 += 1 }
			// A value that is `nil` is kept too.
			return nil
		}

		func value() async -> Int? {
			await file.cachedValue(using: operation)
		}

		#expect(await value() == nil)
		#expect(await value() == nil)
		#expect(readCount.withLock { $0 } == 1)

		try Data("a longer text".utf8).write(to: file)
		#expect(await value() == nil)
		#expect(readCount.withLock { $0 } == 2)
	}

	/**
	The stamp of a file is its size and modification date, so a file that is edited to the same size is read again.
	*/
	@Test(.temporaryDirectory)
	func `a cached value of a file is read again when only its modification date changes`() async throws {
		var file = try URL.temporaryDirectory(files: ["file.txt": "old"]).appending(path: "file.txt")
		let originalDate = try #require(file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
		let readCount = Mutex(0)
		let operation = FileRead<Int?, Never>("test") { _ in
			readCount.withLock { $0 += 1 }
			return nil
		}

		func value() async -> Int? {
			await file.cachedValue(using: operation)
		}

		#expect(await value() == nil)
		#expect(await value() == nil)
		#expect(readCount.withLock { $0 } == 1)

		try Data("new".utf8).write(to: file)
		var values = URLResourceValues()
		values.contentModificationDate = originalDate.addingTimeInterval(60)
		try file.setResourceValues(values)

		#expect(await value() == nil)
		#expect(readCount.withLock { $0 } == 2)
	}

	@Test(.temporaryDirectory)
	func `a value read from a new file does not fill the cache for a missing file`() async throws {
		let file = try URL.temporaryDirectory().appending(path: "file.txt")
		let operation = FileRead<String, any Error>("text") { file in
			try Data("new".utf8).write(to: file)
			return try String(contentsOf: file, encoding: .utf8)
		}

		#expect(try await file.cachedValue(using: operation) == "new")
		try file.removeIfExists()
		#expect(try await file.cachedValue(using: operation) == "new")
		#expect(file.isFile)
	}

	@Test(.temporaryDirectory, arguments: ["png", "jpg"])
	func `image sizes are the pixel sizes of images`(fileExtension: String) throws {
		let file = try URL.temporaryDirectory().appending(path: "image.\(fileExtension)")
		try writeImage(to: file, type: fileExtension == "png" ? .png : .jpeg)

		#expect(file.imageSize == PixelSize(width: 30, height: 20))
		#expect(file.deletingLastPathComponent().appending(path: "missing.png").imageSize == nil)
	}

	@Test(.temporaryDirectory)
	func `image metadata reads size depth and display policy from the same header`() throws {
		let file = try URL.temporaryDirectory().appending(path: "image.png")
		try writeImage(to: file, bitsPerComponent: 16, properties: [kCGImagePropertyDPIWidth: 144.0, kCGImagePropertyDPIHeight: 144.0])
		let metadata = try #require(file.imageMetadata)
		#expect(metadata.size == PixelSize(width: 30, height: 20))
		#expect(metadata.displaySize == PixelSize(width: 15, height: 10))
		#expect(metadata.bitDepth == 16)
		#expect(metadata.horizontalDPI == 144)
		try Data([0, 1, 2]).write(to: file)
		#expect(file.imageMetadata == nil)
	}

	@Test(.temporaryDirectory)
	func `an image source supplies metadata pixels and bounded thumbnails together`() throws {
		let file = try URL.temporaryDirectory().appending(path: "image.png")
		try writeImage(to: file, properties: [kCGImagePropertyDPIWidth: 144.0, kCGImagePropertyDPIHeight: 144.0])
		let source = try #require(CGImageSource.read(file, shouldCache: false))
		let metadata = try #require(source.metadata)
		let image = try #require(source.firstImage)
		let thumbnail = try #require(source.thumbnail(maximumPixelSize: 10))

		#expect(metadata.size == PixelSize(width: image.width, height: image.height))
		#expect(metadata.displaySize == PixelSize(width: 15, height: 10))
		#expect(max(thumbnail.width, thumbnail.height) == 10)
		#expect(CGImageSource.read(file.deletingLastPathComponent().appending(path: "missing.png")) == nil)
	}

	@Test(.temporaryDirectory)
	func `thumbnails apply orientation while metadata and decoded images keep raw dimensions`() throws {
		let file = try URL.temporaryDirectory().appending(path: "oriented.jpg")
		try writeImage(to: file, type: .jpeg, properties: [kCGImagePropertyOrientation: CGImagePropertyOrientation.right.rawValue])
		let source = try #require(CGImageSource.read(file, shouldCache: false))
		let image = try #require(source.firstImage)
		let thumbnail = try #require(source.thumbnail(maximumPixelSize: 30))
		let fileThumbnail = try #require(file.imageThumbnail(maximumPixelSize: 30))

		#expect(source.metadata?.size == PixelSize(width: 30, height: 20))
		#expect(PixelSize(width: image.width, height: image.height) == PixelSize(width: 30, height: 20))
		#expect(PixelSize(width: thumbnail.width, height: thumbnail.height) == PixelSize(width: 20, height: 30))
		#expect(PixelSize(width: fileThumbnail.width, height: fileThumbnail.height) == PixelSize(width: 20, height: 30))
	}

	@Test(.temporaryDirectory, arguments: [(72.0, 30), (144.0, 15), (300.0, 30)])
	func `display sizes are half the pixel sizes of images with 144 DPI, like screenshots of a Retina display`(dpi: Double, expectedWidth: Int) throws {
		let file = try URL.temporaryDirectory().appending(path: "image.png")
		try writeImage(to: file, properties: [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi])

		#expect(file.displaySize == PixelSize(width: expectedWidth, height: expectedWidth * 2 / 3))
		#expect(file.imageSize?.width == 30)
	}

	@Test(.temporaryDirectory, arguments: [8, 16])
	func `the bit depth of an image is its bits per channel`(bitsPerComponent: Int) throws {
		let file = try URL.temporaryDirectory().appending(path: "image.png")
		try writeImage(to: file, bitsPerComponent: bitsPerComponent)

		#expect(file.imageBitDepth == bitsPerComponent)
		#expect(file.deletingLastPathComponent().appending(path: "missing.png").imageBitDepth == nil)
	}
}

/**
Writes a 30×20 image of the type to the file, like a screenshot, with the bits per channel and the properties, like its DPI.
*/
private func writeImage(
	to file: URL,
	type: UTType = .png,
	bitsPerComponent: Int = 8,
	properties: [CFString: Any] = [:]
) throws {
	let context = try #require(CGContext(
		data: nil,
		width: 30,
		height: 20,
		bitsPerComponent: bitsPerComponent,
		bytesPerRow: 0,
		space: CGColorSpaceCreateDeviceRGB(),
		bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
	))
	let image = try #require(context.makeImage())
	let destination = try #require(CGImageDestinationCreateWithURL(
		file as CFURL,
		type.identifier as CFString,
		1,
		nil
	))
	CGImageDestinationAddImage(destination, image, properties as CFDictionary)
	try #require(CGImageDestinationFinalize(destination))
}

extension PublishingTests {
	@Test
	func `concurrent mapping preserves input order for throwing and nonthrowing transforms`() async throws {
		let input = Array(0..<30)
		let values = await input.concurrentMap { value in
			await Task.yield()
			return value * value
		}
		let throwingValues = try await input.concurrentMap { value async throws -> Int in
			await Task.yield()
			return value * value
		}
		#expect(values == input.map { $0 * $0 })
		#expect(throwingValues == values)
	}

	@Test
	func `concurrent mapping propagates transform failures`() async {
		enum Failure: Error {
			case failed
		}

		await #expect(throws: Failure.self) {
			try await [1, 2, 3].concurrentMap { value in
				guard value != 2 else {
					throw Failure.failed
				}

				return value
			}
		}
	}

	@Test
	func `typed link problems retain payloads without manufacturing navigation destinations`() async throws {
		let html = #"<div id="same"></div><div id="same"></div><button aria-controls="missing"></button><a href="/missing">Missing</a>"#
		let route = Route.page(.root) { html }
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let problems = await LinkValidator(site: site).brokenLinks(in: [route], published: published)
		#expect(Set(problems.map(\.problem)) == [.duplicateID("same"), .missingReference(attribute: .ariaControls, id: "missing"), .missingFile("/missing")])
		#expect(problems.compactMap(\.destination) == ["/missing"])
	}

	@Test
	func `missing fragments retain the authored destination`() async {
		let targetHTML = #"<div id="present"></div>"#
		let linkingHTML = #"<a href="/target#absent">Absent</a>"#
		let target = Route.page(#path("/target")) { targetHTML }
		let linking = Route.page(#path("/linking")) { linkingHTML }
		let published = PublishedSite(
			routeFiles: [
				"target.html": Data(targetHTML.utf8),
				"linking.html": Data(linkingHTML.utf8)
			],
			publicFiles: []
		)
		let problems = await LinkValidator(site: site).brokenLinks(in: [target, linking], published: published)
		#expect(problems.map(\.problem) == [.missingFragment("/target#absent")])
		#expect(problems.map(\.destination) == ["/target#absent"])
		#expect(problems.map(\.link) == ["/target#absent"])
	}

	@Test
	func `link checks use the exact Unicode spelling of element IDs`() async {
		let sourceHTML = """
		<a href="/target#caf%C3%A9">Composed</a>
		<a href="/target#cafe%CC%81">Decomposed</a>
		<a href="/target#%CC%81target">Leading combining mark</a>
		<a href="/target#nai%CC%88ve">Missing spelling</a>
		"""
		let targetHTML = """
		<p id="caf\u{E9}">Composed</p>
		<p id="cafe\u{301}">Decomposed</p>
		<p id="\u{301}target">Leading combining mark</p>
		<p id="na\u{EF}ve">Composed only</p>
		<button aria-controls="nai\u{308}ve">Missing spelling</button>
		"""
		let routes = [Route.page(.root) { sourceHTML }, Route.page(#path("/target")) { targetHTML }]
		let published = PublishedSite(routeFiles: ["index.html": Data(sourceHTML.utf8), "target.html": Data(targetHTML.utf8)], publicFiles: [])

		let problems = await LinkValidator(site: site).brokenLinks(in: routes, published: published)

		#expect(problems.count == 2)
		#expect(problems.contains { $0.page == .root && $0.destination == "/target#nai%CC%88ve" })
		#expect(problems.contains { $0.page == #path("/target") && $0.problem == .missingReference(attribute: .ariaControls, id: "nai\u{308}ve") })
	}

	@Test(.temporaryDirectory)
	func `the published sitemap reads back paths with encoded punctuation`() async throws {
		let project = try makeProject(publicFiles: ["robots.txt": ""])
		let output = project.root.appending(path: "dist")
		let path = RoutePath("/old page%#help?topic")
		let routes = [Route.page(path) { "Help" }]

		try await Publisher(site: site, project: project, output: output).publish(routes)

		let sitemap = try String(contentsOf: output.appending(path: "sitemap-0.xml"), encoding: .utf8)
		#expect(sitemap.contains("https://example.com/old%20page%25%23help%3Ftopic"))
		#expect(try Sitemap.pagePaths(inXML: sitemap) == [path])
	}

	@Test(.temporaryDirectory)
	func `output files cannot use different spellings of the same directory`() async throws {
		let project = try makeProject(publicFiles: ["Assets/Documents/readme.txt": "Static text"])
		let output = project.root.appending(path: "dist")
		let publisher = Publisher(site: site, project: project, output: output)
		try await publisher.publish([.page(#path("/old")) { "Keep the old page" }])

		let error = try await #require(throws: PublishingError.self) {
			try await publisher.publish([.text(#path("/Assets/documents/summary.txt")) { "Generated text" }])
		}

		#expect(error.description.contains("Assets/Documents"))
		#expect(error.description.contains("Assets/documents"))
		#expect(try String(contentsOf: output.appending(path: "old.html"), encoding: .utf8) == "Keep the old page")
	}

	@Test
	func `a link to a different service on the site host is external`() async {
		let html = #"""
		<a href="https://example.com:8443/service">Other service</a>
		<a href="https://example.com:443/missing">Explicit HTTPS port</a>
		<a href="http://example.com:80/legacy">Explicit HTTP port</a>
		<a href="https://example.com/no-port">Canonical site</a>
		"""#
		let route = Route.page(.root) { html }
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		let problems = await LinkValidator(site: site).brokenLinks(in: [route], published: published)

		#expect(Set(problems.map(\.link)) == [
			"https://example.com:443/missing",
			"http://example.com:80/legacy",
			"https://example.com/no-port",
		])
	}

	@Test
	func `an output element checks each control in its for attribute`() async {
		let html = """
		<input id="first">
		<input id="second">
		<output for="first second">Valid output</output>
		<output for="first\tmissing">Missing control</output>
		<label for="second third">Labels still take one ID</label>
		"""
		let route = Route.page(.root) { html }
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		let problems = await LinkValidator(site: site).brokenLinks(in: [route], published: published)

		#expect(Set(problems.map(\.problem)) == [
			.missingReference(attribute: .for, id: "missing"),
			.missingReference(attribute: .for, id: "second third"),
		])
	}

	@Test
	func `a site on an explicit port still checks relative links and its own URLs`() async {
		let origin = SiteOrigin(#URL("http://example.com:8080"))
		let html = #"""
		<a href="/relative">Relative</a>
		<a href="http://example.com:8080/absolute">Absolute</a>
		<a href="https://EXAMPLE.com:8080/alternate-scheme">Alternate scheme</a>
		<a href="http://example.com:80/other">Default port</a>
		<a href="https://example.com/default">Implicit HTTPS port</a>
		<a href="//example.com:8080/protocol-relative">Protocol-relative link</a>
		"""#
		let route = Route.page(.root) { html }
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])

		let problems = await LinkValidator(site: origin).brokenLinks(in: [route], published: published)

		#expect(Set(problems.map(\.link)) == ["/relative", "http://example.com:8080/absolute", "https://EXAMPLE.com:8080/alternate-scheme"])
	}
}
