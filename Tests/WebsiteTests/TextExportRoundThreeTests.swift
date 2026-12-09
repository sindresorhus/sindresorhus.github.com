import Foundation
import Markdown
import SiteKit
import Testing
@testable import Website

struct TextExportRoundThreeTests {
	@Test
	func `Markdown copies keep image destinations and quoted image titles`() async throws {
		let page = try await MarkdownPage(markdown: #"""
		---
		title: 'Sample'
		---

		![A screenshot](</files/image).png> "A \"quoted\" title with &amp;copy;&#10;## caption&#13;continued").

		[![An icon](/assets/icon.png "Icon title")](/feedback#form "Link title&#10;## text&#13;continued").

		> [A first line\
		> and a second line](/feedback#form).
		"""#, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)
		let images = parsed.descendants(of: Markdown.Image.self)

		#expect(images.map(\.source) == ["https://sindresorhus.com/files/image).png", "https://sindresorhus.com/assets/icon.png"])
		#expect(images.map(\.title) == ["A \"quoted\" title with &copy;\n## caption\rcontinued", "Icon title"])
		let links = parsed.descendants(of: Markdown.Link.self)
		#expect(links.map(\.title) == ["Link title\n## text\rcontinued", nil])
		#expect(parsed.descendants(of: Heading.self).map(\.plainText) == ["Sample"])
		#expect(links.last?.destination == "https://sindresorhus.com/feedback#form")
		#expect(links.last?.descendants(of: InlineHTML.self).map(\.rawHTML) == ["<br>"])
	}

	@Test
	func `Markdown copies preserve escaped brackets backslashes and entity text in labels`() async throws {
		let page = try await MarkdownPage(markdown: #"""
		---
		title: 'Sample'
		---

		[Read *the \] \[ and \\ &amp;copy; literals*](/feedback#form "A link").

		![See \] \[ and \\ &amp;copy;](/assets/photo.png "An image").
		"""#, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)
		let link = try #require(parsed.descendants(of: Markdown.Link.self).first)
		let image = try #require(parsed.descendants(of: Markdown.Image.self).first)

		#expect(link.destination == "https://sindresorhus.com/feedback#form")
		#expect(link.plainText == "Read the ] [ and \\ &copy; literals")
		#expect(link.descendants(of: Emphasis.self).count == 1)
		#expect(image.source == "https://sindresorhus.com/assets/photo.png")
		#expect(image.plainText == "See ] [ and \\ &copy;")
	}

	@Test
	func `a comment above the source title does not duplicate it in a Markdown copy`() async throws {
		let page = try await MarkdownPage(markdown: """
		---
		title: 'Sample'
		---

		<!-- Note for the editor. -->

		# Sample

		Introduction.

		## Details
		""", slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let headings = Document(parsing: copy).descendants(of: Heading.self)

		#expect(headings.map(\.plainText) == ["Sample", "Details"])
	}

	@Test
	func `removing a heading ID keeps inline link syntax in its Markdown copy`() async throws {
		let page = try await MarkdownPage(markdown: #"""
		---
		title: 'Sample'
		---

		Introduction.

		## [Version notes](<https://example.com/version)> "Release details") {#notes}
		"""#, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)

		#expect(parsed.descendants(of: Heading.self).last?.plainText == "Version notes")
		let link = try #require(parsed.descendants(of: Markdown.Link.self).last)
		#expect(link.destination == "https://example.com/version)")
		#expect(link.title == "Release details")
	}
}
