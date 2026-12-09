import Foundation
import SiteKit

/**
The visits of the pages from GoatCounter, which counts each page that a visitor opens (`count.js` in ``SiteLayout``). The statistics are private, so the API needs a token (``token``), and a build without it has no visits.
*/
struct GoatCounter {
	let token: String

	// The shared CI response cache can be read from fork pull requests. Keep the private statistics off disk.
	private let cache = ResponseCache(directory: nil, maximumAge: .zero)

	/**
	The token of `GOATCOUNTER_TOKEN`, or `nil` when it is not set. The owner makes it in GoatCounter (the name of the user in the top menu › API), with the permission to read the statistics, and adds it to the secrets of the repo for `ci.yml`.
	*/
	static var token: String? {
		ProcessInfo.processInfo.environment["GOATCOUNTER_TOKEN"]?.nilIfEmpty
	}

	/**
	The paths of the most visited pages of the 30 days before the day of the build, most visited first, like `/guides/flush-dns-cache-mac`. The range uses whole days in UTC, so every build of the same day requests the same period.

	Limitation: GoatCounter returns at most 100 paths for a request, so a page that is not among the 100 most visited pages of the site is not in the list.
	*/
	func mostVisitedPaths(before date: Date) async throws -> [String] {
		// The hits are sorted by the visits, most first.
		try await hits(before: date).map(\.path)
	}

	/**
	The searches without results of the site search in the 30 days before the day, most first, with the number of visitors of each, like “kubernetes” and 3. The search sends each as an event with a path like `search: kubernetes` (`SiteSearch.js`).

	GoatCounter has no filter by the start of a path, so this lists all the paths, and then gets the visits of the ones of the search.
	*/
	fileprivate func searchesWithoutResults(before date: Date) async throws -> [(query: String, count: Int)] {
		let pathPrefix = "search: "
		var pathIDs = [Int]()
		var lastID = 0
		var hasMore = true

		while hasMore {
			let response: PathsResponse = try await self.response(
				from: #URL("https://sindresorhus.goatcounter.com/api/v0/paths"),
				queryItems: [
					URLQueryItem(name: "limit", value: "200"),
					URLQueryItem(name: "after", value: String(lastID)),
				]
			)

			pathIDs += response.paths.filter { $0.path.hasPrefix(pathPrefix) }.map(\.id)
			lastID = response.paths.last?.id ?? lastID
			hasMore = response.more && !response.paths.isEmpty
		}

		var hits = [HitsResponse.Hit]()

		// At most as many paths as a response can have.
		for start in stride(from: 0, to: pathIDs.count, by: 100) {
			hits += try await self.hits(before: date, pathIDs: Array(pathIDs[start...].prefix(100)))
		}

		return hits
			.filter { $0.count > 0 }
			.sorted(using: [KeyPathComparator(\.count, order: .reverse), KeyPathComparator(\.path)])
			.map { (query: String($0.path.dropFirst(pathPrefix.count)), count: $0.count) }
	}

	/**
	The visits of the 30 days before the day, of the paths with the IDs, or of all the paths.
	*/
	private func hits(before date: Date, pathIDs: [Int] = []) async throws -> [HitsResponse.Hit] {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = .gmt
		let end = calendar.startOfDay(for: date)
		let start = calendar.date(byAdding: .day, value: -30, to: end) ?? end

		var queryItems = [
			URLQueryItem(name: "start", value: start.formatted(.iso8601)),
			URLQueryItem(name: "end", value: end.formatted(.iso8601)),
			URLQueryItem(name: "limit", value: "100"),
		]

		if !pathIDs.isEmpty {
			queryItems.append(URLQueryItem(name: "include_paths", value: pathIDs.map(String.init).joined(separator: ",")))
		}

		let response: HitsResponse = try await self.response(
			from: #URL("https://sindresorhus.goatcounter.com/api/v0/stats/hits"),
			queryItems: queryItems
		)

		return response.hits
	}

	private func response<Value: Decodable & Sendable>(from url: URL, queryItems: [URLQueryItem]) async throws -> Value {
		var request = URLRequest(url: url.appending(formQueryItems: queryItems), timeoutInterval: 20)
		request.setValue("application/json", forHTTPHeaderField: "Content-Type")
		request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
		return try await cache.decoded(from: request)
	}

	private struct HitsResponse: Decodable {
		struct Hit: Decodable {
			let path: String
			let count: Int
		}

		let hits: [Hit]
	}

	private struct PathsResponse: Decodable {
		struct Path: Decodable {
			let id: Int
			let path: String
		}

		let paths: [Path]
		let more: Bool
	}
}

extension Site {
	/**
	What visitors searched the site for without results in the last 30 days, most first, for `website check`, so the owner sees which guides and which words of the search (``SiteSearch/Index/aliases``) are missing.

	`nil` without the token of GoatCounter, and in CI, as the log of a public repo must not show what visitors typed.
	*/
	public static func searchesWithoutResults() async throws -> [(query: String, count: Int)]? {
		guard
			ProcessInfo.processInfo.environment["CI"] == nil,
			let token = GoatCounter.token
		else {
			return nil
		}

		return try await GoatCounter(token: token).searchesWithoutResults(before: .now)
	}
}
