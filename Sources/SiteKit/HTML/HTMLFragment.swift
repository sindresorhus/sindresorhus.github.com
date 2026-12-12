import Elementary

/**
HTML that the build rendered or escaped, like the HTML of Markdown or of a block directive, so a plain text and HTML are different types, and a text cannot go into a page as HTML by mistake.

In string interpolation, it is its HTML (``description``), so the HTML of a theme can contain it.
*/
public struct HTMLFragment: HTML, Sendable, Hashable, CustomStringConvertible {
	public let rawValue: String

	/**
	HTML that is already a string, like the output of the Markdown renderer.
	*/
	public init(rawValue: String) {
		self.rawValue = rawValue
	}

	/**
	The text, escaped.
	*/
	public init(text: some StringProtocol) {
		self.rawValue = String(text).escapedForHTML
	}

	/**
	No HTML, like a block directive that shows nothing.
	*/
	public static var empty: Self {
		Self(rawValue: "")
	}

	public var description: String {
		rawValue
	}

	public var body: HTMLRaw {
		HTMLRaw(rawValue)
	}
}

extension HTMLFragment {
	/**
	Makes root-relative `href` and `src` values absolute without changing the attribute quoting or escapes. A value that starts with two slashes names another host.
	*/
	public func resolvingRootRelativeLinks(site: SiteOrigin) -> Self {
		replacingLinkAttributes { attribute in
			let path = attribute.value.unicodeScalars
			guard
				path.first == "/",
				path.dropFirst().first != "/"
			else {
				return nil
			}

			let quoted = attribute.sourceValue
			return quoted[..<attribute.rawValue.startIndex] + site.description + attribute.rawValue + quoted[attribute.rawValue.endIndex...]
		}
	}

	/**
	The decoded destinations of anchor elements, in document order.
	*/
	public var anchorLinks: some Sequence<String> {
		startTags.lazy
			.filter { $0.name == "a" }
			.compactMap { $0.attributes.first { $0.name == "href" }?.value }
	}

	/**
	The actual link attributes, ignoring text that merely looks like an attribute.
	*/
	var linkAttributes: some Sequence<StartTag.Attribute> {
		startTags.lazy.flatMap { tag in
			tag.attributes.filter { $0.name == "href" || $0.name == "src" }
		}
	}

	/**
	Replaces the source value of each link attribute, including its quoting. A `nil` result keeps the original markup.
	*/
	func replacingLinkAttributes(_ replacement: (StartTag.Attribute) -> String?) -> Self {
		var result = ""
		var position = rawValue.startIndex

		for attribute in linkAttributes {
			guard let value = replacement(attribute) else {
				continue
			}

			result += rawValue[position..<attribute.sourceValue.startIndex]
			result += value
			position = attribute.sourceValue.endIndex
		}

		return Self(rawValue: result + rawValue[position...])
	}

	/**
	The start tags of rendered HTML, with the innermost template for each tag. Comments are skipped, and escaped text, such as a code sample, is not markup.
	*/
	var startTags: some Sequence<StartTag> {
		var tags = [StartTag]()
		forEachMarkupTag(startTag: { tags.append($0) }, comment: { _ in })
		return tags
	}

	/**
	The comments in the actual markup, preserving comment-like text in attributes and raw text elements.
	*/
	var comments: [Substring] {
		guard rawValue.unicodeScalars.firstRange(of: "<!--".unicodeScalars) != nil else {
			return []
		}

		var comments = [Substring]()
		forEachMarkupTag(startTag: { _ in }, comment: { comments.append($0) })
		return comments
	}

	/**
	The markup without the given comment slices, which refer to the original markup.
	*/
	func removingComments(_ comments: [Substring]) -> String {
		guard !comments.isEmpty else {
			return rawValue
		}

		let scalars = rawValue.unicodeScalars
		var result = ""
		var position = scalars.startIndex

		for comment in comments {
			result.unicodeScalars.append(contentsOf: scalars[position..<comment.startIndex])
			position = comment.endIndex
		}

		result.unicodeScalars.append(contentsOf: scalars[position...])
		return result
	}

