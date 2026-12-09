import Foundation
import Testing
import RSS
import SOML

struct FeedTests {
	private let site = URL(string: "https://example.com")!

	@Test
	func `optional text keeps present empty values and omits absent values`() throws {
		let feed = Feed(title: "A", link: site, description: "B", language: "") {
			Item(title: "Empty", description: "")
			Item(title: "Absent")
		}
		let xml = try feed.xmlString()
		#expect(xml.contains("<language></language>"))
		#expect(xml.ranges(of: "<description></description>").count == 1)
		#expect(!xml.contains("<pubDate>"))
		#expect(!xml.contains("<author>"))
	}

	@Test
	func `GUID and enclosure owners keep their wire discriminators and escape their values`() throws {
		let enclosure = try #require(Enclosure(url: site.appending(queryItems: [URLQueryItem(name: "a", value: "1"), URLQueryItem(name: "b", value: "2")]), length: 42, mimeType: "image/png"))
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Identifier", guid: .identifier("id<&>"), enclosure: enclosure)
			Item(title: "Permalink", guid: .permalink(site.appending(path: "post")))
		}
		let xml = try feed.xmlString()
		#expect(xml.contains(#"<guid isPermaLink="false">id&lt;&amp;&gt;</guid>"#))
		#expect(xml.contains(#"<guid isPermaLink="true">https://example.com/post</guid>"#))
		#expect(xml.contains(#"<enclosure url="https://example.com?a=1&amp;b=2" length="42" type="image/png"/>"#))
	}

	@Test
	func `renders channel and items`() throws {
		let date = Date(timeIntervalSince1970: 1_700_000_000)
		let feed = Feed(title: "Blog & News", link: site, description: "Posts <weekly>") {
			Item(
				title: "First",
				link: site.appending(path: "first"),
				description: "Hello",
				publicationDate: .instant(date)
			)
		}

		let xml = try feed.xmlString()

		#expect(xml.hasPrefix(#"<?xml version="1.0" encoding="UTF-8"?>"#))
		#expect(xml.contains(#"<rss version="2.0">"#))
		#expect(xml.contains("<title>Blog &amp; News</title>"))
		#expect(xml.contains("<description>Posts &lt;weekly&gt;</description>"))
		#expect(xml.contains("<link>https://example.com</link>"))
		#expect(xml.contains(#"<guid isPermaLink="true">https://example.com/first</guid>"#))
		#expect(xml.contains("<pubDate>Tue, 14 Nov 2023 22:13:20 GMT</pubDate>"))
	}

	@Test
	func `renders the whole document`() throws {
		let feed = Feed(
			title: "A",
			link: site,
			description: "B",
			language: "en"
		) {
			Item(title: "One", link: site.appending(path: "one"))
		}

		#expect(try feed.xmlString() == """
		<?xml version="1.0" encoding="UTF-8"?>
		<rss version="2.0">
			<channel>
				<title>A</title>
				<link>https://example.com</link>
				<description>B</description>
				<language>en</language>
				<item>
					<title>One</title>
					<link>https://example.com/one</link>
					<guid isPermaLink="true">https://example.com/one</guid>
				</item>
			</channel>
		</rss>

		""")
	}

	@Test
	func `declares content namespace only when needed`() throws {
		let plain = Feed(title: "A", link: site, description: "B") {
			Item(title: "Plain")
		}
		#expect(try !plain.xmlString().contains("xmlns:content"))

		let rich = Feed(title: "A", link: site, description: "B") {
			Item(title: "Rich", content: "<p>One ]]> two</p>")
		}
		let xml = try rich.xmlString()
		#expect(xml.contains(#"xmlns:content="http://purl.org/rss/1.0/modules/content/""#))
		#expect(xml.contains("<content:encoded><![CDATA[<p>One ]]]]><![CDATA[> two</p>]]></content:encoded>"))
	}

	@Test
	func `an enclosure keeps XML attribute whitespace when read by an XML parser`() throws {
		let enclosure = try #require(Enclosure(url: site, length: 0, mimeType: "text/plain;\tcharset=utf-8"))
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Note", enclosure: enclosure)
		}

		let document = try XMLDocument(xmlString: feed.xmlString())
		#expect(try document.nodes(forXPath: "/rss/channel/item/enclosure/@type").first?.stringValue == enclosure.mimeType)
	}

	@Test
	func `removes characters that XML does not allow from the content`() throws {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Rich", content: "<p>One\u{0}two</p>")
		}

		#expect(try feed.xmlString().contains("<content:encoded><![CDATA[<p>Onetwo</p>]]></content:encoded>"))
	}

	@Test
	func `leaves out the GUID without a link or a custom GUID`() throws {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Note")
		}

		#expect(try !feed.xmlString().contains("<guid"))
	}

	@Test(arguments: ["", "\u{0}", " \t\r\n"])
	func `rejects a custom identifier that leaves the item without a usable GUID`(identifier: String) {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Post", link: site.appending(path: "post"), guid: .identifier(identifier))
		}

		#expect(throws: FeedValidationError.emptyItemGUID(item: "Post")) {
			try feed.xmlString()
		}
	}

	@Test
	func `writes the optional item elements`() throws {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(
				title: "Episode",
				author: Author(email: "jane@example.com", name: "Jane Doe"),
				categories: ["Swift", "Tips & Tricks"],
				enclosure: Enclosure(url: site.appending(path: "episode.mp3"), length: 1234, mimeType: "audio/mpeg")
			)
		}

		let xml = try feed.xmlString()
		#expect(xml.contains("<author>jane@example.com (Jane Doe)</author>"))
		#expect(xml.contains("<category>Swift</category>\n\t\t\t<category>Tips &amp; Tricks</category>"))
		#expect(xml.contains(#"<enclosure url="https://example.com/episode.mp3" length="1234" type="audio/mpeg"/>"#))
	}

	@Test
	func `escapes attribute values`() throws {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Item", guid: .identifier(#"a"b'c<d>&e"#))
		}

		#expect(try feed.xmlString().contains(#"<guid isPermaLink="false">a&quot;b&apos;c&lt;d&gt;&amp;e</guid>"#))
	}

	@Test
	func `escapes an ampersand followed by a combining mark`() throws {
		let feed = Feed(
			title: "A&\u{301}B",
			link: site,
			description: "C",
			items: []
		)
		#expect(try feed.xmlString().contains("<title>A&amp;\u{301}B</title>"))
	}

	@Test(arguments: [
		(0, "Thu, 01 Jan 1970 00:00:00 GMT"),
		(951_782_400, "Tue, 29 Feb 2000 00:00:00 GMT"),
		(1_735_689_599, "Tue, 31 Dec 2024 23:59:59 GMT"),
	])
	func `writes dates in the RFC 822 format in GMT`(timestamp: TimeInterval, expected: String) throws {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Item", publicationDate: .instant(Date(timeIntervalSince1970: timestamp)))
		}

		#expect(try feed.xmlString().contains("<pubDate>\(expected)</pubDate>"))
	}

	@Test
	func `calendar dates stay native through sorting and serialize at UTC noon`() throws {
		let earlier = try #require(SOML.Date("2024-12-31"))
		let later = try #require(SOML.Date("2025-01-01"))
		var feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Later", publicationDate: .date(later))
			Item(title: "Undated")
			Item(title: "Earlier", publicationDate: .date(earlier))
		}
		feed.items.sort(using: KeyPathComparator(\.publicationDate))
		feed.lastBuildDate = feed.items.compactMap(\.publicationDate).max()

		#expect(feed.items.map(\.title) == ["Undated", "Earlier", "Later"])
		#expect(feed.items.last?.publicationDate == .date(later))
		#expect(feed.lastBuildDate == .date(later))
		let xml = try feed.xmlString()
		#expect(xml.contains("<pubDate>Tue, 31 Dec 2024 12:00:00 GMT</pubDate>"))
		#expect(xml.contains("<pubDate>Wed, 01 Jan 2025 12:00:00 GMT</pubDate>"))
		#expect(xml.contains("<lastBuildDate>Wed, 01 Jan 2025 12:00:00 GMT</lastBuildDate>"))
		#expect(feed.lastBuildDate == .date(later))
	}

	@Test
	func `mixed publication dates have a total order with distinct noon representations`() throws {
		let day = try #require(SOML.Date("1970-01-01"))
		let values: [Item.PublicationDate] = [
			.instant(Date(timeIntervalSince1970: 43_199)),
			.date(day),
			.instant(Date(timeIntervalSince1970: 43_200)),
			.instant(Date(timeIntervalSince1970: 43_201)),
		]

		#expect(values.reversed().sorted() == values)
		#expect(Set(values + values).count == values.count)
		#expect(values[1] != values[2])

		for (firstIndex, first) in values.enumerated() {
			for (secondIndex, second) in values.enumerated() {
				#expect((first < second) == (firstIndex < secondIndex))
				#expect((first == second) == (firstIndex == secondIndex))
			}
		}
	}

	@Test
	func `instant publication and build dates retain their time through serialization`() throws {
		let instant = Date(timeIntervalSince1970: 1_700_000_000)
		var feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Release", publicationDate: .instant(instant))
		}
		feed.lastBuildDate = feed.items.compactMap(\.publicationDate).max()

		#expect(feed.items.first?.publicationDate == .instant(instant))
		#expect(feed.lastBuildDate == .instant(instant))
		let xml = try feed.xmlString()
		#expect(xml.contains("<pubDate>Tue, 14 Nov 2023 22:13:20 GMT</pubDate>"))
		#expect(xml.contains("<lastBuildDate>Tue, 14 Nov 2023 22:13:20 GMT</lastBuildDate>"))
	}

	@Test
	func `builds items with control flow`() {
		let includeSecond = false
		let isLong = true
		let extra: [Item] = [Item(title: "Extra")]

		let feed = Feed(title: "A", link: site, description: "B") {
			for index in 1...3 {
				Item(title: "Item \(index)")
			}

			if includeSecond {
				Item(title: "Hidden")
			}

			if isLong {
				Item(title: "Long")
			} else {
				Item(title: "Short")
			}

			extra
		}

		#expect(feed.items.map(\.title) == ["Item 1", "Item 2", "Item 3", "Long", "Extra"])
	}

	@Test
	func `removes characters that XML does not allow`() throws {
		let feed = Feed(
			title: "A\u{0B}B",
			link: site,
			description: "C",
			items: []
		)
		#expect(try feed.xmlString().contains("<title>AB</title>"))
	}

	@Test
	func `validates the specification requirements`() {
		#expect(throws: FeedValidationError.emptyChannelTitle) {
			try Feed(
				title: "",
				link: site,
				description: "B",
				items: []
			).validate()
		}

		#expect(throws: FeedValidationError.emptyChannelDescription) {
			try Feed(
				title: "A",
				link: site,
				description: "",
				items: []
			).validate()
		}

		#expect(throws: FeedValidationError.relativeURL(URL(string: "/post")!, item: "Post")) {
			try Feed(
				title: "A",
				link: site,
				description: "B",
				items: [Item(title: "Post", link: URL(string: "/post")!)]
			).validate()
		}

		#expect(throws: FeedValidationError.relativeURL(URL(string: "/relative")!, item: nil)) {
			try Feed(
				title: "A",
				link: URL(string: "/relative")!,
				description: "B",
				items: []
			).validate()
		}

		#expect(throws: FeedValidationError.relativeURL(URL(string: "logo.png")!, item: nil)) {
			try Feed(
				title: "A",
				link: site,
				description: "B",
				image: URL(string: "logo.png")!,
				items: []
			).validate()
		}

		#expect(throws: FeedValidationError.relativeURL(URL(string: "post-1")!, item: "Post")) {
			try Feed(
				title: "A",
				link: site,
				description: "B",
				items: [Item(title: "Post", guid: .permalink(URL(string: "post-1")!))]
			).validate()
		}
	}

	@Test
	func `rejects an empty item title even when a description is present`() {
		#expect(throws: FeedValidationError.emptyItemTitle) {
			try Feed(title: "Feed", link: site, description: "Description") {
				Item(title: "", description: "An item description")
			}
			.xmlString()
		}
	}

	@Test(arguments: ["\u{0}\u{B}", "\t \n", "\u{0}\u{B}\t \n", "\u{A0}"])
	func `RSS rejects required text that will be blank in the XML`(text: String) {
		#expect(throws: FeedValidationError.emptyChannelTitle) {
			try Feed(title: text, link: site, description: "Description", items: []).xmlString()
		}
		#expect(throws: FeedValidationError.emptyChannelDescription) {
			try Feed(title: "Feed", link: site, description: text, items: []).xmlString()
		}
		#expect(throws: FeedValidationError.emptyItemTitle) {
			try Feed(title: "Feed", link: site, description: "Description", items: [Item(title: text)]).xmlString()
		}
	}

	@Test
	func `rejects items with the same GUID`() {
		#expect(throws: FeedValidationError.duplicateGUID("https://example.com/post", item: "Second")) {
			try Feed(title: "A", link: site, description: "B") {
				Item(title: "First", link: site.appending(path: "post"))
				Item(title: "Second", guid: .permalink(site.appending(path: "post")))
			}
			.validate()
		}
	}

	@Test(arguments: [
		("shared\u{B} identity", "shared identity"),
		("shared\r\nidentity", "shared\nidentity"),
		("shared\ridentity", "shared\nidentity"),
	])
	func `rejects distinct GUID strings that XML readers see as the same identifier`(first: String, second: String) {
		#expect(throws: FeedValidationError.duplicateGUID(second, item: "Second")) {
			try Feed(title: "A", link: site, description: "B") {
				Item(title: "First", guid: .identifier(first))
				Item(title: "Second", guid: .identifier(second))
			}
			.xmlString()
		}
	}

	@Test
	func `rejects an author without an email address`() {
		#expect(Author(email: "Jane Doe") == nil)
	}

	@Test
	func `rejects an invalid enclosure`() {
		#expect(Enclosure(url: site, length: -1, mimeType: "audio/mpeg") == nil)
		#expect(Enclosure(url: site, length: 1, mimeType: "") == nil)
		#expect(Enclosure(url: URL(string: "/episode.mp3")!, length: 1, mimeType: "audio/mpeg") == nil)
	}

	@Test
	func `a zero byte enclosure is valid`() throws {
		let enclosure = try #require(Enclosure(url: site, length: 0, mimeType: "audio/mpeg"))
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Episode", enclosure: enclosure)
		}

		#expect(try feed.xmlString().contains(#"length="0" type="audio/mpeg""#))
	}

	@Test(arguments: [(nil, "jane@example.com"), ("Jane & Doe", "jane@example.com (Jane &amp; Doe)")])
	func `authors render their email and optional escaped name`(name: String?, expected: String) throws {
		let author = try #require(Author(email: "jane@example.com", name: name))
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "Post", author: author)
		}

		#expect(try feed.xmlString().contains("<author>\(expected)</author>"))
	}

	@Test
	func `describes errors with the item name`() {
		#expect(FeedValidationError.relativeURL(URL(string: "/post")!, item: "Post").description == "The URL “/post” of the item “Post” must be absolute.")
		#expect(FeedValidationError.relativeURL(URL(string: "/")!, item: nil).description == "The URL “/” of the channel must be absolute.")
	}

	@Test
	func `writes the self link and the channel image`() throws {
		let xml = try Feed(
			title: "A",
			link: site,
			description: "B",
			selfLink: site.appending(path: "rss.xml"),
			image: site.appending(path: "logo.png"),
			items: []
		).xmlString()
		#expect(xml.contains(#"<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">"#))
		#expect(xml.contains(#"<atom:link href="https://example.com/rss.xml" rel="self" type="application/rss+xml"/>"#))
		#expect(xml.contains("<image>\n\t\t\t<url>https://example.com/logo.png</url>\n\t\t\t<title>A</title>\n\t\t\t<link>https://example.com</link>\n\t\t</image>"))
	}

	@Test
	func `required RSS text keeps valid characters around removed controls`() throws {
		let feed = Feed(title: "Hello\u{0} World", link: site, description: "\u{B}Updates & notes") {
			Item(title: "Article\u{1F} \u{A0}one")
		}

		let document = try XMLDocument(xmlString: feed.xmlString())
		#expect(try document.nodes(forXPath: "/rss/channel/title").first?.stringValue == "Hello World")
		#expect(try document.nodes(forXPath: "/rss/channel/description").first?.stringValue == "Updates & notes")
		#expect(try document.nodes(forXPath: "/rss/channel/item/title").first?.stringValue == "Article \u{A0}one")
	}

	@Test
	func `produces well-formed XML`() throws {
		let feed = Feed(
			title: "A & B",
			link: site,
			description: "<C>",
			selfLink: site.appending(path: "rss.xml")
		) {
			Item(
				title: "One \"quoted\"",
				link: site.appending(path: "one"),
				content: "<p>Unclosed <b>tag</p> ]]> &nbsp;",
				categories: ["x<y"]
			)
		}

		let document = try XMLDocument(xmlString: feed.xmlString())
		#expect(document.rootElement()?.name == "rss")
		#expect(try document.nodes(forXPath: "//item/title").first?.stringValue == "One \"quoted\"")
		#expect(try document.nodes(forXPath: "//item/*[local-name()='encoded']").first?.stringValue == "<p>Unclosed <b>tag</p> ]]> &nbsp;")
	}

	@Test(arguments: [
		"<p>]]>\u{301} is literal HTML content.</p>",
		"<p>]]>\u{301}]]>\u{308}]]></p>",
	])
	func `splits a CDATA terminator even when it ends inside a grapheme cluster`(content: String) throws {
		let feed = Feed(title: "A", link: site, description: "B") {
			Item(title: "One", content: content)
		}

		let document = try XMLDocument(xmlString: feed.xmlString())
		#expect(try document.nodes(forXPath: "//item/*[local-name()='encoded']").first?.stringValue == content)
	}
}
