import CryptoKit
import Foundation
import Synchronization

/**
Fetches a response, like JSON from the App Store and GitHub, or a JavaScript file, with a cache on disk.

A cached response is used while it is younger than `maximumAge`. After that, it is revalidated with its ETag, so an unchanged response costs no download and, for GitHub, no rate limit.

Local builds use a maximum age of an hour, so rebuilds are fast and work offline once the cache has the responses. Deploy builds use a maximum age of zero, so the data is fresh. When a request fails, every build uses the cached response with a warning, so one failed request does not fail a deploy or leave data out of the pages. A build without a cache needs the network.
*/
public struct ResponseCache: Sendable {
	private struct Entry: Codable, Equatable {
		let etag: String?
		let date: Date
		let body: Data
	}

	/**
	The directory with the cached responses. `nil` turns the cache off.
	*/
	let directory: URL?

	let maximumAge: Duration

	/**
	The cached responses that were used because their request failed. It is shared by the copies of the cache, except a copy for another build (``forAnotherBuild``).
	*/
	private var staleResponses = StaleResponses()

	/**
	The response files and their decoded values, shared by copies of the cache. A process that builds several times, like `website serve` after each edit, can reuse fresh decoded values.
	*/
	private let files = ResponseFiles()

	/**
	The session for the requests. It has no `URLCache`, as the cache of Foundation would keep each response a second time, and hide `304 Not Modified` responses: it answers a request itself while the response is fresh by its `Cache-Control` header, like for 60 seconds on GitHub, and turns a 304 into a 200 with its own copy of the body. So the ETag check below would never get a 304.
	*/
	private static let session: URLSession = {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.urlCache = nil
		configuration.httpCookieStorage = nil
		configuration.urlCredentialStorage = nil
		configuration.httpShouldSetCookies = false
		// The timeout of a request only counts the time without data, so a slow response that keeps sending could run until the build is stopped. This is the most time a whole request can take.
		configuration.timeoutIntervalForResource = 60
		return URLSession(configuration: configuration)
	}()

	public init(directory: URL?, maximumAge: Duration) {
		self.directory = directory
		self.maximumAge = maximumAge
	}

	/**
	The cache for builds of the project: in `.cache/responses`, and fresh on CI.
	*/
	public static func forBuilds(of project: Project) -> Self {
		let isContinuousIntegration = ProcessInfo.processInfo.environment["CI"] != nil

		return Self(
			directory: project.root.appending(path: ".cache/responses"),
			maximumAge: isContinuousIntegration ? .zero : .seconds(60 * 60)
		)
	}

	/**
	A copy for another build of the same process, like each build of `website serve`, which shares the decoded values, but not the warnings of the earlier builds, as each build prints its own.
	*/
	public var forAnotherBuild: Self {
		var copy = self
		copy.staleResponses = StaleResponses()
		return copy
	}

	/**
	Fetches and decodes JSON. Dates are ISO 8601. Responses other than 2xx and 304 use a usable cached response with a warning, or throw when none exists.

	A response is decoded before it is saved. A response that cannot be decoded, like a GraphQL error with status 200, is not saved, and is handled like a failed request, so the cached response stays and the next build asks again. A cached response that cannot be decoded, like after the type changed, is removed, so the next build asks again.

	- Parameter maximumAge: How long the response is used without asking again, like a long time for data that never changes, such as the contributions of a past year. Defaults to the maximum age of the cache.
	- Parameter keepsCached: Whether the cached value stays instead of the new one, like for an empty page that a server sends by mistake while the cached page has data. The cached value is then used like for a failed request, with a warning, and the next build asks again.
	*/
	public func decoded<Value: Decodable & Sendable>(
		_ type: Value.Type = Value.self,
		from request: URLRequest,
		maximumAge: Duration? = nil,
		keepsCached: (_ cached: Value, _ new: Value) -> Bool = { _, _ in false }
	) async throws -> Value {
		let decoder = JSONDecoder()
		decoder.dateDecodingStrategy = .iso8601

		return try await decoded(from: request, maximumAge: maximumAge, keepsCached: keepsCached) {
			try decoder.decode(Value.self, from: $0)
		}
	}

