import Foundation
import SiteKit
import SOML

/**
The GitHub contributions of one year, for the career quilt.
*/
struct ContributionYear {
	let year: Int

	/**
	The days of the year, from January 1 to the last whole day, the day before the build, as the build runs right after midnight, so the day of the build would always be an empty square. The first week has the days from January 1.
	*/
	let calendar: ContributionCalendar

	/**
	The contributions of the year by kind, like the commits.
	*/
	let totals: Totals

	/**
	The days of the ``calendar``.
	*/
	var days: [ContributionCalendar.Day] {
		calendar.days
	}

	/**
	The year of the first contributions in the quilt.
	*/
	static let firstYear = 2010

	/**
	The contributions of a year by kind, and the repositories with the most commits, from the same request as the calendar.
	*/
	struct Totals: Decodable {
		let commitCount: Int
		let pullRequestCount: Int
		let reviewCount: Int
		let repositoryCount: Int

		/**
		The repositories with commits in the year, like 522.
		*/
		let committedRepositoryCount: Int

		/**
		The five repositories with the most commits in the year, most first. GitHub only counts the commits of the default branch. It includes private repositories when the token can see them, like a personal token, so a page that shows them leaves those out.
		*/
		let repositoryCommits: [RepositoryCommits]

		enum CodingKeys: String, CodingKey {
			case commitCount = "totalCommitContributions"
			case pullRequestCount = "totalPullRequestContributions"
			case reviewCount = "totalPullRequestReviewContributions"
			case repositoryCount = "totalRepositoryContributions"
			case committedRepositoryCount = "totalRepositoriesWithContributedCommits"
			case repositoryCommits = "commitContributionsByRepository"
		}
	}

	/**
	The commits of a year in one repository.
	*/
	struct RepositoryCommits: Decodable {
		/**
		The repository, like `sindresorhus/ky`.
		*/
		let repository: GitHubRepositoryName

		let url: URL
		let count: Int
		let isPrivate: Bool

		private struct Repository: Decodable {
			let nameWithOwner: GitHubRepositoryName
			@Validated<GitHub.PageURL, URL> private(set) var url: URL
			let isPrivate: Bool
		}

		enum CodingKeys: CodingKey {
			case repository
			case contributions
		}

