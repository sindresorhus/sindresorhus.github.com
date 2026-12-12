import Elementary
import Foundation
import SiteKit
import SOML

/**
What Sindre is working on now, like the pages on https://nownownow.com: the hand-written status, focus, reading, and listening of `content/pages/now.md`, and what the build gets, so the rest never goes stale: the newest app, app updates, the newest review, GitHub and npm activity, and the latest posts.

Each part that the build could not get is left out. The latest commits are only loaded in the browser (`now.js`). Whether Sindre is probably awake (``AwakeStatus``) and the npm downloads while the visitor has been on the page (``RunningCount``) are also only in the browser.
*/
struct NowPage: DocumentPage {
	let page: MarkdownPage
	let now: MarkdownPage.Now.Resolved
	let content: SiteContent

	var socialImage: SocialImage {
		OpenGraphCard(nowPage: page, now: now, project: content.project).map(SocialImage.card) ?? .site
	}

	var sitemapEntry: SitemapEntry {
		SitemapEntry(lastModified: lastChange)
	}

	var body: some HTML {
		ProsePage(title: .plain(page.title)) {
			// The chips are in a row, which wraps on small screens.
			div {
				if let lastChange {
					// The text is in a span, so the stack keeps the space after “Updated”.
					p {
						span {
							"Updated "
							DateText(day: lastChange, format: dayFormat(for: [lastChange.foundationDate]))
						}
					}
					.style(Styles.updated)
				}

				AwakeStatus(utcOffsetMinutes: content.recentActivity.commitTimes.first?.utcOffsetMinutes)
			}
			.style {
				$0
					.hstack(spacing: .rootEm(0.5))
					.flexWrap()
			}

			if let status = now.status {
				p {
					status.inlineContent
				}
				.style(Styles.status)
			}

			if let app = content.newestApp {
				newestApp(app)
			}

			page.markdown.content

			for (label, text) in readingAndListening {
				p {
					strong {
						"\(label): "
					}
					text
				}
			}

			buildingNow
			apps
			openSource
			latestPosts
			footerRow
		}

		JSONScript(id: IDs.data, ScriptData())
		ModuleScript(#path("/scripts/now.js"))
	}

	/**
	What Sindre is reading and listening to, with the labels and list format of the page and its Markdown copy. Empty lists are left out.
	*/
	private var readingAndListening: [(label: String, text: String)] {
		let groups = [
			(label: "Reading", items: now.reading),
			(label: "Listening to", items: now.listening),
		]

		return groups
			.filter { !$0.items.isEmpty }
			.map { (label: $0.label, text: $0.items.map(\.value).formattedList(.and)) }
	}

	/**
	The newest app as a card that links to it, with the day it came out. The light of the card and its label are in the color of the icon. The card shows the app, so it shows no preview of the app (``LinkPreview``).
	*/
	private func newestApp(_ app: App) -> some HTML {
		a(.href(app.url), .hook(LinkPreview.Hooks.noLinkPreview)) {
			AppIcon(decorative: app, size: 64, isAboveFold: true)

			span {
				// With the day it came out, like the rows of the page.
				span {
					"Newest App · "
					DateText(day: app.publicationDate, format: dayFormat(for: [app.publicationDate.foundationDate]))
				}
				.style(Styles.eyebrow)

				span {
					app.title
				}
				.style(Styles.newestAppTitle)

				span {
					app.displaySubtitle
				}
				.style(Styles.newestAppSubtitle)
			}
			.style(Styles.text)
			// Below the icon and the chevron on a small phone or with large text, so the subtitle is not one word on each line. The width is in rem, so it follows the text size.
			.style {
				$0.below(.phone) {
					$0
						.order(1)
						.frame(minWidth: .percent(100))
				}
			}

			Icon.chevronRight.size(.rootEm(1.25))
		}
		.tint(app.tint)
		.style(Styles.newestApp)
	}

	/**
	The widths of the repo and the message of each placeholder commit, in `em` of the root. They are different, like real commits. `now.js` shows at most as many commits as there are placeholders (``ScriptData/commitCount``).
	*/
	private static let placeholderCommitWidths: [(repository: Double, message: Double)] = [(5.5, 24), (4, 17), (7, 21), (5, 12), (6, 19)]

	/**
	A row that holds the place of a commit while the commits load. Each line is in a span with the text style of the commit, so the row is as high as a commit.
	*/
	private func placeholderCommit(repositoryWidth: Double, messageWidth: Double) -> some HTML {
		li {
			span {
				span {
					placeholder(width: repositoryWidth)
				}
				.style(Styles.rowLabel)

				span {
					placeholder(width: 5)
				}
				.style(Styles.rowDate)
			}
			.style(Styles.rowHeader)

			span {
				placeholder(width: messageWidth)
			}
		}
		.accessibilityHidden()
		.style(Styles.row, Styles.stackedRow, Styles.placeholderRow)
	}

	/**
	A gray line in the place of a text that is still loading. The width is in `em` of the root, not a percentage, as the parent is only as wide as its content, so a percentage would be zero.
	*/
	private func placeholder(width: Double) -> some HTML {
		span {}
			.style(Styles.placeholder)
			.style {
				$0.frame(width: .rootEm(width))
			}
	}

	/**
	A part of a section: a small title above a card, or above other content. The parts of a section are in two columns on larger screens, and a wide part spans both.
	*/
	private func group(_ title: String, isWide: Bool = false, @HTMLBuilder content: () -> some HTML) -> some HTML<HTMLTag.div> {
		div {
			h3 {
				title
			}
			.style(Styles.groupTitle)

			content()
		}
		.style(Styles.group)
		.style(Styles.wideGroup, when: isWide)
	}

	/**
	A section of parts (``group(_:isWide:content:)``), in two columns on larger screens.
	*/
	private func groupedSection(_ title: String, id: ElementID, @HTMLBuilder content: () -> some HTML) -> some HTML<HTMLTag.section> {
		Section(title, id: id) {
			div {
				content()
			}
			.style(Styles.groups)
		}
	}

	/**
	A row of a card of links (``rows(_:)``).
	*/
	private struct CardRow: HTML {
		let link: LabeledLink

		/**
		The app of the row, whose icon is next to the text, like the rows of the latest updates.
		*/
		var app: App?

		/**
		The day of the row, below the title, like the day of a blog post.
		*/
		var date: DateText?

		/**
		A short text at the end of the row, like “started 13 years ago”.
		*/
		var note: String?

		/**
		The link of the row, its day, its description, and its note, each below the other.
		*/
		var body: some HTML {
			a(.href(link.destination)) {
				link.title
			}
			.style(Styles.rowLink)

			if let date {
				date
					.style(Styles.caption)
			}

			if let description = link.description {
				span {
					description
				}
				.style(Styles.caption)
			}

			if let note {
				span {
					note
				}
				.style(Styles.caption)
			}
		}
	}

	/**
	Links in a card, one in each row, with thin lines between them, like the new projects. A row of an app has its icon next to the text.
	*/
	private func rows(_ rows: [CardRow]) -> some HTML {
		ul {
			for row in rows {
				if let app = row.app {
					li {
						AppIcon(decorative: app, size: 32)

						span {
							row
						}
						.style(Styles.text)
					}
					.style(Styles.row)
				} else {
					li {
						row
					}
					.style(Styles.row, Styles.stackedRow)
				}
			}
		}
		.style(Styles.card, Styles.rows)
	}

	/**
	The latest commits, the npm downloads while the visitor has been on the page, the numbers of the week, and the contributions. The latest commits are only loaded in the browser, so without the other parts, the section is hidden until they load.
	*/
	private var buildingNow: some HTML {
		let contributions = content.recentActivity.profile?.contributions
		let weekStats = weekStats
		// From the average of the last week, so it is not live downloads.
		let downloadStat = content.npmStatistics.downloadsPerSecond.map { Stat(perSecond: $0, label: "downloads of my packages while you have been here") }

		return groupedSection("Building Now", id: ElementID("building-now")) {
			// `now.js` fills in the commits, or shows an error when it cannot get them. Without scripts, there are no commits to show.
			div(.id(IDs.latestCommits)) {
				h3 {
					"Right Now on GitHub"
				}
				.style(Styles.groupTitle)

				// While the commits load, gray lines take their place, so the page does not move when they come in. Screen readers know that the list is loading, so they do not read the empty rows.
				ul(.part(Parts.list), .ariaBusy()) {
					ForEach(Self.placeholderCommitWidths) { widths in
						placeholderCommit(repositoryWidth: widths.repository, messageWidth: widths.message)
					}
				}
				.style(Styles.card, Styles.rows)

				// `now.js` shows it instead of the commits when GitHub does not send them, like when the visitor has made too many searches. Without a token, GitHub allows 10 searches a minute.
				p(.id(IDs.latestCommitsError), .hidden) {
					"The latest commits did not load."
				}
				.style(Styles.card)

				// In the HTML, so it is a way to the commits also when `now.js` fails to load (the group is hidden without scripting), and to more commits than the card has.
				p {
					a(.href(.url(Site.author.gitHubURL))) {
						"All my recent commits on GitHub"
					}
				}
				.style(Styles.caption)

				// `now.js` fills in the repo, the message, and when it was committed.
				template(.id(IDs.commitTemplate)) {
					li {
						span {
							span(.part(Parts.repository)) {}
								.style(Styles.rowLabel)

							// The template has no date yet, so `now.js` adds a `time` with its `datetime` inside this wrapper.
							span(.part(Parts.time)) {}
								.style(Styles.rowDate)
						}
						.style(Styles.rowHeader)

						a(.part(Parts.link), .href(.url(Site.author.gitHubURL))) {}
							.style(Styles.rowLink)
					}
					.style(Styles.row, Styles.stackedRow)
				}
			}
			.style(Styles.group, Styles.wideGroup)
			.style {
				$0.hiddenWithoutScripting()
			}

			// The count only goes up with JavaScript, so without it, the card would say 0 (``RunningCount``).
			if let downloadStat {
				group("Right Now on npm", isWide: true) {
					StatCard(stats: [downloadStat])
				}
				.style {
					$0.hiddenWithoutScripting()
				}
			}

			if !weekStats.isEmpty {
				group("This Week in Open Source", isWide: true) {
					StatCard(stats: weekStats)
				}
			}

			if let contributions {
				group("Contributions", isWide: true) {
					let weeklyCounts = contributions.weeklyCounts
					let streak = contributions.currentStreak
					// The chart includes partial weeks at either end, but only full weeks are comparable.
					let fullWeekCounts = contributions.weeks.filter { $0.days.count == 7 }.map(\.contributionCount)
					let currentCount = weeklyCounts.last ?? 0
					let weeklyText = if
						let minimum = fullWeekCounts.min(),
						let maximum = fullWeekCounts.max()
					{
						"Contributions a week: \(minimum.formatted(.siteNumber)) in the quietest week, \(maximum.formatted(.siteNumber)) in the busiest week, and \(currentCount.formatted(.siteNumber)) in the latest week."
					} else {
						"\(currentCount.formatted(counting: "contribution")) in the latest week."
					}

					div {
						// The line of the weeks is on top of the squares of the same weeks, so the months of the squares are its scale.
						ContributionHeatmap(calendar: contributions, scale: content.contributionScale, weeklyLine: Sparkline(values: weeklyCounts, label: weeklyText))
							// The padding of the card is the space above the heatmap.
							.style {
								$0.margin(.bottom, .rootEm(1.5))
							}

						// The heatmap and its line are hidden from screen readers.
						VisuallyHidden(weeklyText)

						p {
							"\(contributions.totalCount.formatted(counting: "contribution")) on GitHub in the last year\(streak > 0 ? ", and a streak of \(streak.formatted(counting: "day"))" : "")."

							// The quilt is only built with a GitHub token.
							if !content.contributionYears.isEmpty {
								" See every year in the "
								a(.href(.careerQuilt)) {
									"Career Quilt"
								}
								"."
							}
						}
						.style(Styles.caption)
					}
					.style(Styles.card)

					// A card of its own, as it is about another time span, like the weeks below the numbers of the week.
					CommitHours(times: content.recentActivity.commitTimes, dayFormat: dayFormat(for: content.recentActivity.commitTimes.suffix(1).map(\.day.foundationDate)))
				}
			}
		}
		.attributes(.hidden, when: contributions == nil && downloadStat == nil && weekStats.isEmpty)
	}

	@HTMLBuilder
	private var apps: some HTML {
		let updates = appUpdates
		// Only the newest five-star review across all apps, so the column ends near the updates next to it.
		let review = content.activeAppReviews.first
		let updateDateFormat = dayFormat(for: updates.map(\.date))

		if !updates.isEmpty || review != nil {
			groupedSection("Apps", id: ElementID("apps")) {
				if !updates.isEmpty {
					group("Latest Updates") {
						ul {
							for update in updates {
								li {
									AppIcon(decorative: update.app, size: 32)

									span {
										span {
											a(.href(update.destination)) {
												update.app.title
											}
											.style(Styles.rowLink)
											" "
											span {
												update.version
											}
											.style(Styles.version)
										}

										DateText(day: SOML.Date(update.date), format: updateDateFormat)
											.style(Styles.caption)
									}
									.style(Styles.text)
								}
								.style(Styles.row)
							}
						}
						.style(Styles.card, Styles.rows)
					}
				}

				if let review {
					group("A Recent Review") {
						QuoteFigure(kind: .review(review.review), app: review.app)

						// A caption, as the reviews are the point.
						p {
							// The review card does not repeat the rating.
							VisuallyHidden("Five stars. ")
							"More on the "
							a(.href(.reviews)) {
								"Wall of Love"
							}
						}
						.style(Styles.caption)
					}
				}
			}
		}
	}

	@HTMLBuilder
	private var openSource: some HTML {
		let repositories = newProjects
		let releases = latestReleases
		let releaseDateFormat = dayFormat(for: releases.map(\.date))
		if !repositories.isEmpty || !releases.isEmpty {
			groupedSection("Open Source", id: ElementID("open-source")) {
				if !releases.isEmpty {
					group("Latest Releases") {
						ul {
							for release in releases {
								// The date is below the name, like in the updates of the apps, so a long name, like `eslint-plugin-unicorn`, has the width of the row.
								li {
									span {
										span {
											a(.href(.url(release.url))) {
												release.displayName
											}
											.style(Styles.rowLink)
											" "
											span {
												release.version
											}
											.style(Styles.version)
										}

										DateText(day: SOML.Date(release.date), format: releaseDateFormat)
											.style(Styles.caption)
									}
									.style(Styles.text)
								}
								.style(Styles.row)
							}
						}
						.style(Styles.card, Styles.rows)
					}
				}

				if !repositories.isEmpty {
					group("New Projects") {
						rows(repositories.map { CardRow(link: LabeledLink($0.displayName, destination: .url($0.url), description: $0.summary)) })
					}
				}
			}
		}
	}

	@HTMLBuilder
	private var latestPosts: some HTML {
		let blueskyPost = content.recentActivity.blueskyPost
		let blogPost = latestBlogPost

		if blueskyPost != nil || blogPost != nil {
			groupedSection("Latest Posts", id: ElementID("posts")) {
				if let blueskyPost {
					group("On Social Media") {
						div {
							span {
								Icon.bluesky.size(.rootEm(1.125))
								"Bluesky"
							}
							.style(Styles.postSource)

							blockquote {
								p {
									for segment in blueskyPost.segments {
										if let link = segment.link {
											// A long URL breaks where it reads well, like after a slash.
											a(.href(.url(link))) {
												for (index, part) in segment.text.codeLineBreakParts.enumerated() {
													if index > 0 {
														wbr()
													}

													String(part)
												}
											}
										} else {
											segment.text
										}
									}
								}
								.style(Styles.postText)
							}
							.style(QuoteFigure.Styles.text)

							// The date links to the post. The other services are on a line of their own, as the card is too narrow for both on one line.
							p {
								a(.href(.url(blueskyPost.url))) {
									// Without the year for a post of this year, like the lists of the page.
									time(.dateTime(blueskyPost.date)) {
										blueskyPost.date.formatted(dayFormat(for: [blueskyPost.date]))
									}
								}
								.style(Styles.postFooterLink)

								br()

								"Also on "

								for (index, link) in socialLinks.enumerated() {
									Self.listSeparator(before: index, count: socialLinks.count)

									a(.href(.url(link.url))) {
										link.name
									}
									.style(Styles.postFooterLink)
								}
							}
							.style(Styles.postFooter)
						}
						.style(Styles.card, Styles.post)
					}
				}

				if let blogPost {
					group("On the Blog") {
						// With the day, like the post of social media next to it, so an older post does not look new.
						rows([CardRow(link: LabeledLink(blogPost.title, destination: blogPost.url, description: blogPost.description), date: DateText(day: blogPost.publicationDate, format: dayFormat(for: [blogPost.publicationDate.foundationDate])))])
					}
				}
			}
		}
	}

	/**
	On this day in earlier years, the year so far, the sponsors, a link to the numbers of all the years, and where the idea of a now page is from.
	*/
	private var footerRow: some HTML {
		let anniversaries = onThisDay

		return footer {
			if !anniversaries.isEmpty {
				Section("On This Day", id: ElementID("on-this-day")) {
					rows(anniversaries.map { CardRow(link: LabeledLink($0.title, destination: $0.destination, description: $0.summary), app: $0.app, note: $0.age) })
				}
			}

			yearSection

			// Apart from the cards above, as they are not about the year. The link to the numbers of all the years is last, as it leads on from the page. Both are captions, as they are notes of the same kind.
			div {
				if let sponsorCount = content.recentActivity.profile?.sponsorCount {
					p {
						"\(sponsorCount.formatted(.siteNumber)) people and companies "
						a(.href(.supporters)) {
							"sponsor my open\u{2011}source work"
						}
						"."
					}
					.style(Styles.caption)
				}

				p {
					"All-time numbers are on the "
					a(.href(.path(.about, fragment: AboutPage.numbersID))) {
						"About"
					}
					" page."
				}
				.style(Styles.caption)
			}
			.vstack(spacing: .rootEm(0.5))
			.style {
				$0.margin(.top, .rootEm(1.5))
			}

			// A quiet note at the end of the page, like a colophon.
			p {
				"This is a "
				a(.href(.url(#URL("https://nownownow.com/about")))) {
					"now page"
				}
				", like on many other personal sites."
			}
			.style(Styles.colophon)
		}
	}

	/**
	The numbers of the year so far. The apps and the open-source work are apart, so it is clear what each number is about, like the busiest day.
	*/
	@HTMLBuilder
	private var yearSection: some HTML {
		let appStats = yearAppStats
		let openSourceStats = yearOpenSourceStats

		if !appStats.isEmpty || !openSourceStats.isEmpty {
			groupedSection("\(currentYear) So Far", id: ElementID("year")) {
				if !appStats.isEmpty {
					group("Apps and Blog", isWide: true) {
						StatCard(stats: appStats)
					}
				}

				if !openSourceStats.isEmpty {
					group("Open Source", isWide: true) {
						StatCard(stats: openSourceStats)
						repositoryCommitsCaption
					}
				}
			}
		}
	}

	/**
	The repos with the most commits of the year, like “Most commits went to ky (1163), chalk/chalk (2), and got (1).”
	*/
	@HTMLBuilder
	private var repositoryCommitsCaption: some HTML {
		let repositoryCommits = repositoryCommits

		if !repositoryCommits.isEmpty {
			p {
				"Most commits went to "

				for (index, commits) in repositoryCommits.enumerated() {
					Self.listSeparator(before: index, count: repositoryCommits.count)

					a(.href(.url(commits.url))) {
						commits.repository.displayName
					}

					" (\(commits.count.formatted(.siteNumber)))"
				}

				"."
			}
			.style(Styles.caption)
		}
	}

	/**
	The text before an item of a list in a sentence, like “, and ” before the last of three items, with the comma of the lists of the site (``Foundation/Locale/site``), or nothing before the first item.
	*/
	private static func listSeparator(before index: Int, count: Int) -> String {
		switch index {
		case 0:
			""
		case count - 1:
			count > 2 ? ", and " : " and "
		default:
			", "
		}
	}

	/**
	The other places where the posts are, as the card already says Bluesky.
	*/
	private var socialLinks: [Person.SocialLink] {
		Site.author.socialLinks.filter { [.x, .mastodon].contains($0.icon) }
	}

	/**
	The newest blog post. Posts that only send visitors to another page, like an app page, are left out.
	*/
	private var latestBlogPost: BlogPost? {
		content.listedPostsWithPages.first
	}

	/**
	The five newest repos, with at most two of each organization, so a new organization with many repos, like `soml-lang`, does not fill the list. The repos of the account have no limit. The feed of the new repos has no limit for an organization.
	*/
	private var newProjects: [GitHubRepository] {
		var projects = [GitHubRepository]()

		for repository in content.recentRepositories {
			let name = repository.nameWithOwner
			if
				!name.isOfAccount,
				projects.count(where: { $0.nameWithOwner.hasSameOwner(as: name) }) >= 2
			{
				continue
			}

			projects.append(repository)

			if projects.count == 5 {
				break
			}
		}

		return projects
	}

	/**
	The five apps that were updated last, each with its latest version: the newer of the App Store version and the latest release of its releases repo. A version from the day of the launch or before is the launch, and like in the numbers of the year, a launch is not an update.
	*/
	private var appUpdates: [AppListing.VersionRelease] {
		let updates = content.activeApps.compactMap { app in
			content.listing(of: app).versionReleases
				.filter { SOML.Date($0.date) > app.publicationDate }
				.sorted(using: KeyPathComparator(\.date, order: .reverse))
				.first
		}

		return Array(updates.sorted(using: KeyPathComparator(\.date, order: .reverse)).prefix(5))
	}

	private struct Release {
		/**
		The paired project and version identity, without a private delimiter encoding.
		*/
		struct Identity: Hashable {
			let repository: GitHubRepositoryName
			let version: String
		}

		var identity: Identity {
			Identity(repository: repository, version: version)
		}

		/**
		The repository of the project, so its releases and packages count as one project even when their names differ.
		*/
		let repository: GitHubRepositoryName

		/**
		The name to show, like `execa` or `chalk/chalk`.
		*/
		let displayName: String

		let version: String
		let url: URL
		let date: Date
	}

	/**
	The five newest releases of the open-source projects: the GitHub releases, and the npm packages that were published without one. Only the newest release of each project. The repos of the release notes of the apps, like `supercharge-meta`, are left out, also of archived apps, as the updates of the apps are in their own list.
	*/
	private var latestReleases: [Release] {
		let appRepositories = Set(content.apps.compactMap(\.frontmatter.releasesRepository))

		func includes(_ repository: GitHubRepositoryName) -> Bool {
			repository.isOwners && !appRepositories.contains(repository)
		}

		let gitHubReleases = content.recentActivity.releases
			.filter { includes($0.repository) }
			.map { release in
				Release(
					repository: release.repository,
					displayName: release.repository.displayName,
					version: release.version,
					url: release.url,
					date: release.date
				)
			}

		// A package version that has a GitHub release is shown as the release, which has the release notes. A newer version without a release is shown as the package.
		let gitHubVersions = Set(gitHubReleases.map(\.identity))

		// Only the packages of repositories that the same owners have, as the npm search also finds packages that he only helps maintain, like `yeoman-generator`.
		let npmReleases = (content.npmStatistics.packages ?? [])
			.compactMap { package -> Release? in
				guard
					let repository = package.repository,
					includes(repository)
				else {
					return nil
				}

				return Release(
					repository: repository,
					displayName: package.name,
					version: package.version,
					url: package.url,
					date: package.date
				)
			}
			.filter { !gitHubVersions.contains($0.identity) }

		return Array(
			(gitHubReleases + npmReleases)
				.sorted(using: [KeyPathComparator(\.date, order: .reverse), KeyPathComparator(\.displayName, comparator: .localizedStandard)])
				.uniqued(by: \.repository)
				.prefix(5)
		)
	}

	/**
	The format of the dates of a list: without the year when they are all in the year of the build, which is shorter and easier to read.
	*/
	private func dayFormat(for dates: [Date]) -> Date.FormatStyle {
		dates.allSatisfy(isThisYear) ? .siteDayWithoutYear : .siteDay
	}

	/**
	The contributions, the commits, the issues closed, the pull requests merged from others, the comments, and the npm packages updated in the week (``RecentActivity/weekStart(before:)``), with the same labels as the numbers of the year.
	*/
	private var weekStats: [Stat] {
		let activity = content.recentActivity
		let week = activity.weekActivity
		let updatedPackageCount = content.npmStatistics.updatedPackageCount(since: RecentActivity.weekStart(before: content.buildDate))

		let stats: [Stat?] = [
			week.map { Stat(count: $0.contributionCount, noun: "contribution") },
			week.map { Stat(count: $0.commitCount, noun: "commit") },
			activity.weekMaintenance.map { Stat(count: $0.closedIssueCount, noun: "issue", suffix: "closed") },
			activity.weekMaintenance.map { Stat(count: $0.mergedPullRequestCount, noun: "pull request", suffix: "merged from others") },
			week.map { Stat(count: $0.commentCount, noun: "comment") },
			updatedPackageCount.map { Stat(count: $0, noun: "npm package", suffix: "updated") },
		]

		return stats.compactMap(\.self)
	}

	/**
	Something from an earlier year on the day of the build, like an app that launched on this day.
	*/
	private struct Anniversary {
		let title: String
		let destination: LinkDestination

		/**
		How long ago it was, like “launched 7 years ago”.
		*/
		let age: String

		/**
		The year for ordering, like 2019.
		*/
		let year: Int

		/**
		The app that launched, so the row shows its icon. A blog post has none.
		*/
		var app: App?

		/**
		What a repo is about, as its name alone often does not say it. An app and a blog post have none, as they have names that say enough.
		*/
		var summary: String?
	}

	/**
	The apps that launched and the blog posts that were published on this day in earlier years (UTC), newest first, and then up to four of my repos that I started on this day, the most stars first. App updates are left out, as they are many and not of interest years later. Only the repos with at least 50 stars that are not archived or forks are in, so the projects are ones that people use.
	*/
	private var onThisDay: [Anniversary] {
		let today = content.today

		func isAnniversary(_ date: SOML.Date) -> Bool {
			date.year < today.year && date.month == today.month && date.day == today.day
		}

		func yearsAgo(_ date: SOML.Date) -> String {
			"\((today.year - date.year).formatted(counting: "year")) ago"
		}

		let apps = content.listedApps
			.filter { !$0.isRedirect && isAnniversary($0.publicationDate) }
			.map { Anniversary(
				title: $0.title,
				destination: $0.url,
				age: "launched \(yearsAgo($0.publicationDate))",
				year: $0.publicationDate.year,
				app: $0
			) }

		let posts = content.listedPosts
			.filter { isAnniversary($0.publicationDate) }
			.map { Anniversary(
				title: $0.title,
				destination: $0.url,
				age: "posted \(yearsAgo($0.publicationDate))",
				year: $0.publicationDate.year
			) }

		let repositories = (content.gitHubAccount?.repositories ?? [])
			.filter {
				!$0.isArchived
					&& !$0.isFork
					&& $0.stars >= 50
					&& $0.nameWithOwner.isOfAccount
					&& isAnniversary(SOML.Date($0.createdAt))
			}
			.sorted(using: KeyPathComparator(\.stars, order: .reverse))
			.prefix(4)
			.map { repository in
				let date = SOML.Date(repository.createdAt)
				return Anniversary(
					title: repository.displayName,
					destination: .url(repository.url),
					age: "started \(yearsAgo(date))",
					year: date.year,
					summary: repository.summary
				)
			}

		return (apps + posts).sorted(using: [KeyPathComparator(\.year, order: .reverse), KeyPathComparator(\.title, comparator: .localizedStandard)]) + repositories
	}

	/**
	The year of the build, like 2026.
	*/
	private var currentYear: Int {
		content.buildDate.siteYear
	}

	/**
	The GitHub contributions of the year of the build. It needs a GitHub token.
	*/
	private var contributionYear: ContributionYear? {
		content.contributionYears.last { $0.year == currentYear }
	}

	/**
	The three public repositories with the most commits in the year of the build, like eslint-plugin-unicorn with 933.
	*/
	private var repositoryCommits: [ContributionYear.RepositoryCommits] {
		let commits = contributionYear?.totals.repositoryCommits ?? []
		return Array(commits.filter { !$0.isPrivate }.prefix(3))
	}

	/**
	Whether the date is in the year of the build.
	*/
	private func isThisYear(_ date: Date) -> Bool {
		date.siteYear == currentYear
	}

	/**
	The new apps, app updates, and blog posts of the year of the build. Counts of zero are left out.
	*/
	private var yearAppStats: [Stat] {
		let appCount = content.listedApps.count { $0.publicationDate.year == currentYear }
		// The App Store only has the date of the current version, so this counts the apps with an update this year, not the updates. The apps that launched this year are new apps, not updated ones.
		let updatedAppCount = content.updatedAppCountThisYear
		let postCount = content.listedPosts.count { $0.publicationDate.year == currentYear }

		return [
			Stat(count: appCount, noun: "new app"),
			Stat(count: updatedAppCount, noun: "app", suffix: "updated"),
			Stat(count: postCount, noun: "blog post"),
		]
		.filter(\.hasValue)
	}

	/**
	The open-source work of the year of the build: the contributions on GitHub, like the commits, the busiest day, and the new repos, the issues closed and the pull requests merged from others, and the new npm packages and the npm packages updated. A new package counts as updated too. Counts of zero are left out.
	*/
	private var yearOpenSourceStats: [Stat] {
		let year = contributionYear
		let totals = year?.totals
		let maintenance = content.recentActivity.yearMaintenance
		let npm = content.npmStatistics
		// The npm search has no date of the first version, so a new package is one in a repo of the account or of the organizations of its projects (``GitHub/owners``) that was made this year.
		let newRepositories = content.gitHubAccount.map { $0.repositories.filter { isThisYear($0.createdAt) }.map(\.nameWithOwner) }

		// Twelve numbers when all have data, so they fill the rows of two and three columns. The issues that Sindre opened are left out, as they say the least.
		let stats: [Stat?] = [
			year.map { Stat(count: $0.calendar.totalCount, noun: "contribution") },
			year.map { Stat(count: $0.activeDayCount, noun: "day", suffix: "with contributions") },
			// Short enough for one line, also with the longest month.
			year?.busiestDay.map { Stat(busiestDay: $0, format: .siteDayWithoutYear) },
			totals.map { Stat(count: $0.commitCount, noun: "commit") },
			totals.map { Stat(
				count: $0.committedRepositoryCount,
				noun: "repository",
				pluralNoun: "repositories",
				suffix: "committed to"
			) },
			totals.map { Stat(count: $0.pullRequestCount, noun: "pull request", suffix: "opened") },
			totals.map { Stat(count: $0.reviewCount, noun: "code review") },
			totals.map { Stat(count: $0.repositoryCount, noun: "new repository", pluralNoun: "new repositories") },
			maintenance.map { Stat(count: $0.closedIssueCount, noun: "issue", suffix: "closed") },
			maintenance.map { Stat(count: $0.mergedPullRequestCount, noun: "pull request", suffix: "merged from others") },
			newRepositories.flatMap(npm.packageCount(inRepositories:)).map { Stat(count: $0, noun: "new npm package") },
			npm.updatedPackageCount(since: Date(year: currentYear, month: 1, day: 1)).map { Stat(count: $0, noun: "npm package", suffix: "updated") },
		]

		return stats.compactMap(\.self).filter(\.hasValue)
	}

	/**
	When the newest of the things on the page happened, or the hand-written part changed, so the date only changes when the page does. The Markdown copy of the page starts with it too.
	*/
	var lastChange: SOML.Date? {
		let publicationDates = [content.newestApp?.publicationDate, latestBlogPost?.publicationDate].compactMap(\.self)
		let dates = [page.lastCommitDate, content.recentActivity.blueskyPost?.date, content.activeAppReviews.first?.review.date].compactMap(\.self) + appUpdates.map(\.date) + latestReleases.map(\.date) + newProjects.map(\.createdAt)
		return (publicationDates + dates.map(SOML.Date.init)).max()
	}

	/**
	The IDs that the scripts of the page find elements by.
	*/
	enum IDs: String, ScriptIDSet {
		case commitTemplate = "commit-template"
		case latestCommits = "latest-commits"
		case latestCommitsError = "latest-commits-error"
		case data = "now-data"
	}

	/**
	The data of `now.js`: the account of the build, so the script asks for the same one, and the number of commit rows.
	*/
	private struct ScriptData: Encodable {
		let gitHubAccount = GitHub.account

		/**
		The most commits that `now.js` shows, one for each placeholder row, so the card does not change its height when they come in.
		*/
		let commitCount = NowPage.placeholderCommitWidths.count
	}

	/**
	The elements that `now.js` fills: the list of the latest commits, and the parts of the template of a commit.
	*/
	enum Parts: String, ElementPartSet {
		/**
		The list of the latest commits, with the placeholder rows until they load.
		*/
		case list

		/**
		The repo of a commit in its template, which `now.js` fills in.
		*/
		case repository

		/**
		The link to a commit in its template, with its message.
		*/
		case link

		/**
		When a commit was made, in its template.
		*/
		case time
	}

	enum Styles: String, StyleSet {
		case updated
		case status
		case newestApp
		case text
		case eyebrow
		case newestAppTitle
		case newestAppSubtitle
		case groups
		case group
		case wideGroup
		case groupTitle
		case card
		case rows
		case row
		case stackedRow
		case rowHeader
		case rowLabel
		case rowLink
		case rowDate
		case placeholderRow
		case placeholder
		case version
		case colophon
		case caption
		case post
		case postSource
		case postFooter
		case postFooterLink
		case postText

		var style: Style {
			switch self {
			case .updated:
				Style()
					.statusChip()
					.statusLight()
			case .status:
				Style()
					.margin(top: .rootEm(1.5), horizontal: .zero, bottom: .rootEm(2))
					.font(.extraLarge)
					.color(.primaryText)
			case .newestApp:
				Style()
					.linkCard()
					// The fill under the pointer in the accent of the app, like an app card.
					.combined(with: SemanticColor.cardHover.customProperty)
					.below(.phone) {
						$0
							.flexWrap()
							.justifyContent(.spaceBetween)
					}
					.margin(top: .rootEm(2), horizontal: .zero, bottom: .rootEm(1))
			case .text:
				// The text of a row, with or without an icon next to it, like the title of the newest app.
				Style()
					.vstack(spacing: .rootEm(0.25))
					.flex(1)
					.frame(minWidth: .zero)
			case .eyebrow:
				// In the accent of the app, like the labels of the features of an app page, as the card has its light.
				Style()
					.eyebrow()
					.color(.accentText)
			case .newestAppTitle:
				Style().textStyle(.title3)
			case .newestAppSubtitle:
				Style()
					.secondaryText(.body)
			case .groups:
				// One column on phones, and two from tablets. A part that is alone spans both. Each part is as high as its content, so a short card has no empty space.
				Style()
					.display(.grid)
					.alignItems(.start)
					.gap(row: .rootEm(2.5), column: .rootEm(1.25))
					.from(.tablet) {
						$0
							.gridColumns(2)
							.children(":only-child") {
								$0.gridColumnSpan(2)
							}
					}
			case .group:
				Style()
					.vstack(spacing: .rootEm(0.75))
					.frame(minWidth: .zero)
			case .wideGroup:
				Style()
					.from(.tablet) {
						$0.gridColumnSpan(2)
					}
			case .groupTitle:
				Style()
					.margin(.zero)
					.cardGroupTitle()
			case .card:
				Style()
					.margin(.zero)
					.plainCard()
					.textStyle(.body)
					.trimmingChildMargins()
			// The rows have thin lines between them, like a grouped list.
			case .rows:
				Style()
					.vstack()
					.padding(vertical: .rootEm(0.25), horizontal: .cardPadding)
			case .row:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.75))
					.margin(.zero)
					.padding(vertical: .rootEm(0.875), horizontal: .zero)
					.border(.bottom, .separator)
					.lastChild {
						$0.border(.bottom, width: .zero)
					}
			// The children are not wider than the row, so a long word, like a URL in a commit message, breaks instead of overflowing.
			case .stackedRow:
				Style()
					.flexDirection(.column)
					.alignItems(.start)
					.gap(.rootEm(0.25))
					.children("*") {
						$0.frame(maxWidth: .percent(100))
					}
			case .rowHeader:
				Style()
					.hstack(alignment: .baseline, justification: .spaceBetween, spacing: .rootEm(0.75))
					.frame(width: .percent(100))
			case .rowLabel:
				Style()
					.textStyle(.caption, weight: .medium)
					.color(.secondaryText)
			case .rowLink:
				Style()
					.rowLink()
					// The code of a commit message is lighter and smaller than the message, as a monospaced font in semibold is much heavier than the text around it.
					.descendants("code") {
						$0
							.font(size: .em(0.875))
							.fontWeight(.medium)
					}
			case .rowDate:
				Style()
					.flexShrink(0)
					.secondaryText()
					.monospacedDigit()
					.textWrap(.nowrap)
			// A row that holds the place of a commit while the commits load. On phones, it is as high as a commit with a message on two lines, as most messages wrap there.
			case .placeholderRow:
				Style()
					.below(.tablet) {
						$0.frame(minHeight: .rootEm(5.875))
					}
			// A gray line that holds the place of a text while it loads, like `redacted(reason: .placeholder)` in SwiftUI. It is inline, in a line of the text, so the line is as high as the text. It does not pulse, as it only shows for a moment.
			case .placeholder:
				Style()
					.display(.inlineBlock)
					.frame(height: .em(0.75), maxWidth: .percent(100))
					.cornerRadius(.capsule)
					.verticalAlign(.middle)
					.background(.secondaryText.opacity(0.2))
			case .version:
				// After the link, as the version is not part of its name.
				Style()
					.display(.inlineBlock)
					.padding(.horizontal, .rootEm(0.375))
					.cornerRadius(.smallRadius)
					.fontFamily(.monospace)
					.font(size: .rootEm(0.75), lineHeight: 1.6)
					// The monospaced font has more space above the digits than below them, so the version would sit high in its fill. The trimmed text is in the middle, and the padding keeps the height of the line.
					.trimmedText()
					.fontWeight(.medium)
					.color(.bodyText)
					.background(.card)
			case .colophon:
				Style()
					.margin(top: .rootEm(5), horizontal: .zero, bottom: .zero)
					.padding(.top, .rootEm(1.5))
					.border(.top, .separator)
					.textAlign(.center)
					.secondaryText()
			// Less important text, like the description of a row. Balanced, so the last word of a caption, like “Career Quilt”, is not alone on its line in a small card.
			case .caption:
				Style()
					.margin(.zero)
					.secondaryText()
					.textWrap(.balance)
			case .post:
				Style()
					.vstack(spacing: .rootEm(0.75))
			case .postSource:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.5))
					.textStyle(.caption, weight: .semibold)
					.color(.primaryText)
					.children(Icon.selector) {
						$0.color(.link)
					}
			// A quiet footer of the card, below a thin line, like the details of a post in a social app.
			case .postFooter:
				// More space above the line than the gap between the other parts of the card.
				Style()
					.margin(top: .rootEm(0.5), horizontal: .zero, bottom: .zero)
					.padding(.top, .rootEm(0.75))
					.border(.top, .separator)
					.secondaryText(.extraSmall)
					// Tall lines, so the links, which are boxes of the line, are 24 pixels high, which is easier to tap.
					.lineHeight(2)
			case .postFooterLink:
				// Without the look of a link in prose, but with a thin underline in the color of the text, so the links stay quiet and still look like links.
				Style()
					.display(.inlineBlock)
					.inherits(.color)
					.fontWeight(.regular)
					.underline(color: Color.currentColor.opacity(0.45), offset: .pixels(2))
					.hoverColor(.primaryText)
			case .postText:
				// The paragraphs of the post are lines in its text.
				Style()
					.margin(.zero)
					.preservesLineBreaks()
			}
		}
	}
}

