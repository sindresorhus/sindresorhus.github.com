import Elementary
import Foundation
import SOML
import SiteKit

/**
The GitHub contributions of every year since 2010, one calendar per year, like the patches of a quilt sewn into one cloth. Each calendar has a text summary, as the squares are only a picture. With a mouse or a trackpad, a square shows its day and its contributions in a label (``ContributionDayLabel``).

The contributions need a GitHub token, so the build leaves the page out without one.
*/
struct CareerQuiltPage: Page {
	/**
	Oldest first.
	*/
	let years: [ContributionYear]

	var path: RoutePath {
		.careerQuilt
	}

	var metadata: PageMetadata {
		PageMetadata(title: "Career Quilt", description: "Every GitHub contribution of Sindre Sorhus since \(ContributionYear.firstYear), one calendar per year, like the patches of a quilt.")
	}

	/**
	The page is not in the header or the footer, so the breadcrumb leads up to the page that links to it.
	*/
	var parents: [LabeledLink] {
		[LabeledLink("Open Source", path: .openSource)]
	}

	/**
	The patches of the quilt, as a shared link is most often about them.
	*/
	var socialImage: SocialImage {
		.card(OpenGraphCard(page: self, artwork: .calendars(of: years.map(\.days), scale: years.contributionScale)))
	}

	var body: some HTML {
		// The scale of all the years, so a day has the same color in every year.
		let scale = years.contributionScale
		let contributions = years.totalCount

		return section {
			BackLinkRow(BackLink(title: "Open Source", path: .openSource))

			PageHeader(title: "Career Quilt", intro: "\(contributions.formatted(counting: "contribution")) on GitHub since \(ContributionYear.firstYear), one patch for each year.")

			// The records of all the years, which the patches do not show, as each patch has only its own year.
			StatList(stats: records)
				.style {
					$0.margin(top: .rootEm(0.5), horizontal: .zero, bottom: .zero)
				}

			YearBars(years: years)

			// The contributions of a day for each color, below the introduction, so the colors are clear before the first patch. From tablets, on one line at the right edge, like on GitHub.
			div {
				// On phones, the label is a line of its own, so the five colors stay on one line.
				span {
					"Contributions a day:"
				}
				.style {
					$0.below(.tablet) {
						$0.frame(width: .percent(100))
					}
				}

				for level in ContributionScale.Level.allCases {
					if let countText = scale.countText(of: level) {
						span {
							span {}
								.style(ContributionHeatmap.Styles.level(level))

							countText
						}
						.style(Styles.legendItem, ContributionHeatmap.Styles.cells)
					}
				}
			}
			.accessibilityHidden()
			.style(Styles.legend)

			div {
				patches(scale: scale)
				ContributionDayLabel(calendars: years.map(\.calendar))
			}
			.style(ContributionDayLabel.Styles.container)
		}
		.style(Styles.root)
	}

	private func patches(scale: ContributionScale) -> some HTML {
		ol {
			for year in years {
				let title = String(year.year)
				let id = year.elementID

				li {
					h2(.id(id), .ariaLabel(title)) {
						title
						HeadingAnchor(title: title, id: id)
					}
					.style(ProseStyles.anchoredHeading)
					.style(Styles.year)

					p {
						year.summary
					}
					.style(Styles.summary)

					// The summary says what the squares show. The squares are the ones of the contributions on the now page, with the names of the months above them.
					div(.hook(ContributionDayLabel.Hooks.calendar)) {
						ContributionHeatmap.Weeks(weeks: year.calendar.weeks, scale: scale, ringedCount: year.busiestDay?.count)
					}
					.accessibilityHidden()
					.style(Styles.calendar, ContributionHeatmap.Styles.cells)
				}
				.style(Styles.patch)
			}
		}
		.style(Styles.patches)
	}

