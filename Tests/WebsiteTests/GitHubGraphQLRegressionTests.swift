import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct GitHubGraphQLRegressionTests {
	@Test(.temporaryDirectory, arguments: [false, true])
	func `a GitHub profile response with GraphQL errors is discarded even with usable data`(hasPartialData: Bool) async throws {
		let directory = try URL.temporaryDirectory()
		let query = "{ user(login: \"sindresorhus\") { sponsors { totalCount } issueComments { totalCount } contributionsCollection { contributionCalendar { totalContributions weeks { contributionDays { date contributionCount } } } } } }"
		var request = URLRequest(url: #URL("https://api.github.com/graphql"))
		request.httpMethod = "POST"
		request.httpBody = try JSONEncoder().encode(["query": query])
		let profile = #"{"user":{"sponsors":{"totalCount":2},"issueComments":{"totalCount":3},"contributionsCollection":{"contributionCalendar":{"totalContributions":4,"weeks":[]}}}}"#
		let response = #"{"data":\#(hasPartialData ? profile : "null"),"errors":[{"message":"Resource limits were exceeded"}]}"#
		try ResponseCache.writeFixture(for: request, body: Data(response.utf8), directory: directory)
		let cache = ResponseCache(directory: directory, maximumAge: .seconds(3600))

		let error = try #require(await #expect(throws: ResponseCache.ReadError.self) {
			try await GitHub(token: "fixture", cache: cache).profile()
		})
		#expect(error.descriptiveMessage.contains("Resource limits were exceeded"))
		#expect(try directory.filesRecursively().isEmpty)
	}
}
