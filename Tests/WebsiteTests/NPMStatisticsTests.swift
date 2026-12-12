import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct NPMStatisticsTests {
	@Test
	func `npm ranks stop at 1000 and keep the first rank for a repeated name`() {
		let names = ["chalk", "chalk"] + (3...1001).map { "package-\($0)" }
		let ranks = NPMStatistics(mostDownloadedPackageNames: names).mostDownloadedRanks

		#expect(ranks["chalk"] == 1)
		#expect(ranks["package-1000"] == 1000)
		#expect(ranks["package-1001"] == nil)
	}

	@Test(.temporaryDirectory, arguments: [#"{"monthly":50}"#, #"{"weekly":null,"monthly":50}"#])
	func `packages without a weekly downloads value do not hide the rest of the search`(downloads: String) async throws {
		let cache = try ResponseCache.npm(search: #"""
			{
				"total":2,
				"objects":[
					{"package":{"name":"unknown","version":"1.0.0","date":"2026-04-01T00:00:00Z","links":{"repository":"https://github.com/test/unknown"}},"downloads":\#(downloads)},
					{"package":{"name":"measured","version":"1.0.0","date":"2026-04-01T00:00:00Z","links":{"repository":"https://github.com/test/measured"}},"downloads":{"weekly":2}}
				]
			}
			"""#)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == 2)
		#expect(statistics.packages?.map(\.name) == ["unknown", "measured"])
		#expect(statistics.packages?.map(\.weeklyDownloads) == [nil, 2])
		#expect(statistics.listedPackages?.map(\.name) == ["measured", "unknown"])
		#expect(statistics.weeklyDownloads == 2)
		#expect(warnings.all.isEmpty)
	}

	@Test(.temporaryDirectory)
	func `cancelled npm loading does not report a failed request`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects":[],"total":0}"#)
		let warnings = WarningCollector()
		let task = Task {
			withUnsafeCurrentTask { $0?.cancel() }
			return await NPMStatistics.load(cache: cache, warnings: warnings)
		}

		#expect(await task.value.packageCount == nil)
		#expect(warnings.all.isEmpty)
	}

	@Test(.temporaryDirectory)
	func `an npm search cannot publish a negative package count`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects":[],"total":-1}"#)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == nil)
		#expect(statistics.packages == nil)
		#expect(warnings.all.count == 1)
		#expect(warnings.all.first?.message.contains("nonnegative") == true)
	}

	@Test(.temporaryDirectory)
	func `an empty first page with a nonzero total keeps the count and warns`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects": [], "total": 1068, "time": "2026-10-06T00:21:12.561Z"}"#)

		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == 1068)
		#expect(statistics.packages == nil)
		guard case .countOnly(1068) = statistics.search else {
			Issue.record("An empty nonzero search must retain only its advertised count.")
			return
		}
		// Without packages, there is no share and no count of the most downloaded.
		#expect(statistics.downloadShare == nil)
		#expect(statistics.mostDownloadedCount(of: 10) == nil)
		let warning = try #require(warnings.all.first)
		#expect(warnings.all.count == 1)
		#expect(warning.message.contains("Could not get the npm packages"))
		#expect(warning.message.contains("page at offset 0"))
	}

	@Test(.temporaryDirectory)
	func `an invalid date on a nonempty search page does not stop pagination`() async throws {
		let entries = (1...250).map { #"{"package":{"name":"bad-date-\#($0)","version":"1.0.0","date":"yesterday"}}"# }
		let cache = try ResponseCache.npm(
			search: #"{"objects":[\#(entries.joined(separator: ","))],"total":251}"#,
			searchPages: [250: #"{"objects":[{"package":{"name":"chalk","version":"6.0.0","date":"2026-10-05T14:57:36.835Z"},"downloads":{"weekly":100}}],"total":251}"#]
		)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packages?.map(\.name) == ["chalk"])
		#expect(statistics.weeklyDownloads == 100)
		#expect(statistics.packageCount == 251)
		guard case .complete(total: 251, packages: let packages) = statistics.search else {
			Issue.record("All wire pages loaded, even though one package date was invalid.")
			return
		}
		#expect(packages.count == 1)
		#expect(warnings.all.isEmpty)
	}

	@Test(.temporaryDirectory)
	func `a short final npm search page keeps only the advertised count`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects":[{"package":{"name":"chalk","version":"6.0.0","date":"2026-10-05T14:57:36.835Z"},"downloads":{"weekly":100}}],"total":2}"#)
		let statistics = await NPMStatistics.load(cache: cache, warnings: WarningCollector())

		#expect(statistics.packageCount == 2)
		#expect(statistics.packages == nil)
		#expect(statistics.weeklyDownloads == nil)
	}

	@Test(.temporaryDirectory)
	func `a package repeated on two complete npm search pages does not count twice`() async throws {
		let entries = (1...250).map { #"{"package":{"name":"package-\#($0)","version":"1.0.0","date":"yesterday"}}"# }
		let cache = try ResponseCache.npm(
			search: #"{"objects":[\#(entries.joined(separator: ","))],"total":251}"#,
			searchPages: [250: #"{"objects":[{"package":{"name":"package-250","version":"1.0.0","date":"2026-10-05T14:57:36.835Z"},"downloads":{"weekly":100}}],"total":251}"#]
		)
		let statistics = await NPMStatistics.load(cache: cache, warnings: WarningCollector())

		#expect(statistics.packageCount == 251)
		#expect(statistics.packages == nil)
		#expect(statistics.weeklyDownloads == nil)
	}

	@Test(.temporaryDirectory)
	func `a successful empty search has zero package counts but no measured downloads or ranking`() async throws {
		let statistics = await NPMStatistics.load(cache: try ResponseCache.npm(search: #"{"objects":[],"total":0}"#), warnings: WarningCollector())

		#expect(statistics.packages?.isEmpty == true)
		#expect(statistics.packageCount(inRepositories: []) == 0)
		#expect(statistics.updatedPackageCount(since: .distantPast) == 0)
		#expect(statistics.weeklyDownloads == nil)
		#expect(statistics.dependentCount == nil)
		#expect(statistics.downloadShare == nil)
		#expect(statistics.mostDownloadedCount(of: 10) == nil)
	}

	@Test(.temporaryDirectory, arguments: [
		#"{"error":"Unavailable"}"#,
		#"{"objects":[],"total":251}"#,
		#"{"objects":[],"total":250}"#,
		#"{"objects":[],"total":-1}"#,
		#"{"objects":[{"package":{"name":"package-250","version":"1.0.0","date":"yesterday"}}],"total":251}"#,
	])
	func `an incomplete later search discards partial packages and warns`(page: String) async throws {
		let entries = (1...250).map { #"{"package":{"name":"package-\#($0)","version":"6.0.0","date":"2026-10-05T14:57:36.835Z"},"downloads":{"weekly":100}}"# }
		let cache = try ResponseCache.npm(
			search: #"{"objects":[\#(entries.joined(separator: ","))],"total":251}"#,
			searchPages: [250: page]
		)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packages == nil)
		#expect(statistics.packageCount == 251)
		#expect(statistics.weeklyDownloads == nil)
		guard case .countOnly(251) = statistics.search else {
			Issue.record("A partial search must not carry packages as complete results.")
			return
		}
		#expect(statistics.updatedPackageCount(since: .distantPast) == nil)
		let warning = try #require(warnings.all.first)
		#expect(warnings.all.count == 1)
		#expect(warning.message.contains("Could not get the npm packages"))
	}

	/**
	A list in another format, like with double quotes, has no names, so it is left out with a warning instead of counting wrong names.
	*/
	@Test(.temporaryDirectory)
	func `a list of the most-downloaded packages in another format is left out with a warning`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects": [], "total": 0}"#, mostDownloaded: "// Don't edit.\nexport const topDownload = [\n  \"chalk\",\n]")
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.mostDownloadedPackageNames.isEmpty)
		try #require(warnings.all.count == 1)
		#expect(warnings.all[0].message.contains("The file has no package names."))
	}

	@Test(.temporaryDirectory)
	func `the packages are read with their weekly downloads, their dependents, the date of the latest version, and how they compare with all of npm`() async throws {
		let cache = try ResponseCache.npm(
			search: #"{"objects": [{"package": {"name": "chalk", "version": "6.0.0", "date": "2026-10-05T14:57:36.835Z"}, "downloads": {"monthly": 4000, "weekly": 1000}, "dependents": "3845"}, {"package": {"name": "execa", "version": "10.1.0", "date": "2026-10-06T16:08:09.000Z"}, "downloads": {"monthly": 2000, "weekly": 500}, "dependents": 155}, {"package": {"name": "ora", "version": "9.0.0", "date": "2026-10-06T16:08:09.000Z"}, "downloads": {"monthly": 20, "weekly": 5}}], "total": 3}"#,
			registryDownloads: #"{"downloads": 15050, "start": "2026-10-05", "end": "2026-10-11"}"#,
			mostDownloaded: "export const topDownload = [\n  'semver',\n  'chalk',\n  'execa',\n]"
		)

		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == 3)
		#expect(statistics.weeklyDownloads == 1505)
		// The dependents are a string or a number, and a package without them is left out of the sum.
		#expect(statistics.dependentCount == 4000)
		#expect(statistics.packages?.map(\.version) == ["6.0.0", "10.1.0", "9.0.0"])
		// 1505 of the 15050 downloads of all of npm, and chalk and execa are among the most downloaded.
		#expect(statistics.downloadShare == 0.1)
		#expect(statistics.mostDownloadedCount(of: 10) == 2)
		#expect(statistics.mostDownloadedCount(of: 1) == 0)
		#expect(statistics.mostDownloadedRanks["execa"] == 3)
		#expect(statistics.packages?.last?.date == Date(timeIntervalSince1970: 1_791_302_889))
		#expect(warnings.all.isEmpty)
	}

	/**
	The dependents of a package in another form are unknown, so the package is still read, instead of failing the page of the search. Without downloads on npm, there is no share of them.
	*/
	@Test(.temporaryDirectory)
	func `dependents in another form are unknown, and no downloads on npm give no share`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects": [{"package": {"name": "chalk", "version": "6.0.0", "date": "2026-10-05T14:57:36.835Z"}, "downloads": {"weekly": 1000}, "dependents": "many"}, {"package": {"name": "execa", "version": "10.1.0", "date": "2026-10-06T16:08:09.000Z"}, "downloads": {"weekly": 500}, "dependents": null}], "total": 2}"#, registryDownloads: #"{"downloads": 0}"#)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packages?.map(\.dependentCount) == [nil, nil])
		#expect(statistics.dependentCount == nil)
		#expect(statistics.downloadShare == nil)
		#expect(warnings.all.isEmpty)
	}

	/**
	The description is shown as text, so it has no backticks of code and no escapes of HTML, and a description with no text left is none, so the package is not a project of the day. The label of the weekly downloads has the noun in the plural unless the count is 1.
	*/
	@Test(.temporaryDirectory)
	func `the description is read without the backticks of code, an empty one is none, and the weekly downloads have a label`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects": [{"package": {"name": "p-map", "version": "7.0.0", "description": "Map over `promises` concurrently ", "date": "2026-10-05T14:57:36.835Z"}, "downloads": {"weekly": 4200000}}, {"package": {"name": "empty", "version": "1.0.0", "description": " `` ", "date": "2026-10-05T14:57:36.835Z"}, "downloads": {"weekly": 1}}, {"package": {"name": "none", "version": "1.0.0", "date": "2026-10-05T14:57:36.835Z"}, "downloads": {"weekly": 0}}, {"package": {"name": "cat", "version": "1.0.0", "description": "My cat&#39;s pajamas module", "date": "2026-10-05T14:57:36.835Z"}, "downloads": {"weekly": 0}}], "total": 4}"#)
		let statistics = await NPMStatistics.load(cache: cache, warnings: WarningCollector())

		#expect(statistics.packages?.map(\.description) == ["Map over promises concurrently", nil, nil, "My cat’s pajamas module"])
		#expect(statistics.packages?.map(\.weeklyDownloadsLabel) == ["4.2M+ downloads a week", "1 download a week", "0 downloads a week", "0 downloads a week"])
	}

	@Test(.temporaryDirectory)
	func `an unreadable package date omits only that package`() async throws {
		let cache = try ResponseCache.npm(search: #"{"objects":[{"package":{"name":"bad-date","version":"1.0.0","date":"yesterday"},"downloads":{"weekly":900}},{"package":{"name":"chalk","version":"6.0.0","date":"2026-10-05T14:57:36.835Z","links":{"repository":"git+https://github.com/chalk/chalk.git"}},"downloads":{"weekly":100}}],"total":2}"#)
		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == 2)
		#expect(statistics.packages?.map(\.name) == ["chalk"])
		#expect(statistics.packages?.first?.repository == #repository("chalk/chalk"))
		#expect(statistics.weeklyDownloads == 100)
		#expect(warnings.all.isEmpty)
	}

	@Test(.temporaryDirectory)
	func `a failed request leaves out its number with a warning`() async throws {
		let cache = try ResponseCache.npm(search: #"{"error": "Search is down"}"#)

		let warnings = WarningCollector()
		let statistics = await NPMStatistics.load(cache: cache, warnings: warnings)

		#expect(statistics.packageCount == nil)
		#expect(statistics.packages == nil)
		#expect(statistics.weeklyDownloads == nil)
		guard case .unavailable = statistics.search else {
			Issue.record("A failed first page has no search result.")
			return
		}
		#expect(warnings.all.count == 1)
	}

	@Test(arguments: [
		(number: 0, significantDigits: 2, expected: 0),
		(number: 7, significantDigits: 2, expected: 7),
		(number: 99, significantDigits: 2, expected: 99),
		(number: 100, significantDigits: 2, expected: 100),
		(number: 999, significantDigits: 2, expected: 990),
		(number: 1000, significantDigits: 2, expected: 1000),
		(number: 1068, significantDigits: 2, expected: 1000),
		(number: 515_161, significantDigits: 2, expected: 510_000),
		(number: 1_000_000_000, significantDigits: 1, expected: 1_000_000_000),
		(number: 2_134_519_388, significantDigits: 1, expected: 2_000_000_000),
		(number: 9_999_999_999, significantDigits: 1, expected: 9_000_000_000),
	])
	func `numbers are rounded down to their first digits`(number: Int, significantDigits: Int, expected: Int) {
		#expect(number.roundedDown(significantDigits: significantDigits) == expected)
	}

	@Test(arguments: [
		(2_134_519_388, "2.1B+"),
		(21_456_789_012, "21B+"),
		(515_161, "510K+"),
		(1_960_000, "1.9M+"),
		(999_999, "990K+"),
		(2_999_999_999, "2.9B+"),
		(1_050_000, "1M+"),
		(49_612, "49K+"),
		(1_520, "1.5K+"),
		(999, "999"),
	])
	func `approximate counts are rounded down to two digits and abbreviated, so they never claim more`(count: Int, expected: String) {
		#expect(count.approximateCount == expected)
	}
}
