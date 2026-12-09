import SiteKit
import Testing

struct GenerationRoundThreeTests {
	@Test(arguments: ["iframe", "xmp", "noembed", "noframes"])
	func `HTML raw text elements do not contribute links or strip their text`(element: String) {
		let document = MarkdownDocument(parsing: """
		<div>
		<\(element)><!-- keep this --><a href="/example">example</a></\(element)>
		<a href="/actual">Actual article</a>
		</div>
		""")

		#expect(document.links.map(\.destination) == ["/actual"])
		#expect(document.html.rawValue.contains("<!-- keep this -->"))
	}

	@Test(arguments: [("<TABLE>", "</TABLE>"), ("<table\nclass=\"example\">", "</table>"), ("<TaBlE class=\"example\">", "</tAbLe >")])
	func `valid raw table tag spellings get the scrollable table region`(opening: String, closing: String) {
		let document = MarkdownDocument(parsing: """
		## Keyboard shortcuts

		\(opening)
		<tr><td>Shortcut</td></tr>
		\(closing)
		""")

		#expect(document.html.rawValue.contains(#"tabindex="0" role="region" aria-label="Keyboard shortcuts""#))
		#expect(document.html.rawValue.contains(opening))
		#expect(document.html.rawValue.contains(closing))
	}

	@Test(arguments: [("- ", "  "), ("1. ", "   "), ("> - ", ">   ")])
	func `an unclosed fence on the same line as a list marker is diagnosed`(marker: String, indentation: String) {
		let source = "Intro.\n\n\(marker)```swift\n\(indentation)let value = 1"
		let unclosed = MarkdownDocument(parsing: source)
		let closed = MarkdownDocument(parsing: "\(source)\n\(indentation)```")

		#expect(unclosed.problems.map(\.line) == [3])
		#expect(unclosed.problems.first?.reason.contains("has no closing") == true)
		#expect(closed.problems.isEmpty)
	}

	@Test
	func `styles for another element on the page scope all selectors`() {
		let css = Stylesheet {
			Rule(".wide-layout", Style().onSamePage(".header, .footer::before") { $0.opacity(0.5) })
		}.css

		#expect(css.contains(":root:has(&) {\n\t\t.header, .footer::before {"))
	}
}
