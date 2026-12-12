import Markdown

/**
Rewrites Markdown with the syntax of the site as plain CommonMark, for readers that get the Markdown instead of the page, like AI assistants that read `llms-full.txt`.

- A keyboard shortcut, like `++Command+K++`, is its keys, `Command+K`.
- A heading has no custom ID (`{#id}`).
- HTML comments, like heading directives (`<!-- @faq.keywords … -->`), are removed, also in text.
- An HTML block with a `<style>` is removed, as it is a drawing for the page, and its CSS says nothing to a reader.
- An inline note, like `^[Spotlight](note: "The search of macOS.")`, is its text with the note in parentheses.
- The text of other inline attributes, like a platform badge, is in parentheses, as the page shows it apart from the text around it.
- A `: ` line of a list item (``ListLineMarker``) joins the line before it with a colon, like `- Get Active Browser Tab: Gets the URL of the tab`, and a `:: ` line is a paragraph of its own in the item.
- A block directive is the blocks that `blockDirective` gives for it, which are rewritten too, so a directive can contain another one.

```swift
var rewriter = PlainMarkdownRewriter { directive in
	Array(directive.blockChildren)
}

let markdown = rewriter.visit(document)?.format()
```
*/
public struct PlainMarkdownRewriter: MarkupRewriter {
	private let blockDirective: (BlockDirective) -> [any BlockMarkup]
	private let linkDestination: ((String) -> String)?
	private let linkTags: [String: MarkdownDocument.LinkTag]
	private var changeCount = 0

	/**
	Whether the rewriter changed anything since it was created, so a block without the syntax of the site can keep its source.
	*/
	public var didChange: Bool {
		changeCount > 0
	}

	/**
	- Parameter linkDestination: Resolves parsed link and image destinations, without interpreting text that only looks like a link.
	- Parameter linkTags: The tag by the scheme of an autolink (``MarkdownDocument/Options/linkTags``), so a tag, like `<guide:find-screenshots-mac>`, is a link with the name of its tag, like `[Guide: Find Screenshots on Mac](guide:find-screenshots-mac)`.
	- Parameter blockDirective: The blocks of a block directive, like a heading with the title and the content of the directive.
	*/
	public init(
		linkDestination: ((String) -> String)? = nil,
		linkTags: [String: MarkdownDocument.LinkTag] = [:],
		blockDirective: @escaping (BlockDirective) -> [any BlockMarkup]
	) {
		self.blockDirective = blockDirective
		self.linkDestination = linkDestination
		self.linkTags = linkTags
	}

	/**
	Rewrites the children, and replaces block directives and inline attributes, which can be several blocks or inline elements. A node is only built again when a child changed, as most of a document has none of the syntax of the site.
	*/
	public mutating func defaultVisit(_ markup: any Markup) -> (any Markup)? {
		let previousChangeCount = changeCount
		let children = markup.children.flatMap { rewritten($0) }

		guard changeCount != previousChangeCount else {
			return markup
		}

		return markup.withUncheckedChildren(children)
	}

	private mutating func rewritten(_ markup: any Markup) -> [any Markup] {
		switch markup {
		case let directive as BlockDirective:
			changeCount += 1
			return blockDirective(directive).flatMap { rewritten($0) }
		case let attributes as InlineAttributes:
			changeCount += 1
			return inlineMarkup(of: attributes)
		default:
			return visit(markup).map { [$0] } ?? []
		}
	}

	public mutating func visitText(_ text: Markdown.Text) -> (any Markup)? {
		let string = text.plainString

		guard string != text.string else {
			return text
		}

		changeCount += 1
		return Markdown.Text(string)
	}

	public mutating func visitHeading(_ heading: Markdown.Heading) -> (any Markup)? {
		guard let heading = defaultVisit(heading) as? Markdown.Heading else {
			return nil
		}

		let content = Array(heading.inlineChildren)

		guard
			let lastText = content.last as? Markdown.Text,
			lastText.string.removingCustomHeadingID != lastText.string
		else {
			return heading
		}

		changeCount += 1
		return Markdown.Heading(level: heading.level, content.dropLast() + [Markdown.Text(lastText.string.removingCustomHeadingID)])
	}

	/**
	Rewrites a parsed link destination and its children while preserving an unchanged node’s source.
	*/
	public mutating func visitLink(_ link: Markdown.Link) -> (any Markup)? {
		var link = link

		// A tag, like `<guide:find-screenshots-mac>`, is a link with the name of its tag, as its destination is not text for a reader.
		if let tag = link.tag(in: linkTags) {
			changeCount += 1
			link = Markdown.Link(destination: link.destination, [Markdown.Text(tag.name)])
		} else {
			guard let visitedLink = defaultVisit(link) as? Markdown.Link else {
				return nil
			}

			link = visitedLink
		}

		if
			let destination = link.destination,
			let resolved = linkDestination?(destination),
			resolved != destination
		{
			changeCount += 1
			link.destination = resolved
		}

		return link
	}

	/**
	Rewrites a parsed image source with the same resolution rule as a link.
	*/
	public mutating func visitImage(_ image: Markdown.Image) -> (any Markup)? {
		guard var image = defaultVisit(image) as? Markdown.Image else {
			return nil
		}

		if
			let source = image.source,
			let resolved = linkDestination?(source),
			resolved != source
		{
			changeCount += 1
			image.source = resolved
		}

		return image
	}

