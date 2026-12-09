import Foundation
import Markdown
import SiteKit
import SOML

/**
A sale that runs on the day of the build: a `@Scheduled` block with a `sale` name that its page shows now, like the Black Friday block of the discounts page. The page of each paid and active app that the block links to shows a note about it (``AppPage``), so the dates and the apps of a sale are only written in the block. The block links to an app with a site path, like `/dato`, a link to its content file, or its product on Gumroad. A relative link to the page, like `../dato`, does not count. A free or archived app gets no note, also when the block links to it, like in “also see the free [Week Number](/week-number)”.
*/
struct Sale: Sendable {
	/**
	The name of the sale, like “Black Friday”.
	*/
	let name: String

	/**
	The last day that the sale block and all its enclosing schedules are active.

	Limitation: The banner has one date for the whole sale. An unnamed schedule within the sale can hide individual app links before that date. Give offers with different dates their own sale name.
	*/
	let lastDay: SOML.Date

	/**
	The page with the block, which the note links to.
	*/
	let page: RoutePath

	/**
	A link in the sale that can identify an app, by the path of its page or by its product on Gumroad.
	*/
	enum AppLink: Hashable, Sendable {
		case page(RoutePath)
		case gumroad(GumroadProductID)

		/**
		Keeps the page path without its query or fragment, or the Gumroad ID even when the link has a coupon code.
		*/
		init?(_ destination: LinkDestination) {
			switch destination {
			case .path(let path, _, _):
				self = .page(path)
			case .url(let url):
				guard let id = GumroadProductID(productURL: url.value) else {
					return nil
				}

				self = .gumroad(id)
			case .fragment:
				return nil
			}
		}
	}

	/**
	The site paths and Gumroad products that the block links to, including links with a sale code.
	*/
	let appLinks: Set<AppLink>

	/**
	Whether the app is paid and active, and the block links to its page, or to its product on Gumroad, like `https://sindresorhus.gumroad.com/l/supercharge/BLACKFRIDAY`.
	*/
	func includes(_ app: App) -> Bool {
		guard
			app.isPaid,
			app.isActive
		else {
			return false
		}

		return appLinks.contains(.page(app.path)) || app.purchase.gumroad.map { appLinks.contains(.gumroad($0.id)) } == true
	}

	/**
	The sales on the rendered page: its `@Scheduled` blocks with a `sale` name that are visible on the build day.

	- Parameter today: The day of the build.
	*/
	static func visible(
		in document: Document,
		of file: MarkdownFile,
		on today: SOML.Date,
		project: Project
	) -> [Self] {
		let path = MarkdownPage.path(slug: file.slug)
		var rewriter = ScheduledContentRewriter(today: today)
		let visibleDocument = rewriter.visit(document) as? Document ?? document

		return visibleDocument.blockDirectives.compactMap { directive -> Sale? in
			// The build already reported invalid arguments.
			guard
				let arguments = directive.scheduled,
				let name = arguments.sale
			else {
				return nil
			}

			let destinations = directive.children.flatMap(\.saleLinkDestinations)
			let lastDay = sequence(first: directive as any Markup, next: \.parent)
				.compactMap { ($0 as? BlockDirective)?.scheduled?.until.date }
				.min() ?? arguments.until.date

			// A link to another content file, like `../../apps/dato/index.md`, is the path of its page.
			let appLinks = destinations.compactMap { destination in
				file.resolvedDestination(destination, project: project).flatMap(AppLink.init)
			}

			return Sale(
				name: name,
				lastDay: lastDay,
				page: path,
				appLinks: Set(appLinks)
			)
		}
	}
}

/**
A sale before its first day: a `@Scheduled` block with a `sale` name, whose page shows the name, the dates, and a link to an event for the calendar in place of the block (``ScheduledArguments/display(on:)``).
*/
struct SaleAnnouncement: Sendable {
	/**
	The name of the sale, like “Black Friday”.
	*/
	let name: String

	let firstDay: SOML.Date
	let lastDay: SOML.Date

	/**
	The dates in words, like “The sale runs from November 27 to November 30. The apps and the discounts show here when it starts.”, or “The sale is on November 27. …” for a sale of one day.
	*/
	var message: String {
		let firstDayText = firstDay.foundationDate.formatted(.siteDayWithoutYear)
		let days = firstDay == lastDay ? "is on \(firstDayText)" : "runs from \(firstDayText) to \(lastDay.foundationDate.formatted(.siteDayWithoutYear))"

		return "The sale \(days). The apps and the discounts show here when it starts."
	}

	/**
	The file of the calendar event, which the site has until the sale starts. Limitation: two sales that start on the same day have the same file, which the build reports.
	*/
	var calendarPath: RoutePath {
		RoutePath("/sale-\(firstDay).ics")
	}

	/**
	The sale as one event of whole days in the iCalendar format (RFC 5545). Limitation: a line longer than 75 bytes is not folded, which calendar apps accept.

	- Parameter page: The page of the sale, which the event links to.
	- Parameter today: The day of the build, which is when the event was made.
	*/
	func calendarEvent(page: RoutePath, today: SOML.Date) -> String {
		// The end of an event of whole days is the day after its last day.
		let endDay = SOML.Date(lastDay.foundationDate.addingTimeInterval(24 * 60 * 60))

		let summary = "\(name) sale on Sindre Sorhus apps"
			.replacing("\\", with: "\\\\")
			.replacing(";", with: "\\;")
			.replacing(",", with: "\\,")

		let lines = [
			"BEGIN:VCALENDAR",
			"VERSION:2.0",
			"PRODID:-//Sindre Sorhus//Sales//EN",
			"BEGIN:VEVENT",
			"UID:sale-\(firstDay)@sindresorhus.com",
			"DTSTAMP:\(today.calendarValue)T000000Z",
			"DTSTART;VALUE=DATE:\(firstDay.calendarValue)",
			"DTEND;VALUE=DATE:\(endDay.calendarValue)",
			"SUMMARY:\(summary)",
			"URL:\(page.absoluteURL.absoluteString)",
			// The event does not make the visitor look busy.
			"TRANSP:TRANSPARENT",
			"END:VEVENT",
			"END:VCALENDAR",
		]

		return lines.map { "\($0)\r\n" }.joined()
	}
}

private extension SOML.Date {
	/**
	The day in the iCalendar format, like `20261127`.
	*/
	var calendarValue: String {
		description.replacing("-", with: "")
	}
}

private extension Markup {
	/**
	Link destinations that belong to the enclosing sale. A named nested sale owns its own links.
	*/
	var saleLinkDestinations: [String] {
		guard (self as? BlockDirective)?.scheduled?.sale == nil else {
			return []
		}

		if let destination = (self as? Markdown.Link)?.destination {
			return [destination]
		}

		return children.flatMap(\.saleLinkDestinations)
	}
}

/**
Removes inactive scheduled blocks before collecting sales and their links, so a hidden ancestor or descendant contributes neither.
*/
private struct ScheduledContentRewriter: MarkupRewriter {
	let today: SOML.Date

	mutating func visitBlockDirective(_ directive: BlockDirective) -> (any Markup)? {
		if
			let arguments = directive.scheduled,
			!arguments.contains(today)
		{
			return nil
		}

		return defaultVisit(directive)
	}
}