/**
The number of days with a public commit in each hour of the day, in my time, as a bar chart in a card (``GitHub/CommitTime``), so the now page shows when I work. Nothing without commits, so there is no empty card.

It is its own component, not a method of ``NowPage``, as the type of the page would then contain the type of the chart, and the type of the page is so deep that the debug build of the tests crashed.
*/
private struct CommitHours: HTML {
	let times: [GitHub.CommitTime]

	/**
	The format of the day of the oldest commit, like the other dates of the page.
	*/
	let dayFormat: Date.FormatStyle

	@ContentBuilder
	var body: some HTML {
		let counts = times.dayCountsByHour

		if
			let oldest = times.last,
			let highest = counts.max(),
			let lowest = counts.min(),
			let busiestHour = counts.firstIndex(of: highest),
			let quietestHour = counts.firstIndex(of: lowest)
		{
			let label = "Busiest hour: \(Self.hourText(busiestHour)), on \(highest.formatted(counting: "day")). Quietest hour: \(Self.hourText(quietestHour)), on \(lowest.formatted(counting: "day"))."
			let oldestDay = oldest.day.foundationDate

			figure {
				// A bar from the bottom for each hour, from the left edge of the text of the card to the right edge, with space only between the bars, and the round corners and the thin line for no commits of the bars of the career quilt, so the two bar charts of the site look related.
				div {
					for count in counts {
						span {}
							.style {
								$0.frame(height: .rootEm(Self.chartHeight * Double(count) / Double(highest)))
							}
					}
				}
				.accessibilityLabel(label, role: .image)
				.style {
					// The color of the line of the weeks.
					$0
						.grid(columns: 24)
						.alignItems(.end)
						.gap(.pixels(4))
						.frame(height: .rootEm(Self.chartHeight))
						.color(.accentMark)
						.children("span") {
							$0
								.frame(minHeight: .pixels(2))
								.cornerRadius(.pixels(3))
								.background(.currentColor)
						}
				}

				// The hours below the first bar of each quarter of the day. Screen readers have the busiest and the quietest hours instead.
				div {
					for hour in stride(from: 0, to: 24, by: 6) {
						span {
							Self.hourText(hour)
						}
					}
				}
				.accessibilityHidden()
				// The same space between the columns as between the bars, so each hour starts at its bar.
				.style {
					$0
						.grid(columns: 4)
						.gap(.pixels(4))
						.secondaryText(.extraSmall)
						.monospacedDigit()
				}

				figcaption {
					"Days with a public commit in each hour of the day, in my time, since \(oldestDay.formatted(dayFormat))."
				}
				.style(NowPage.Styles.caption)
			}
			.vstack(spacing: .rootEm(0.5))
			.style(NowPage.Styles.card)
		}
	}

