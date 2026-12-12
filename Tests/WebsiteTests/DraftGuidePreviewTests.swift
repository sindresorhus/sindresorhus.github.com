import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct DraftGuidePreviewTests {
	@Test(.temporaryDirectory, arguments: [false, true])
	func `draft guides are published only in preview when shape and apps resolve`(isPreview: Bool) async throws {
		let project = try Project.testSite(files: [
			"content/apps/test.md": App.testMarkdown(),
			"content/guides/ready.md": Guide.testMarkdown(frontmatter: "isDraft: true"),
			"content/guides/unfinished.md": Guide.testMarkdown(
				frontmatter: "isDraft: true",
				body: "Work in progress.\n\n## Without an app\n\nBuilt-in instructions.\n\n<br>\n\n<!-- TODO: Finish the guide. -->"
			),
			"content/guides/unresolved.md": Guide.testMarkdown(
				apps: "['missing']",
				frontmatter: "isDraft: true"
			),
		])

		let content = try await SiteContent.load(from: project, externalData: .none, includesDrafts: isPreview)
		let draftPaths: Set<RoutePath> = isPreview ? [#path("/guides/ready"), #path("/og/guides/ready.jpg")] : []
		let routes = Site(content: content).draftRoutes
		#expect(Set(routes.map(\.path)) == draftPaths)
		if isPreview {
			let route = try #require(routes.first { $0.path == #path("/guides/ready") })
			#expect(try !route.renderedHTML().contains(#"href="/guides/mac""#))
		}
		#expect(content.draftFile(ofLink: "/guides/ready")?.lastPathComponent == "ready.md")
		#expect(content.draftFile(ofLink: "/guides/unfinished")?.lastPathComponent == "unfinished.md")
		#expect(content.draftFile(ofLink: "/guides/unresolved")?.lastPathComponent == "unresolved.md")

		let warnings = content.warnings.filter { $0.kind == .unfinishedDraftGuide }
		#expect(warnings.count { $0.location?.file?.lastPathComponent == "unfinished.md" } == (isPreview ? 2 : 0))
		#expect(warnings.count { $0.location?.file?.lastPathComponent == "unresolved.md" } == (isPreview ? 1 : 0))
		#expect(warnings.count == (isPreview ? 3 : 0))

		let unfinished = project.root.appending(path: "content/guides/unfinished.md")
		let checks = await content.warnings(published: PublishedSite(routeFiles: [:], publicFiles: []), routes: [], textFiles: [unfinished])
		let textWarnings = checks.warnings.filter { $0.location?.file?.lastPathComponent == "unfinished.md" }
		#expect(textWarnings.contains { $0.kind == .lineBreakSpacer } == isPreview)
		#expect(!textWarnings.contains { $0.kind == .todo })
	}
}
