import Foundation
import SiteKit
import SOML
import TestSupport
import Testing
@testable import Website

struct CommerceLinkRegressionTests {
	@Test(.temporaryDirectory)
	func `two app pages cannot share a Gumroad product`() async throws {
		let project = try Project.testSite(files: [
			"content/apps/first.md": App.testMarkdown(title: "First App", frontmatter: "gumroad: {id: 'shared', price: 6}"),
			"content/apps/second.md": App.testMarkdown(title: "Second App", frontmatter: "gumroad: {id: 'shared', price: 8}"),
		])
		let errors = try await #require(throws: ContentErrors.self) {
			try await SiteContent.load(from: project, externalData: .none)
		}

		#expect(errors.errors.count == 1)
		#expect(errors.errors.first?.line != nil)
		#expect(errors.errors.first?.reason.contains("content/apps/first.md") == true)
		#expect(errors.errors.first?.reason.contains("Gumroad product") == true)
	}

	@Test(.temporaryDirectory)
	func `Gumroad sale links work when the host uses capital letters`() async throws {
		let today = try #require(SOML.Date("2026-11-28"))
		let project = try Project.testSite(files: ["content/apps/test/index.md": App.testMarkdown()])
		let icon = try Data(contentsOf: Project.website.root.appending(path: "content/apps/googly-eyes/icon.png"))
		try icon.write(to: project.root.appending(path: "content/apps/test/icon.png"))
		let file = try MarkdownFile(
			contents: """
			---
			title: 'Discounts'
			---

			@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: "Winter Offer") {
			[Buy Test](https://SindreSorhus.Gumroad.com/l/test/WINTER?source=discounts)
			}
			""",
			url: project.root.appending(path: "content/pages/discounts.md")
		)
		let page = try MarkdownPage(file: file.decoded(), project: project, today: today)
		let app = try await App(frontmatter: "gumroad: {id: 'test', price: 6}")
		let content = SiteContent.test(apps: [app], pages: [page], buildDate: today.foundationDate, project: project)

		#expect(content.sale(of: app)?.name == "Winter Offer")
		#expect(page.markdown.html.rawValue.contains(#"src="/test/icon.png""#))
	}
}
