import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct DataRoundRegressionTests {
	@Test(.temporaryDirectory)
	func `release fragments point back to the original GitHub release`() async throws {
		let body = #"[{"tag_name":"v2.0.0","html_url":"https://github.com/sindresorhus/test/releases/tag/v2.0.0","published_at":"2026-01-01T00:00:00Z","draft":false,"prerelease":false,"body":"[Read the migration guide](#migration)\n\n## Migration\n\nChange the configuration."}]"#
		let cache = try ResponseCache(responses: ["https://api.github.com/repos/sindresorhus/test/releases?per_page=100&page=1": body])
		let github = GitHub(token: nil, cache: cache)
		let releases = try await github.releases(repository: #repository("sindresorhus/test"))
		let notes = try #require(releases.first).notes.rawValue

		#expect(notes.contains(#"href="https://github.com/sindresorhus/test/releases/tag/v2.0.0#migration""#))
	}

	@Test
	func `the open source release list leaves out packages from app release repositories`() async throws {
		let repository = #repository("sindresorhus/test-app-meta")
		let app = try await App(frontmatter: "releasesRepository: '\(repository)'", slug: "test-app")
		let packages = [Self.package(name: "test-app", repository: repository), Self.package(name: "test-library", repository: #repository("sindresorhus/test-library"))]
		let html = try await Self.nowHTML(apps: [app], packages: packages)

		#expect(!html.contains("npmjs.com/package/test-app"))
		#expect(html.contains("npmjs.com/package/test-library"))
	}

	@Test
	func `the open source release list identifies projects by repository`() async throws {
		let individualRepository = #repository("sindresorhus/example")
		let organizationRepository = #repository("chalk/example")
		let releases = [Self.release(for: individualRepository), Self.release(for: organizationRepository)]
		let packages = [Self.package(name: "renamed-library", repository: individualRepository)]
		let html = try await Self.nowHTML(packages: packages, releases: releases)

		#expect(html.contains("github.com/sindresorhus/example/releases/tag/v2.0.0"))
		#expect(html.contains("github.com/chalk/example/releases/tag/v2.0.0"))
		#expect(!html.contains("npmjs.com/package/renamed-library"))
	}

	private static let testDate = Date(timeIntervalSince1970: 1_791_374_400)

	private static func package(name: String, repository: GitHubRepositoryName) -> NPMStatistics.Package {
		NPMStatistics.Package(
			name: name,
			version: "2.0.0",
			description: nil,
			date: testDate,
			weeklyDownloads: 100,
			dependentCount: nil,
			repository: repository
		)
	}

	private static func release(for repository: GitHubRepositoryName) -> OpenSourceRelease {
		OpenSourceRelease(
			repository: repository,
			tag: "v2.0.0",
			url: repository.url.appending(path: "releases/tag/v2.0.0"),
			date: testDate.addingTimeInterval(-3600)
		)
	}

	private static func nowHTML(apps: [App] = [], packages: [NPMStatistics.Package], releases: [OpenSourceRelease] = []) async throws -> String {
		var statistics = NPMStatistics()
		statistics.search = .complete(total: packages.count, packages: packages)
		var activity = RecentActivity()
		activity.releases = releases
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let content = SiteContent.test(
			apps: apps,
			pages: [page],
			npmStatistics: statistics,
			recentActivity: activity,
			buildDate: testDate
		)
		return try NowPage(page: page, now: #require(content.now), content: content).renderedHTML()
	}
}
