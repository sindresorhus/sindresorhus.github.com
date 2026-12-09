import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ExternalDataThirdRoundCoverageTests {
	@Test
	func `an unreadable appcast date leaves its other release facts available`() throws {
		let xml = """
		<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
			<channel><item>
				<sparkle:minimumSystemVersion>26.4</sparkle:minimumSystemVersion>
				<sparkle:shortVersionString>2.0</sparkle:shortVersionString>
				<enclosure url="https://example.com/Example.zip" length="1234"/>
				<pubDate>Unknown</pubDate>
			</item></channel>
		</rss>
		"""
		let appcast = try Appcast(xml: Data(xml.utf8))

		#expect(appcast.releaseDate == nil)
		#expect(appcast.version == "2.0")
		#expect(appcast.minimumSystemVersion == OSVersion("26.4"))
		#expect(appcast.fileSize == 1234)
	}

	@Test(arguments: [
		"https://example.com/shortcuts/41adf21d1bea44499d5034864687d01d",
		"https://www.icloud.com/shortcuts/41adf21d1bea44499d5034864687d01d/edit",
		"https://www.icloud.com/shortcuts/41adf21d1bea44499d5034864687d01",
	])
	func `an unrelated link does not identify an iCloud shortcut`(link: String) {
		#expect(Shortcut.ID(link: link) == nil)
	}

	@Test(.temporaryDirectory)
	func `an authored Bluesky link label keeps its own ellipsis`() async throws {
		let label = "See the release notes…"
		let destination = #URL("https://example.com/release")
		let feed = #"""
		{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/example","record":{"text":"\#(label)","createdAt":"2026-10-01T18:04:23Z","facets":[
			{"index":{"byteStart":0,"byteEnd":\#(label.utf8.count)},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"\#(destination.absoluteString)"}]}
		]}}}]}
		"""#
		let cache = try ResponseCache(responses: [BlueskyPost.feedURL.absoluteString: feed])
		let post = try #require(try await BlueskyPost.latest(cache: cache))

		#expect(post.segments == [.init(text: label, link: destination)])
	}
}
