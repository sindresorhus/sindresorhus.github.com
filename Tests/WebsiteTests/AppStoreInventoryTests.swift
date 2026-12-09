import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct AppStoreInventoryTests {
	@Test(.temporaryDirectory)
	func `a Mac record returned by both lookups counts as one platform`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1": #"{"results":[{"kind":"software","trackId":1,"supportedDevices":["MacDesktop-MacDesktop"],"version":"1.0","fileSizeBytes":"2000000","averageUserRating":4,"userRatingCount":10}]}"#,
			"https://itunes.apple.com/lookup?id=1&entity=desktopSoftware": #"{"results":[{"kind":"software","trackId":1,"supportedDevices":["MacDesktop-MacDesktop"],"version":"2.0","fileSizeBytes":"3000000","averageUserRating":5,"userRatingCount":20}]}"#,
		])
		let results = try await AppStoreInfo.lookup(ids: [1], nativeMacIDs: [1], cache: cache, warnings: WarningCollector())
		let record = try #require(results.records[1])
		let app = try await App(frontmatter: "appStoreID: 1")

		#expect(record.version == "2.0")
		#expect(record.rating?.count == 20)
		#expect(record.rating?.average == 5)
		#expect(record.iOSFileSize == nil)
		#expect(AppListing(app: app, appStoreInfo: record).fileSizeTexts == ["3 MB"])
	}

	@Test(.temporaryDirectory)
	func `a Mac lookup does not replace records for apps without a native Mac version`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"results":[{"kind":"mac-software","trackId":1},{"kind":"software","trackId":2,"version":"1.0","supportedDevices":["iPhone-iPhone"]}]}"#,
			"https://itunes.apple.com/lookup?id=1,2&entity=desktopSoftware": #"{"results":[{"kind":"mac-software","trackId":1,"version":"3.0"},{"kind":"software","trackId":2,"version":"2.0","supportedDevices":["MacDesktop-MacDesktop"]}]}"#,
		])

		let lookup = try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1], cache: cache, warnings: WarningCollector())
		#expect(lookup.records[1]?.version == "3.0")
		#expect(lookup.records[2]?.version == "1.0")
		#expect(lookup.records[2]?.listedPlatforms == [.iOS])
	}

	@Test(.temporaryDirectory, arguments: [false, true])
	func `an absent Mac ID is only verified when its lookup succeeds`(hasMacResponse: Bool) async throws {
		let macRecords = hasMacResponse ? #"{"kind":"mac-software","trackId":1,"version":"2.0"}"# : ""
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2,3": #"{"results":[{"kind":"software","trackId":1,"version":"1.0"}]}"#,
			"https://itunes.apple.com/lookup?id=1,2,3&entity=desktopSoftware": #"{"results":[\#(macRecords)]}"#,
		])
		let warnings = WarningCollector()
		let lookup = try await AppStoreInfo.lookup(ids: [1, 2, 3], nativeMacIDs: [1, 2], cache: cache, warnings: warnings)

		#expect(lookup.records[1]?.version == (hasMacResponse ? "2.0" : "1.0"))
		#expect(lookup.missingIDs == (hasMacResponse ? [2, 3] : [3]))
		#expect(warnings.all.count == (hasMacResponse ? 0 : 1))
	}

	@Test(.temporaryDirectory)
	func `both lookup responses keep the first app record for each ID`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1": #"{"results":[{"kind":"software","trackId":1,"fileSizeBytes":"2000000"},{"kind":"software","trackId":1,"fileSizeBytes":"3000000"}]}"#,
			"https://itunes.apple.com/lookup?id=1&entity=desktopSoftware": #"{"results":[{"kind":"software","trackId":1,"version":"2.0"},{"kind":"software","trackId":1,"version":"3.0"}]}"#,
		])

		let apps = try await AppStoreInfo.lookup(ids: [1], nativeMacIDs: [1], cache: cache, warnings: WarningCollector()).records
		let app = try #require(apps[1])
		#expect(app.version == "2.0")
		#expect(app.iOSFileSize == 2_000_000)
	}

	@Test(.temporaryDirectory)
	func `a universal app labels its Mac size when the iPhone size is unavailable`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1": #"{"results":[{"kind":"software","trackId":1}]}"#,
			"https://itunes.apple.com/lookup?id=1&entity=desktopSoftware": #"{"results":[{"kind":"software","trackId":1,"fileSizeBytes":"2000000"}]}"#,
		])
		let apps = try await AppStoreInfo.lookup(ids: [1], nativeMacIDs: [1], cache: cache, warnings: WarningCollector()).records
		let info = try #require(apps[1])
		let app = try await App(platforms: [.macOS, .iOS], frontmatter: "appStoreID: 1")
		let listing = AppListing(app: app, appStoreInfo: info)

		#expect(listing.fileSizeTexts == ["2 MB on Mac"])
	}

	@Test(.temporaryDirectory)
	func `a universal app shows its iPhone size when the Mac size is unavailable`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1": #"{"results":[{"kind":"software","trackId":1,"fileSizeBytes":"2000000"}]}"#,
			"https://itunes.apple.com/lookup?id=1&entity=desktopSoftware": #"{"results":[{"kind":"software","trackId":1,"version":"2.1"}]}"#,
		])
		let apps = try await AppStoreInfo.lookup(ids: [1], nativeMacIDs: [1], cache: cache, warnings: WarningCollector()).records
		let info = try #require(apps[1])
		let app = try await App(platforms: [.macOS, .iOS], frontmatter: "appStoreID: 1")
		let listing = AppListing(app: app, appStoreInfo: info)

		#expect(listing.fileSizeTexts == ["2 MB on iPhone and iPad"])
	}

	@Test(.temporaryDirectory, arguments: [false, true])
	func `a universal app uses one Mac release even when its facts are sparse`(hasMacFacts: Bool) async throws {
		let macDetails = hasMacFacts ? #","version":"2.1","currentVersionReleaseDate":"2026-10-25T00:00:00Z","minimumOsVersion":"26.2","fileSizeBytes":"2000""# : ""
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1": #"{"results":[{"kind":"software","trackId":1,"version":"1.0","currentVersionReleaseDate":"2026-10-01T00:00:00Z","minimumOsVersion":"18.0","fileSizeBytes":"1000"}]}"#,
			"https://itunes.apple.com/lookup?id=1&entity=desktopSoftware": #"{"results":[{"kind":"software","trackId":1\#(macDetails)}]}"#,
		])

		let apps = try await AppStoreInfo.lookup(ids: [1], nativeMacIDs: [1], cache: cache, warnings: WarningCollector()).records
		let app = try #require(apps[1])
		let macDate = try Date("2026-10-25T00:00:00Z", strategy: .iso8601)

		#expect(app.version == (hasMacFacts ? "2.1" : nil))
		#expect(app.currentVersionReleaseDate == (hasMacFacts ? macDate : nil))
		#expect(app.minimumOSVersion == (hasMacFacts ? OSVersion("26.2") : nil))
		#expect(app.fileSize == (hasMacFacts ? 2000 : nil))
		#expect(app.iOSFileSize == 1000)
	}

	@Test(.temporaryDirectory)
	func `a complete native App Store lookup can stand alone when the main lookup is empty`() async throws {
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1": #"{"results":[]}"#,
			"https://itunes.apple.com/lookup?id=1&entity=desktopSoftware": #"{"results":[{"kind":"mac-software","trackId":1,"version":"2.0"}]}"#,
		])

		let apps = try await AppStoreInfo.lookup(ids: [1], nativeMacIDs: [1], cache: cache, warnings: WarningCollector()).records
		let app = try #require(apps[1])
		#expect(app.isMacApp)
		#expect(app.version == "2.0")
	}

	@Test(.temporaryDirectory, arguments: [false, true])
	func `a universal app can use its native Mac record when the plain lookup omits it`(hasPlainResults: Bool) async throws {
		let plainResults = hasPlainResults ? #"{"kind":"mac-software","trackId":1}"# : ""
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"results":[\#(plainResults)]}"#,
			"https://itunes.apple.com/lookup?id=1,2&entity=desktopSoftware": #"{"results":[{"kind":"mac-software","trackId":1},{"kind":"software","trackId":2,"supportedDevices":["MacDesktop-MacDesktop"],"version":"2.0"}]}"#,
		])

		let apps = try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1, 2], cache: cache, warnings: WarningCollector()).records
		let app = try #require(apps[2])
		#expect(app.listedPlatforms == [.macOS])
		#expect(app.version == "2.0")
	}
}