	public mutating func visitListItem(_ listItem: ListItem) -> (any Markup)? {
		guard let listItem = defaultVisit(listItem) else {
			return nil
		}

		var didSplit = false

		let children = listItem.children.flatMap { child -> [any Markup] in
			guard
				let paragraph = child as? Paragraph,
				let paragraphs = Self.paragraphsWithoutListLineMarkers(paragraph)
			else {
				return [child]
			}

			didSplit = true
			return paragraphs
		}

		guard didSplit else {
			return listItem
		}

		changeCount += 1
		return listItem.withUncheckedChildren(children)
	}

	/**
	The paragraph of a list item without the markers of its lines (``ListLineMarker``): a subtitle joins the line before it with a colon, and a description starts a new paragraph. `nil` for a paragraph without the markers.
	*/
	private static func paragraphsWithoutListLineMarkers(_ paragraph: Paragraph) -> [Paragraph]? {
		var paragraphs: [[any InlineMarkup]] = [[]]
		var lineBreak: (any InlineMarkup)?
		var didChange = false

		for child in paragraph.inlineChildren {
			if child is SoftBreak || child is LineBreak {
				lineBreak = child
				continue
			}

			if
				lineBreak != nil,
				let text = child as? Markdown.Text,
				let (marker, rest) = ListLineMarker.split(text.string)
			{
				didChange = true

				switch marker {
				case .subtitle:
					paragraphs[paragraphs.count - 1].append(Markdown.Text(": \(rest)"))
				case .description:
					paragraphs.append([Markdown.Text(String(rest))])
				}
			} else {
				if let lineBreak {
					paragraphs[paragraphs.count - 1].append(lineBreak)
				}

				paragraphs[paragraphs.count - 1].append(child)
			}

			lineBreak = nil
		}

		return didChange ? paragraphs.map { Paragraph($0) } : nil
	}

	/**
	An alert with a title, like `> [!NOTE] Update, October 2026`, with the title in bold in a paragraph of its own, as GitHub and CommonMark read the marker, the title, and the text below them as one paragraph.
	*/
	public mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> (any Markup)? {
		guard
			let paragraph = blockQuote.child(at: 0) as? Paragraph,
			paragraph.childCount == 1 || paragraph.child(at: 1) is SoftBreak || paragraph.child(at: 1) is LineBreak,
			let text = paragraph.child(at: 0) as? Markdown.Text,
			let match = text.string.wholeMatch(of: HTMLRenderer.titledAlertMarker)
		else {
			return defaultVisit(blockQuote)
		}

		changeCount += 1

		// Without the marker and the line break after it.
		let rest = Array(paragraph.inlineChildren.dropFirst(2))
		var blocks: [any BlockMarkup] = [
			Paragraph(Markdown.Text(String(match.marker))),
			Paragraph(Strong(Markdown.Text(String(match.title))))
		]

		if !rest.isEmpty {
			blocks.append(Paragraph(rest))
		}

		blocks += blockQuote.blockChildren.dropFirst()

		return defaultVisit(BlockQuote(blocks))
	}

	/**
	The HTML without its comments, or nothing for a drawing: an HTML block with a `<style>`.
	*/
	public mutating func visitHTMLBlock(_ html: HTMLBlock) -> (any Markup)? {
		let rawHTML = html.rawHTML.removingHTMLComments

		guard !HTMLFragment(rawValue: rawHTML).startTags.contains(where: { $0.name == "style" }) else {
			changeCount += 1
			return nil
		}

		guard rawHTML != html.rawHTML else {
			return html
		}

		changeCount += 1
		return rawHTML.allSatisfy(\.isWhitespace) ? nil : HTMLBlock(rawHTML)
	}

	public mutating func visitInlineHTML(_ html: InlineHTML) -> (any Markup)? {
		let rawHTML = html.rawHTML.removingHTMLComments

		guard rawHTML != html.rawHTML else {
			return html
		}

		changeCount += 1
		return rawHTML.isEmpty ? nil : InlineHTML(rawHTML)
	}

	/**
	The text of an inline note with the note in parentheses, or the text of other attributes in parentheses. Limitation: only the paragraphs of a note are kept, as a note is short text in a popover.
	*/
	private mutating func inlineMarkup(of attributes: InlineAttributes) -> [any Markup] {
		let text = attributes.children.flatMap { rewritten($0) }

		// Invalid attributes are a problem of the renderer, which fails the build.
		guard case .note(let note)? = try? attributes.parsed else {
			return [Markdown.Text("(")] + text + [Markdown.Text(")")]
		}

		// The note is Markdown, and can have several paragraphs.
		let noteParagraphs = Document(parsing: note).children
			.compactMap { $0 as? Paragraph }
			.compactMap { visit($0) }
			.map { Array($0.children) }

		let separator: [any Markup] = [Markdown.Text(" ")]
		return text + [Markdown.Text(" (")] + Array(noteParagraphs.joined(separator: separator)) + [Markdown.Text(")")]
	}
}
