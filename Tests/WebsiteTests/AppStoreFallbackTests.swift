import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct AppStoreFallbackTests {
	@Test(.temporaryDirectory, arguments: [false, true])
	func `a plain App Store response missing results can fall back to complete native records`(hasCompleteMacResults: Bool) async throws {
		let extra = hasCompleteMacResults ? #",{"kind":"mac-software","trackId":2,"version":"2.0"}"# : ""
		let cache = try ResponseCache(responses: [
			"https://itunes.apple.com/lookup?id=1,2": #"{"errorMessage":"Temporary Apple lookup failure"}"#,
			"https://itunes.apple.com/lookup?id=1,2&entity=desktopSoftware": #"{"results":[{"kind":"mac-software","trackId":1,"version":"1.0"}\#(extra)]}"#,
		])
		let warnings = WarningCollector()

		if hasCompleteMacResults {
			let lookup = try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1, 2], cache: cache, warnings: warnings)
			#expect(lookup.records[1]?.version == "1.0")
			#expect(lookup.records[2]?.version == "2.0")
			#expect(lookup.missingIDs.isEmpty)
			#expect(warnings.all.count == 1)
			#expect(warnings.all.first?.message.contains("uses the Mac App Store records") == true)
		} else {
			await #expect(throws: DecodingError.self) {
				try await AppStoreInfo.lookup(ids: [1, 2], nativeMacIDs: [1, 2], cache: cache, warnings: warnings)
			}
		}
	}
}
