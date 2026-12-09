import Elementary
import Foundation
import Markdown
import Testing
@testable import SiteKit

struct GenerationSecondPassTests {
	@Test(arguments: [
		#"<div title="Example <!-- @keyword read -->">Text</div>"#,
		"<textarea><!-- @keyword read --></textarea>",
		"<div title=\"Example\n<!-- @keyword read -->\">Text</div>",
	])
	func `directive examples in raw HTML are content`(source: String) throws {
		let document = MarkdownDocument(parsing: "## Heading\n\n" + source, options: .init(headingDirectives: [Keyword.self]))
		#expect(document.problems.isEmpty)
		#expect(try #require(document.headings.first)[Keyword.self] == nil)
		#expect(document.html.rawValue.contains("<!-- @keyword read -->"))
	}

	struct Keyword: HeadingDirective {
		static let name: HeadingDirectiveName = "keyword"
		typealias Value = [String]
	}

	@Test
	func `a mention on the second line of a comment is not a directive`() throws {
		let source = "## Heading\n\n<!--\n@mentions are for the editor\n-->\n\nA paragraph."
		let document = MarkdownDocument(parsing: source, options: .init(headingDirectives: [Keyword.self]))
		#expect(document.problems.isEmpty)
		#expect(try #require(document.headings.first)[Keyword.self] == nil)
		#expect(document.html.rawValue.contains("<p>A paragraph.</p>"))
	}

	@Test
	func `raw keyboard shortcuts inside attributes and text areas are preserved`() {
		let document = MarkdownDocument(parsing: #"""
		<div title="Example: <kbd>Command+K</kbd>"><kbd>Command+P</kbd></div>

		<textarea><kbd>Control+F</kbd></textarea>
		"""#)
		#expect(document.html.rawValue.contains(#"title="Example: <kbd>Command+K</kbd>""#))
		#expect(document.html.rawValue.contains("<textarea><kbd>Control+F</kbd></textarea>"))
		#expect(document.html.rawValue.contains(#"<kbd class="modifier-key-command">Command</kbd>"#))
	}

	@Test(arguments: [false, true])
	func `name collisions between cases of one style set are reported`(isShared: Bool) {
		let shared = isShared ? Stylesheet { CollidingStyles.self } : nil
		let resources = PageResources(sharedStylesheet: shared)
		#expect(throws: StyleError.self) {
			try resources.collect {
				div {}
					.style(CollidingStyles.firstName)
					.render()
			}
		}
	}

	enum CollidingStyles: String, StyleSet {
		case firstName
		case second = "first-name"

		var style: Style {
			Style().opacity(self == .firstName ? 1 : 0)
		}
	}

	@Test
	func `key shortcuts are not valid in custom heading IDs`() throws {
		let document = MarkdownDocument(parsing: "## Press ++F1++ {#++F2++}")
		let heading = try #require(document.headings.first)
		#expect(heading.text == "Press F1")
		#expect(!heading.hasCustomID)
		#expect(heading.id == ElementID("press-f1"))
		#expect(document.problems.map(\.line) == [1])
		#expect(document.problems.first?.reason.contains("++F2++") == true)

		let withFormatting = MarkdownDocument(parsing: "## *Press* ++F1++ {#shortcut}")
		#expect(withFormatting.headings.first?.text == "Press F1")
		#expect(withFormatting.headings.first?.id == ElementID("shortcut"))
		#expect(MarkdownDocument(parsing: "##").problems.map(\.reason) == ["The heading has no text."])
	}

	@Test(arguments: ["@Box(\n\ttitle: \"Rounded\"\n) {", "@Box(title: \"Rounded\") { stray text"])
	func `unclosed directive bodies use the location of the opening brace`(opening: String) {
		let options = MarkdownDocument.Options(blockDirectives: ["Box": .init { (_: BoxArguments, content) in content }])
		let document = MarkdownDocument(parsing: "Text.\n\n\(opening)\nBody.\n\nEnd.", options: options)
		#expect(document.problems.map(\.line) == [3])
		#expect(document.problems.first?.reason.contains("has no closing") == true)
		#expect(MarkdownDocument(parsing: "Text.\n\n\(opening)\nBody.\n}", options: options).problems.isEmpty)
		#expect(MarkdownDocument(parsing: "@Box(title: \"Rounded\") {🙂{ab}", options: options).problems.isEmpty)
	}

	@Frontmatter
	struct BoxArguments {
		let title: String
	}

	@Test
	func `a table pipe keeps its escape after another backslash`() {
		let document = MarkdownDocument(parsing: #"""
		| Regular expression |
		| --- |
		| `\\|` |
		"""#)
		#expect(document.problems.isEmpty)
		#expect(document.html.rawValue.contains(#"\|</code>"#))
	}

	@Test
	func `only the first spelling of a duplicated HTML attribute is effective`() {
		let fragment = HTMLFragment(rawValue: #"<img SRC="/actual.png" src="/unused.png"><a HREF href="/unused">Empty link</a>"#)
		#expect(fragment.linkAttributes.map(\.value) == ["/actual.png"])
		#expect(fragment.resolvingRootRelativeLinks(site: SiteOrigin(#URL("https://example.com"))).rawValue == #"<img SRC="https://example.com/actual.png" src="/unused.png"><a HREF href="/unused">Empty link</a>"#)
	}

	@Test
	func `an international site origin preserves the exact asset path`() throws {
		let origin = try SiteOrigin(validating: #URL("https://BÜCHER.example:443/"))
		let asciiOrigin = try SiteOrigin(validating: #URL("https://xn--bcher-kva.example"))
		let path = RoutePath("/images/café #1.png")

		#expect(origin == asciiOrigin)
		#expect(origin.isSameOrigin(as: path.absoluteURL(site: asciiOrigin)))
		#expect(!origin.isSameOrigin(as: #URL("https://xn--bcher-kva.example:8443/")))
		#expect(path.absoluteURL(site: origin).absoluteString == "https://xn--bcher-kva.example/images/caf%C3%A9%20%231.png")
	}
}
