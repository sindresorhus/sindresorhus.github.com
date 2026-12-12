import Foundation
import SiteKit
import SOML
import Subprocess

/**
The GitHub API for the `sindresorhus` account and the organizations of its projects. A token raises the rate limit.
*/
struct GitHub {
	let token: String?
	let cache: ResponseCache

	/**
	The token of `GITHUB_TOKEN`, or else the token of the GitHub CLI (`gh auth token`) when it is logged in, so a local build has the rate limit of a token (5,000 requests an hour instead of 60) without setting it. It is resolved once for the process, as `website serve` builds repeatedly.
	*/
	static func defaultToken() async -> String? {
		await defaultTokenTask.value
	}

	private static let defaultTokenTask = Task {
		await defaultToken(environment: ProcessInfo.processInfo.environment)
	}

	/**
	The token of an environment, which a test supplies instead of the one of the process.
	*/
	static func defaultToken(environment: [String: String]) async -> String? {
		var environment = environment

		// The CLI also reads this variable. Remove it before asking for the stored token.
		if let token = environment.removeValue(forKey: "GITHUB_TOKEN")?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty {
			return token
		}

		return await gitHubCLIToken(environment: environment)
	}

	/**
	The token of the GitHub CLI, or `nil` when it is not installed or not logged in.
	*/
	private static func gitHubCLIToken(environment: [String: String]) async -> String? {
		guard
			let result = try? await run(
				.name("gh"),
				arguments: ["auth", "token"],
				environment: .custom(Dictionary(uniqueKeysWithValues: environment.map { (Environment.Key(stringLiteral: $0.key), $0.value) })),
				output: .string(limit: 4096)
			),
			result.terminationStatus.isSuccess
		else {
			return nil
		}

		return result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
	}

	/**
	The published versions of a repo, newest publication date first, from all the pages (``allPages(_:query:expectedCount:)``). A version published under both forms of its tag keeps the newest release, as the page and feed use the version as its identity.
	*/
	func releases(repository: GitHubRepositoryName) async throws -> [GitHubRelease] {
		let entries: [GitHubRelease.Response] = try await allPages("repos/\(repository)/releases")

		return entries.compactMap { release -> GitHubRelease? in
			guard let publishedAt = release.publishedDate else {
				return nil
			}

			// The site's classes, so a table is in the scrolling container of the prose.
			var options = MarkdownDocument.ReleaseNotesOptions(theme: .site)
			let page = release.url

			// Relative links go to the original release. Its section IDs are not on the site or in the feed, so this also applies to links like `#usage`.
			options.resolveLink = { destination in
				URL(string: destination, relativeTo: page)?.absoluteString ?? destination
			}

			let notes = release.body.map { MarkdownDocument(releaseNotes: $0, options: options).html } ?? .empty
			return GitHubRelease(tag: release.tag, publishedAt: publishedAt, notes: notes)
		}
		.sorted(using: KeyPathComparator(\.publishedAt, order: .reverse))
		.uniqued(by: \.version)
	}

	/**
	The repos that are not archived or forks among the 20 newest of each of the ``owners``, newest first. The search cannot sort by the creation date, so it asks for the 20 newest repos of each owner at the same time. The now page still has the newest repos of the account when an organization made more than 20 after them, and the feed takes the newest 20 overall.
	*/
	func recentRepositories() async throws -> [GitHubRepository] {
		let repositories: [[GitHubRepository]] = try await Self.owners.concurrentMap { owner in
			try await get("users/\(owner)/repos", query: [URLQueryItem(name: "type", value: "owner"), URLQueryItem(name: "sort", value: "created"), URLQueryItem(name: "per_page", value: "20")])
		}

		return repositories
			.joined()
			.sorted(using: KeyPathComparator(\.createdAt, order: .reverse))
			.filter { !$0.isArchived && !$0.isFork }
	}

