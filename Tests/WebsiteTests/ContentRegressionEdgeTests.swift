import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ContentRegressionEdgeTests {
	@Test(arguments: [
		"chalk/chalk",
		"github:chalk/chalk",
		"chalk/chalk#main",
		"github:chalk/chalk.git#feature/branch",
		"github:chalk/chalk#semver:^5.0.0",
		"https://GitHub.com:443/chalk/chalk.git#main",
		"git+ssh://git@github.com/chalk/chalk.git#main",
		"git+ssh://git@github.com:chalk/chalk.git#main",
		"git@github.com:chalk/chalk.git",
	])
	func `npm GitHub links accept normal URL and Git shorthand forms`(link: String) {
		#expect(GitHubRepositoryName(npmRepositoryLink: link) == #repository("chalk/chalk"))
	}

	@Test(arguments: [
		(#"<a href='/about?first=1&amp;second=2'>About</a><img src="//other.example/photo.png" data-src="/unchanged">"#, #"<a href='https://sindresorhus.com/about?first=1&amp;second=2'>About</a><img src="//other.example/photo.png" data-src="/unchanged">"#),
		(#"<a href='&#47;about'>About</a><img src="/&#x2F;other.example/photo.png">"#, #"<a href='https://sindresorhus.com&#47;about'>About</a><img src="/&#x2F;other.example/photo.png">"#),
	])
	func `absolute HTML copy links keep escapes and preserve external hosts`(source: String, expected: String) {
		let html = HTMLFragment(rawValue: source).resolvingRootRelativeLinks(site: Site.origin)

		#expect(html.rawValue == expected)
	}

	@Test(.temporaryDirectory)
	func `a Bluesky facet that ends inside a multibyte character leaves plain text`() async throws {
		let feed = #"""
		{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/test","record":{"text":"Open 🦄","createdAt":"2026-10-01T18:04:23Z","facets":[
			{"index":{"byteStart":0,"byteEnd":7},"features":[{"$type":"app.bsky.richtext.facet#link","uri":"https://example.org"}]}
		]}}}]}
		"""#
		let cache = try ResponseCache(responses: [BlueskyPost.feedURL.absoluteString: feed])
		let post = try await BlueskyPost.latest(cache: cache)

		#expect(post?.segments == [.init(text: "Open 🦄", link: nil)])
	}

	@Test(.temporaryDirectory)
	func `numbered screenshots keep natural order and a bare name has no number`() async throws {
		let project = try Project.testSite(files: ["content/apps/sample/index.md": App.testMarkdown()])
		let directory = project.root.appending(path: "content/apps/sample")
		let image = try Data(contentsOf: Project.website.root.appending(path: "content/apps/dato/icon.png"))
		try image.write(to: directory.appending(path: "screenshot001.png"))
		try image.write(to: directory.appending(path: "screenshot0.png"))
		try image.write(to: directory.appending(path: "screenshot2.png"))
		try image.write(to: directory.appending(path: "screenshot10.png"))
		try image.write(to: directory.appending(path: "screenshot.png"))

		let screenshots = try await MediaAsset.discover(in: #path("/sample"), project: project, videoPublicationDates: [:]).compactMap(\.screenshot)

		#expect(screenshots.compactMap(\.number) == [0, 1, 2, 10])
		#expect(screenshots.count { $0.number == nil } == 1)
	}

	@Test(.temporaryDirectory)
	func `an oversized screenshot number is reported at its file`() async throws {
		let project = try Project.testSite(files: ["content/apps/sample/index.md": App.testMarkdown()])
		let name = "screenshot\(String(repeating: "9", count: 40)).png"
		let file = project.root.appending(path: "content/apps/sample/\(name)")
		let image = try Data(contentsOf: Project.website.root.appending(path: "content/apps/dato/icon.png"))
		try image.write(to: file)

		let error = try await #require(throws: ContentError.self) {
			try await MediaAsset.discover(in: #path("/sample"), project: project, videoPublicationDates: [:])
		}

		#expect(error.file?.lastPathComponent == name)
		#expect(error.reason.contains("screenshot number is too large"))
	}

	@Test(.temporaryDirectory)
	func `the Mac lookup cannot supply an unmatched iPhone app or an unrequested record`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"results":[{"kind":"software","trackId":1,"version":"1.0"}]}"#,
			"https://itunes.apple.com/lookup?id=1,2&entity=desktopSoftware": #"{"results":[{"kind":"software","trackId":2,"version":"2.0"},{"kind":"mac-software","trackId":3,"version":"3.0"}]}"#,
		])
		let apps = try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1, 2], cache: cache, warnings: WarningCollector()).records

		#expect(Set(apps.keys) == [1])
	}

	@Test(.temporaryDirectory)
	func `a partial Mac lookup cannot stand in for an empty main lookup`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"results":[]}"#,
			"https://itunes.apple.com/lookup?id=1,2&entity=desktopSoftware": #"{"results":[{"kind":"mac-software","trackId":1,"version":"2.0"}]}"#,
		])

		let error = try await #require(throws: (any Error).self) {
			try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1, 2], cache: cache, warnings: WarningCollector()).records
		}
		#expect(error.descriptiveMessage == "The App Store lookup returned no results.")
	}

	@Test
	func `the privacy policy copy command keeps quotes and exclamation marks literal`() async throws {
		let app = try await App(title: #"Quick "Copy"!"#, frontmatter: "hasNoNetworkAccess: true")
		let html = try PrivacyPolicyPage(app: app).renderedHTML()

		#expect(html.contains(#"text="codesign -d --entitlements - '/Applications/Quick &quot;Copy&quot;!.app'""#))
	}

	@Test(arguments: ["Owner's App", "Owner'\u{301}s App"])
	func `the privacy policy copy command escapes the apostrophe scalar`(title: String) async throws {
		let markdown = App.testMarkdown(frontmatter: "hasNoNetworkAccess: true").replacing("title: 'Test'", with: "title: \"\(title)\"")
		let app = try await App(markdown: markdown)
		let html = try PrivacyPolicyPage(app: app).renderedHTML()
		let suffix = title.utf8.dropFirst("Owner'".utf8.count)
		let command = "codesign -d --entitlements - '/Applications/Owner'\\''\(String(decoding: suffix, as: UTF8.self)).app'"

		#expect(html.contains("text=\"\(command)\""))
	}
}
