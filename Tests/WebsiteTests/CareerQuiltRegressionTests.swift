import Foundation
import SiteKit
import Testing
@testable import Website

struct CareerQuiltRegressionTests {
	@Test(arguments: [
		("", 1),
		(#",{"date":"2024-01-05","contributionCount":0}"#, 1),
		(#",{"date":"2024-01-06","contributionCount":0}"#, 0),
	])
	func `a current contribution streak cannot cross a missing date`(today: String, streak: Int) throws {
		let calendar = try ContributionCalendar(json: #"""
		{"totalContributions":3,"weeks":[{"contributionDays":[
			{"date":"2024-01-01","contributionCount":1},
			{"date":"2024-01-02","contributionCount":1},
			{"date":"2024-01-04","contributionCount":1}\#(today)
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
		let date = Date(year: 2024, month: 1, day: 6)
		let years = [
			ContributionYear(year: 2023, calendar: beforeNewYear, totals: .zero, until: date),
			ContributionYear(year: 2024, calendar: afterNewYear, totals: .zero, until: date),
		]

		#expect(years.longestStreak == 3)
	}

	@Test
	func `the career quilt counts the days it draws through the build date`() throws {
		let calendar = try ContributionCalendar(json: #"""
		{"totalContributions":11,"weeks":[{"contributionDays":[
			{"date":"2026-01-01","contributionCount":3},
			{"date":"2026-01-02","contributionCount":8}
		]}]}
		"""#)
		let year = ContributionYear(year: 2026, calendar: calendar, totals: .zero, until: Date(year: 2026, month: 1, day: 1))
		let html = try CareerQuiltPage(years: [year]).renderedHTML()

		#expect(html.contains("3 contributions on GitHub since 2010"))
		#expect(html.contains("2026: 3 contributions"))
		#expect(html.contains("3 contributions. The busiest day was January 1, with 3."))
	}
}
