import Elementary
import Foundation
import SiteKit
import SOML
import TestSupport
import Testing
@testable import Website

struct NowPageTests {
	@Test(arguments: [false, true])
	func `the Markdown copy keeps reading and listening after the page text and omits empty lists`(hasReadingAndListening: Bool) async throws {
		let now = hasReadingAndListening ? "now: {reading: ['First book', 'Second book'], listening: ['An album']}" : ""
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n\(now)\n---\n\nText.", slug: "now")
		let content = SiteContent.test(pages: [page])
		let route = try #require(Site(content: content).textFileRoutes.first { $0.path == #path("/now.md") })
		let markdown = String(decoding: try await route.renderedFile(), as: UTF8.self)

		if hasReadingAndListening {
			#expect(markdown.contains("Text.\n\n**Reading:** First book and Second book\n\n**Listening to:** An album"))
		} else {
			#expect(!markdown.contains("**Reading:**"))
			#expect(!markdown.contains("**Listening to:**"))
		}
	}

	@Test(.temporaryDirectory)
	func `the latest Bluesky post skips reposts and keeps the links of its text`() async throws {
		// The link starts after “🦄 ”, which is 5 bytes in UTF-8, so the byte offsets differ from the character offsets.
		let feed = #"""
		{"feed": [
			{"post": {"uri": "at://did:plc:test/app.bsky.feed.post/repost", "record": {"text": "A repost", "createdAt": "2026-10-07T10:00:00.000Z"}}, "reason": {"$type": "app.bsky.feed.defs#reasonRepost", "by": {"handle": "sindresorhus.com"}}},
			{"post": {"uri": "at://did:plc:test/app.bsky.feed.post/3mwxsirxlbs2y", "record": {"text": "🦄 New: github.com/sindresorhus... Enjoy", "createdAt": "2026-10-03T11:40:27.083Z", "facets": [{"index": {"byteStart": 10, "byteEnd": 36}, "features": [{"$type": "app.bsky.richtext.facet#link", "uri": "https://github.com/sindresorhus/eslint-cssicorn"}]}]}}},
			{"post": {"uri": "at://did:plc:test/app.bsky.feed.post/older", "record": {"text": "Older", "createdAt": "2026-10-01T18:04:23Z"}}}
		]}
		"""#

		let cache = try ResponseCache(responses: ["https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor=sindresorhus.com&limit=5&filter=posts_no_replies": feed])
		let post = try #require(try await BlueskyPost.latest(cache: cache))

		#expect(post.url.absoluteString == "https://bsky.app/profile/sindresorhus.com/post/3mwxsirxlbs2y")
		#expect(post.date == Date(timeIntervalSince1970: 1_791_027_627.083))
		#expect(post.segments == [
			BlueskyPost.Segment(text: "🦄 New: ", link: nil),
			// Bluesky shortens the text of a long link, so the page shows the whole host and path.
			BlueskyPost.Segment(text: "github.com/sindresorhus/eslint-cssicorn", link: #URL("https://github.com/sindresorhus/eslint-cssicorn")),
			BlueskyPost.Segment(text: " Enjoy", link: nil),
		])
	}

	@Test(arguments: [
		(counts: [3, 0, 2, 5, 1], streak: 3),
		(counts: [3, 0, 2, 5, 0], streak: 0),
		(counts: [1, 1, 1], streak: 3),
		(counts: [], streak: 0),
	])
	func `the streak counts the days in a row with contributions`(counts: [Int], streak: Int) throws {
		let days = counts.enumerated().map { #"{"date": "2026-10-0\#($0.offset + 1)", "contributionCount": \#($0.element)}"# }
		let json = #"{"totalContributions": \#(counts.sum), "weeks": [{"contributionDays": [\#(days.joined(separator: ","))]}]}"#
		let calendar = try ContributionCalendar(json: json)

		#expect(calendar.currentStreak == streak)
	}

	@Test
	func `on this day lists the app launches and posts of this day in earlier years, not the app updates`() async throws {
		func post(_ slug: String, date: String) async throws -> BlogPost {
			try await BlogPost(markdown: "---\ntitle: '\(slug)'\npublicationDate: \(date)\n---\n\nText.", slug: slug)
		}

		let app = try await App(publicationDate: "2019-10-07", frontmatter: "releasesRepository: 'sindresorhus/test-meta'")
		let posts = try await [post("same-day", date: "2021-10-07"), post("other-day", date: "2021-10-08"), post("this-year", date: "2026-10-07")]
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")

		// 2026-10-07 12:00 UTC.
		let content = SiteContent.test(
			apps: [app],
			posts: posts,
			pages: [page],
			appData: SiteContent.AppData(releases: [
				#repository("sindresorhus/test-meta"): [
					GitHubRelease(tag: "v2.0.0", publishedAt: try Date("2021-10-07T08:00:00Z", strategy: .iso8601), notes: .empty),
					GitHubRelease(tag: "v3.0.0", publishedAt: try Date("2021-10-07T09:00:00Z", strategy: .iso8601), notes: .empty),
				],
			]),
			gitHubAccount: GitHub.Account(
				repositoryCount: 4,
				followerCount: 0,
				starCount: 0,
				maintenance: GitHub.Maintenance(closedIssueCount: 0, mergedPullRequestCount: 0),
				appleReportCount: 0,
				repositories: [
					try Self.repository("sindresorhus/started", createdAt: "2015-10-07", stars: 60),
					try Self.repository("sindresorhus/few-stars", createdAt: "2015-10-07", stars: 10),
					try Self.repository("sindresorhus/fork", createdAt: "2015-10-07", stars: 60, isFork: true),
					try Self.repository("chalk/organization", createdAt: "2015-10-07", stars: 60),
				]
			),
			buildDate: Date(timeIntervalSince1970: 1_791_374_400)
		)
		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()
		let section = try #require(html.firstMatch(of: /<h2 id="on-this-day".*?<\/section>/.dotMatchesNewlines())).output
		let rows = section.matches(of: /<a href="[^"]*"[^>]*>([^<]*)<\/a><span[^>]*>([^<]*)<\/span>/)

		// The repos are after the apps and the posts, and only my own repos with 50 stars or more that are not forks.
		#expect(rows.map(\.output.1) == ["same-day", "Test", "started"])
		#expect(rows.map(\.output.2) == ["posted 5 years ago", "launched 7 years ago", "started 11 years ago"])
	}

	/**
	A new organization with many repos, like `soml-lang`, has at most two of the new projects, so the newest repos of the account still show.
	*/
	@Test
	func `the new projects have at most two repos of each organization`() async throws {
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let content = SiteContent.test(
			pages: [page],
			recentRepositories: [
				try Self.repository("soml-lang/first", createdAt: "2026-10-05"),
				try Self.repository("soml-lang/second", createdAt: "2026-10-04"),
				try Self.repository("SOML-Lang/third", createdAt: "2026-10-03"),
				try Self.repository("sindresorhus/own", createdAt: "2026-10-02"),
				try Self.repository("sindresorhus/another", createdAt: "2026-10-01"),
				try Self.repository("sindresorhus/last", createdAt: "2026-09-30"),
				try Self.repository("sindresorhus/older", createdAt: "2026-09-29"),
			]
		)
		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()

		#expect(html.contains(#"href="https://github.com/soml-lang/first""#))
		#expect(html.contains(#"href="https://github.com/soml-lang/second""#))
		#expect(!html.contains("SOML-Lang/third"))
		#expect(html.contains(#"href="https://github.com/sindresorhus/own""#))
		#expect(html.contains(#"href="https://github.com/sindresorhus/last""#))
		#expect(!html.contains("sindresorhus/older"))
	}

	private static func repository(
		_ nameWithOwner: String,
		createdAt: String,
		stars: Int = 1,
		isFork: Bool = false
	) throws -> GitHubRepository {
		let name = nameWithOwner.split(separator: "/").last ?? ""
		return try GitHubRepository(json: #"{"name": "\#(name)", "description": null, "full_name": "\#(nameWithOwner)", "html_url": "https://github.com/\#(nameWithOwner)", "created_at": "\#(createdAt)T12:00:00Z", "archived": false, "fork": \#(isFork), "stargazers_count": \#(stars), "language": "JavaScript"}"#)
	}

	/**
	The npm search also finds packages that he only helps maintain, like `yeoman-generator`, so the page only shows the packages of repositories that he or his organizations own.
	*/
	@Test(.temporaryDirectory)
	func `the latest releases only have packages from his own repositories`() async throws {
		let search = #"""
		{"objects": [
			{"package": {"name": "chalk", "version": "6.0.0", "date": "2026-10-05T14:57:36.835Z", "links": {"repository": "https://github.com/chalk/chalk"}}, "downloads": {"weekly": 1000}},
			{"package": {"name": "yeoman-generator", "version": "10.0.0", "date": "2026-10-06T14:57:36.835Z", "links": {"repository": "https://github.com/yeoman/generator"}}, "downloads": {"weekly": 1000}},
			{"package": {"name": "no-repository", "version": "1.0.0", "date": "2026-10-06T14:57:36.835Z", "links": {}}, "downloads": {"weekly": 1000}},
			{"package": {"name": "pid-port", "version": "2.2.0", "date": "2026-10-04T14:57:36.835Z", "links": {"repository": "git+https://github.com/sindresorhus/pid-port.git"}}, "downloads": {"weekly": 1000}},
			{"package": {"name": "capital-owner", "version": "1.0.0", "date": "2026-10-03T14:57:36.835Z", "links": {"repository": "https://github.com/SindreSorhus/capital-owner"}}, "downloads": {"weekly": 1000}}
		], "total": 5}
		"""#
		let cache = try ResponseCache.npm(search: search)
		let statistics = await NPMStatistics.load(cache: cache, warnings: WarningCollector())
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let content = SiteContent.test(pages: [page], npmStatistics: statistics, buildDate: Date(timeIntervalSince1970: 1_791_374_400))

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()

		#expect(html.contains("npmjs.com/package/chalk"))
		#expect(html.contains("npmjs.com/package/pid-port"))
		// The owner of a link with capitals is the same owner.
		#expect(html.contains("npmjs.com/package/capital-owner"))
		// The repo is read from a link in another form, without its `.git`.
		#expect(statistics.packages?.first { $0.name == "pid-port" }?.repository == #repository("sindresorhus/pid-port"))
		#expect(!html.contains("yeoman-generator"))
		#expect(!html.contains("no-repository"))
	}

	/**
	The npm downloads while the visitor is on the page run at the average of the last week, so 604,800 downloads a week are 1 a second. They show the section, also without the other numbers. Without npm data, there is no count.
	*/
	@Test
	func `the npm downloads while the visitor is on the page run at the rate of the last week`() async throws {
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		var npmStatistics = NPMStatistics()
		npmStatistics.search = .complete(total: 1, packages: [NPMStatistics.Package(
			name: "chalk",
			version: "6.0.0",
			description: nil,
			date: .now,
			weeklyDownloads: 604_800,
			dependentCount: nil,
			repository: #repository("chalk/chalk")
		)])

		// The section, and whether it is hidden.
		func buildingNow(npmStatistics: NPMStatistics) throws -> (html: Substring, isHidden: Bool) {
			let content = SiteContent.test(pages: [page], npmStatistics: npmStatistics)
			let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()
			let section = try #require(html.firstMatch(of: /<section([^>]*)><h2 id="building-now".*?<\/section>/.dotMatchesNewlines()))
			return (section.output.0, section.output.1.contains("hidden"))
		}

		let section = try buildingNow(npmStatistics: npmStatistics)
		#expect(section.html.contains(#"<running-count class="running-count" data-config="{&quot;groupingThreshold&quot;:10000,&quot;locale&quot;:&quot;en-US&quot;,&quot;perSecond&quot;:1}">0</running-count>"#))
		#expect(!section.isHidden)

		let withoutNPM = try buildingNow(npmStatistics: NPMStatistics())
		#expect(!withoutNPM.html.contains("<running-count"))
		#expect(withoutNPM.isHidden)
	}

	/**
	A package version with a GitHub release is shown as the release, like `is` 7.1.0, and a newer version without a release as the package, like `got` 16.1.0.
	*/
	@Test(.temporaryDirectory)
	func `the latest releases list a project once, with its newest release`() async throws {
		let search = #"""
		{"objects": [
			{"package": {"name": "@sindresorhus/is", "version": "7.1.0", "date": "2026-10-06T14:57:36.835Z", "links": {"repository": "https://github.com/sindresorhus/is"}}, "downloads": {"weekly": 1000}},
			{"package": {"name": "got", "version": "16.1.0", "date": "2026-10-05T14:57:36.835Z", "links": {"repository": "https://github.com/sindresorhus/got"}}, "downloads": {"weekly": 1000}}
		], "total": 2}
		"""#
		let cache = try ResponseCache.npm(search: search)
		let statistics = await NPMStatistics.load(cache: cache, warnings: WarningCollector())

		func release(_ repository: GitHubRepositoryName, _ tag: GitHubRelease.Tag, day: Int) throws -> OpenSourceRelease {
			OpenSourceRelease(
				repository: repository,
				tag: tag,
				url: try #require(URL(string: "https://github.com/\(repository)/releases/tag/\(tag.rawValue)")),
				date: Date(timeIntervalSince1970: 1_791_374_400 - Double(day * 86_400))
			)
		}

		var activity = RecentActivity()
		activity.releases = try [release(#repository("sindresorhus/execa"), "v10.1.0", day: 1), release(#repository("sindresorhus/execa"), "v10.0.0", day: 2), release(#repository("sindresorhus/is"), "v7.1.0", day: 3), release(#repository("sindresorhus/got"), "v16.0.0", day: 4)]

		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let content = SiteContent.test(
			pages: [page],
			npmStatistics: statistics,
			recentActivity: activity,
			buildDate: Date(timeIntervalSince1970: 1_791_374_400)
		)

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()

		#expect(html.contains("execa/releases/tag/v10.1.0"))
		#expect(!html.contains("execa/releases/tag/v10.0.0"))
		#expect(html.contains("is/releases/tag/v7.1.0"))
		#expect(!html.contains("npmjs.com/package/@sindresorhus/is"))
		#expect(html.contains("npmjs.com/package/got"))
		#expect(!html.contains("got/releases/tag/v16.0.0"))
	}

	@Test
	func `the page renders without the network, with the hand-written part and without the parts the build could not get`() async throws {
		let content = try await SiteContent.website
		let page = try #require(content.page(.now))

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()

		#expect(html.contains("<h1"))
		#expect(html.contains(try #require(content.now?.status?.inlineHTML.rawValue)))
		#expect(html.contains("Newest App"))
		// The commits load in the browser, so the group is there, with placeholder rows that screen readers skip, and the hidden link to GitHub for when they cannot load.
		#expect(html.contains(#"id="latest-commits""#))
		#expect(!html.contains(#"id="latest-commits" hidden"#))
		#expect(html.components(separatedBy: #"<li aria-hidden="true" class="\#(NowPage.Styles.row.className) \#(NowPage.Styles.stackedRow.className) \#(NowPage.Styles.placeholderRow.className)""#).count - 1 == 5)
		#expect(html.contains(#"<p id="latest-commits-error" hidden"#))
		#expect(html.contains("nownownow.com"))
		#expect(!html.contains("Contributions"))
		#expect(!html.contains("On Social Media"))
		#expect(!html.contains("This Week in Open Source"))

		// The numbers of all the years are on the about page.
		#expect(!html.contains("All Time"))
		#expect(html.contains("/about#\(AboutPage.numbersID)"))
	}

	@Test
	func `the year has the days with contributions, the busiest day, and the repositories with the most commits`() async throws {
		let json = #"""
		{
			"totalContributions": 12,
			"weeks": [
				{"contributionDays": [{"date": "2026-01-01", "contributionCount": 2}, {"date": "2026-01-02", "contributionCount": 7}, {"date": "2026-01-03", "contributionCount": 0}, {"date": "2026-01-04", "contributionCount": 3}]}
			]
		}
		"""#
		let calendar = try ContributionCalendar(json: json)
		let buildDate = try Date("2026-01-05T12:00:00Z", strategy: .iso8601)
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let totals = try ContributionYear.Totals(json: #"""
		{
			"totalCommitContributions": 12,
			"totalPullRequestContributions": 0,
			"totalPullRequestReviewContributions": 0,
			"totalRepositoryContributions": 0,
			"totalRepositoriesWithContributedCommits": 2,
			"commitContributionsByRepository": [
				{"repository": {"nameWithOwner": "sindresorhus/ky", "url": "https://github.com/sindresorhus/ky", "isPrivate": false}, "contributions": {"totalCount": 1163}},
				{"repository": {"nameWithOwner": "sindresorhus/secret", "url": "https://github.com/sindresorhus/secret", "isPrivate": true}, "contributions": {"totalCount": 500}},
				{"repository": {"nameWithOwner": "chalk/chalk", "url": "https://github.com/chalk/chalk", "isPrivate": false}, "contributions": {"totalCount": 2}},
				{"repository": {"nameWithOwner": "sindresorhus/got", "url": "https://github.com/sindresorhus/got", "isPrivate": false}, "contributions": {"totalCount": 1}}
			]
		}
		"""#)
		let content = SiteContent.test(
			pages: [page],
			contributionYears: [ContributionYear(
				year: 2026,
				calendar: calendar,
				totals: totals,
				until: buildDate
			)],
			buildDate: buildDate
		)

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()

		#expect(html.contains(">3</span> <span class=\"\(StatCard.Styles.label.className)\">days with contributions</span>"))
		#expect(html.contains(">7</span> <span class=\"\(StatCard.Styles.label.className)\">contributions on the busiest day, January 2</span>"))
		#expect(html.contains(">2</span> <span class=\"\(StatCard.Styles.label.className)\">repositories committed to</span>"))
		// A private repo, which a personal token can see, is left out.
		#expect(html.contains(#"Most commits went to <a href="https://github.com/sindresorhus/ky">ky</a> (1163), <a href="https://github.com/chalk/chalk">chalk/chalk</a> (2), and <a href="https://github.com/sindresorhus/got">got</a> (1)."#))
		// The numbers of the open-source work are in their own group, so it is clear that the busiest day is of the contributions. Without apps or posts this year, the group of the apps is left out.
		#expect(html.contains("Open Source</h3>"))
		#expect(!html.contains("Apps and Blog"))
		#expect(!html.contains("secret"))
	}

	@Test
	func `only the now page can have a status`() async throws {
		let error = try await #require(throws: ContentError.self) {
			try await MarkdownPage(markdown: "---\ntitle: 'About'\nnow: {\n\tstatus: 'Busy'\n}\n---\n\nText.", slug: "about")
		}

		#expect(error.line == 3)
		#expect(error.reason.contains("now.md"))
	}

	/**
	The page shows only the newest review, so the column of the reviews ends with the column of the updates. The newest review is the last change of the page.
	*/
	@Test
	func `the page shows the newest review, with a link to the wall of love`() async throws {
		func app(_ title: String, id: Int) async throws -> App {
			try await App(title: title, publicationDate: "2020-01-01", platforms: [.iOS], frontmatter: "appStoreID: \(id)", slug: title.lowercased())
		}

		func review(_ title: String, date: String) throws -> StoreReview {
			StoreReview(
				title: title,
				text: "A review that is long enough to be shown on the page of the app.",
				author: "A reviewer",
				rating: .five,
				date: try Date(date, strategy: .iso8601)
			)
		}

		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let content = SiteContent.test(
			apps: [try await app("First", id: 1), try await app("Second", id: 2)],
			pages: [page],
			appData: SiteContent.AppData(appStoreReviews: [
				1: [try review("Review of the first app", date: "2026-10-06T00:00:00Z"), try review("Older review of the first app", date: "2026-10-05T00:00:00Z")],
				2: [try review("Review of the second app", date: "2026-10-01T00:00:00Z")],
			]),
			buildDate: try Date("2026-10-07T12:00:00Z", strategy: .iso8601)
		)

		let nowPage = NowPage(page: page, now: try #require(content.now), content: content)
		let html = try nowPage.renderedHTML()
		let lastModified = try #require(SOML.Date("2026-10-06"))
		#expect(nowPage.sitemapEntry.lastModified == lastModified)
		#expect(html.contains("A Recent Review"))
		#expect(html.contains("Review of the first app"))
		#expect(!html.contains("Review of the second app"))
		#expect(!html.contains("Older review of the first app"))
		#expect(html.contains(#"More on the <a href="/apps/reviews">Wall of Love</a>"#))
	}

	/**
	The version of an app from the day of its launch is the launch, not an update, like in the numbers of the year.
	*/
	@Test
	func `the latest updates leave out the version that an app launched with`() async throws {
		func app(_ title: String, id: Int, publicationDate: String) async throws -> App {
			try await App(title: title, publicationDate: publicationDate, platforms: [.iOS], frontmatter: "appStoreID: \(id)", slug: title.lowercased())
		}

		func info(id: AppStoreID, version: String, date: String) throws -> AppStoreInfo {
			try AppStoreInfo(json: #"{"trackId": \#(id.value), "version": "\#(version)", "currentVersionReleaseDate": "\#(date)", "kind": "software", "minimumOsVersion": "26.0"}"#)
		}

		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let content = SiteContent.test(
			apps: [try await app("Launched", id: 1, publicationDate: "2026-10-01"), try await app("Updated", id: 2, publicationDate: "2020-01-01")],
			pages: [page],
			appData: SiteContent.AppData(appStoreInfo: [
				1: try info(id: 1, version: "1.0", date: "2026-10-01T15:00:00Z"),
				2: try info(id: 2, version: "2.1", date: "2026-10-05T15:00:00Z"),
			]),
			buildDate: try Date("2026-10-07T12:00:00Z", strategy: .iso8601)
		)

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()
		let updates = try #require(html.firstMatch(of: /Latest Updates<\/h3>.*?<\/ul>/.dotMatchesNewlines())).output

		#expect(updates.contains(">Updated</a>"))
		#expect(updates.contains(">2.1</span>"))
		#expect(!updates.contains(">Launched</a>"))
		#expect(content.updatedAppCountThisYear == 1)
	}

	@Test
	func `the annual update count includes apps distributed outside the App Store`() async throws {
		let app = try await App(publicationDate: "2025-01-01", frontmatter: "releasesRepository: 'sindresorhus/test'")
		let release = GitHubRelease(tag: "v2.0", publishedAt: Date(year: 2026, month: 1, day: 1), notes: .empty)
		let content = SiteContent.test(
			apps: [app],
			appData: SiteContent.AppData(releases: [#repository("sindresorhus/test"): [release]]),
			buildDate: Date(year: 2026, month: 2, day: 1)
		)

		#expect(content.updatedAppCountThisYear == 1)
	}

	/**
	The week starts at the start of a day, as the GitHub contributions count whole days, so all the numbers of the week count the same days.
	*/
	@Test
	func `the week is the 7 days up to and with the day of the build`() throws {
		let buildDate = try Date("2026-10-13T15:42:00Z", strategy: .iso8601)
		#expect(RecentActivity.weekStart(before: buildDate) == (try Date("2026-10-07T00:00:00Z", strategy: .iso8601)))
	}

	@Test
	func `the week has the contributions, the commits, the issues closed, the pull requests merged from others, and the comments`() async throws {
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		var activity = RecentActivity()
		activity.weekMaintenance = GitHub.Maintenance(closedIssueCount: 83, mergedPullRequestCount: 61)
		activity.weekActivity = GitHub.Activity(contributionCount: 245, commitCount: 171, commentCount: 32)
		let content = SiteContent.test(pages: [page], recentActivity: activity, buildDate: try Date("2026-10-13T12:00:00Z", strategy: .iso8601))

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()
		#expect(html.contains("This Week in Open Source"))

		for (value, label) in [("245", "contributions"), ("171", "commits"), ("83", "issues closed"), ("61", "pull requests merged from others"), ("32", "comments")] {
			#expect(html.contains(">\(value)</span> <span class=\"\(StatCard.Styles.label.className)\">\(label)</span>"))
		}
	}

	/**
	The issues, the pull requests, and the npm packages of the year are with the other numbers of the open-source work. A package of an earlier year is not counted. A new package is one in a repo of the account or of the organizations of its projects that was made this year, and it counts as updated too.
	*/
	@Test
	func `the year has the issues closed, the pull requests merged from others, and the npm packages in one group`() async throws {
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		var activity = RecentActivity()
		activity.yearMaintenance = GitHub.Maintenance(closedIssueCount: 2146, mergedPullRequestCount: 303)
		var npmStatistics = NPMStatistics()
		npmStatistics.search = .complete(total: 3, packages: [
			NPMStatistics.Package(
				name: "chalk",
				version: "6.0.0",
				description: nil,
				date: try Date("2026-03-01T00:00:00Z", strategy: .iso8601),
				weeklyDownloads: 1000,
				dependentCount: nil,
				repository: #repository("chalk/chalk")
			),
			NPMStatistics.Package(
				name: "ora",
				version: "9.0.0",
				description: nil,
				date: try Date("2025-12-31T00:00:00Z", strategy: .iso8601),
				weeklyDownloads: 5,
				dependentCount: nil,
				repository: #repository("sindresorhus/ora")
			),
			NPMStatistics.Package(
				name: "new-thing",
				version: "1.0.0",
				description: nil,
				date: try Date("2026-05-01T00:00:00Z", strategy: .iso8601),
				weeklyDownloads: 5,
				dependentCount: nil,
				repository: #repository("sindresorhus/New-Thing")
			),
		])
		let repositories = try [GitHubRepository](json: #"[{"name": "new-thing", "full_name": "sindresorhus/new-thing", "description": null, "html_url": "https://github.com/sindresorhus/new-thing", "created_at": "2026-04-30T00:00:00Z", "archived": false, "fork": false, "stargazers_count": 1, "language": "JavaScript"}, {"name": "ora", "full_name": "sindresorhus/ora", "description": null, "html_url": "https://github.com/sindresorhus/ora", "created_at": "2016-04-30T00:00:00Z", "archived": false, "fork": false, "stargazers_count": 1, "language": "JavaScript"}]"#)
		let account = GitHub.Account(
			repositoryCount: 2,
			followerCount: 1,
			starCount: 2,
			maintenance: GitHub.Maintenance(closedIssueCount: 1, mergedPullRequestCount: 1),
			appleReportCount: 1,
			repositories: repositories
		)
		let content = SiteContent.test(
			pages: [page],
			gitHubAccount: account,
			npmStatistics: npmStatistics,
			recentActivity: activity,
			buildDate: try Date("2026-10-13T12:00:00Z", strategy: .iso8601)
		)

		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()
		let openSource = try #require(html.split(separator: #"id="year""#).last)

		#expect(!openSource.contains("npm</h3>"))
		#expect(openSource.contains(">2146</span> <span class=\"\(StatCard.Styles.label.className)\">issues closed</span>"))
		#expect(openSource.contains(">303</span> <span class=\"\(StatCard.Styles.label.className)\">pull requests merged from others</span>"))
		#expect(openSource.contains(">1</span> <span class=\"\(StatCard.Styles.label.className)\">new npm package</span>"))
		#expect(openSource.contains(">2</span> <span class=\"\(StatCard.Styles.label.className)\">npm packages updated</span>"))
	}

	@Test
	func `only complete weeks determine the quietest and busiest weeks`() async throws {
		let days = (1...7).map { #"{"date": "2026-11-0\#($0)", "contributionCount": 1}"# }
		let calendar = try ContributionCalendar(json: #"""
		{"totalContributions": 17, "weeks": [
			{"contributionDays": [{"date": "2026-10-31", "contributionCount": 10}]},
			{"contributionDays": [\#(days.joined(separator: ","))]},
			{"contributionDays": [{"date": "2026-11-08", "contributionCount": 0}]}
		]}
		"""#)
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Now'\n---\n\nText.", slug: "now")
		let activity = RecentActivity(profile: GitHub.Profile(contributions: calendar, sponsorCount: 0, commentCount: 0))
		let content = SiteContent.test(pages: [page], recentActivity: activity, buildDate: try Date("2026-11-08T12:00:00Z", strategy: .iso8601))
		let html = try NowPage(page: page, now: try #require(content.now), content: content).renderedHTML()

		#expect(calendar.weeklyCounts == [10, 7, 0])
		#expect(html.contains("7 in the quietest week, 7 in the busiest week, and 0 in the latest week"))
	}

	/**
	Each count is the sum of a week of the calendar, so it is the sum of a column of squares. The first and the last week can have fewer days.
	*/
	@Test
	func `the weekly contributions are the sums of the weeks of the calendar`() throws {
		let json = #"{"totalContributions": 0, "weeks": [{"contributionDays": [{"date": "2026-10-02", "contributionCount": 2}, {"date": "2026-10-03", "contributionCount": 3}]}, {"contributionDays": [{"date": "2026-10-04", "contributionCount": 4}]}]}"#
		let calendar = try ContributionCalendar(json: json)

		#expect(calendar.weeklyCounts == [5, 4])
	}

	@Test
	func `the sparkline goes from zero at the bottom to the highest number at the top, with a dot at the last number`() throws {
		let html = try #require(Sparkline(values: [0, 5, 10], label: "A label")).render()

		#expect(html.contains(#"aria-label="A label""#))
		#expect(html.contains(#"d="M0 100L1 50L2 0""#))
		#expect(html.contains(#"d="M2 0h0""#))
	}

	@Test(arguments: [[], [1]])
	func `a sparkline requires at least two samples`(values: [Int]) {
		#expect(Sparkline(values: values, label: "Too short") == nil)
	}

	@Test
	func `two samples draw a complete sparkline without an empty width`() throws {
		let html = try #require(Sparkline(values: [0, 1], label: "Two samples")).render()

		#expect(html.contains(#"viewBox="0 0 1 100""#))
		#expect(html.contains(#"d="M0 100L1 0""#))
	}

	@Test(.temporaryDirectory, arguments: [
		(feature: #"{"$type":"app.bsky.richtext.facet#link","uri":"https://example.com"}"#, link: "https://example.com" as String?),
		(feature: #"{"$type":"app.bsky.richtext.facet#link","uri":"HTTPS://example.com/path"}"#, link: "HTTPS://example.com/path"),
		(feature: #"{"$type":"app.bsky.richtext.facet#link","uri":"HTTP://example.com/path#part"}"#, link: "HTTP://example.com/path#part"),
		(feature: #"{"$type":"app.bsky.richtext.facet#mention","did":"did:plc:test"}"#, link: "https://bsky.app/profile/did:plc:test"),
		(feature: #"{"$type":"app.bsky.richtext.facet#tag","tag":"swift"}"#, link: "https://bsky.app/hashtag/swift"),
		(feature: #"{"$type":"future#feature","uri":"https://example.com"}"#, link: nil),
		(feature: #"{"$type":"app.bsky.richtext.facet#link"}"#, link: nil),
		(feature: #"{"$type":"app.bsky.richtext.facet#mention"}"#, link: nil),
		(feature: #"{"$type":"app.bsky.richtext.facet#tag"}"#, link: nil),
		(feature: #"{"$type":"app.bsky.richtext.facet#link","uri":"javascript:alert(1)"}"#, link: nil),
		(feature: #"{"$type":"app.bsky.richtext.facet#link","uri":"https:/missing-host"}"#, link: nil),
	])
	func `the Bluesky feature variants link only complete supported payloads`(feature: String, link: String?) async throws {
		let feed = #"{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/test","record":{"text":"Link","createdAt":"2026-10-01T18:04:23Z","facets":[{"index":{"byteStart":0,"byteEnd":4},"features":[\#(feature)]}]}}}]}"#
		let cache = try ResponseCache(responses: ["https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor=sindresorhus.com&limit=5&filter=posts_no_replies": feed])
		let post = try #require(try await BlueskyPost.latest(cache: cache))

		#expect(post.segments == [BlueskyPost.Segment(text: "Link", link: link.flatMap(URL.init(string:)))])
	}

	@Test(.temporaryDirectory, arguments: [
		#"{"$type":"future#feature","uri":123}"#,
		#"{"$type":"app.bsky.richtext.facet#link","uri":"https://example.com","did":123}"#,
		#"{"$type":"app.bsky.richtext.facet#mention","did":"did:plc:test","tag":123}"#,
	])
	func `a Bluesky feature with a wrongly typed known field still fails decoding`(feature: String) async throws {
		let feed = #"{"feed":[{"post":{"uri":"at://did:plc:test/app.bsky.feed.post/test","record":{"text":"Link","createdAt":"2026-10-01T18:04:23Z","facets":[{"index":{"byteStart":0,"byteEnd":4},"features":[\#(feature)]}]}}}]}"#
		let cache = try ResponseCache(responses: ["https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor=sindresorhus.com&limit=5&filter=posts_no_replies": feed])

		await #expect(throws: DecodingError.self) {
			try await BlueskyPost.latest(cache: cache)
		}
	}
}
