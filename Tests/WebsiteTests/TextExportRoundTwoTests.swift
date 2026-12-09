import Foundation
import Markdown
import SiteKit
import Testing
@testable import Website

struct TextExportRoundTwoTests {
	@Test
	func `absolutizing Markdown links keeps titles and escaped parentheses`() async throws {
		let page = try await MarkdownPage(markdown: #"""
		---
		title: 'Sample'
		---

		A [guide](/feedback#form "A \"quoted\" title") and a [file](</files/a)b> "Download").
		An [example](/feedback?value=1&amp;copy; "The literal &amp;copy; entity").
		"""#, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let links = Document(parsing: copy).descendants(of: Markdown.Link.self)

		#expect(links.map(\.destination) == ["https://sindresorhus.com/feedback#form", "https://sindresorhus.com/files/a)b", "https://sindresorhus.com/feedback?value=1&copy;"])
		#expect(links.map(\.title) == [#"A "quoted" title"#, "Download", "The literal &copy; entity"])
	}

	@Test(arguments: ["====", "----"])
	func `a setext heading keeps the following paragraph once in the Markdown copy`(underline: String) async throws {
		let page = try await MarkdownPage(markdown: """
		---
		title: 'Sample'
		---

		Introduction.

		Formatted *[heading](<https://example.com/a)b> "Heading title")*
		\(underline)
		Immediately following paragraph.
		""", slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)

		#expect(parsed.descendants(of: Heading.self).last?.plainText == "Formatted heading")
		#expect(parsed.descendants(of: Markdown.Link.self).first { $0.destination == "https://example.com/a)b" }?.title == "Heading title")
		#expect(copy.ranges(of: "Immediately following paragraph.").count == 1)
	}

	@Test
	func `Markdown copies preserve inline links alongside reference syntax`() async throws {
		let source = #"""
		---
		title: 'Sample'
		---

		Read [the example][example], return to [example] and see ![its image][image]. Try the [direct link](<https://example.com/a)b> "Keep this title").

		4. Écrit [example][] beside the literal `[example]`.
		5. [![Linked image][image]](https://example.com/gallery).
		6. [A literal \] \[ and \\][example].

		> A [label split
		> over lines][example].

		[Title with a line break][title]. [Another link](https://example.com/other "Keep the title").

		[title]: /feedback#title "Line one&#10;## text&#13;continued"
		[example]: /feedback#form "Example article"
		[image]: /assets/photo.png
		"""#
		let page = try await MarkdownPage(markdown: source, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)

		let links = parsed.descendants(of: Markdown.Link.self)
		#expect(links.first { $0.destination == "https://example.com/a)b" }?.title == "Keep this title")
		#expect(links.last?.title == "Keep the title")
		#expect(links.first { $0.destination == "https://sindresorhus.com/feedback#title" }?.title == "Line one\n## text\rcontinued")
		#expect(parsed.descendants(of: Heading.self).map(\.plainText) == ["Sample"])

		let references = links.filter { $0.destination == "https://sindresorhus.com/feedback#form" }
		#expect(references.map(\.title) == ["Example article", "Example article", "Example article", "Example article", "Example article"])
		#expect(references.contains { $0.plainText == "A literal ] [ and \\" })
		#expect(parsed.descendants(of: Markdown.Image.self).map(\.source) == ["https://sindresorhus.com/assets/photo.png", "https://sindresorhus.com/assets/photo.png"])
		#expect(parsed.descendants(of: OrderedList.self).first?.startIndex == 4)
		#expect(parsed.descendants(of: InlineCode.self).map(\.code) == ["[example]"])
		#expect(parsed.descendants(of: BlockQuote.self).first?.descendants(of: Markdown.Link.self).map(\.title) == ["Example article"])
	}

	@Test
	func `reformatting reference links keeps nested ordered lists and their start numbers`() async throws {
		let page = try await MarkdownPage(markdown: """
		---
		title: 'Sample'
		---

		3. Read [the guide][guide].
		   1. First substep.
		   2. Second substep.
		4. Last step.

		> 12. Read [the guide][guide].
		>
		>     5. An earlier step continues here.

		[guide]: /feedback#form "Feedback form"
		""", slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let parsed = Document(parsing: copy)
		let lists = parsed.descendants(of: OrderedList.self)

		#expect(lists.map(\.startIndex) == [3, 1, 12, 5])
		#expect(lists.map { ($0.parent?.parent as? OrderedList)?.startIndex } == [nil, 3, nil, 12])
		#expect(parsed.descendants(of: Markdown.Link.self).map(\.destination) == Array(repeating: "https://sindresorhus.com/feedback#form", count: 2))
	}

	@Test(arguments: [("mode=a|b", "Keep title"), ("mode=other", "Mac | iPhone")])
	func `Markdown copies keep literal pipes in table reference destinations and titles`(query: String, title: String) async throws {
		let page = try await MarkdownPage(markdown: #"""
		---
		title: 'Sample'
		---

		| Link | Platform |
		| --- | --- |
		| First \| second `git \| cat` [Open \| Close][target] | Other |

		[target]: </feedback?\#(query)> "\#(title)"
		"""#, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let table = try #require(Document(parsing: copy).descendants(of: Table.self).first)
		let row = try #require(table.descendants(of: Table.Row.self).first)
		let link = try #require(row.descendants(of: Markdown.Link.self).first)

		#expect(Array(row.cells.map { $0.plainText(includingImageDescriptions: true) }) == ["First | second git | cat Open | Close", "Other"])
		#expect(row.descendants(of: InlineCode.self).map(\.code) == ["git | cat"])
		#expect(link.destination?.removingPercentEncoding == "https://sindresorhus.com/feedback?\(query)")
		#expect(link.title == title)
	}

	@Test
	func `a reference definition immediately above its paragraph keeps the link and the prose`() async throws {
		let page = try await MarkdownPage(markdown: ##"""
		---
		title: 'Sample'
		---

		[example]: /feedback#form "Feedback form"
		\# Read \*literally\* and `` `tick` `` next to \![example].
		"""##, slug: "sample")
		let site = Site(content: .test(pages: [page]))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let copy = String(decoding: try await route.renderedFile(), as: UTF8.self)
		let paragraph = try #require(Document(parsing: copy).descendants(of: Paragraph.self).last)
		let link = try #require(paragraph.descendants(of: Markdown.Link.self).first)

		#expect(paragraph.plainText == "# Read *literally* and ``tick`` next to !example.")
		#expect(paragraph.descendants(of: InlineCode.self).map(\.code) == ["`tick`"])
		#expect(link.destination == "https://sindresorhus.com/feedback#form")
		#expect(link.title == "Feedback form")
	}
}
