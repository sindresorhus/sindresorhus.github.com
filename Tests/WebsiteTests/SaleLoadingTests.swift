import Foundation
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

	/**
	Calendar apps need the line breaks and the escapes of the format, and the end of an event of whole days is the day after its last day. The file goes away when the sale starts.
	*/
	@Test
	func `a sale has a calendar event before its first day`() async throws {
		func calendarFile(on day: String) async throws -> String? {
			let day = try #require(SOML.Date(day))
			let file = try MarkdownFile(
				contents: "---\ntitle: 'Discounts'\n---\n\n@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: \"Black Friday, 2026\") {\nSecret discount.\n}\n",
				url: Project.empty.root.appending(path: "content/pages/discounts.md")
			)
			let page = try MarkdownPage(file: file.decoded(), project: .empty, today: day)
			let isAnnounced = page.markdown.html.rawValue.contains(#"href="/sale-2026-11-27.ics""#)
			let route = Site(content: .test(pages: [page], buildDate: day.foundationDate)).routes().first { $0.path == #path("/sale-2026-11-27.ics") }

			#expect(isAnnounced == (route != nil))

			guard let route else {
				return nil
			}

			return String(decoding: try await route.renderedFile(), as: UTF8.self)
		}

		#expect(try await calendarFile(on: "2026-11-20") == [
			"BEGIN:VCALENDAR",
			"VERSION:2.0",
			"PRODID:-//Sindre Sorhus//Sales//EN",
			"BEGIN:VEVENT",
			"UID:sale-2026-11-27@sindresorhus.com",
			"DTSTAMP:20261120T000000Z",
			"DTSTART;VALUE=DATE:20261127",
			"DTEND;VALUE=DATE:20261201",
			#"SUMMARY:Black Friday\, 2026 sale on Sindre Sorhus apps"#,
			"URL:https://sindresorhus.com/discounts",
			"TRANSP:TRANSPARENT",
			"END:VEVENT",
			"END:VCALENDAR",
			"",
		].joined(separator: "\r\n"))
		#expect(try await calendarFile(on: "2026-11-27") == nil)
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
		// The day of the first case is the last day of the sale.
		#expect(appHTML.contains("\(banner) today, November 28") == saleIsVisible)
	}
}
