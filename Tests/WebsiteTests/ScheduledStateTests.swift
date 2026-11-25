import Foundation
import SOML
import SiteKit
import Testing
@testable import Website

struct ScheduledStateTests {
	@Test(arguments: ["2026-11-26", "2026-11-28", "2026-12-01"])
	func `only the displayed schedule contributes headings and footnotes`(date: String) throws {
		let day = try #require(SOML.Date(date))
		let isDuringSale = date == "2026-11-28"
		let source = """
		---
		title: 'Schedule'
		---

		@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: "Winter Offer") {
		## Scheduled detail

		The [apps](/apps) are on sale.[^sale]

		[^sale]: Footnote for the scheduled sale.
		}

		## Always visible

		Public text.[^public]

		[^public]: Footnote for the public text.
		"""
		let file = try MarkdownFile(contents: source, url: Project.empty.root.appending(path: "content/pages/schedule.md"))
		let page = try MarkdownPage(file: file.decoded(), project: .empty, today: day)
		let html = page.markdown.html.rawValue
		let content = SiteContent.test(pages: [page], buildDate: day.foundationDate)
		let searchKeywords = MarkdownContentPage(page: page, content: content).searchKeywords

		#expect(searchKeywords == (isDuringSale ? ["Scheduled detail", "Always visible"] : ["Always visible"]))
		#expect(html.contains("Footnote for the scheduled sale.") == isDuringSale)
		#expect(html.contains("Footnote for the public text."))
		#expect(html.contains("aria-label=\"Footnote 2\"") == isDuringSale)
		#expect(page.markdown.links.map(\.destination).contains("/apps"))
	}

	@Test
	func `a heading ID collision after a hidden schedule is checked before it starts`() throws {
		let source = """
		@Scheduled(from: 2026-11-27, until: 2026-11-30) {
		## Future terms {#terms}
		}

		## Current terms {#terms}
		"""
		let file = try MarkdownFile(contents: source, url: Project.empty.root.appending(path: "content/pages/schedule.md"))
		let day = SOML.Date(year: 2026, month: 11, day: 26)
		let errors = #expect(throws: ContentErrors.self) {
			try MarkdownDocument(parsing: file, options: .content(file, project: .empty, today: day))
		}

		let reasons = errors?.errors.map(\.reason) ?? []
		#expect(reasons.contains { $0.contains("The heading ID `terms`") && $0.contains("ambiguous") }, "\(reasons)")
	}

	@Test(arguments: [
		("2026-11-26", false, false),
		("2026-11-27", true, true),
		("2026-11-28", true, false),
		("2026-11-29", false, false),
	])
	func `nested schedules stay hidden with their parent in HTML and Markdown`(date: String, showsParent: Bool, showsChild: Bool) async throws {
		let day = try #require(SOML.Date(date))
		let source = """
			---
			title: 'Schedule'
			---

			Always visible.

			@Scheduled(from: 2026-11-27, until: 2026-11-28) {
			Parent content.

			@Scheduled(from: 2026-11-26, until: 2026-11-27) {
			Child content.
			}
			}
			"""
		let file = try MarkdownFile(contents: source, url: Project.empty.root.appending(path: "content/pages/schedule.md"))
		let page = try MarkdownPage(file: file.decoded(), project: .empty, today: day)
		let site = Site(content: .test(pages: [page], buildDate: day.foundationDate))
		let route = try #require(site.routes().first { $0.path == page.path.markdownCopy })
		let markdown = String(decoding: try await route.renderedFile(), as: UTF8.self)

		for output in [page.markdown.html.rawValue, markdown] {
			#expect(output.contains("Always visible."))
			#expect(output.contains("Parent content.") == showsParent)
			#expect(output.contains("Child content.") == showsChild)
			#expect(!output.contains("The apps and the discounts show here"))
		}
	}
}
