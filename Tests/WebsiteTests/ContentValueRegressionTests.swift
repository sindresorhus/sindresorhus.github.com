import SiteKit
import Testing
@testable import Website

struct ContentValueRegressionTests {
	@Test(arguments: ["## Launch", "- Testing the next version", "<!-- Draft status -->"])
	func `the now status requires one visible paragraph of inline Markdown`(status: String) async throws {
		let error = try await #require(throws: ContentError.self) {
			try await MarkdownPage(
				markdown: """
				---
				title: 'Now'
				now: {
					status: '\(status)'
				}
				---

				A longer update.
				""",
				slug: "now"
			)
		}

		#expect(error.line == 4)
		#expect(error.reason.contains("inline Markdown"))
	}

	@Test
	func `a blog post reading time leaves out editorial comments`() async throws {
		let editorialNotes = String(repeating: "Author note. ", count: 100)
		let visibleText = String(repeating: "A short sentence. ", count: 30)
		let post = try await BlogPost(markdown: """
			---
			title: 'Sample'
			publicationDate: 2026-01-01
			---

			\(visibleText)<!-- \(editorialNotes) -->
			""")

		#expect(post.readingTime == 1)
	}
}
