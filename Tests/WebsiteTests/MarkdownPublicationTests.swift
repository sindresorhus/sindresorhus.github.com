import Foundation
import SiteKit
import Testing
@testable import Website

struct MarkdownPublicationTests {
	@Test
	func `concurrent Markdown routes agree on the published document and its byte count`() async throws {
		let paragraph = String(repeating: "水 ", count: 26_000).trimmingCharacters(in: .whitespaces)
		let page = try await MarkdownPage(
			markdown: "---\ntitle: 'Sample'\n---\n\n\(paragraph)",
			slug: "sample"
		)
		let routes = Site(content: .test(pages: [page])).textFileRoutes
		let pageRoute = try #require(routes.first { $0.path == page.path.markdownCopy })
		let indexRoute = try #require(routes.first { $0.path == #path("/llms.txt") })
		let combinedRoute = try #require(routes.first { $0.path == #path("/llms-full.txt") })

		async let pageBytes = pageRoute.renderedFile()
		async let indexBytes = indexRoute.renderedFile()
		async let combinedBytes = combinedRoute.renderedFile()
		let (copy, index, combined) = try await (pageBytes, indexBytes, combinedBytes)

		#expect(copy.last == 10)
		#expect(combined.range(of: copy) != nil)
		#expect((100_000..<140_000).contains(combined.count))
		#expect(String(decoding: index, as: UTF8.self).contains("0.1 MB, about 30,000 tokens"))
	}
}
