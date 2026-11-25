import Foundation
import SiteKit
import SOML
import TestSupport
import Testing
@testable import Website

@Suite
struct MarkdownLinkRegressionTests {
	@Test(.temporaryDirectory, arguments: [
		("image.png?v=2#preview", "/sample/image.png?v=2#preview"),
		("?\u{301}key=value", "?\u{301}key=value"),
		("image.png?\u{301}key=value", "/sample/image.png?\u{301}key=value"),
		("image.png#\u{301}preview", "/sample/image.png#\u{301}preview"),
		("image%20one.png#preview", "/sample/image%20one.png#preview"),
		("/\u{301}image.png", "/\u{301}image.png"),
		("../about.md?from=sample#details", "/about?from=sample#details"),
	])
	func `relative content links keep the query fragment and encoded file name`(destination: String, expected: String) throws {
		let project = try Project.testSite(files: [
			"content/pages/about.md": "",
			"content/pages/sample/index.md": "",
			"content/pages/sample/image.png": "",
			"content/pages/sample/image one.png": "",
		])
		let source = try MarkdownFile(url: project.root.appending(path: "content/pages/sample/index.md"), relativeTo: project.root.appending(path: "content/pages"))

		#expect(try source.resolvingLink(destination, project: project) == expected)
	}

	@Test
	func `the Black Friday link still works after the sale`() throws {
		let project = Project.website
		let file = try MarkdownFile(url: project.root.appending(path: "content/pages/apps/discounts.md"), relativeTo: project.root.appending(path: "content/pages"))
		let today = try #require(SOML.Date(year: 2026, month: 12, day: 2))
		let page = try MarkdownPage(file: file.decoded(), project: project, today: today)

		#expect(page.markdown.html.rawValue.contains(#"id="black-friday""#))
		#expect(page.sales.isEmpty)
	}

	@Test(.temporaryDirectory, arguments: [
		(origin: "https://sindresorhus.com", isLocal: true),
		(origin: "https://SINDRESORHUS.COM:443", isLocal: true),
		(origin: "https://cdn.example.com", isLocal: false),
		(origin: "//cdn.example.com", isLocal: false),
		(origin: "https://sindresorhus.com:8443", isLocal: false),
		(origin: "http://sindresorhus.com:80", isLocal: false),
	])
	func `JavaScript imports preload local files for the same origin`(origin: String, isLocal: Bool) throws {
		let root = try URL.temporaryDirectory(files: [
			"public/scripts/main.js": "import '\(origin)/scripts/shared.js';",
			"public/scripts/shared.js": "export const value = 1;",
		])
		let scripts = try Site.Scripts(project: Project(root: root))
		let path = #path("/scripts/main.js")

		#expect((scripts.importMap(loading: [path]) != nil) == isLocal)
		#expect(scripts.modulePreloads(loading: [path]).count == (isLocal ? 1 : 0))
	}

	@Test
	func `Markdown copies make single quoted HTML links absolute without rewriting data attributes`() async throws {
		let source = #"""
		---
		title: 'Sample'
		---

		<a data-href="/unchanged" href='/about'>About</a>
		<a href='/owner&#39;s-page'>Owner’s page</a>
		<img src='/sample/photo.png' alt='A sample photo'>
		"""#
		let page = try await MarkdownPage(markdown: source, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)

		#expect(copy.contains(#"data-href="/unchanged" href='https://sindresorhus.com/about'"#))
		#expect(copy.contains("href='https://sindresorhus.com/owner&#39;s-page'"))
		#expect(copy.contains("src='https://sindresorhus.com/sample/photo.png'"))
	}
}
