import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ExternalDataSecondRoundCoverageTests {
	@Test(.temporaryDirectory)
	func `a song returned for an App Store ID is not evidence that the app exists`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"results":[{"kind":"song","trackId":1,"trackName":"A song"},{"kind":"software","trackId":2}]}"#,
		])
		let warnings = WarningCollector()
		let lookup = try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [], cache: cache, warnings: warnings)

		#expect(Set(lookup.records.keys) == [2])
		#expect(lookup.missingIDs == [1])
		#expect(warnings.all.isEmpty)
	}

	@Test(arguments: [
		("macOS only", nil as String?),
		("Apple silicon, macOS 26.1.2 or later", "26.1" as String?),
		("macOS 26.2 or macOS 27", "26.2" as String?),
	])
	func `Gumroad requirements keep the first complete version when there is one`(requirement: String, version: String?) throws {
		let data = try JSONSerialization.data(withJSONObject: ["price_cents": 499, "attributes": [["name": "Requires", "value": requirement]]])
		let product = try JSONDecoder().decode(GumroadProduct.self, from: data)

		#expect(product.requirement == requirement)
		#expect(product.requiredOSVersion?.description == version)
	}

	@Test(.temporaryDirectory)
	func `npm search data stays available when the registry download total fails`() async throws {
		let cache = try ResponseCache.npm(
			search: #"{"total":1,"objects":[{"package":{"name":"chalk","version":"6.0.0","date":"2026-04-01T00:00:00Z"},"downloads":{"weekly":100}}]}"#,
			registryDownloads: #"{"error":"Downloads unavailable"}"#
		)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == 1)
		#expect(statistics.weeklyDownloads == 100)
		#expect(statistics.downloadShare == nil)
		#expect(warnings.all.count == 1)
		#expect(warnings.all.first?.message.contains("downloads of all of npm") == true)
	}
}