	/**
	Fetches and decodes JSON with the common 15-second data-request timeout. Use the request-taking overload for custom headers, methods, or timeouts.
	*/
	public func decoded<Value: Decodable & Sendable>(
		_ type: Value.Type = Value.self,
		from url: URL,
		maximumAge: Duration? = nil,
		keepsCached: (_ cached: Value, _ new: Value) -> Bool = { _, _ in false }
	) async throws -> Value {
		try await decoded(
			type,
			from: URLRequest(url: url, timeoutInterval: 15),
			maximumAge: maximumAge,
			keepsCached: keepsCached
		)
	}

	/**
	Fetches a body with the common 15-second data-request timeout and reads it with the function, retaining the cache behavior of the request-taking overload.

	- Parameter cacheIdentity: What identifies the response in the cache instead of the URL, for a URL that changes for the same response, like a signed link that expires. Without it, a new link gives a new cache file each time.
	*/
	public func decoded<Value: Sendable>(
		from url: URL,
		cacheIdentity: String? = nil,
		maximumAge: Duration? = nil,
		keepsCached: (_ cached: Value, _ new: Value) -> Bool = { _, _ in false },
		decode: (Data) throws -> Value
	) async throws -> Value {
		try await decoded(
			from: URLRequest(url: url, timeoutInterval: 15),
			cacheIdentity: cacheIdentity,
			maximumAge: maximumAge,
			keepsCached: keepsCached,
			decode: decode
		)
	}

	/**
	Fetches the body and reads it with the function, like the names in a JavaScript file, with the caching of ``decoded(_:from:maximumAge:keepsCached:)``. The function throws for a body that it cannot read, so the body is not saved, and the cached response is used.

	A cached response that is used because its request failed is kept in memory with the time of the failure, so the later builds of the process, like each rebuild of `website serve`, use it without asking again until it is outdated, like a fresh response. Each of them still warns about it, as its data is still old.

	Cancelling a read leaves existing responses available to later callers.
	*/
	public func decoded<Value: Sendable>(
		from request: URLRequest,
		cacheIdentity: String? = nil,
		maximumAge: Duration? = nil,
		keepsCached: (_ cached: Value, _ new: Value) -> Bool = { _, _ in false },
		decode: (Data) throws -> Value
	) async throws -> Value {
		try Task.checkCancellation()
		let maximumAge = maximumAge ?? self.maximumAge

		func isFresh(_ date: Date) -> Bool {
			Date.now.timeIntervalSince(date) < maximumAge / .seconds(1)
		}

		let storage: CachedResponse?

		if
			let directory,
			request.url != nil
		{
			let key = cacheIdentity.map { SHA256.hash(data: Data($0.utf8)).hexString } ?? request.responseCacheKey
			storage = files.response(at: directory.appending(path: "\(key).json"))
		} else {
			storage = nil
		}

		if
			let decodedValue = storage?.value(as: Value.self),
			isFresh(decodedValue.freshnessDate)
		{
			// The data is still old, so each build says it.
			if let failure = decodedValue.failure {
				staleResponses.add(url: request.url, failure: failure)
			}

			return decodedValue.value
		}

		let entry = storage?.entry

		if
			let storage,
			let entry,
			isFresh(entry.date)
		{
			do {
				let value = try decode(entry.body)
				try Task.checkCancellation()
				storage.remember(value, responseDate: entry.date)
				return value
			} catch {
				// Report the fresh response's own decode error on this read. The next read can fetch it again.
				try storage.discard(entry)
				throw error
			}
		}

		// An outdated cached response that cannot be decoded is neither revalidated nor used when the request fails.
		let cached = entry.flatMap { entry in
			(try? decode(entry.body)).map { (entry: entry, value: $0) }
		}
		try Task.checkCancellation()

		var request = request

		if let etag = cached?.entry.etag {
			request.setValue(etag, forHTTPHeaderField: "If-None-Match")
		}

		// A failed request, an error status like a rate limit, or a response that cannot be decoded, uses the cached response. The reason is a sentence, like “the request failed: Could not connect to the server.”
		func cachedValue(because failure: FailureCause, underlyingError: (any Error)? = nil) throws -> Value {
			try Task.checkCancellation()

			guard let cached else {
				throw RequestError(url: request.url, failure: failure, underlyingError: underlyingError)
			}

			staleResponses.add(url: request.url, failure: failure)
			storage?.remember(cached.value, responseDate: cached.entry.date, failure: failure)
			return cached.value
		}

		// Persist before remembering the decoded value. A failed disk write must not leave a success visible only in memory.
		func save(_ entry: Entry, value: Value, replacing previousResponseDate: Date? = nil) throws -> Value {
			try Task.checkCancellation()
			try storage?.save(entry, value: value, replacing: previousResponseDate)
			return value
		}

		let data: Data
		let response: HTTPURLResponse

		do {
			(data, response) = try await Self.session.httpData(for: request)
		} catch {
			return try cachedValue(because: .requestFailed(error.descriptiveMessage), underlyingError: error)
		}

		let statusCode = response.statusCode

		if
			statusCode == 304,
			let cached
		{
			let storedETag = cached.entry.etag
			let etag = response.value(forHTTPHeaderField: "ETag") ?? storedETag

			// `If-None-Match` compares the tags weakly (RFC 9110), so a weak and a strong tag of the same response match. GitHub sends `W/"1"` with a compressed response, and `"1"` with its 304.
			guard etag?.trimmingPrefix("W/") == storedETag?.trimmingPrefix("W/") else {
				return try cachedValue(because: .httpStatus(statusCode, hint: " Its ETag does not match the stored response."))
			}

			let refreshed = Entry(etag: etag, date: .now, body: cached.entry.body)
			return try save(refreshed, value: cached.value, replacing: cached.entry.date)
		}

		guard (200..<300).contains(statusCode) else {
			return try cachedValue(because: .httpStatus(statusCode, hint: response.usedUpRateLimitHint))
		}

		let value: Value

		do {
			value = try decode(data)
		} catch {
			// The localized description of a decoding error does not say what is wrong, like which key is missing.
			let message = (error as? DecodingError)?.readableDescription(root: "response") ?? error.descriptiveMessage
			return try cachedValue(because: .unreadableBody(message), underlyingError: error)
		}

		// The new response is not saved, so the cached response stays for the next build.
		if
			let cached,
			keepsCached(cached.value, value)
		{
			return try cachedValue(because: .lessThanCached)
		}

		let fetched = Entry(etag: response.value(forHTTPHeaderField: "ETag"), date: .now, body: data)
		return try save(fetched, value: value)
	}

