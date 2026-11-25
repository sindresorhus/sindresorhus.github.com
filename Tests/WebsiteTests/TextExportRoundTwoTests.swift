import Foundation
import Markdown
import SiteKit
import Testing
@testable import Website

struct TextExportRoundTwoTests {
	@Test
	func `Markdown copies preserve inline links alongside reference syntax`() async throws {
		let source = """
		---
		title: 'Sample'
		---

		Read [the example][example], return to [example] and see ![its image][image]. Try the [direct link](<https://example.com/a)b> "Keep this title").

		[Another link](https://example.com/other "Keep the title").

		[example]: https://example.com/article "Example article"
		[image]: https://example.com/photo.png
		"""
		let page = try await MarkdownPage(markdown: source, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)

		let links = parsed.descendants(of: Markdown.Link.self)
		#expect(links.first { $0.destination == "https://example.com/a)b" }?.title == "Keep this title")
		#expect(links.last?.title == "Keep the title")

		withKnownIssue("The Markdown parser omits reference definitions from the blocks used to build the copy.") {
			#expect(links.filter { $0.destination == "https://example.com/article" }.count == 2)
			#expect(parsed.descendants(of: Markdown.Image.self).map(\.source) == ["https://example.com/photo.png"])
		}
	}
}
