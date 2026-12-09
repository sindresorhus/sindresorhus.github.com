import Foundation
import SiteKit
import Testing
@testable import Website

struct AppListingSizeTests {
	@Test(arguments: [1, 420_000, 499_999, 500_000] as [Int64])
	func `an app up to half a megabyte does not report a zero download size`(bytes: Int64) async throws {
		let app = try await App(frontmatter: "appStoreID: 123")
		let info = try AppStoreInfo(json: #"{"trackId":123,"fileSizeBytes":"\#(bytes)"}"#)

		#expect(AppListing(app: app, appStoreInfo: info).fileSizeTexts == [bytes.formatted(.siteFileSize)])
	}
}