		init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			let repository = try container.decode(Repository.self, forKey: .repository)
			self.repository = repository.nameWithOwner
			self.url = repository.url
			self.isPrivate = repository.isPrivate
			self.count = try container.decode(GitHub.GraphQL.Count.self, forKey: .contributions).totalCount
		}
	}

	/**
	- Parameter calendar: The calendar of GitHub, which can have days outside the requested year.
	- Parameter date: The time of the build, whose day is left out.
	*/
	init(
		year: Int,
		calendar: ContributionCalendar,
		totals: Totals,
		until date: Date
	) {
		let today = SOML.Date(date)
		self.year = year
		self.calendar = calendar.filter { $0.date.year == year && $0.date < today }
		self.totals = totals
	}

	/**
	The busiest day of the year, the earliest when several days have the same count. `nil` for a year without contributions.
	*/
	var busiestDay: ContributionCalendar.Day? {
		days.busiestDays.first
	}

	/**
	The number of days of the year with contributions, like 271.
	*/
	var activeDayCount: Int {
		days.count { $0.count > 0 }
	}

	/**
	The total of the year, its busiest day, or all of them when days have the same count, and its longest streak, like “4078 contributions. The busiest day was March 3, with 92. The longest streak was 47 days.” A streak of less than a week is left out, as it says little. A date and a streak each stay on one line.
	*/
	var summary: String {
		var sentences = ["\(calendar.totalCount.formatted(counting: "contribution"))."]
		let busiestDays = days.busiestDays

		if let busiestDay = busiestDays.first {
			let dates = busiestDays.map { $0.date.foundationDate.formatted(.siteDayWithoutYear).withNoBreakSpaces }.formattedList(.and)
			let count = busiestDay.count.formatted(.siteNumber)
			sentences.append(busiestDays.count == 1 ? "The busiest day was \(dates), with \(count)." : "The busiest days were \(dates), with \(count) each.")
		}

		let longestStreak = days.longestStreak

		if longestStreak >= 7 {
			sentences.append("The longest streak was \(longestStreak.formatted(counting: "day").withNoBreakSpaces).")
		}

		return sentences.joined(separator: " ")
	}

	/**
	The contributions of every year since ``firstYear`` to the year of the last whole day, oldest first, with one request for each year at the same time. So on January 1, the last year is the year before, as the new year has no whole day yet. The result is empty before the first year or without a token for the GraphQL API.

	A past year does not change once its last contributions show, which takes GitHub up to a day, so a response fetched more than a week after the year ended is used for good: its maximum age is the time since then, so only a response fetched earlier is asked for again. The end date in the cache key changes each day until the year is complete.
	*/
	static func load(github: GitHub, until date: Date) async throws -> [Self] {
		let lastYear = SOML.Date(date).adding(days: -1).year

		guard
			lastYear >= firstYear,
			let graphQL = github.graphQL
		else {
			return []
		}

		return try await (firstYear...lastYear).concurrentMap { year in
			let timeSinceSettled = date.duration(since: Date(year: year + 1, month: 1, day: 8))
			let contributions = try await contributions(
				of: year,
				buildDate: date,
				maximumAge: timeSinceSettled > .zero ? timeSinceSettled : nil,
				graphQL: graphQL
			)
			return Self(
				year: year,
				calendar: contributions.contributionCalendar,
				totals: contributions.totals,
				until: date
			)
		}
	}

	/**
	The calendar and the totals by kind of one year.
	*/
	private struct Contributions: Decodable {
		let contributionCalendar: ContributionCalendar
		let totals: Totals

		enum CodingKeys: CodingKey {
			case contributionCalendar
		}

		init(from decoder: any Decoder) throws {
			self.contributionCalendar = try decoder.container(keyedBy: CodingKeys.self).decode(ContributionCalendar.self, forKey: .contributionCalendar)
			// The totals are next to the calendar in the response.
			self.totals = try Totals(from: decoder)
		}
	}

	private static func contributions(
		of year: Int,
		buildDate: Date,
		maximumAge: Duration?,
		graphQL: GitHub.GraphQL
	) async throws -> Contributions {
		struct User: Decodable {
			let contributionsCollection: Contributions
		}

		let start = SOML.Date(Date(year: year, month: 1, day: 1))
		let end = min(SOML.Date(buildDate), SOML.Date(Date(year: year + 1, month: 1, day: 1)))
		let fields = "\(ContributionCalendar.selection) totalCommitContributions totalPullRequestContributions totalPullRequestReviewContributions totalRepositoryContributions totalRepositoriesWithContributedCommits commitContributionsByRepository(maxRepositories: 5) { repository { nameWithOwner url isPrivate } contributions { totalCount } }"

		return try await graphQL.data(
			GitHub.GraphQL.UserResponse<User>.self,
			query: "query($from: DateTime!, $to: DateTime!) { user(login: \"\(GitHub.account)\") { contributionsCollection(from: $from, to: $to) { \(fields) } } }",
			variables: GitHub.GraphQL.ContributionDates(start..<end),
			maximumAge: maximumAge
		).user.contributionsCollection
	}
}

extension [ContributionYear] {
	/**
	The contributions of all the years, like all the contributions since ``ContributionYear/firstYear`` for the years of the career quilt.
	*/
	var totalCount: Int {
		map(\.calendar.totalCount).sum
	}

	/**
	The scale of the colors of the days of all the years, so a day has the same color in every year.
	*/
	var contributionScale: ContributionScale {
		ContributionScale(days: flatMap(\.days))
	}

	/**
	The most consecutive days with contributions in all the years, like 412. The years are oldest first, so a streak goes on from one year to the next when the dates are consecutive.
	*/
	var longestStreak: Int {
		flatMap(\.days).longestStreak
	}

	/**
	The sum of a number of the totals of all the years, like the commits.
	*/
	func total(_ keyPath: KeyPath<ContributionYear.Totals, Int>) -> Int {
		map { $0.totals[keyPath: keyPath] }.sum
	}

	/**
	The busiest day of all the years, the earliest when several days have the same count. `nil` without contributions.
	*/
	var busiestDay: ContributionCalendar.Day? {
		flatMap(\.days).busiestDays.first
	}

	/**
	The weekday with the most contributions in all the years (``ContributionCalendar/Day/weekday``), and its contributions. The earliest in the week when several have the same count. `nil` without contributions.
	*/
	var busiestWeekday: (weekday: ContributionCalendar.Weekday, count: Int)? {
		var counts = [Int](repeating: 0, count: 7)

		for day in flatMap(\.days) {
			counts[day.weekday.index] += day.count
		}

		guard
			let highest = counts.max(),
			highest > 0,
			let weekday = counts.firstIndex(of: highest)
		else {
			return nil
		}

		return (ContributionCalendar.Weekday.allCases[weekday], highest)
	}
}