	/**
	Visits the start tags and comments in source order, skipping the contents of raw text elements.
	*/
	private func forEachMarkupTag(startTag: (StartTag) -> Void, comment: (Substring) -> Void) {
		var remaining = rawValue[...]
		var templates = [String.Index]()

		while let match = remaining.firstMatch(of: Self.markupTag) {
			remaining = remaining[match.range.upperBound...]

			if match.templateEnd != nil {
				_ = templates.popLast()
			}

			if let markup = match.comment {
				comment(markup)
			}

			guard let tagName = match.name else {
				continue
			}

			let name = tagName.lowercased()
			startTag(StartTag(
				name: name,
				enclosingTemplate: templates.last,
				startIndex: match.range.lowerBound,
				source: match.0[tagName.endIndex...]
			))

			if name == "template" {
				templates.append(tagName.startIndex)
			} else if ["script", "style", "textarea", "title", "iframe", "xmp", "noembed", "noframes"].contains(name) {
				remaining = Self.afterRawTextElement(named: name, in: remaining)
			}
		}
	}

	/**
	Skips the text of an element until its own end tag. Tag-like text within it has no attributes in the document.
	*/
	private static func afterRawTextElement(named name: String, in text: Substring) -> Substring {
		var remaining = text

		while let closing = remaining.firstMatch(of: rawTextEndTag) {
			remaining = remaining[closing.range.upperBound...]

			if closing.1.lowercased() == name {
				return remaining
			}
		}

		return remaining[remaining.endIndex...]
	}

	/**
	A comment like `<!-- Draft -->`, a template end tag, or a start tag. A `>` inside a quoted attribute value stays within the tag.
	*/
	nonisolated(unsafe) private static let markupTag = /(?s)(?<comment><!--.*?(?:-->|\z))|<\/(?<templateEnd>(?i:template))[\t\n\f\r ]*>|<(?<name>[a-zA-Z][a-zA-Z0-9:-]*)(?=[\t\n\f\r \/>])(?:[^>"']|"[^"]*"|'[^']*')*>/.matchingSemantics(.unicodeScalar)
	nonisolated(unsafe) private static let rawTextEndTag = /<\/([a-zA-Z]+)[\t\n\f\r ]*>/.matchingSemantics(.unicodeScalar)

	struct StartTag {
		let name: String
		let enclosingTemplate: String.Index?
		let startIndex: String.Index
		fileprivate let source: Substring

		/**
		The effective valued attributes, in source order. Match whole values so quoted text cannot look like another attribute.
		*/
		var attributes: some Sequence<Attribute> {
			var names = Set<String>()
			return source.matches(of: Self.attribute).compactMap { match in
				let name = match.1.lowercased()

				// The browser keeps only the first occurrence, even if that one has no value.
				guard names.insert(name).inserted, let sourceValue = match.2 else {
					return nil
				}

				return (match.3 ?? match.4 ?? match.5).map { Attribute(name: name, rawValue: $0, sourceValue: sourceValue) }
			}
		}

		// HTML uses ASCII whitespace and a quote ends a value even when a combining mark follows it.
		nonisolated(unsafe) private static let attribute = /[\t\n\f\r ]+([^\t\n\f\r "'<>\/=]+)(?:[\t\n\f\r ]*=[\t\n\f\r ]*("([^"]*)"|'([^']*)'|([^\t\n\f\r "'<>`=]+)))?/.matchingSemantics(.unicodeScalar)

		struct Attribute {
			let name: String
			let rawValue: Substring
			let sourceValue: Substring

			/**
			The value with the renderer's HTML escapes decoded.
			*/
			var value: String {
				String(rawValue).decodingHTMLEscapes
			}
		}
	}
}

extension HTML {
	/**
	The HTML of the component as a fragment, like a card that a block directive renders.

	```swift
	div {
		content
	}
	.renderFragment()
	```
	*/
	public func renderFragment() -> HTMLFragment {
		HTMLFragment(rawValue: render())
	}
}
