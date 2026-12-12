import Elementary
import Foundation
import SiteKit
import SOML

/**
The GitHub contributions of the last year as a grid of days, like on a GitHub profile, with one column for each week, and the names of the months above it. With a mouse or a trackpad, a square shows its day and its contributions in a label (``ContributionDayLabel``). Screen readers skip the grid, so show the numbers as text next to it.

The career quilt uses the same weeks (``Weeks``), label, colors (``Styles/level(_:)``), and scale (``ContributionScale``) for its calendars, so a day has the same color in both.

```swift
ContributionHeatmap(calendar: calendar, scale: content.contributionScale)
```
*/
struct ContributionHeatmap: HTML {
	let calendar: ContributionCalendar
	let scale: ContributionScale

	/**
	A line of the contributions of each week above the weeks (``Sparkline``), with each point above its week, so the months of the grid are the scale of the line, like on the now page. It is hidden from screen readers with the grid, so say what it shows as text next to it.
	*/
	var weeklyLine: Sparkline?

	var body: some HTML<HTMLTag.div> {
		div {
			// The scroller is inside, so the label of a day can reach outside it.
			div {
				grid
			}
			// Not a Tab stop, which browsers make a scroller without controls on phones, as it is hidden from screen readers and starts at the newest week.
			.attributes(.tabindex(-1))
			.style(Styles.root)

			ContributionDayLabel(calendars: [calendar])
		}
		.accessibilityHidden()
		.style(ContributionDayLabel.Styles.container)
	}

	/**
	The weekly line and the calendar share the same column widths.
	*/
	private var grid: some HTML {
		// From small tablets, the weeks fill the width, so the whole year fits. Each week is a whole number of pixels wide, so all the cells are the same size, and the rest of the width is in the space between the weeks.
		let weekCount = Double(calendar.weeks.count)
		let gap = LengthPercentage.pixels(3)
		let weekWidth = LengthPercentage.round((.percent(100) - gap * (weekCount - 1)) / weekCount, to: .pixels(1))
		let weekGap = (LengthPercentage.percent(100) - weekWidth * weekCount) / (weekCount - 1)

		return div {
			// A row of its own above the names of the months, over all the weeks, so it scrolls with them on phones. From the middle of the first week to the middle of the last, so each point is above its week.
			if let weeklyLine {
				weeklyLine
					.style {
						$0
							.gridColumnSpan(calendar.weeks.count, from: 1)
							.gridRowSpan(1, from: 1)
							.margin(.bottom, .rootEm(0.5))
							.padding(.horizontal, .rootEm(0.3125))
							.from(.smallTablet) {
								$0.padding(.horizontal, weekWidth / 2)
							}
					}
			}

			Weeks(weeks: calendar.weeks, scale: scale)
		}
		.attributes(.hook(ContributionDayLabel.Hooks.calendar))
		.style(Styles.grid, Styles.cells)
		.style {
			$0
				.gridRows(weeklyLine == nil ? 8 : 9, size: .auto)
				.from(.smallTablet) {
					$0
						.gridAutoColumns(.fixed(weekWidth))
						.gap(row: gap, column: weekGap)
				}
		}
	}

	/**
	Each week as a column: the name of its month, when the month starts in it (`monthNames`), and its days. The parent is a grid of eight rows that fills its columns first, and has the look of the cells (``Styles/cells``). The names of the months are not `span` elements, so they do not get the look of the cells.
	*/
	struct Weeks: HTML {
		let weeks: [ContributionCalendar.Week]
		let scale: ContributionScale

		/**
		The count of the days that get a ring (``Styles/busiest``), like the highest count of a year of the career quilt, or `nil` for no ring.
		*/
		var ringedCount: Int?

		var body: some HTML {
			for (week, monthName) in zip(weeks, weeks.monthNames) {
				div {
					monthName ?? ""
				}
				.style(Styles.monthName)

				Days(days: week.days, scale: scale, ringedCount: ringedCount)
			}
		}
	}

	/**
	A cell for each day, after a blank cell for each weekday before the first day, as the first week can start after Sunday, so each weekday is in its row. The parent is a grid that fills its columns first, and has the look of the cells (``Styles/cells``).
	*/
	struct Days: HTML {
		let days: [ContributionCalendar.Day]
		let scale: ContributionScale
		let ringedCount: Int?

		var body: some HTML {
			let plot = ContributionCalendar.Plot(days: days, scale: scale)

			for _ in 0..<plot.blankDayCount {
				span {}
			}

			for (day, level) in zip(days, plot.levels) {
				span {}
					.style(Styles.level(level))
					.style(Styles.busiest, when: day.count == ringedCount)
			}
		}
	}

	enum Styles: String, StyleSet {
		case root
		case grid
		case monthName
		case cells
		case busiest
		case noContributions
		case firstQuartile
		case secondQuartile
		case thirdQuartile
		case fourthQuartile