	/**
	A warning for the cached responses that were used because their request failed, so a build can say that some data may be old. It is one warning for each host and reason, with the number of responses and one of their URLs, as a server that refuses all requests, like the review feeds of the App Store, would otherwise give one warning for each of many URLs.
	*/
	public var warnings: [Warning] {
		Dictionary(grouping: staleResponses.all) { StaleResponses.Group(host: $0.url?.host(), failure: $0.failure) }
			.values
			.map { responses in
				let reason = responses[0].failure.description
				// Each URL once, as a response can be read twice in a build, like as two types.
				let urls = Set(responses.map { $0.url?.absoluteString ?? "" })
				let example = urls.min() ?? ""

				guard urls.count > 1 else {
					return Warning(.staleResponse, "Using a cached response for \(example), because \(reason)")
				}

				return Warning(.staleResponse, "Using cached responses for \(urls.count) URLs of \(responses[0].url?.host() ?? "an unknown host"), like \(example), because \(reason)")
			}
			.sorted(using: KeyPathComparator(\.description, comparator: .localizedStandard))
	}
}

extension ResponseCache {
	/**
	Why a response could not be used. Only an HTTP failure carries a status code; descriptions remain the same for errors and stale-cache warnings.
	*/
	public enum FailureCause: Hashable, Sendable, CustomStringConvertible {
		/**
		An HTTP status that cannot supply the response, with an optional explanation such as a rate limit.
		*/
		case httpStatus(Int, hint: String?)

		/**
		The request failed before it returned a usable HTTP response.
		*/
		case requestFailed(String)

		/**
		The response arrived, but its body could not be read.
		*/
		case unreadableBody(String)

		/**
		The response arrived, but the caller kept the cached response, which has data that the new one does not have (`keepsCached`).
		*/
		case lessThanCached

