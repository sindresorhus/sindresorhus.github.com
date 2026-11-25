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
			let path = attribute.rawValue.unicodeScalars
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
		var remaining = rawValue[...]
		var templates = [String.Index]()

		while let match = remaining.firstMatch(of: Self.markupTag) {
			remaining = remaining[match.range.upperBound...]

			if match.templateEnd != nil {
				_ = templates.popLast()
			}

			guard let tagName = match.name else {
				continue
			}

			let name = tagName.lowercased()
			tags.append(StartTag(name: name, enclosingTemplate: templates.last, source: match.0[tagName.endIndex...]))

			if name == "template" {
				templates.append(tagName.startIndex)
			} else if ["script", "style", "textarea", "title"].contains(name) {
				remaining = Self.afterRawTextElement(named: name, in: remaining)
			}
		}

		return tags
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
	A comment, a template end tag, or a start tag, keeping a `>` inside a quoted attribute value within the tag.
	*/
	nonisolated(unsafe) private static let markupTag = /(?s)<!--.*?-->|<\/(?<templateEnd>(?i:template))[\t\n\f\r ]*>|<(?<name>[a-zA-Z][a-zA-Z0-9:-]*)(?=[\s\/>])(?:[^>"']|"[^"]*"|'[^']*')*>/
	nonisolated(unsafe) private static let rawTextEndTag = /<\/([a-zA-Z]+)[\t\n\f\r ]*>/

	struct StartTag {
		let name: String
		let enclosingTemplate: String.Index?
		fileprivate let source: Substring

		/**
		The valued attributes, in source order. Match whole values so quoted text cannot look like another attribute.
		*/
		var attributes: some Sequence<Attribute> {
			source.matches(of: Self.attribute).lazy.compactMap { match in
				(match.3 ?? match.4 ?? match.5).map { Attribute(name: match.1.lowercased(), rawValue: $0, sourceValue: match.2) }
			}
		}

		nonisolated(unsafe) private static let attribute = /\s+([^\s"'<>\/=]+)\s*=\s*("([^"]*)"|'([^']*)'|([^\s"'<>`=]+))/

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
