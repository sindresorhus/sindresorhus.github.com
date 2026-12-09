import Foundation
import Markdown
import Testing
@testable import SiteKit

struct GenerationRegressionTests {
	@Test(arguments: [
		("/assets/file.\u{301}png", "/assets/file.jxl"),
		("/assets.\u{301}v2/file.tar.\u{301}gz", "/assets.\u{301}v2/file.tar.jxl"),
		("/assets/.\u{301}hidden", "/assets/.\u{301}hidden.jxl"),
		("/assets/.\u{301}hidden.png", "/assets/.\u{301}hidden.jxl"),
	])
	func `a combining mark in an extension leaves its separating dot intact`(path: String, expected: String) {
		#expect(RoutePath(path).replacingPathExtension("jxl").description == expected)
	}

	@Test
	func `site origins have the browser canonical port`() throws {
		let standard = try SiteOrigin(validating: #URL("https://example.com"))
		let explicit = try SiteOrigin(validating: #URL("https://example.com:443/"))
		#expect(explicit == standard)
		#expect(RoutePath.root.absoluteURL(site: explicit).absoluteString == "https://example.com/")
		#expect(explicit.isSameOrigin(as: #URL("https://example.com:443/file")))
		#expect(!explicit.isSameOrigin(as: #URL("https://example.com:80/file")))
		#expect(try SiteOrigin(validating: #URL("http://example.com:80/")).description == "http://example.com")
		#expect(try SiteOrigin(validating: #URL("https://example.com:65535/")).description == "https://example.com:65535")
		#expect(try SiteOrigin(validating: #URL("https://example.com:/")).description == "https://example.com")

		for url in [#URL("https://example.com:65536/"), #URL("https://example.com:999999999999999999999999/")] {
			#expect(throws: ContentError.self) {
				try SiteOrigin(validating: url)
			}
		}
	}

	@Test
	func `headings within wrapped blocks keep step IDs in their own sections`() {
		let options = MarkdownDocument.Options(blockDirectives: [
			"Box": .init { (content: HTMLFragment, _: MarkdownDocument.Options.BlockDirectiveRenderer.Context) in
				content
			},
			"Steps": .init { (content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) in
				HTMLFragment(rawValue: "<section data-heading=\"\(context.heading?.id.rawValue ?? "none")\">\(content)</section>")
			},
		])
		let markdown = """
		## Outside

		@Box {
		### Inside

		@Steps {
		1. First inside
		}
		}

		@Steps {
		1. First outside
		}

		@Box {
		@Steps {
		1. Still outside
		}
		}

		@Steps {
		1. Repeated outside
		}

		## Next

		@Box {
		@Steps {
		1. First step in the next section
		}
		}

		@Steps {
		1. Repeated in the next section
		}
		"""
		let document = MarkdownDocument(parsing: markdown, options: options)
		#expect(document.problems.isEmpty)
		let headingIDs = document.html.startTags.flatMap(\.attributes).filter { $0.name == "data-heading" }.map(\.value)
		#expect(headingIDs == ["inside", "outside", "none", "none", "next", "none"])
	}

	@Test
	func `raw collapsible markup in an attribute is treated as text`() {
		let options = MarkdownDocument.Options(blockDirectives: ["Details": .init { $0 }])
		for source in [
			#"<p title="Example text: <details>">Text</p>"#,
			#"See <span title="Example text: <summary>">this example</span>."#,
			"<textarea><details>Example</details></textarea>",
			"<details-panel>Example</details-panel>",
		] {
			#expect(MarkdownDocument(parsing: source, options: options).problems.isEmpty)
		}

		for source in ["<details>Example</details>", "See <SUMMARY>Example</SUMMARY>."] {
			#expect(MarkdownDocument(parsing: source, options: options).problems.map(\.line) == [1])
		}
	}

	@Test
	func `a block directive with same line empty braces reports lost content`() {
		let options = MarkdownDocument.Options(blockDirectives: ["Box": .init { $0 }])
		let document = MarkdownDocument(parsing: "Text.\n\n@Box {}", options: options)
		#expect(document.problems.map(\.line) == [3])
		#expect(document.problems.first?.reason.contains("has no content") == true)

		let titled = MarkdownDocument.Options(blockDirectives: ["Box": .init { (_: TitleArguments, content) in content }])
		let empty = MarkdownDocument(parsing: "@Box(\n\ttitle: \"Hi\"\n) {\n<!-- Later -->\n}", options: titled)
		let withoutBody = MarkdownDocument(parsing: "@Box(\n\ttitle: \"Hi\"\n)", options: titled)
		#expect(empty.problems.first?.reason.contains("has no content") == true)
		#expect(withoutBody.problems.isEmpty)
	}

	@Frontmatter
	struct TitleArguments {
		let title: String
	}

	@Test(arguments: ["\n", "\r\n", "\r"])
	func `rendered Markdown line positions also work with carriage returns`(separator: String) {
		let source = ["Intro.", "", "```sh", "command", "    ```"].joined(separator: separator)
		let document = MarkdownDocument(parsing: source)
		#expect(document.problems.map(\.line) == [3])
		#expect(document.problems.first?.reason.contains("has no closing") == true)

		let closed = ["Intro.", "", "```sh", "command", "```"].joined(separator: separator)
		#expect(MarkdownDocument(parsing: closed).problems.isEmpty)
	}

	@Test(arguments: ["K+Command", "Shift+K+Command", "Command+K+Shift"])
	func `keyboard shortcut modifiers must precede nonmodifier keys`(shortcut: String) {
		let corrected = KeyboardKey.correctedShortcut(shortcut)
		let document = MarkdownDocument(parsing: "Use ++\(shortcut)++.")
		#expect(document.problems.map(\.line) == [1])
		#expect(document.problems.first?.reason.contains("`\(corrected)`") == true)
		#expect(MarkdownDocument(parsing: "Use ++\(corrected)++.").problems.isEmpty)
	}

	@Test
	func `only HTML comments are removed from raw markup`() {
		let source = #"""
		<!-- Editor note -->
		<p title="Keep <!-- this --> text">Example</p>

		<textarea><!-- This text is visible. --></textarea>

		Keep this <!--́ inline comment --> and this.
		"""#
		let document = MarkdownDocument(parsing: source)
		let html = document.html.rawValue
		#expect(document.problems.isEmpty)
		#expect(!html.contains("Editor note"))
		#expect(html.contains(#"<p title="Keep <!-- this --> text">Example</p>"#))
		#expect(html.contains("<textarea><!-- This text is visible. --></textarea>"))
		#expect(html.contains("Keep this  and this."))
	}

	@Test
	func `plain Markdown preserves the title of a rewritten link`() throws {
		let document = Document(parsing: "[Example](/guide \"A useful guide\")")
		var rewriter = PlainMarkdownRewriter(linkDestination: { "https://example.com" + $0 }) { Array($0.blockChildren) }
		let rewritten = rewriter.visit(document)
		let link = try #require(rewritten?.descendants(of: Markdown.Link.self).first)
		#expect(link.destination == "https://example.com/guide")
		#expect(link.title == "A useful guide")
	}
}