	/**
	The longest streak, the busiest day, and the busiest weekday of all the years, like “97 days in the longest streak”, like the numbers of the about page.
	*/
	private var records: [String] {
		let streak = years.longestStreak
		let records: [String?] = [
			streak > 0 ? "\(streak.formatted(counting: "day")) in the longest streak" : nil,
			years.busiestDay.map { "\($0.count.formatted(.siteNumber)) on the busiest day, \($0.date.foundationDate.formatted(.siteDay))" },
			years.busiestWeekday.map { "\(Calendar.site.weekdaySymbols[$0.weekday.index]) is the busiest weekday" },
		]

		return records.compactMap(\.self)
	}
}

extension ContributionYear {
	/**
	The ID of the patch of the year, like `2015`, which the bar of the year links to.
	*/
	fileprivate var elementID: ElementID {
		ElementID(String(year))
	}
}

extension CareerQuiltPage {
	enum Styles: String, StyleSet {
		case root
		case patches
		case patch
		case year
		case summary
		case calendar
		case legend
		case legendItem
		case yearItem
		case yearLink
		case yearTotal
		case yearLabel
		case yearBar

		/**
		The space inside a patch.
		*/
		private static let patchPadding = LengthPercentage.rootEm(1.25)

		/**
		The dashed line between two patches, like the stitches of a quilt.
		*/
		private static let seamColor = Color.lightDark(.gray(300), .gray(700))

		var style: Style {
			switch self {
			case .root:
				Style()
					.pageColumn(.page)
			case .patches:
				// One cloth, like a quilt: the fill and the round corners are on the list, and a dashed seam is between two patches, not around each one. Two patches in each row from laptops. With an odd number of years, the newest is in the middle of the last row, on the same cloth, so it has the whole row and the space of half a row at each side, and the seam above it goes over the whole row.
				Style()
					.grid(columns: 1)
					.cardSurface(isInteractive: false)
					.below(.laptop) {
						$0.children(":not(:first-child)") {
							$0.border(.top, Self.seamColor, style: .dashed)
						}
					}
					.from(.laptop) {
						$0
							.gridColumns(2)
							.children(":nth-child(n + 3)") {
								$0.border(.top, Self.seamColor, style: .dashed)
							}
							.children(":nth-child(odd):not(:last-child)") {
								$0.border(.right, Self.seamColor, style: .dashed)
							}
							.children(":nth-child(odd):last-child") {
								$0
									.gridColumnSpanAll()
									.padding(.horizontal, .percent(25) + Self.patchPadding)
							}
					}
			case .patch:
				Style()
					.padding(Self.patchPadding)
			case .year:
				// A link to a year, like a bar of ``YearBars``, shows the top of its patch below the header.
				Style()
					.textStyle(.title3)
					.monospacedDigit()
					.color(.primaryText)
					.scrollMargin(top: .rootEm(1.5))
					// As wide as the year, so the link that copies the URL is after the year and shows when the pointer is near it, as there is no space for the link before the year in a patch.
					.frame(width: .fitContent)
					.children(ProseStyles.headingAnchor.selector) {
						$0.leading(.length(.percent(100) + .pixels(4)))
					}
			case .summary:
				Style()
					.margin(bottom: .rootEm(0.75))
					.secondaryText()
					// Balanced, so the lines have about the same length.
					.textWrap(.balance)
			case .calendar:
				// Weeks are columns and weekdays are rows, like on GitHub. A year has up to 54 weeks, and a year that is not over keeps the width of a whole year. From tablets, the first row has the names of the months (``ContributionHeatmap/Weeks``). On phones, they are left out, as a square is less than 5 pixels wide there.
				Style()
					.grid(columns: 53)
					.gridRows(7, size: .auto)
					.gridAutoFlow(.column)
					.gridAutoColumns(.fraction(1))
					// Thin gaps on phones, where 53 weeks share a narrow card, so the squares are not much smaller than the gaps. Two patches share the width of a laptop, so their gaps are as thin as on small tablets, until the wider screens of desktops.
					.gap(.pixels(1))
					.below(.tablet) {
						$0.children("div") {
							$0.hidden()
						}
					}
					.from(.smallTablet) {
						$0.gap(.pixels(2))
					}
					.from(.tablet) {
						$0
							.gridRows(8, size: .auto)
							.gap(.pixels(3))
					}
					.from(.laptop) {
						$0.gap(.pixels(2))
					}
					.from(.desktop) {
						$0.gap(.pixels(3))
					}
			case .legend:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.75))
					.flexWrap()
					.secondaryText(.extraSmall)
					.from(.tablet) {
						$0.justifyContent(.end)
					}
			// A color next to its count, so they stay on one line.
			case .legendItem:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.25))
					.children("span") {
						$0.frame(width: .rootEm(0.75))
					}
			// A grid, so the link fills the column, and the whole column is a target.
			case .yearItem:
				Style()
					.display(.grid)
			// The total, the bar on top of its year, at the bottom of the column. The fill of the column shows the pointer and the focus of the keyboard.
			case .yearLink:
				Style()
					.vstack(justification: .end, spacing: .rootEm(0.375))
					.padding(vertical: .rootEm(0.25), horizontal: .zero)
					.cornerRadius(.smallRadius)
					.secondaryText(.extraSmall)
					.textAlign(.center)
					.monospacedDigit()
					.noUnderline()
					.hoverFill(.card, color: .primaryText)
			// The number above the bar, from tablets, where a bar is wide enough for four digits, so the bars are a chart that can be read.
			case .yearTotal:
				Style()
					.hidden(below: .tablet)
			// On phones, every second year, counted from the newest, so the first and the newest show, and each year has the space of two bars. Hidden, not removed, so the bars do not move, and wider than its bar, which is narrower than a year there.
			case .yearLabel:
				Style()
					.below(.smallTablet) {
						$0
							.margin(.horizontal, .rootEm(-0.5))
							.inside("\(Self.yearItem.selector):nth-last-child(even)") {
								$0.visibility(false)
							}
					}
			// A year with few contributions, like 2010, still has a line.
			case .yearBar:
				Style()
					.display(.block)
					.frame(minHeight: .pixels(2))
					.cornerRadius(.pixels(3))
			}
		}
	}
}

