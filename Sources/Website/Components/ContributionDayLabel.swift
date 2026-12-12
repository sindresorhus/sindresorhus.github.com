import Elementary
import Foundation
import SOML
import SiteKit

/**
The label with the day and the contributions of the square below the pointer, like “92 contributions on Tuesday, March 3”, for a mouse or a trackpad. It is in a container (``Styles/container``) with one or more calendars, which have the squares of ``ContributionHeatmap/Weeks`` as their children and the hook ``Hooks/calendar``, in the order of `calendars`. `contributions.js` finds the day of a square, fills the label, and moves it to the square. The squares are hidden from screen readers, so the label is too, also when it is not in a hidden container.

A page can have one such container, as the script finds its label by an ID.

```swift
div {
	div(.hook(ContributionDayLabel.Hooks.calendar)) {
		ContributionHeatmap.Weeks(weeks: calendar.weeks, scale: scale)
	}

	ContributionDayLabel(calendars: [calendar])
}
.style(ContributionDayLabel.Styles.container)
```
*/
struct ContributionDayLabel: HTML {
	let calendars: [ContributionCalendar]

	var body: some HTML {
		div(.id(IDs.label), .hidden) {}
			.accessibilityHidden()
			.style(Styles.label)

		JSONScript(id: IDs.data, ScriptData(calendars: calendars.map(ScriptData.Calendar.init)))
		ModuleScript(#path("/scripts/contributions.js"))
	}

	/**
	The data of `contributions.js`: the days and their counts for each calendar, and how the site writes numbers. The lists keep the thousands of squares free of extra attributes.
	*/
	private struct ScriptData: Encodable {
		/**
		The days of a calendar, in the order of its squares.
		*/
		struct Calendar: Encodable {
			/**
			The first day, like `2026-01-01`, or `nil` for a calendar without days.
			*/
			let firstDay: SOML.Date?

			/**
			How many days each day is after the first day, starting at 0. A missing day must not change the dates of the following squares.
			*/
			let dayOffsets: [Int]

			let counts: [Int]

			init(_ calendar: ContributionCalendar) {
				let days = calendar.days
				self.firstDay = days.first?.date
				self.dayOffsets = if let firstDay {
					days.map { $0.date.days(since: firstDay) }
				} else {
					[]
				}
				self.counts = days.map(\.count)
			}
		}

		let calendars: [Calendar]

		/**
		The language of the site, like `en-US`, for the names of the days and the thousands separator.
		*/
		let locale = Locale.site.identifier(.bcp47)

		/**
		The count from which a number has a thousands separator (``SiteNumberFormatStyle``), like the other numbers of the site.
		*/
		let groupingThreshold = SiteNumberFormatStyle.groupingThreshold
	}

	/**
	The IDs that `contributions.js` finds elements by.
	*/
	enum IDs: String, ScriptIDSet {
		case label = "contribution-day"
		case data = "contribution-data"
	}

	/**
	The data attributes that `contributions.js` finds elements by.
	*/
	enum Hooks: String, ScriptDataAttributeSet {
		/**
		The parent of the squares of a calendar.
		*/
		case calendar = "contribution-calendar"
	}

	enum Styles: String, StyleSet {
		case container
		case label

		var style: Style {
			switch self {
			case .container:
				// The label is placed in the container.
				Style()
					.position(.relative)
					// The day of the label. The blank squares before the first day have no class.
					.nested(Hooks.calendar.selector()) {
						$0.children("span[class]") {
							$0.hover {
								$0.shadow(BoxShadow(y: .zero, spread: .pixels(1.5), color: .primaryText))
							}
						}
					}
			case .label:
				// Above the square below the pointer, which `contributions.js` places, and not in the way of the pointer.
				Style()
					.position(.absolute)
					.zIndex(1)
					.padding(vertical: .rootEm(0.375), horizontal: .rootEm(0.625))
					.popoverSurface()
					.font(.extraSmall)
					.color(.primaryText)
					.textWrap(.nowrap)
					.allowsHitTesting(false)
			}
		}
	}
}
