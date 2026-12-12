import Foundation
import SiteKit
import Testing
@testable import Website

struct CareerQuiltRegressionTests {
	@Test(arguments: [
		("", 1),
		(#",{"date":"2024-01-05","contributionCount":1}"#, 2),
		(#",{"date":"2024-01-05","contributionCount":0}"#, 0),
	])
	func `a current contribution streak cannot cross a missing date`(lastDay: String, streak: Int) throws {
		let calendar = try ContributionCalendar(json: #"""
		{"totalContributions":3,"weeks":[{"contributionDays":[
			{"date":"2024-01-01","contributionCount":1},
			{"date":"2024-01-02","contributionCount":1},
			{"date":"2024-01-04","contributionCount":1}\#(lastDay)
		]}]}
		"""#)

		#expect(calendar.currentStreak == streak)
	}

	@Test
	func `a contribution streak crosses New Year but ends at a missing day`() throws {
		let beforeNewYear = try ContributionCalendar(json: #"""
		{"totalContributions":4,"weeks":[{"contributionDays":[
			{"date":"2023-12-30","contributionCount":3},
			{"date":"2023-12-31","contributionCount":1}
		]}]}
		"""#)
		let afterNewYear = try ContributionCalendar(json: #"""
		{"totalContributions":17,"weeks":[{"contributionDays":[
			{"date":"2024-01-01","contributionCount":8},
			{"date":"2024-01-03","contributionCount":5},
			{"date":"2024-01-04","contributionCount":3},
			{"date":"2024-01-05","contributionCount":0},
			{"date":"2024-01-06","contributionCount":1}
		]}]}
		"""#)
		let date = Date(year: 2024, month: 1, day: 7)
		let years = [
			ContributionYear(year: 2023, calendar: beforeNewYear, totals: .zero, until: date),
			ContributionYear(year: 2024, calendar: afterNewYear, totals: .zero, until: date),
		]

		#expect(years.longestStreak == 3)
		// The label of the second square must say January 3, even though January 2 is missing.
		let html = try CareerQuiltPage(years: years).renderedHTML()
		#expect(html.contains(#""dayOffsets":[0,2,3,4,5]"#))
	}

	@Test
	func `the career quilt counts the days it draws through the day before the build`() throws {
		let calendar = try ContributionCalendar(json: #"""
		{"totalContributions":11,"weeks":[{"contributionDays":[
			{"date":"2026-01-01","contributionCount":3},
			{"date":"2026-01-02","contributionCount":8}
		]}]}
		"""#)
		let year = ContributionYear(year: 2026, calendar: calendar, totals: .zero, until: Date(year: 2026, month: 1, day: 2))
		let html = try CareerQuiltPage(years: [year]).renderedHTML()

		#expect(year.calendar.weeks.map { $0.days.map(\.count) } == [[3]])
		#expect(html.contains(#""counts":[3]"#))
		#expect(html.contains("3 contributions on GitHub since 2010"))
		#expect(html.contains("2026: 3 contributions"))
		#expect(html.contains("3 contributions. The busiest day was January\u{00A0}1, with 3."))
	}

	@Test
	func `the summary of a year names all the busiest days and a streak of a week or more`() throws {
		func summary(_ counts: [Int]) throws -> String {
			let days = counts.enumerated().map { #"{"date":"2026-01-0\#($0.offset + 1)","contributionCount":\#($0.element)}"# }
			let calendar = try ContributionCalendar(json: #"{"weeks":[{"contributionDays":[\#(days.joined(separator: ","))]}]}"#)
			let year = ContributionYear(
				year: 2026,
				calendar: calendar,
				totals: .zero,
				until: Date(year: 2026, month: 2, day: 1)
			)

			return year.summary.replacing("\u{00A0}", with: " ")
		}

		#expect(try summary([5, 1, 5, 1, 1, 1, 1]) == "15 contributions. The busiest days were January 1 and January 3, with 5 each. The longest streak was 7 days.")
		#expect(try summary([5, 1, 1, 1, 1, 1, 0]) == "10 contributions. The busiest day was January 1, with 5.")
		#expect(try summary([0]) == "0 contributions.")
	}
}