/**
The total of each year as a bar that links to its patch, so the shape of the career is clear before the patches, and a visitor can go to a year. The bars have the darkest color of the quilt, and from tablets, the number of each year is above its bar. Screen readers read each link as the year and its total, like “2015: 6308 contributions”.

It is its own component, not a part of the body of ``CareerQuiltPage``, so the type of the page does not get deeper, like `CommitHours` of the now page.
*/
private struct YearBars: HTML {
	/**
	Oldest first.
	*/
	let years: [ContributionYear]

	/**
	The height of the bar of the year with the most contributions.
	*/
	private static let maximumBarHeight = 4.0

	var body: some HTML {
		let highest = max(years.map(\.calendar.totalCount).max() ?? 0, 1)

		return nav(.ariaLabel("Years")) {
			ol {
				for year in years {
					let contributions = year.calendar.totalCount
					li {
						a(.href(.fragment(year.elementID))) {
							span {
								contributions.formatted(.siteNumber)
							}
							.accessibilityHidden()
							.style(CareerQuiltPage.Styles.yearTotal)

							span {}
								.style(CareerQuiltPage.Styles.yearBar, ContributionHeatmap.Styles.level(.fourth))
								.style {
									$0.frame(height: .rootEm(Self.maximumBarHeight * Double(contributions) / Double(highest)))
								}

							span {
								"’\(String(year.year).suffix(2))"
							}
							.accessibilityHidden()
							.style(CareerQuiltPage.Styles.yearLabel)

							VisuallyHidden("\(year.year): \(contributions.formatted(counting: "contribution"))")
						}
						.style(CareerQuiltPage.Styles.yearLink)
					}
					.style(CareerQuiltPage.Styles.yearItem)
				}
			}
			// One column for each year. Thin gaps on phones, where 17 years share the width.
			.style {
				$0
					.display(.grid)
					.gridAutoFlow(.column)
					.gridAutoColumns(.fraction(1))
					.gap(.pixels(2))
					.from(.tablet) {
						$0.gap(.rootEm(0.25))
					}
			}
		}
		.style {
			$0.margin(.bottom, .rootEm(1.5))
		}
	}
}
