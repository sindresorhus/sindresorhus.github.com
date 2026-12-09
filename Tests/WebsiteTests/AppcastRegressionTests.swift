import Foundation
import Testing
@testable import Website

struct AppcastRegressionTests {
	@Test(arguments: [
		"Wed, 02 Oct 2002 08:00:00 EST",
		"Wed, 02 Oct 2002 13:00:00 GMT",
		"Wed, 02 Oct 2002 15:00:00 +0200",
	])
	func `an appcast publication date accepts RFC 822 time zones`(publicationDate: String) throws {
		let appcast = try Appcast(xml: Data("""
			<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
				<channel><item>
					<sparkle:minimumSystemVersion>26.4</sparkle:minimumSystemVersion>
					<pubDate>\(publicationDate)</pubDate>
				</item></channel>
			</rss>
			""".utf8))

		#expect(appcast.releaseDate == Date(timeIntervalSince1970: 1_033_563_600))
	}

	@Test(arguments: [
		(itemVersion: "", enclosureVersion: "2.1", expected: "2.1" as String?),
		(itemVersion: "<custom:shortVersionString> 2.2 </custom:shortVersionString>", enclosureVersion: "2.1", expected: "2.1"),
		(itemVersion: "<custom:shortVersionString> 2.2 </custom:shortVersionString>", enclosureVersion: " ", expected: "2.2"),
		(itemVersion: "<custom:shortVersionString> </custom:shortVersionString>", enclosureVersion: "2.1", expected: "2.1"),
		(itemVersion: "", enclosureVersion: "", expected: nil),
	])
	func `appcasts use Sparkle short versions from the enclosure or item`(itemVersion: String, enclosureVersion: String, expected: String?) throws {
		let appcast = try Appcast(xml: Data("""
			<rss xmlns:custom="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:unrelated="https://example.com/">
				<channel><item>
					<custom:minimumSystemVersion>26.4</custom:minimumSystemVersion>
					\(itemVersion)
					<enclosure url="https://example.com/Example.zip" custom:shortVersionString="\(enclosureVersion)" unrelated:shortVersionString="99" length="1234"/>
				</item></channel>
			</rss>
			""".utf8))

		#expect(appcast.version == expected)
		#expect(appcast.fileSize == 1234)
	}

	@Test(arguments: [
		("-1", nil as Int64?),
		("0", Int64?(0)),
		("9223372036854775808", nil as Int64?),
	])
	func `appcast byte counts must be nonnegative and fit the published value`(length: String, expected: Int64?) throws {
		let appcast = try Appcast(xml: Data("""
			<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
			<channel><item>
				<sparkle:minimumSystemVersion>26.4</sparkle:minimumSystemVersion>
				<enclosure url="https://example.com/Example.zip" length="\(length)"/>
			</item></channel>
			</rss>
			""".utf8))

		#expect(appcast.fileSize == expected)
	}

	@Test(arguments: [
		"<!-- <item><sparkle:minimumSystemVersion>27.0</sparkle:minimumSystemVersion></item> -->",
		"<description><![CDATA[<item><sparkle:minimumSystemVersion>27.0</sparkle:minimumSystemVersion></item>]]></description>",
	])
	func `appcasts use the first release element rather than text that looks like it`(channelText: String) throws {
		let appcast = try Appcast(xml: Data("""
			<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
			<channel>
				<title>Example</title>
				\(channelText)
				<item>
					<title>2.0</title>
					<sparkle:minimumSystemVersion>26.4</sparkle:minimumSystemVersion>
					<sparkle:shortVersionString>2.0</sparkle:shortVersionString>
					<enclosure url="https://example.com/Example.zip" length="16227548" type="application/octet-stream"/>
				</item>
				<item>
					<title>1.0</title>
					<sparkle:minimumSystemVersion>15.0</sparkle:minimumSystemVersion>
				</item>
			</channel>
			</rss>
			""".utf8))

		#expect(appcast.minimumSystemVersion == OSVersion("26.4"))
		#expect(appcast.version == "2.0")
		#expect(appcast.fileSize == 16_227_548)
	}
}
