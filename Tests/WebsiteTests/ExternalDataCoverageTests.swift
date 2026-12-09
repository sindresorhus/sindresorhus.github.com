import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ExternalDataCoverageTests {
	@Test(.temporaryDirectory, arguments: [
		("github.com/sindresorhus…", "https://github.com/sindresorhus/eslint-cssicorn", "github.com/sindresorhus/eslint-cssicorn"),
		("github.com/sindresorhus...", "https://github.com/sindresorhus/eslint-cssicorn", "github.com/sindresorhus/eslint-cssicorn"),
		("sindresorhus.com/supercharge#...", "https://sindresorhus.com/supercharge#auto-quit-apps", "sindresorhus.com/supercharge#auto-quit-apps"),
		("www.example.com/tools?mode=q…", "https://www.example.com/tools?mode=quick&theme=dark", "www.example.com/tools?mode=quick&theme=dark"),
		("example.com/123456789012...", "https://example.com:443/1234567890123456789", "example.com/1234567890123456789"),
	])
	func `a shortened Bluesky link shows its full destination without the scheme`(label: String, url: String, expanded: String) async throws {
		let destination = try #require(URL(string: url))
		let feed = #"""
			{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/example","record":{"text":"\#(label)","createdAt":"2026-10-01T18:04:23Z","facets":[
				{"index":{"byteStart":0,"byteEnd":\#(label.utf8.count)},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"\#(destination.absoluteString)"}]}
			]}}}]}
			"""#
		let cache = try ResponseCache(responses: [BlueskyPost.feedURL.absoluteString: feed])
		let post = try #require(try await BlueskyPost.latest(cache: cache))

		#expect(post.segments == [.init(text: expanded, link: destination)])
	}

	@Test(.temporaryDirectory)
	func `unsorted Bluesky facets keep the first nonoverlapping links and preserve the full text`() async throws {
		let feed = #"""
			{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/example","record":{"text":"🦄 abc def ghi","createdAt":"2026-10-01T18:04:23Z","facets":[
				{"index":{"byteStart":13,"byteEnd":16},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"https://example.com/last"}]},
				{"index":{"byteStart":6,"byteEnd":12},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"https://example.com/overlap"}]},
				{"index":{"byteStart":5,"byteEnd":8},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"https://example.com/first"}]}
			]}}}]}
			"""#
		let cache = try ResponseCache(responses: [BlueskyPost.feedURL.absoluteString: feed])
		let post = try #require(try await BlueskyPost.latest(cache: cache))

		#expect(post.segments == [
			.init(text: "🦄 ", link: nil),
			.init(text: "abc", link: #URL("https://example.com/first")),
			.init(text: " def ", link: nil),
			.init(text: "ghi", link: #URL("https://example.com/last")),
		])
		#expect(post.url == #URL("https://bsky.app/profile/sindresorhus.com/post/example"))
	}

	@Test(.temporaryDirectory)
	func `an npm search that ends at an exact page boundary still returns complete totals`() async throws {
		let entries = (1...250).map { #"{"package":{"name":"package-\#($0)","version":"1.0.0","date":"2026-10-05T14:57:36Z"},"downloads":{"weekly":2}}"# }
		let cache = try ResponseCache.npm(
			search: #"{"objects":[\#(entries.joined(separator: ","))],"total":250}"#,
			searchPages: [250: #"{"error":"No next page"}"#]
		)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == 250)
		#expect(statistics.packages?.first?.name == "package-1")
		#expect(statistics.packages?.last?.name == "package-250")
		#expect(statistics.weeklyDownloads == 500)
		#expect(warnings.all.isEmpty)
	}

	@Test(.temporaryDirectory)
	func `a later GitHub release without notes supersedes an older version with notes`() async throws {
		let body = #"""
			[
				{"tag_name":"v2.0","html_url":"https://github.com/sindresorhus/test/releases/tag/v2.0","published_at":"2026-05-01T00:00:00Z","draft":false,"prerelease":false,"body":"Older release notes."},
				{"tag_name":"2.0","html_url":"https://github.com/sindresorhus/test/releases/tag/2.0","published_at":"2026-05-02T00:00:00Z","draft":false,"prerelease":false,"body":null},
				{"tag_name":"2.0","html_url":"https://github.com/sindresorhus/test/releases/tag/2.0","published_at":"2026-05-03T00:00:00Z","draft":false,"prerelease":true,"body":"Preview release notes."}
			]
			"""#
		let cache = try ResponseCache(responses: ["https://api.github.com/repos/sindresorhus/test/releases?per_page=100&page=1": body])
		let releases = try await GitHub(token: nil, cache: cache).releases(repository: #repository("sindresorhus/test"))
		let release = try #require(releases.first)

		#expect(releases.count == 1)
		#expect(release.tag == "2.0")
		#expect(release.publishedAt == Date(year: 2026, month: 5, day: 2))
		#expect(release.notes.rawValue.isEmpty)
	}
}
