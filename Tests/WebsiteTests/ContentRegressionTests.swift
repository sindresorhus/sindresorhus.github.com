import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ContentRegressionTests {
	@Test(.temporaryDirectory)
	func `a Bluesky facet inside a multibyte character leaves the post text intact`() async throws {
		let feed = #"""
		{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/test","record":{"text":"🦄 Open example.com","createdAt":"2026-10-01T18:04:23Z","facets":[
			{"index":{"byteStart":1,"byteEnd":4},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"https://example.org"}]},
			{"index":{"byteStart":10,"byteEnd":21},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"https://example.com"}]}
		]}}}]}
		"""#
		let cache = try ResponseCache(responses: [BlueskyPost.feedURL.absoluteString: feed])
		let latestPost = try await BlueskyPost.latest(cache: cache)
		let post = try #require(latestPost)

		#expect(post.segments == [
			BlueskyPost.Segment(text: "🦄 Open ", link: nil),
			BlueskyPost.Segment(text: "example.com", link: #URL("https://example.com")),
		])
	}

	@Test(.temporaryDirectory)
	func `screenshot names cannot resolve to the same guide screenshot number`() async throws {
		let project = try Project.testSite(files: ["content/apps/sample/index.md": App.testMarkdown()])
		let directory = project.root.appending(path: "content/apps/sample")
		let image = try Data(contentsOf: Project.website.root.appending(path: "content/apps/dato/icon.png"))
		try image.write(to: directory.appending(path: "screenshot1.png"))
		try image.write(to: directory.appending(path: "screenshot01.png"))

		let error = try await #require(throws: ContentError.self) {
			try await MediaAsset.discover(in: #path("/sample"), project: project, videoPublicationDates: [:])
		}

		#expect(error.reason.contains("screenshot1.png"))
		#expect(error.reason.contains("screenshot01.png"))
	}

	@Test(.temporaryDirectory)
	func `the App Store lookup keeps a native Mac app returned only by the Mac query`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"results":[{"kind":"software","trackId":1,"version":"1.0"}]}"#,
			"https://itunes.apple.com/lookup?id=1,2&entity=desktopSoftware": #"{"results":[{"kind":"mac-software","trackId":2,"version":"2.0","minimumOsVersion":"26.1","fileSizeBytes":"3020"}]}"#,
		])
		let apps = try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1, 2], cache: cache, warnings: WarningCollector()).records
		let macApp = try #require(apps[2])

		#expect(apps[1]?.version == "1.0")
		#expect(macApp.version == "2.0")
		#expect(macApp.listedPlatforms == [.macOS])
		#expect(macApp.minimumOSVersion == OSVersion(major: 26, minor: 1))
		#expect(macApp.fileSize == 3020)
		#expect(macApp.iOSFileSize == nil)
	}

	@Test
	func `the privacy policy copy command keeps shell metacharacters in the app path literal`() async throws {
		let app = try await App(title: "Price $5 & Tools", frontmatter: "hasNoNetworkAccess: true")
		let html = try PrivacyPolicyPage(app: app).renderedHTML()

		#expect(html.contains(#"text="codesign -d --entitlements - '/Applications/Price $5 &amp; Tools.app'""#))
	}

	@Test(.temporaryDirectory)
	func `a feedback title cannot match the slug of another app`() async throws {
		let project = try Project.testSite(files: [
			"content/apps/counter.md": App.testMarkdown(title: "Counter Pro"),
			"content/apps/tally.md": App.testMarkdown(title: "Counter"),
		])
		let errors = try await #require(throws: ContentErrors.self) {
			try await SiteContent.load(from: project, externalData: .none)
		}
		let error = try #require(errors.errors.first { $0.reason.contains("feedback page could open the wrong app") })

		#expect(error.file?.lastPathComponent == "tally.md")
		#expect(error.line == 2)
		#expect(error.reason.contains("Counter Pro"))
	}
}
