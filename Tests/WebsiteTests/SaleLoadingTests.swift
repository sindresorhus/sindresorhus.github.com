import SiteKit
import SOML
import TestSupport
import Testing
@testable import Website

struct SaleLoadingTests {
	@Test(.temporaryDirectory, arguments: [
		(day: "2026-11-26", saleIsVisible: false),
		(day: "2026-11-27", saleIsVisible: true),
		(day: "2026-11-30", saleIsVisible: true),
		(day: "2026-12-01", saleIsVisible: false),
	])
	func `discount banners and their Markdown agree on the build day`(day: String, saleIsVisible: Bool) async throws {
		let project = try Project.testSite(files: [
			"content/apps/sample/index.md": App.testMarkdown(frontmatter: "gumroad: {id: 'sample', price: 6}"),
			"content/pages/discounts.md": """
			---
			title: 'Discounts'
			---

			@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: "Winter Offer") {
			[Buy Sample today](/sample)
			}
			""",
		])
		let buildDate = try #require(SOML.Date(day)).foundationDate
		let content = try await SiteContent.load(from: project, externalData: .none, buildDate: buildDate)
		let app = try #require(content.apps.first)
		let page = try #require(content.pages.first)

		#expect(page.markdown.html.rawValue.contains("Buy Sample today") == saleIsVisible)
		#expect(content.sale(of: app)?.name == (saleIsVisible ? "Winter Offer" : nil))
	}

	@Test(.temporaryDirectory, arguments: [
		(day: "2026-11-28", saleIsVisible: true),
		(day: "2026-11-29", saleIsVisible: false),
	])
	func `a nested sale ends when its earliest enclosing schedule ends`(day: String, saleIsVisible: Bool) async throws {
		let project = try Project.testSite(files: [
			"content/apps/sample/index.md": App.testMarkdown(frontmatter: "gumroad: {id: 'sample', price: 6}"),
			"content/pages/discounts.md": """
			---
			title: 'Discounts'
			---

			@Scheduled(from: 2026-11-27, until: 2026-11-28) {
			@Scheduled(from: 2026-11-27, until: 2026-11-29) {
			@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: "Winter Offer") {
			[Buy Sample today](/sample)
			}
			}
			}
			""",
		])
		let buildDate = try #require(SOML.Date(day)).foundationDate
		let content = try await SiteContent.load(from: project, externalData: .none, buildDate: buildDate)
		let app = try #require(content.apps.first)
		let page = try #require(content.pages.first)
		let appHTML = try AppPage(app: app, content: content).renderedHTML()
		let banner = "Winter Offer: \(app.title) is on sale through"

		#expect(page.markdown.html.rawValue.contains("Buy Sample today") == saleIsVisible)
		#expect(appHTML.contains(banner) == saleIsVisible)
		#expect(appHTML.contains("\(banner) November 28") == saleIsVisible)
	}
}
