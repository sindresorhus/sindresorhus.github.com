import Foundation
import SiteKit
import SOML
import TestSupport
import Testing
@testable import Website

struct MediaAndSaleRegressionTests {
	enum InvalidPoster: CaseIterable {
		case empty
		case png
		case truncatedJPEG
	}

	@Test(.temporaryDirectory, arguments: [("screenshot1.PNG", "screenshot7.png"), ("video1.MP4", "video7.mp4")])
	func `media filenames require lowercase extensions`(filename: String, example: String) async throws {
		let project = try Project.testSite(files: [
			"content/apps/sample/index.md": App.testMarkdown(),
			"content/apps/sample/\(filename)": "",
		])

		let error = try await #require(throws: ContentError.self) {
			try await MediaAsset.discover(in: #path("/sample"), project: project, videoPublicationDates: [:])
		}
		#expect(error.file?.lastPathComponent == filename)
		#expect(error.reason.contains(example))
	}

	@Test(.temporaryDirectory)
	func `a GIF renamed as PNG cannot be published as an app screenshot`() async throws {
		let project = try Project.testSite(files: ["content/apps/sample/index.md": App.testMarkdown()])
		let file = project.root.appending(path: "content/apps/sample/screenshot1.png")
		let gif = try Data(contentsOf: Project.website.root.appending(path: "public/1999/alien.gif"))
		try gif.write(to: file)

		let error = try await #require(throws: ContentError.self) {
			try await MediaAsset.discover(in: #path("/sample"), project: project, videoPublicationDates: [:])
		}
		#expect(error.file?.lastPathComponent == "screenshot1.png")
		#expect(error.reason.contains("PNG"))
	}

	@Test(.temporaryDirectory, arguments: InvalidPoster.allCases)
	func `a video requires a readable JPEG poster`(invalidPoster: InvalidPoster) async throws {
		let project = try Project.testSite(files: ["content/apps/sample/index.md": App.testMarkdown()])
		let directory = project.root.appending(path: "content/apps/sample")
		let example = Project.website.root.appending(path: "content/apps/googly-eyes")
		let video = try Data(contentsOf: example.appending(path: "video1.mp4"))
		let poster = switch invalidPoster {
		case .empty:
			Data()
		case .png:
			try Data(contentsOf: example.appending(path: "icon.png"))
		case .truncatedJPEG:
			try Data(contentsOf: example.appending(path: "video1-poster.jpg")).prefix(4_096)
		}
		try video.write(to: directory.appending(path: "video1.mp4"))
		try poster.write(to: directory.appending(path: "video1-poster.jpg"))

		let error = try await #require(throws: ContentError.self) {
			try await MediaAsset.discover(in: #path("/sample"), project: project, videoPublicationDates: [:])
		}
		#expect(error.file?.lastPathComponent == "video1-poster.jpg")
		#expect(error.reason.contains("JPEG"))
	}

	@Test(.temporaryDirectory)
	func `separate nested sales retain their own app links`() async throws {
		let today = try #require(SOML.Date(year: 2026, month: 11, day: 28))
		let project = try Project.testSite(files: ["content/apps/also-first/index.md": App.testMarkdown()])
		let file = try MarkdownFile(
			contents: """
			---
			title: 'Discounts'
			---

			@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: "First Offer") {
			[First app](/first?ref=discounts#trial)
			[First product](https://SINDRESORHUS.GUMROAD.COM/l/sale-app/BLACKFRIDAY)
			[An unrelated site](https://example.com/l/other-product)

			@Scheduled(from: 2026-11-27, until: 2026-11-30) {
			[Another app in the first offer](../apps/also-first/index.md)

			@Scheduled(from: 2026-11-28, until: 2026-11-29, sale: "Second Offer") {
			[Second app](/second)
			}
			}
			}
			""",
			url: project.root.appending(path: "content/pages/discounts.md")
		)
		let page = try MarkdownPage(file: file.decoded(), project: project, today: today)
		let sales = page.sales

		#expect(sales.map(\.name) == ["First Offer", "Second Offer"])
		let product = try GumroadProductID(validating: "sale-app")
		#expect(sales.first?.appLinks == [.page(#path("/first")), .page(#path("/also-first")), .gumroad(product)])
		#expect(sales.last?.appLinks == [.page(#path("/second"))])

		let app = try await App(frontmatter: "gumroad: {id: 'sale-app', price: 4}")
		#expect(sales.first?.includes(app) == true)
		#expect(sales.last?.includes(app) == false)
	}
}