		/**
		The HTTP status, or `nil` for a failed request or an unreadable body.
		*/
		public var statusCode: Int? {
			guard case .httpStatus(let code, _) = self else {
				return nil
			}

			return code
		}

		public var description: String {
			switch self {
			case .httpStatus(let code, let hint):
				"the request failed: The server responded with status \(code).\(hint ?? "")"
			case .requestFailed(let message):
				"the request failed: \(message)"
			case .unreadableBody(let message):
				"the response could not be read: \(message)"
			case .lessThanCached:
				"the response has less data than the cached response."
			}
		}
	}

	/**
	The decoded values by request and exact type. Each request keeps only the values from its latest response. A value reused because a request failed has the reason and the date of that failure for freshness checks.

	Limitation: When a separate cache instance changes or removes a response file, like `website check` while `website serve` runs, an in-memory value stays usable until it is outdated.
	*/
	private final class ResponseFiles: Sendable {
		private let responses = Mutex<[URL: CachedResponse]>([:])

		/**
		Gives all mutations of one response file the same owner without blocking mutations of other files.
		*/
		func response(at file: URL) -> CachedResponse {
			responses.withLock { responses in
				if let response = responses[file] {
					return response
				}

				let response = CachedResponse(file: file)
				responses[file] = response
				return response
			}
		}
	}

	private final class CachedResponse: Sendable {
		/**
		All types decoded from one cached response. Unrelated types can have the same displayed name, so the type key is its identity.
		*/
		private struct Snapshot {
			let date: Date
			var values = [ObjectIdentifier: any Sendable]()
		}

		/**
		The type belongs to the entire entry, so its value and identity cannot be assembled independently by a caller.
		*/
		struct CachedValue<Value: Sendable>: Sendable {
			let freshnessDate: Date
			let value: Value
			let failure: FailureCause?
		}

		private let snapshot = Mutex<Snapshot?>(nil)
		private let file: URL

		init(file: URL) {
			self.file = file
		}

		/**
		Reads the response at once. The cache writes a complete replacement atomically.
		*/
		var entry: Entry? {
			try? JSONDecoder().decode(Entry.self, from: Data(contentsOf: file))
		}

		/**
		Removes an unreadable entry only while it is still the response on disk. A decoder can fail after another request has saved a replacement.
		*/
		func discard(_ rejected: Entry) throws {
			try snapshot.withLock { _ in
				try Task.checkCancellation()

				if entry == rejected {
					try? file.removeIfExists()
				}
			}
		}

		/**
		Reads an entry using the same exact Swift type that defines its key. Erasure stays behind this boundary.
		*/
		func value<Value: Sendable>(as type: Value.Type) -> CachedValue<Value>? {
			snapshot.withLock { $0?.values[ObjectIdentifier(type)] as? CachedValue<Value> }
		}

		/**
		Remembers a value from the latest response. A concurrent read of an older response can still finish, but cannot put its value back into the cache.
		*/
		func remember<Value: Sendable>(
			_ value: Value,
			responseDate: Date,
			failure: FailureCause? = nil
		) {
			snapshot.withLock { snapshot in
				if let current = snapshot {
					guard current.date <= responseDate else {
						return
					}
				}

				if snapshot?.date != responseDate {
					snapshot = Snapshot(date: responseDate)
				}

				snapshot?.values[ObjectIdentifier(Value.self)] = CachedValue(
					freshnessDate: failure == nil ? responseDate : .now,
					value: value,
					failure: failure
				)
			}
		}

		/**
		Commits the disk and memory update in order. A late HTTP 304 can renew only the response that was revalidated.
		*/
		func save<Value: Sendable>(
			_ entry: Entry,
			value: Value,
			replacing previousResponseDate: Date?
		) throws {
			let data = try JSONEncoder().encode(entry)
			try file.deletingLastPathComponent().createDirectory()

			try snapshot.withLock { snapshot in
				try Task.checkCancellation()

				if
					let current = snapshot,
					current.date > (previousResponseDate ?? entry.date)
				{
					return
				}

				try data.write(to: file, options: .atomic)
				let cached = CachedValue(freshnessDate: entry.date, value: value, failure: nil)
				snapshot = Snapshot(date: entry.date, values: [ObjectIdentifier(Value.self): cached])
			}
		}
	}

