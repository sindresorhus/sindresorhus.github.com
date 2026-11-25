import Foundation
import Testing
@testable import SiteKit

struct MarkdownRoundTwoTests {
	@Test
	func `raw HTML links resolve for all attribute quote forms without interpreting title text`() {
		let source = #"""
		<img SRC = 'one.png' alt='First example'>
		<img src=two.png alt='Second example'>
		<a title='Example text href="not-a-link.png"' href="three.png">Open the third file</a>
		"""#
		let options = MarkdownDocument.Options(resolveLink: { "/bundle/\($0)" })
		let document = MarkdownDocument(parsing: source, options: options)
		let html = document.html.rawValue

		#expect(document.links.map(\.destination) == ["/bundle/one.png", "/bundle/two.png", "/bundle/three.png"])
		#expect(html.contains(#"SRC = "/bundle/one.png""#))
		#expect(html.contains(#"src="/bundle/two.png""#))
		#expect(html.contains(#"title='Example text href="not-a-link.png"' href="/bundle/three.png""#))
	}

	@Test
	func `literal tag examples inside raw text elements do not contribute links or IDs`() {
		let source = #"""
		<script SRC="/module.js">const html = '<a href="/fake">';</script>
		<style>label::after { content: '<a href="/fake">'; }</style>
		<textarea><img src="/not-an-image" id="not-an-id"></TEXTAREA>
		<title><img src="/not-a-title-image"></title>
		<img src="/actual.png" id="actual">
		"""#
		let tags = Array(HTMLFragment(rawValue: source).startTags)

		#expect(tags.map(\.name) == ["script", "style", "textarea", "title", "img"])
		#expect(tags.flatMap(\.attributes).map(\.value) == ["/module.js", "/actual.png", "actual"])
	}

	@Test
	func `a fence run followed by text does not close a code block`() {
		let document = MarkdownDocument(parsing: "Text.\n\n```text\nfirst line\n``` stray text")

		#expect(document.problems.map(\.line) == [3])
		#expect(document.problems.first?.reason.contains("has no closing") == true)
	}

	@Test
	func `closing fence indentation is relative to its container`() {
		let unclosed = MarkdownDocument(parsing: "Text.\n\n```text\nfirst line\n    ```")
		let closed = MarkdownDocument(parsing: "1. Item\n\n   ```text\n   first line\n      ```")

		#expect(unclosed.problems.map(\.line) == [3])
		#expect(closed.problems.isEmpty)
	}

	@Test
	func `a heading ID must be entirely in its final text node`() {
		let document = MarkdownDocument(parsing: "## Write `{#`example}\n\n## Install `foo` {#installation}")

		#expect(document.headings.map(\.text) == ["Write {#example}", "Install foo"])
		#expect(document.headings.map(\.hasCustomID) == [false, true])
		#expect(document.headings.last?.id == ElementID("installation"))
	}
}