		var style: Style {
			switch self {
			case .root:
				// On phones, the year is wider than the screen, so it scrolls sideways. Right to left, so it starts at the newest week, without a script. The grid inside is left to right again. From small tablets, the whole year fits (``body``).
				Style()
					.overflow(horizontal: .auto)
					// A horizontal swipe on a trackpad at the end does not go back in the history.
					.overscrollBehavior(horizontal: .contain)
					.scrollIndicators(.hidden)
					.direction(.rightToLeft)
					// The older weeks fade out at the left edge, so the cut week and month read as more to scroll to, not as a broken layout, as the scroll bar is hidden. The fade stays when the visitor scrolls to the oldest week, so the first few weeks of the year are faint then.
					.below(.smallTablet) {
						$0.maskImage(.linearGradient(.toRight, Color.transparent.at(.zero), Color.black.at(.rootEm(3))))
					}
					// The whole year fits, so nothing scrolls, and the name of the last month, which is wider than its two weeks, like “Dec”, is not cut at the edge.
					.from(.smallTablet) {
						$0.overflow(.visible)
					}
			case .grid:
				// Cells that are large enough to see on phones, in a grid that is as wide as its cells. From small tablets, the cells fill the width, so the whole year fits, with the size of the weeks and the rows on the element (``body``), as they need the number of weeks and the line of the weeks. The first row of the weeks has the names of the months.
				Style()
					.display(.inlineGrid)
					.verticalAlign(.top)
					.direction(.leftToRight)
					.gridAutoFlow(.column)
					.gridAutoColumns(.fixed(.rootEm(0.625)))
					.gap(.pixels(2))
					.from(.smallTablet) {
						$0.display(.grid)
					}
			case .monthName:
				// Wider than its week, over the weeks after it, which have no name. Its box has no width, so the name does not make its column wider than the other weeks.
				Style()
					.frame(width: .zero)
					.secondaryText(.extraSmall)
					.textWrap(.nowrap)
			// The look of the cells, on their parent, so each day has only the class of its color, as the career quilt has thousands of days. The corners grow with the cell, like the larger cells of the career quilt.
			case .cells:
				Style()
					.children("span") {
						$0
							.aspectRatio(1)
							.cornerRadius(.percent(20))
							// Forced colors would remove the backgrounds, which are the contributions, so the cells have shades of the colors of forced colors instead (``level(_:)``).
							.forcedColorAdjust(.none)
					}
			// A ring around the busiest day of a year of the career quilt, which its summary names. As wide as the gap between the squares, so it does not cover the squares next to it. A shadow, so the ring under the pointer (``ContributionDayLabel``) replaces it.
			case .busiest:
				Style()
					.shadow(BoxShadow(y: .zero, spread: .pixels(1), color: .primaryText))
					.from(.smallTablet) {
						$0.shadow(BoxShadow(y: .zero, spread: .pixels(2), color: .primaryText))
					}
			case .noContributions:
				Style().levelBackground(.gray(200), dark: .gray(800), forcedColorsAmount: 15)
			case .firstQuartile:
				Style().levelBackground(.primary(300), dark: .primary(900), forcedColorsAmount: 35)
			case .secondQuartile:
				Style().levelBackground(.primary(500), dark: .primary(700), forcedColorsAmount: 55)
			case .thirdQuartile:
				Style().levelBackground(.primary(700), dark: .primary(500), forcedColorsAmount: 75)
			case .fourthQuartile:
				Style().levelBackground(.primary(900), dark: .primary(300), forcedColorsAmount: 100)
			}
		}

		static func level(_ level: ContributionScale.Level) -> Self {
			switch level {
			case .none:
				.noContributions
			case .first:
				.firstQuartile
			case .second:
				.secondQuartile
			case .third:
				.thirdQuartile
			case .fourth:
				.fourthQuartile
			}
		}
	}
}

extension [ContributionCalendar.Week] {
	/**
	The short name of the month of each week, like “Jan”, for the first week that starts in the month, and `nil` for the other weeks. A month with fewer than two weeks that start in it, which can only be the first or the last month, has no name, as it would overlap the name of the next month or reach past the grid. The first month needs three weeks, as the name of the next month comes right after it, and two weeks leave no space between the names, like “NovDec”.
	*/
	var monthNames: [String?] {
		let months = map { $0.days.first.map { $0.date.month } }

		return months.indices.map { index in
			guard
				index == 0 || months[index - 1] != months[index],
				index + 1 < months.count,
				months[index + 1] == months[index],
				index > 0 || (index + 2 < months.count && months[index + 2] == months[index])
			else {
				return nil
			}

			return self[index].days.first?.date.foundationDate.formatted(.site.month(.abbreviated))
		}
	}
}

extension Style {
	/**
	The background of a level of contributions, and in forced colors, the text color of forced colors mixed into their background color by an amount in percent, so the levels are steps from the background to the text.
	*/
	fileprivate func levelBackground(_ light: Color, dark: Color, forcedColorsAmount: Double) -> Self {
		background(light, dark: dark)
			.media(.forcedColors) {
				$0.background(Color.canvas.mix(with: .canvasText, amount: .percent(forcedColorsAmount)))
			}
	}
}
