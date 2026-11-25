import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ReleaseVersionRegressionTests {
	@Test(.temporaryDirectory)
	func `reissued versions keep one release page heading and feed item`() async throws {
		let body = """
			[
				{"tag_name":"v2.0.0","html_url":"https://github.com/sindresorhus/test/releases/tag/v2.0.0","published_at":"2026-05-01T00:00:00Z","draft":false,"prerelease":false,"body":"Original notes."},
				{"tag_name":"2.0.0","html_url":"https://github.com/sindresorhus/test/releases/tag/2.0.0","published_at":"2026-05-02T00:00:00Z","draft":false,"prerelease":false,"body":"Corrected notes."},
				{"tag_name":"v1.5.0","html_url":"https://github.com/sindresorhus/test/releases/tag/v1.5.0","published_at":"2026-04-01T00:00:00Z","draft":false,"prerelease":false,"body":"Previous notes."},
				{"tag_name":"1.0.0","html_url":"https://github.com/sindresorhus/test/releases/tag/1.0.0","published_at":"2026-03-01T00:00:00Z","draft":false,"prerelease":false,"body":"Unprefixed release notes."}
			]
			"""
		let cache = try ResponseCache(responses: ["https://api.github.com/repos/sindresorhus/test/releases?per_page=100&page=1": body])
		let github = GitHub(token: nil, cache: cache)
		let releases = try await github.releases(repository: #repository("sindresorhus/test"))
		#expect(releases.map(\.tag) == ["2.0.0", "v1.5.0", "1.0.0"])
		let app = try await App(frontmatter: "releasesRepository: 'sindresorhus/test'")
		let notes = try #require(app.releaseNotes)
		let content = SiteContent.test(apps: [app], appData: .init(releases: [notes.repository: releases]))
		let routes = Site(content: content).routes()
		let pageRoute = try #require(routes.first { $0.path == notes.path })
		let html = try pageRoute.renderedHTML()

		#expect(html.ranges(of: #"id="2.0.0""#).count == 1)
		#expect(html.contains("Corrected notes."))
		#expect(!html.contains("Original notes."))

		let feedRoute = try #require(routes.first { $0.path == notes.feed.path })
		let xml = String(decoding: try await feedRoute.renderedFile(), as: UTF8.self)
		#expect(xml.contains("Corrected notes."))
		#expect(xml.contains("Previous notes."))
		#expect(xml.contains("Unprefixed release notes."))
	}
}