	/**
	The height of the bar of the busiest hour, in `em` of the root.
	*/
	private static let chartHeight = 4.0

	/**
	The hour in the 24-hour format, like “15:00”, like the time in the chip at the top (``AwakeStatus``).
	*/
	private static func hourText(_ hour: Int) -> String {
		"\(hour.formatted(.number.precision(.integerLength(2)).locale(.site))):00"
	}
}

extension NowPage {
	/**
	What the page shows as Markdown, for its Markdown copy: the status, the newest app, the text of the page, the reading and listening, the latest app updates and open-source releases, and the latest blog post, with full dates. The parts that only the browser loads or updates, like the commits and the npm downloads, are left out, and so are the review and the numbers of the year. The links to pages of the site are paths, like in the content files, so the copy links to their Markdown copies.

	- Parameter body: The text of `content/pages/now.md` as Markdown, which the page shows below the newest app.
	*/
	func plainMarkdown(body: String) -> String {
		func section(_ title: String, items: [String]) -> String? {
			items.isEmpty ? nil : "## \(title)\n\n\(items.map { "- \($0)" }.joined(separator: "\n"))"
		}

		let newestAppItems = content.newestApp.map { app -> [String] in
			["[\(app.title)](\(app.path)): \(app.subtitle)"]
		} ?? []

		let updateItems = appUpdates.map { update -> String in
			"\(update.app.title) \(update.version), \(update.date.formatted(.siteDay))"
		}

		let releaseItems = latestReleases.map { release -> String in
			"\(release.displayName) \(release.version), \(release.date.formatted(.siteDay))"
		}

		let postItems = latestBlogPost.map { post -> [String] in
			let description = post.description.map { ": \($0)" } ?? ""
			return ["[\(post.title)](\(post.path))\(description)"]
		} ?? []

		let parts: [String?] = [
			page.frontmatter.now?.status,
			section("Newest App", items: newestAppItems),
			body,
			readingAndListening.map { "**\($0.label):** \($0.text)" }.joined(separator: "\n\n"),
			section("Latest App Updates", items: updateItems),
			section("Latest Open-Source Releases", items: releaseItems),
			section("Latest Post", items: postItems),
		]

		return parts
			.compactMap(\.self)
			.filter { !$0.isEmpty }
			.joined(separator: "\n\n")
	}
}
