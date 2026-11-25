import Foundation
import SiteKit
import Testing
@testable import Website

struct CareerQuiltRegressionTests {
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
