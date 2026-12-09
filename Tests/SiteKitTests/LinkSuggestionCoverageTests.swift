import Foundation
import Testing
@testable import SiteKit

struct LinkSuggestionCoverageTests {
	@Test
	func `a link check shares path suggestions without losing authored links or carrying old results forward`() async {
		let first = #"<img src="/assets/baner.png?style=wide"><a href="/unrelated-file-x29.pdf">Download</a>"#
		let second = #"<img src="../assets/baner.png?style=tall"><a href="/unrelated-file-x29.pdf">Download</a>"#
		let routes = [
			Route.page(.root) { first },
			Route.page(#path("/notes/example")) { second },
		]
		let files: [PublishedFilePath: Data] = [
			"index.html": Data(first.utf8),
			"notes/example.html": Data(second.utf8),
		]
		let banner = PublishedAsset(path: #path("/assets/banner.png"), source: URL(filePath: "/public/assets/banner.png"))
		let fixed = PublishedAsset(path: #path("/assets/baner.png"), source: URL(filePath: "/public/assets/baner.png"))
		let validator = LinkValidator(site: SiteOrigin(#URL("https://example.com")))

		let problems = await validator.brokenLinks(in: routes, published: PublishedSite(routeFiles: files, publicFiles: [banner]))
		#expect(problems.count == 4)
		#expect(Set(problems.filter { $0.suggestion == "/assets/banner.png" }.map(\.link)) == ["/assets/baner.png?style=wide", "../assets/baner.png?style=tall"])
		#expect(problems.count { $0.link == "/unrelated-file-x29.pdf" && $0.suggestion == nil } == 2)

		let updated = await validator.brokenLinks(in: routes, published: PublishedSite(routeFiles: files, publicFiles: [banner, fixed]))
		#expect(updated.map(\.link) == ["/unrelated-file-x29.pdf", "/unrelated-file-x29.pdf"])
	}
}
