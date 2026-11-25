import Foundation
import Testing
@testable import Website

struct DataFormattingCoverageTests {
	@Test
	func `appcast values use the Sparkle namespace and the download enclosure`() throws {
		let appcast = try Appcast(xml: Data("""
			<rss xmlns:updates="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:other="https://example.com/other">
			<channel>
				<item>
					<other:minimumSystemVersion>27.0</other:minimumSystemVersion>
					<updates:minimumSystemVersion>26.4</updates:minimumSystemVersion>
					<updates:shortVersionString> 2.0 </updates:shortVersionString>
					<updates:deltas>
						<enclosure url="https://example.com/delta.zip" length="150000"/>
					</updates:deltas>
					<enclosure url='https://example.com/download.zip' length='16227548'/>
				</item>
			</channel>
			</rss>
			""".utf8))

		#expect(appcast.minimumSystemVersion == OSVersion("26.4"))
		#expect(appcast.version == "2.0")
		#expect(appcast.fileSize == 16_227_548)
	}

	@Test
	func `reading time still counts comment syntax displayed inside code examples`() async throws {
		let code = String(repeating: "example ", count: 200)
		let post = try await BlogPost(markdown: """
			---
			title: 'Sample'
			publicationDate: 2026-01-01
			---

			See this example.

			```
			<!-- \(code) -->
			```
			""")

		#expect(post.readingTime == 2)
	}
}