	/**
	The cached responses that were used because their request failed, with why, like “the request failed: The server responded with status 403.”
	*/
	private final class StaleResponses: Sendable {
		/**
		The server and failure are identity; their rendered diagnostic text is only presentation.
		*/
		struct Group: Hashable {
			let host: String?
			let failure: FailureCause
		}

		private let responses = Mutex<[(url: URL?, failure: FailureCause)]>([])

		func add(url: URL?, failure: FailureCause) {
			responses.withLock {
				$0.append((url, failure))
			}
		}

		var all: [(url: URL?, failure: FailureCause)] {
			responses.withLock(\.self)
		}
	}

	/**
	A body that the function of ``decoded(from:cacheIdentity:maximumAge:keepsCached:decode:)`` cannot read, like a page without the expected data. The description says what is wrong, like “The page has no `aggregateRating`.”
	*/
	public struct ReadError: Error, CustomStringConvertible {
		public let description: String

		public init(_ description: String) {
			self.description = description
		}
	}

	/**
	A request that failed without a cached response to use. It says the URL, as the error of the request often does not, like when the network is off.
	*/
	public struct RequestError: Error, CustomStringConvertible {
		let url: URL?

		/**
		The HTTP failure status, like `404`, or `nil` for transport failures or unreadable response bodies.
		*/
		public var statusCode: Int? {
			failure.statusCode
		}

		/**
		Why the request could not supply a usable value, like “the request failed: Could not connect to the server.”
		*/
		public let failure: FailureCause

		/**
		The original error from fetching or reading the response, when one was thrown. The failure keeps the description used for warnings.
		*/
		public let underlyingError: (any Error)?

		public var description: String {
			"Could not get \(url, default: "an unknown URL"), because \(failure)"
		}
	}
}

/**
HTTP-specific requests through Foundation's URL session.
*/
extension URLSession {
	/**
	The data and checked HTTP response of a request. Every HTTP status is returned, including errors and `304 Not Modified`, so the caller can apply its own status handling. An already cancelled task throws `URLError.cancelled` before starting the request. A non-HTTP response throws `URLError.badServerResponse`; request errors and cancellation propagate unchanged.
	*/
	public func httpData(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
		guard !Task.isCancelled else {
			throw URLError(.cancelled)
		}

		let (data, response) = try await data(for: request)

		guard let response = response as? HTTPURLResponse else {
			throw URLError(.badServerResponse)
		}

		return (data, response)
	}
}

extension HTTPURLResponse {
	/**
	Why a request was refused, when it is because the rate limit is used up, like “ The rate limit is used up until 14:20.”, with a space before it, or `nil` for another reason. A refused request of GitHub looks like a permission problem, as it has status 403 when the limit is used up. GitHub gives a token a much higher limit.
	*/
	fileprivate var usedUpRateLimitHint: String? {
		guard
			[403, 429].contains(statusCode),
			value(forHTTPHeaderField: "x-ratelimit-remaining") == "0"
		else {
			return nil
		}

		let reset = value(forHTTPHeaderField: "x-ratelimit-reset").flatMap(TimeInterval.init).map { " until \(Date(timeIntervalSince1970: $0).formatted(date: .omitted, time: .shortened))" } ?? ""
		let tokenHint = url?.host() == "api.github.com" ? " Set `GITHUB_TOKEN`, or log in with `gh auth login`, for the higher limit of a token." : ""
		return " The rate limit is used up\(reset).\(tokenHint)"
	}
}

extension URLRequest {
	/**
	A stable digest of the method, the URL, and the exact bytes of the body, for the name of a cache file, as GraphQL requests have the same URL. The headers are not part of it, as the GitHub token of CI changes on each run, which would make each run miss the cache.
	*/
	var responseCacheKey: String {
		struct Identity: Encodable {
			let url: String?
			let method: String
			let body: Data?
		}

		let identity = Identity(
			url: url?.absoluteString,
			method: httpMethod ?? "GET",
			body: httpBody
		)

		let data = Data(JSONEncoder.pageJSON(identity).utf8)
		return SHA256.hash(data: data).hexString
	}
}