	/**
	The eight repos with code that have the most stars and are not archived or forks, most stars first. The organizations of his projects (``owners``) are included, as the about page links to the same search. Some repos are left out by their owner and name (``hiddenPopularRepositories``). Repos without code, like the Awesome lists, are left out, as the about page is about the projects that he made.
	*/
	func popularRepositories() async throws -> [GitHubRepository] {
		// More than eight, as some of the most popular repos are lists or hidden.
		let result: SearchResult<GitHubRepository> = try await get("search/repositories", query: [URLQueryItem(name: "q", value: "\(Self.ownerQualifiers) fork:false archived:false"), URLQueryItem(name: "sort", value: "stars"), URLQueryItem(name: "order", value: "desc"), URLQueryItem(name: "per_page", value: "30")])

		return Array(
			result.items
				.filter { $0.language != nil && !Self.hiddenPopularRepositories.contains($0.nameWithOwner) }
				.prefix(8)
		)
	}

	/**
	The popular repos that the about page does not show, with their owners.
	*/
	private static let hiddenPopularRepositories: Set<GitHubRepositoryName> = [#repository("avajs/ava"), #repository("sindresorhus/pageres"), #repository("sindresorhus/github-markdown-css")]

	/**
	The account of the site, in lowercase, whose repos, contributions, and releases the pages show. It is the account of the GitHub profile of the author, so the links and the data are of one account.
	*/
	static let account = Site.author.gitHubURL.lastPathComponent.lowercased()

	/**
	The account and the organizations of the projects that he made (Chalk, AVA, XO, SOML, Simple Color Palette), in lowercase, whose repos the pages show and count as his, like the new projects, the repo of the day, the repos and their stars, the popular repos, the issues closed, and the latest releases.
	*/
	static let owners = [account, "chalk", "avajs", "xojs", "soml-lang", "simple-color-palette"]

	/**
	The search qualifiers of the repos of the ``owners``, like `user:sindresorhus user:chalk`.
	*/
	static let ownerQualifiers = owners.lazy.map { "user:\($0)" }.joined(separator: " ")

	/**
	The search of the reports of the account to Apple in the open collection of Feedback Assistant reports, like “FB18692873: Menu item icons in macOS 26 reduce usability”, which the about page counts (``Account/appleReportCount``) and links to (``appleReportsURL``).
	*/
	private static let appleReportsQuery = "repo:feedback-assistant/reports is:issue author:\(account)"

	/**
	The reports of the account to Apple on GitHub (``appleReportsQuery``).
	*/
	static let appleReportsURL = #URL("https://github.com/search").appending(queryItems: [
		URLQueryItem(name: "q", value: appleReportsQuery),
		URLQueryItem(name: "type", value: "issues"),
	])

	/**
	The numbers of the account, for the about page, and the repos of the account and the organizations (``owners``), for the about page and the now page.
	*/
	struct Account {
		/**
		The public repos of the ``owners``, like 1,144, also the forks and the archived ones.
		*/
		let repositoryCount: Int

		let followerCount: Int

		/**
		The stars of the repos of the ``owners`` that are not forks, like 1,099,747.
		*/
		let starCount: Int

		/**
		The issues closed and the pull requests by other people merged, of all time.
		*/
		let maintenance: Maintenance

		/**
		The reports to Apple in public, like 324 (``appleReportsURL``). `nil` when the search failed.
		*/
		let appleReportCount: Int?

		/**
		All the public repos of the ``owners``, also the forks and the archived ones, in the order of the owners, so the now page can find the repos that were made this year.
		*/
		let repositories: [GitHubRepository]
	}

	/**
	The work of a maintainer in the repos of the account and of the organizations of his projects (``owners``), like 26,249 issues closed and 15,974 pull requests by other people merged.
	*/
	struct Maintenance {
		/**
		The closed issues, by anyone.
		*/
		let closedIssueCount: Int

		/**
		The merged pull requests by other people, not by Sindre.
		*/
		let mergedPullRequestCount: Int
	}

	/**
	The issues closed and the pull requests by other people, not bots, merged since the date, like the start of the week or of the year, or of all time without a date. The date is a whole timestamp, like the `from` of the contributions, so the searches count the same days as the contributions and the npm releases. Each is a search, and they run at the same time.
	*/
	func maintenance(since start: Date? = nil) async throws -> Maintenance {
		// Like ` closed:>=2026-01-01T00:00:00Z`, or nothing for all time.
		func dateQualifier(_ qualifier: String) -> String {
			start.map { " \(qualifier):>=\($0.formatted(.iso8601))" } ?? ""
		}

		async let closedIssueCount = issueCount(matching: "is:issue is:closed \(Self.ownerQualifiers)\(dateQualifier("closed"))")
		// Without the bots, like the GitHub Actions of a release, so the number is the work of people.
		async let mergedPullRequestCount = issueCount(matching: "is:pr is:merged \(Self.ownerQualifiers) -author:\(Self.account) -author:app/github-actions -author:app/copilot-swe-agent -author:app/dependabot\(dateQualifier("merged"))")
		return Maintenance(closedIssueCount: try await closedIssueCount, mergedPullRequestCount: try await mergedPullRequestCount)
	}

	/**
	The numbers of the account. The stars are the sum of the stars of each repo, so it asks for all the pages of repos of each of the ``owners``. The closed issues, the merged pull requests, and the reports to Apple are searches.

	That is about 23 requests, and three searches. Without a token, GitHub allows 60 requests an hour and 10 searches a minute.
	*/
	func account(warnings: WarningCollector) async throws -> Account {
		struct User: Decodable {
			let publicRepositoryCount: Int
			let followerCount: Int

			enum CodingKeys: String, CodingKey {
				case publicRepositoryCount = "public_repos"
				case followerCount = "followers"
			}
		}

		// All at the same time, and the pages of repos of each owner once its user gives their number.
		async let allTimeMaintenance = maintenance()
		async let appleReportCount = warnings.value(warning: "Could not get the count of public reports to Apple, so the about page leaves it out") {
			try await issueCount(matching: Self.appleReportsQuery)
		}

		let owners = try await Self.owners.concurrentMap { owner in
			let user: User = try await get("users/\(owner)")
			let repositories: [GitHubRepository] = try await allPages("users/\(owner)/repos", query: [URLQueryItem(name: "type", value: "owner")], expectedCount: user.publicRepositoryCount)
			return (owner: owner, user: user, repositories: repositories)
		}

		// Inserting or removing a repo can shift the boundary between two independently cached pages.
		let repositories = owners.flatMap(\.repositories).uniqued(by: \.nameWithOwner)

		return Account(
			repositoryCount: owners.map(\.user.publicRepositoryCount).sum,
			// Select the personal account by identity while keeping the repositories in owner order.
			followerCount: owners.first { $0.owner == Self.account }?.user.followerCount ?? 0,
			starCount: repositories.filter { !$0.isFork }.map(\.stars).sum,
			maintenance: try await allTimeMaintenance,
			appleReportCount: await appleReportCount,
			repositories: repositories
		)
	}

	/**
	The number of issues and pull requests that match a search, like `is:pr is:merged author:sindresorhus`.
	*/
	func issueCount(matching query: String) async throws -> Int {
		// Only the count is read.
		struct Issue: Decodable, Sendable {}

		let result: SearchResult<Issue> = try await get("search/issues", query: [URLQueryItem(name: "q", value: query), URLQueryItem(name: "per_page", value: "1")])
		return result.totalCount
	}

	/**
	The result of a search. GitHub stops a search that takes too long and returns what it found until then, like too low a count. So an incomplete result cannot be read: it is not saved, and the cached result is used.
	*/
	private struct SearchResult<Item: Decodable & Sendable>: Decodable, Sendable {
		let totalCount: Int
		let items: [Item]

		enum CodingKeys: String, CodingKey {
			case totalCount = "total_count"
			case isIncomplete = "incomplete_results"
			case items
		}

		init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)

			guard try !container.decode(Bool.self, forKey: .isIncomplete) else {
				throw DecodingError.dataCorruptedError(forKey: .isIncomplete, in: container, debugDescription: "The search took too long, so its result is incomplete.")
			}

			self.totalCount = try container.decode(Int.self, forKey: .totalCount)
			self.items = try container.decode([Item].self, forKey: .items)
		}
	}

	/**
	The published releases in the latest 100 public events of the account, newest first. The events cover a few days.
	*/
	func latestReleases() async throws -> [OpenSourceRelease] {
		enum Event: Decodable {
			struct Repository: Decodable {
				let name: GitHubRepositoryName
			}

			struct Payload: Decodable {
				let action: String?
				let release: GitHubRelease.Response?
			}

			case publishedRelease(OpenSourceRelease)
			case ignored

			enum CodingKeys: String, CodingKey {
				case type
				case repository = "repo"
				case createdAt = "created_at"
				case payload
			}

			init(from decoder: any Decoder) throws {
				let container = try decoder.container(keyedBy: CodingKeys.self)
				let type = try container.decode(String.self, forKey: .type)
				let repository = try container.decode(Repository.self, forKey: .repository)
				let date = try container.decode(Date.self, forKey: .createdAt)
				// Decode known fields before filtering, so malformed payloads remain decoding failures even for ignored events.
				let payload = try container.decode(Payload.self, forKey: .payload)

				guard
					type == "ReleaseEvent",
					payload.action == "published",
					let release = payload.release,
					release.publishedDate != nil
				else {
					self = .ignored
					return
				}

				self = .publishedRelease(
					OpenSourceRelease(
						repository: repository.name,
						tag: release.tag,
						url: release.url,
						date: date
					)
				)
			}

			/**
			The complete published release carried by this event, if supported.
			*/
			var release: OpenSourceRelease? {
				guard case .publishedRelease(let release) = self else {
					return nil
				}

				return release
			}
		}

		let events: [Event] = try await get("users/\(Self.account)/events/public", query: [URLQueryItem(name: "per_page", value: "100")])
		return events.compactMap(\.release).sorted(using: KeyPathComparator(\.date, order: .reverse))
	}

	/**
	The contributions of the last year and the all-time counts returned together by the profile request.
	*/
	struct Profile {
		let contributions: ContributionCalendar
		let sponsorCount: Int

		/**
		The comments on issues and pull requests of all time, for the about page.
		*/
		let commentCount: Int
	}

	/**
	The contributions of the last year, the number of sponsors, and the number of comments on issues and pull requests of all time, from the GraphQL API, which needs a token. `nil` without a token.

	- Parameter day: The day of the build. The contributions end at the day before it, the last whole day, as the build runs right after midnight, so the day of the build would always be an empty square.
	*/
	func profile(before day: SOML.Date) async throws -> Profile? {
		struct User: Decodable {
			struct Contributions: Decodable {
				let contributionCalendar: ContributionCalendar
			}

			let sponsors: GraphQL.Count
			let issueComments: GraphQL.Count
			let contributionsCollection: Contributions
		}

		guard let graphQL else {
			return nil
		}

		// The default range includes today, which would leave only 364 whole days.
		let days = day.adding(days: -365)..<day
		let user = try await graphQL.data(
			GraphQL.UserResponse<User>.self,
			query: "query($from: DateTime!, $to: DateTime!) { user(login: \"\(Self.account)\") { sponsors { totalCount } issueComments { totalCount } contributionsCollection(from: $from, to: $to) { \(ContributionCalendar.selection) } } }",
			variables: GraphQL.ContributionDates(days)
		).user
		return Profile(
			contributions: user.contributionsCollection.contributionCalendar.filter { days.contains($0.date) },
			sponsorCount: user.sponsors.totalCount,
			commentCount: user.issueComments.totalCount
		)
	}

	/**
	The contributions, commits, and comments since a date, like the start of the week of the now page.
	*/
	struct Activity {
		let contributionCount: Int
		let commitCount: Int

		/**
		The comments on issues and pull requests, not the comments in code reviews.
		*/
		let commentCount: Int
	}

	/**
	The activity since the date, from the GraphQL API, which needs a token. `nil` without a token.

	The first page supplies the contribution and commit totals. The comments are newest updated first, 100 at a time, so it asks for pages until a page has a comment that was last updated before the date, as the comments on the next pages were last updated even earlier, so they were also made before the date. Usually one page has a week of comments.

	Limitation: It reads at most 5 pages (500 comments), as each page takes about 3 seconds, so a build of a day in the past, like with `--date`, does not wait minutes for all the comments since that day. For a week with more comments, the count is too low.
	*/
	func activity(since start: Date) async throws -> Activity? {
		struct User: Decodable {
			struct Contributions: Decodable {
				struct Calendar: Decodable {
					let totalContributions: Int
				}

				let totalCommitContributions: Int
				let contributionCalendar: Calendar
			}

			struct Comments: Decodable {
				struct Comment: Decodable {
					let id: String
					let createdAt: Date
					let updatedAt: Date
				}

				let nodes: [Comment]
				let pageInfo: GraphQL.Continuation

				func ids(createdSince start: Date) -> some Sequence<String> {
					nodes.lazy.filter { $0.createdAt >= start }.map(\.id)
				}
			}

			let contributionsCollection: Contributions
			let issueComments: Comments
		}

		struct Variables: Encodable, Sendable {
			let from: Date
			let after: String?
		}

		guard let graphQL else {
			return nil
		}

		let query = "query($from: DateTime!, $after: String) { user(login: \"\(Self.account)\") { contributionsCollection(from: $from) { totalCommitContributions contributionCalendar { totalContributions } } issueComments(first: 100, after: $after, orderBy: {field: UPDATED_AT, direction: DESC}) { nodes { id createdAt updatedAt } pageInfo { hasNextPage endCursor } } } }"
		func page(after cursor: String?) async throws -> User {
			let response = try await graphQL.data(GraphQL.UserResponse<User>.self, query: query, variables: Variables(from: start, after: cursor))
			return response.user
		}

		let firstPage = try await page(after: nil)
		let contributions = firstPage.contributionsCollection
		var comments = firstPage.issueComments
		// Independently cached pages can overlap as comments change order.
		var commentIDs = Set(comments.ids(createdSince: start))

		for _ in 2...5 {
			guard
				case .after(let cursor) = comments.pageInfo,
				comments.nodes.allSatisfy({ $0.updatedAt >= start })
			else {
				break
			}

			comments = try await page(after: cursor).issueComments
			commentIDs.formUnion(comments.ids(createdSince: start))
		}

		return Activity(contributionCount: contributions.contributionCalendar.totalContributions, commitCount: contributions.totalCommitContributions, commentCount: commentIDs.count)
	}

	/**
	When a public commit of the account was made, in the time where it was made: the day, the hour, and the offset from UTC of its author date, like `2026-11-12T19:31:26.000+07:00`.
	*/
	struct CommitTime {
		nonisolated(unsafe) private static let authorDatePattern = /(?<day>\d{4}-\d{2}-\d{2})T(?<hour>\d{2}):\d{2}:\d{2}(?:\.\d+)?(?<sign>[+-])(?<offsetHours>\d{2}):(?<offsetMinutes>\d{2})/

		let day: SOML.Date

		/**
		The hour of the day, from 0 to 23.
		*/
		let hour: Int

		/**
		The offset from UTC, in minutes, like 420 for UTC+7.
		*/
		let utcOffsetMinutes: Int

		/**
		`nil` for a date in UTC (`Z`), like of a commit that a tool made on GitHub, as it does not tell the time where it was made. Limitation: a commit made at UTC+0 is then left out too.
		*/
		init?(authorDate: String) {
			guard
				let match = authorDate.wholeMatch(of: Self.authorDatePattern),
				let day = SOML.Date(String(match.day)),
				let hour = Int(match.hour),
				let offsetHours = Int(match.offsetHours),
				let offsetMinutes = Int(match.offsetMinutes)
			else {
				return nil
			}

			let offset = (offsetHours * 60) + offsetMinutes
			self.day = day
			self.hour = hour
			self.utcOffsetMinutes = match.sign == "-" ? -offset : offset
		}
	}

	/**
	The times of the newest public commits of the account, newest first (``CommitTime``): at most 1000, the most that a search returns, which is about a month of commits. That is up to 10 searches, one after another, as a search has no page after the tenth. It needs a token, as without one GitHub allows only 10 searches a minute, so it is `nil` without one.

	The search only has the commits on the default branches of public repos.
	*/
	func recentCommitTimes() async throws -> [CommitTime]? {
		struct Item: Decodable, Sendable {
			struct Commit: Decodable, Sendable {
				struct Author: Decodable, Sendable {
					// Not a `Date`, as it would lose the offset from UTC.
					let date: String
				}

				let author: Author
			}

			let commit: Commit
		}

		guard token != nil else {
			return nil
		}

		let pageSize = 100
		var times = [CommitTime]()

		for page in 1...10 {
			let result: SearchResult<Item> = try await get(
				"search/commits",
				query: [
					URLQueryItem(name: "q", value: "author:\(Self.account) is:public"),
					URLQueryItem(name: "sort", value: "author-date"),
					URLQueryItem(name: "order", value: "desc"),
					URLQueryItem(name: "per_page", value: String(pageSize)),
					URLQueryItem(name: "page", value: String(page)),
				]
			)

			times += result.items.compactMap { CommitTime(authorDate: $0.commit.author.date) }

			guard
				result.items.count == pageSize,
				page * pageSize < result.totalCount
			else {
				break
			}
		}

		return times
	}

	/**
	The GraphQL API, which needs a token, so it is `nil` without one, and a query without a token does not compile.
	*/
	var graphQL: GraphQL? {
		token.map { GraphQL(token: $0, cache: cache) }
	}

	/**
	The GraphQL API, with the token that it needs (``GitHub/graphQL``).
	*/
	struct GraphQL {
		/**
		The inclusive timestamps of a GitHub contribution query for whole days in UTC. The calendar and the totals by kind must cover the same days.
		*/
		struct ContributionDates: Encodable, Sendable {
			let from: Date
			let to: Date

			init(_ days: Range<SOML.Date>) {
				self.from = days.lowerBound.foundationDate
				self.to = days.upperBound.foundationDate.addingTimeInterval(-1)
			}
		}

		/**
		The exact count envelope shared by GraphQL nodes, such as sponsors, comments, and contributions to a repository.
		*/
		struct Count: Decodable, Sendable {
			let totalCount: Int
		}

		fileprivate let token: String
		fileprivate let cache: ResponseCache

		/**
		The required user envelope shared by account queries. Query-specific fields stay on their local user type.
		*/
		struct UserResponse<User: Decodable & Sendable>: Decodable, Sendable {
			let user: User
		}

		/**
		The continuation of a connection. A next page must have the cursor needed to request it.
		*/
		enum Continuation: Decodable, Sendable {
			case end
			case after(String)

			enum CodingKeys: CodingKey {
				case hasNextPage
				case endCursor
			}

			init(from decoder: any Decoder) throws {
				let container = try decoder.container(keyedBy: CodingKeys.self)
				let hasNextPage = try container.decode(Bool.self, forKey: .hasNextPage)
				let cursor = try container.decodeIfPresent(String.self, forKey: .endCursor)

				guard hasNextPage else {
					self = .end
					return
				}

				guard let cursor else {
					throw DecodingError.dataCorruptedError(forKey: .endCursor, in: container, debugDescription: "A next page needs an end cursor.")
				}

				self = .after(cursor)
			}
		}

		/**
		The `data` of a query without variables. The absent variables field is omitted from the request body.
		*/
		func data<Value: Decodable & Sendable>(_ type: Value.Type, query: String) async throws -> Value {
			try await data(type, query: query, variables: Optional<Never>.none)
		}

		/**
		The `data` of a query, with its query-owned variables.

		- Parameter maximumAge: How long the cached response is used, like a long time for data that never changes.
		*/
		func data<Value: Decodable & Sendable, Variables: Encodable & Sendable>(
			_ type: Value.Type,
			query: String,
			variables: Variables?,
			maximumAge: Duration? = nil
		) async throws -> Value {
			// Sorted keys, so the body, which is part of the cache key, is the same each time.
			let encoder = JSONEncoder()
			encoder.outputFormatting = .sortedKeys
			encoder.dateEncodingStrategy = .iso8601

			var request = URLRequest(url: #URL("https://api.github.com/graphql"), timeoutInterval: 30)
			request.httpMethod = "POST"
			request.httpBody = try encoder.encode(Request(query: query, variables: variables))
			request = request.forGitHub(token: token)
			request.setValue("application/json", forHTTPHeaderField: "Content-Type")

			return try await cache.decoded(Response<Value>.self, from: request, maximumAge: maximumAge).data
		}

		private struct Request<Variables: Encodable & Sendable>: Encodable {
			let query: String
			let variables: Variables?
		}

		private struct Response<Value: Decodable & Sendable>: Decodable, Sendable {
			private struct Problem: Decodable {
				let message: String
			}

			private enum CodingKeys: String, CodingKey {
				case data
				case errors
			}

			let data: Value

			init(from decoder: any Decoder) throws {
				let container = try decoder.container(keyedBy: CodingKeys.self)

				// GitHub can return partial data with an error. The site treats the requested totals as complete.
				if let problem = try container.decodeIfPresent([Problem].self, forKey: .errors)?.first {
					throw ResponseCache.ReadError("GitHub GraphQL: \(problem.message)")
				}

				self.data = try container.decode(Value.self, forKey: .data)
			}
		}
	}

	/**
	A prefetched page can fail without ending pagination. Its error matters only when pagination reaches it.
	*/
	private enum PrefetchedPage<Element: Sendable>: Sendable {
		case loaded([Element])
		case failed(any Error)
	}

	/**
	All the items of a list that the API returns in pages, like the releases of a repo. The API returns at most 100 items per request, so it asks for pages until one is not full.

	The pages of the expected items are asked for at the same time, as a request can take a second, like each of the 12 pages of repos of the account. The later pages are asked for one at a time.

	- Parameters:
		- query: The query items without the page, like `URLQueryItem(name: "type", value: "owner")`.
		- expectedCount: The number of items, when another response has it, like the repos of the user.
	*/
	private func allPages<Element: Decodable & Sendable>(_ path: String, query: [URLQueryItem] = [], expectedCount: Int = 0) async throws -> [Element] {
		let pageSize = 100
		let expectedPageCount = max(1, (expectedCount + pageSize - 1) / pageSize)

		@Sendable func entries(page: Int) async throws -> [Element] {
			try await get(path, query: query + [URLQueryItem(name: "per_page", value: String(pageSize)), URLQueryItem(name: "page", value: String(page))])
		}

		let expectedPages: [PrefetchedPage<Element>] = await (1...expectedPageCount).concurrentMap { page in
			do {
				return .loaded(try await entries(page: page))
			} catch {
				return .failed(error)
			}
		}
		try Task.checkCancellation()

		var elements = [Element]()

		for page in 1... {
			let pageEntries: [Element]

			if page <= expectedPageCount {
				switch expectedPages[page - 1] {
				case .loaded(let loaded):
					pageEntries = loaded
				case .failed(let error):
					throw error
				}
			} else {
				pageEntries = try await entries(page: page)
			}

			elements += pageEntries

			guard pageEntries.count == pageSize else {
				break
			}
		}

		return elements
	}

	private func get<Value: Decodable & Sendable>(_ path: String, query: [URLQueryItem] = []) async throws -> Value {
		let url = #URL("https://api.github.com").appending(path: path).appending(formQueryItems: query)
		let request = URLRequest(url: url, timeoutInterval: 20).forGitHub(token: token)
		return try await cache.decoded(from: request)
	}
}

