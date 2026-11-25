import CryptoKit
import Foundation
import TestSupport
import Testing
@testable import SiteKit
@testable import Website

struct MarkdownIconStateTests {
	@Test(.temporaryDirectory)
	func `a shortcut makes its JPEG XL copy from the PNG bytes it publishes`() async throws {
		// A file at the old staging directory prevents a reread from a shared shortcut path.
		let project = try Project.testSite(files: [".cache/shortcut-icons": "The PNG does not need to be staged."])
		let id = try #require(Shortcut.ID(link: "https://www.icloud.com/shortcuts/41adf21d1bea44499d5034864687d01d"))
		let iconURL = #URL("https://example.com/icon.png")
		let cacheDirectory = try URL.temporaryDirectory()
		let cache = try ResponseCache(
			responses: [
				"https://www.icloud.com/shortcuts/api/records/\(id)": #"{"fields":{"name":{"value":"Example Shortcut"},"icon":{"value":{"downloadURL":"https://example.com/icon.png","fileChecksum":"dato-icon"}}}}"#,
			],
			directory: cacheDirectory
		)
		let source = Project.website.publicFile(#path("/dato/icon.png"))
		let icon = try Data(contentsOf: source)
		try ResponseCache.writeFixture(for: URLRequest(url: iconURL), body: icon, directory: cacheDirectory)
		let key = SHA256.hash(data: Data("shortcut-icon:dato-icon".utf8)).hexString
		try cacheDirectory.appending(path: "\(URLRequest(url: iconURL).responseCacheKey).json").copy(to: cacheDirectory.appending(path: "\(key).json"))

		let warnings = WarningCollector()
		let shortcuts = await Shortcut.load(ids: [id], cache: cache, project: project, warnings: warnings)
		let shortcut = try #require(shortcuts[id])
		let copy = try #require(shortcut.iconJPEGXL)
		try #require(copy.file.isFile)
		let expected = try #require(try await source.jpegXLVersion(cacheDirectory: project.root.appending(path: ".cache/jpeg-xl")))

		#expect(warnings.all.isEmpty)
		#expect(shortcut.icon == icon)
		#expect(shortcut.iconPath == id.iconPath)
		#expect(copy.path == id.iconPath.replacingPathExtension("jxl"))
		#expect(copy.file == expected)
	}

	@Test(.temporaryDirectory)
	func `an app page shows the first icon for each app and shortcut link`() async throws {
		let project = try Project.testSite(files: [
			"content/apps/other/index.md": App.testMarkdown(title: "Other"),
			"content/apps/other/icon.png": "",
		])
		let shortcutID = try #require(Shortcut.ID(link: "https://www.icloud.com/shortcuts/41adf21d1bea44499d5034864687d01d"))
		let iconURL = #URL("https://example.com/icon.png")
		let cacheDirectory = try URL.temporaryDirectory()
		let cache = try ResponseCache(
			responses: [
				"https://www.icloud.com/shortcuts/api/records/\(shortcutID)": #"{"fields":{"name":{"value":"Example Shortcut"},"icon":{"value":{"downloadURL":"https://example.com/icon.png","fileChecksum":"test"}}}}"#,
				iconURL.absoluteString: "icon",
			],
			directory: cacheDirectory
		)
		// The checksum cache contains a plain payload so this test does not need an image encoder.
		let iconKey = SHA256.hash(data: Data("shortcut-icon:test".utf8)).hexString
		try cacheDirectory.appending(path: "\(URLRequest(url: iconURL).responseCacheKey).json").copy(to: cacheDirectory.appending(path: "\(iconKey).json"))
		let warnings = WarningCollector()
		let file = try MarkdownFile(
			contents: App.testMarkdown(body: "Use [Other](/other) with [Example Shortcut](\(shortcutID.url)). You can open [Other](/other) or run [Example Shortcut](\(shortcutID.url)) again."),
			url: project.contentDirectory.appending(path: "apps/test.md"),
			relativeTo: App.directory.fileURL(in: project.root)
		)
		let app = try await App(file: file.decoded(), sharedQuestions: .empty, project: project) { ids in
			await Shortcut.load(
				ids: ids,
				cache: cache,
				project: project,
				warnings: warnings
			)
		}
		let html = app.markdown.html.rawValue

		#expect(warnings.all.isEmpty)
		#expect(html.ranges(of: #"src="/other/icon.png""#).count == 1)
		#expect(html.ranges(of: #"src="\#(shortcutID.iconPath)""#).count == 1)
		#expect(html.contains(#"<a href="/other">Other</a>"#))
		#expect(html.contains(#"<a href="\#(shortcutID.url)">Example Shortcut</a>"#))
	}
}
