import Foundation
import SiteKit

/**
The Sparkle appcast that a Mac app that is not on the App Store checks for updates (``App/appcastURL``), like `https://sindresorhus.com/quickgpt-meta/appcast.xml`. The page shows the macOS version that its latest version needs, so these apps do not need `minimumOSVersion`, and the structured data has the version, its date, and the size of its download, like for an app on the App Store.
*/
struct Appcast {
	private static let sparkleNamespace = "http://www.andymatuschak.org/xml-namespaces/sparkle"

	/**
	When the version was released, in the RFC 822 format of RSS, like `<pubDate>Mon, 28 Sep 2026 04:33:04 +0000</pubDate>`.
	*/
	private static let releaseDateStrategies = [Date.FormatStyle.Symbol.TimeZone.iso8601(.short), .specificName(.short)].map { zone in
		Date.ParseStrategy(
			format: "\(weekday: .abbreviated), \(day: .twoDigits) \(month: .abbreviated) \(year: .defaultDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits) \(timeZone: zone)",
			locale: Locale(identifier: "en_US_POSIX"),
			timeZone: .gmt
		)
	}

	/**
	The macOS version that the latest version of the app needs, from `sparkle:minimumSystemVersion`, like `26.4`.
	*/
	let minimumSystemVersion: OSVersion

	/**
	The latest version that people see, from `sparkle:shortVersionString` on the item or its enclosure, like `1.30.1`.
	*/
	let version: String?

	/**
	When the latest version was released.
	*/
	let releaseDate: Date?

	/**
	The size of the download of the latest version in bytes, like `<enclosure url="…" length="16227548" …/>`.
	*/
	let fileSize: Int64?

	/**
	The workflow that makes the appcasts lists the newest version first in the RSS channel. Read its first item as XML, as comments and descriptions can contain text that looks like an item.

	Throws for an appcast whose first item has no valid minimum macOS version, so the response is not cached. The other values are only extra facts for the structured data, so an item without them is fine.
	*/
	init(xml: Data) throws(ResponseCache.ReadError) {
		let document: XMLDocument

		do {
			document = try XMLDocument(data: xml, options: .nodeLoadExternalEntitiesNever)
		} catch {
			throw ResponseCache.ReadError("Could not read the appcast XML: \(error.descriptiveMessage)")
		}

		func sparkleValue(_ name: String, in item: XMLElement) -> String? {
			item.elements(forLocalName: name, uri: Self.sparkleNamespace).first?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)
		}

		guard
			let root = document.rootElement(),
			root.name == "rss",
			let item = root.elements(forName: "channel").first?.elements(forName: "item").first,
			let minimumVersion = sparkleValue("minimumSystemVersion", in: item),
			let minimumSystemVersion = OSVersion(minimumVersion)
		else {
			throw ResponseCache.ReadError("The appcast has no valid `sparkle:minimumSystemVersion`.")
		}

		let enclosure = item.elements(forName: "enclosure").first
		self.minimumSystemVersion = minimumSystemVersion
		// Sparkle reads the enclosure's version first and falls back to the item element.
		self.version = enclosure?.attribute(forLocalName: "shortVersionString", uri: Self.sparkleNamespace)?.stringValue?
			.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
			?? sparkleValue("shortVersionString", in: item)?.nilIfEmpty
		let published = item.elements(forName: "pubDate").first?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)
		releaseDate = published.flatMap { date in
			Self.releaseDateStrategies.lazy.compactMap { try? Date(date, strategy: $0) }.first
		}
		fileSize = enclosure?.attribute(forName: "length")?.stringValue
			.flatMap(UInt64.init)
			.flatMap(Int64.init(exactly:))
	}

	/**
	The appcasts of the URLs, each with one request. An appcast that fails to load is a warning and is left out, so the page of its app falls back to `minimumOSVersion`.
	*/
	static func load(urls: [URL], cache: ResponseCache, warnings: WarningCollector) async -> [URL: Self] {
		await warnings.values(of: urls) { url in
			"Could not get the appcast \(url), so the page of its app shows `minimumOSVersion`, or no requirement"
		} request: { url in
			try await cache.decoded(from: url) { try Self(xml: $0) }
		}
	}
}