extension GitHub {
	/**
	A web URL decoded from a GitHub response for use in a page link or as a base for release notes.
	*/
	struct PageURL: PlainValidatedValue, Sendable {
		let value: URL

		init(validating url: URL) throws(ContentError) {
			guard ["http", "https"].contains(url.scheme?.lowercased()) else {
				throw ContentError(reason: "A GitHub page URL must use HTTP or HTTPS, got “\(url)”.")
			}

			self.value = try AbsoluteURL(validating: url).value
		}
	}
}

/**
A release of an open-source project, from the public events of the account.
*/
struct OpenSourceRelease {
	/**
	The repo, like `sindresorhus/execa`. Its name is usually also the name of its npm package.
	*/
	let repository: GitHubRepositoryName

	let tag: GitHubRelease.Tag
	let url: URL
	let date: Date

	/**
	The version, without the `v` of the tag, like `10.1.0`.
	*/
	var version: String {
		tag.version
	}
}

extension URLRequest {
	/**
	The shared GitHub API headers for REST and GraphQL, including the versioned media type and optional authentication.
	*/
	fileprivate func forGitHub(token: String?) -> Self {
		var request = self
		request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
		request.setValue("sindresorhus.com", forHTTPHeaderField: "User-Agent")

		if let token {
			request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
		}

		return request
	}
}

extension [GitHub.CommitTime] {
	/**
	The number of days with a commit in each hour of the day, from 0 to 23, in the time where each commit was made. It counts days, not commits, so one busy night does not tower over the other hours.
	*/
	var dayCountsByHour: [Int] {
		let dayCounts = Dictionary(grouping: self, by: \.hour).mapValues { Set($0.map(\.day)).count }
		return (0..<24).map { dayCounts[$0] ?? 0 }
	}
}
