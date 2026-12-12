/**
A GitHub alert kind, like `> [!NOTE]`.
*/
public enum MarkdownAlert: String, CaseIterable, Sendable {
	case note
	case tip
	case important
	case warning
	case caution

	/**
	The label, like “Note”, in sentence case like the titles that the content gives a box, like “Tips”, and like GitHub shows it.
	*/
	var title: String {
		rawValue.prefix(1).uppercased() + rawValue.dropFirst()
	}

	/**
	The name in the marker, like `NOTE` in `> [!NOTE]`.
	*/
	var markerName: String {
		rawValue.uppercased()
	}

	/**
	The shapes of the Tabler icon of the kind, copied from Tabler, like the other icons of the site: `info-circle`, `bulb`, `message-report`, `alert-triangle`, and `alert-octagon`.
	*/
	var iconShapes: String {
		switch self {
		case .note:
			#"<path d="M3 12a9 9 0 1 0 18 0a9 9 0 0 0 -18 0"/><path d="M12 9h.01"/><path d="M11 12h1v4h1"/>"#
		case .tip:
			#"<path d="M3 12h1m8 -9v1m8 8h1m-15.4 -6.4l.7 .7m12.1 -.7l-.7 .7"/><path d="M9 16a5 5 0 1 1 6 0a3.5 3.5 0 0 0 -1 3a2 2 0 0 1 -4 0a3.5 3.5 0 0 0 -1 -3"/><path d="M9.7 17l4.6 0"/>"#
		case .important:
			#"<path d="M18 4a3 3 0 0 1 3 3v8a3 3 0 0 1 -3 3h-5l-5 3v-3h-2a3 3 0 0 1 -3 -3v-8a3 3 0 0 1 3 -3h12z"/><path d="M12 8v3"/><path d="M12 14v.01"/>"#
		case .warning:
			#"<path d="M12 9v4"/><path d="M10.363 3.591l-8.106 13.534a1.914 1.914 0 0 0 1.636 2.871h16.214a1.914 1.914 0 0 0 1.636 -2.87l-8.106 -13.536a1.914 1.914 0 0 0 -3.274 0z"/><path d="M12 16h.01"/>"#
		case .caution:
			#"<path d="M12.802 2.165l5.575 2.389c.48 .206 .863 .589 1.07 1.07l2.388 5.574c.22 .512 .22 1.092 0 1.604l-2.389 5.575c-.206 .48 -.589 .863 -1.07 1.07l-5.574 2.388c-.512 .22 -1.092 .22 -1.604 0l-5.575 -2.389a2.036 2.036 0 0 1 -1.07 -1.07l-2.388 -5.574a2.036 2.036 0 0 1 0 -1.604l2.389 -5.575c.206 -.48 .589 -.863 1.07 -1.07l5.574 -2.388a2.036 2.036 0 0 1 1.604 0z"/><path d="M12 8v4"/><path d="M12 16h.01"/>"#
		}
	}
}

/**
A part of the HTML that the renderer creates for a Markdown extension. A ``MarkdownTheme`` gives each part its classes.
*/
public enum MarkdownElement: Hashable, Sendable {
	/**
	The container of a GitHub alert.
	*/
	case alert(MarkdownAlert)

	case alertTitle
	case alertIcon

	/**
	The numbered button of a footnote reference, which shows the footnote in a popover.
	*/
	case footnoteReference

	/**
	The popover with a footnote.
	*/
	case footnotePopover

	/**
	The button of the text of an inline note, like `^[Spotlight](note: "The search of macOS.")`, that shows the note in a popover, when ``MarkdownDocument/Options/inlineNote`` does not render the text.
	*/
	case inlineNote

	/**
	The popover with an inline note.
	*/
	case inlineNotePopover

	/**
	The `+` between the keys of a keyboard shortcut.
	*/
	case keySeparator

	/**
	The `<kbd>` of a modifier key, like `Command`, so the style can show its glyph, like `⌘`, as the menus of macOS show only the glyphs.
	*/
	case modifierKey(KeyboardKey.Modifier)

	/**
	The `<kbd>` of another key that has a glyph, like `Return`, so the style can show the glyph, like `↩`, before the name.
	*/
	case keyWithGlyph(KeyboardKey.KeyWithGlyph)

	/**
	The `<kbd>` of the Delete key, which is written as its glyph, `⌫`, so the style can show its name after the glyph.
	*/
	case deleteKey

	/**
	The `<kbd>` around the keys of a shortcut of more than one key, which is a key combination in HTML, so the shortcut can be kept on one line.
	*/
	case keyboardShortcut

	/**
	A keyboard shortcut and the punctuation right before and after it, like the comma in “Press Control+C, or close the window” and the parentheses in “copy (Command+C)”, or the rest of a word, like in “Command-click”, which stay on one line, so the next line does not start with the comma, and no line ends with the opening parenthesis.
	*/
	case keyboardShortcutWithPunctuation

	/**
	An item of a menu path in typographic quotes, like “General ›” in “System Settings › General › Date & Time”, with the arrow after it, so a line breaks only after an arrow, not inside the name of an item.
	*/
	case menuPathItem

	/**
	The `›` between the items of a menu path.
	*/
	case menuPathSeparator

	/**
	A word with a hyphen between two letters or digits in a heading or a title, like “To-Do”, “built-in”, or “20-20-20” (``MarkdownTheme/headingTextHTML(_:)``), which stays on one line, as a browser can break a line after the hyphen, like “To-” and “Do”, and a balanced heading often does. The text keeps the plain hyphen, so a copy and a search of it do not change. Limitation: a word that is wider than the column, like “Micro-Benchmark” in a large title on a screen of 320 px, goes a little into the space at the side of the text. In prose, only a word that ends with “-click”, like “double-click”, and a range of numbers, like “14:00–15:30”, stay on one line (``MarkdownTheme/textHTML(_:)``).
	*/
	case hyphenatedWord

	/**
	Inline code of 24 characters or less, like `back-link-1x2y3z4` or `hdiutil attach` (``MarkdownTheme/inlineCodeHTML(_:)``), which stays on one line, as in code, a hyphen or a space is part of the code, so a break there reads as two pieces, and a hyphen at the end of a line looks like a hyphenation. Limitation: in a narrow table on a screen of 320 px, the code can make the table scroll.
	*/
	case shortCode

	/**
	A dot of the color before inline code that is only a hex color, like `#ff69b4` (``MarkdownTheme/inlineCodeHTML(_:)``), like GitHub shows it, so a reader sees which color it is. It is an SVG, which adds no text, so a copied color does not change.
	*/
	case colorSwatch

	/**
	The icon of a link (``MarkdownDocument/Options/linkIcon``) and the first word of its text, which stay on one line, as a browser can break a line after an image, like an icon at the end of a line and the name of the app on the next line. The element is also around a link with an icon and the opening parenthesis or quote right before it, like “(”, as a browser can break a line before an image, so the parenthesis would be alone at the end of a line. The text of that link can still wrap.
	*/
	case linkIcon

	/**
	The space between a word and a link with an icon after it, which is wider than other spaces, so the icon does not touch the word.
	*/
	case linkIconSpace

	/**
	A link that is a small tag, like “Guide” for `<guide:find-screenshots-mac>` after a feature (``MarkdownDocument/Options/linkTags``).
	*/
	case linkTag

	/**
	The container of a table, which scrolls a table that is wider than the content. It has keyboard focus and a label, so keyboard and screen reader users can scroll it too.
	*/
	case tableContainer

	/**
	The group of collapsible sections, like the questions of a FAQ.
	*/
	case collapsibleSections

	/**
	A collapsible section (`<details>`).
	*/
	case collapsibleSection

	case collapsibleSummary
	case collapsibleTitle
	case collapsibleChevron
	case collapsibleContent

	/**
	The link after the collapsible sections, like to more questions.
	*/
	case collapsibleMoreLink

	/**
	A heading with a link to itself.
	*/
	case anchoredHeading

	/**
	A collapsible section with a link to itself: the link, and then the section. The link is outside the section, as a closed section only shows its summary, and a summary cannot have links, as it is a button. For the same reason, the links of the heading are only their text.
	*/
	case anchoredSection

	/**
	The link to a heading, which copies its URL.
	*/
	case headingAnchor

	/**
	A `: ` line in a list item.
	*/
	case listSubtitle

	/**
	A `:: ` line in a list item.
	*/
	case listDescription

	/**
	A bulleted list where each item starts with inline code and has a `:: ` line, like the commands of an app, which is a reference: “`plash:reload`” and “Reload the current website.” below it. It has the `list` role, as it can have no bullets.
	*/
	case commandList

	/**
	A list where two or more items have a `:: ` line, like the features of an app, whose items have more space between them, so each item and its description read as one unit. A list with only one such line, like a note below its last item, is a plain list.
	*/
	case describedList

	/**
	A paragraph that only has bold text and does not end with a period, like `**Highlights**` or a bold question above its answer, which works as a label for the text below it. A whole bold sentence is text.
	*/
	case boldLabel

	/**
	A paragraph that ends with a colon, like “Apple’s instructions:”, which introduces the block below it, like steps or code. Also in a loose list item, like “Run this command:” above the code of a step.
	*/
	case leadIn

	/**
	A paragraph that only has italic text, like `*Requires macOS 26 or later*`, which is a side note to the text around it.
	*/
	case sideNote

	/**
	A paragraph right below a block quote that starts with a dash, like “— Darius Foroux”, which is the source of the quote.
	*/
	case quoteSource

	/**
	The `<section>` of a heading that starts a group and the blocks below it (``MarkdownDocument/Options/groupedHeadingIDs``), like a group of a long list of features, so its title can stay at the top of the screen while the group scrolls, and stops at the end of the group.
	*/
	case headingGroup
}

/**
The marker at the start of a line of a list item after its first line: `: ` for a subtitle and `:: ` for a description. The page shows the line as ``MarkdownElement/listSubtitle`` or ``MarkdownElement/listDescription`` (``HTMLRenderer``), and the Markdown copies as plain CommonMark (``PlainMarkdownRewriter``), as the markers are only syntax of the site.
*/
enum ListLineMarker: String, CaseIterable {
	// The description first, as its marker starts with the marker of a subtitle.
	case description = ":: "
	case subtitle = ": "

	/**
	The marker at the start of the text, and the text after it. `nil` for text without a marker.
	*/
	static func split(_ text: String) -> (marker: Self, text: Substring)? {
		allCases.first { text.hasPrefix($0.rawValue) }.map { (marker: $0, text: text.dropFirst($0.rawValue.count)) }
	}

	/**
	The element that the page shows the line as.
	*/
	var element: MarkdownElement {
		switch self {
		case .description:
			.listDescription
		case .subtitle:
			.listSubtitle
		}
	}
}

/**
The classes of the HTML that the renderer creates for the Markdown extensions.

The classes are only for styles. Scripts find the elements by their `data-` attributes, which the theme does not change, like `data-copy-link` on the link to a section (``MarkdownDocument/Options/addsHeadingAnchors``): the script copies its URL, and sets `data-state` on it. The popovers of footnotes, and of inline notes without ``MarkdownDocument/Options/inlineNote``, use `popovertarget`, so they need no script.

```swift
let theme = MarkdownTheme { element in
	element == .keySeparator ? "kbd-sep" : MarkdownTheme.default.classes(for: element)
}
```
*/
public struct MarkdownTheme: Sendable {
	private let classes: @Sendable (MarkdownElement) -> String

	public init(classes: @escaping @Sendable (MarkdownElement) -> String) {
		self.classes = classes
	}

	public func classes(for element: MarkdownElement) -> String {
		classes(element)
	}

	/**
	Classes from the names of the elements, like `key-separator` for ``MarkdownElement/keySeparator``, `alert alert-note` for a note alert, `modifier-key-command` for the Command key, and `key-with-glyph-return` for the Return key.
	*/
	public static let `default` = Self { element in
		switch element {
		case .alert(let kind):
			"alert alert-\(kind.rawValue)"
		case .modifierKey(let modifier):
			"modifier-key-\(modifier.rawValue.lowercased())"
		case .keyWithGlyph(let key):
			"key-with-glyph-\(key.rawValue.lowercased())"
		default:
			String(describing: element).kebabCased
		}
	}
}

// The markup is written as HTML, like in ``HTMLRenderer``, as rendering each element with Elementary is slow, and Elementary writes an SVG path as `<path … />`.
extension MarkdownTheme {
	/**
	A collapsible section (`<details>`) with the look of the collapsible sections, like for a `@Details` directive.

	- Parameter title: The HTML of the summary.
	*/
	public func collapsibleSection(title: HTMLFragment, content: HTMLFragment) -> HTMLFragment {
		collapsibleSection(
			id: nil,
			name: nil,
			headingLevel: nil,
			title: title,
			content: content
		)
	}

	/**
	A collapsible section (`<details>`).

	- Parameter headingLevel: The level of the heading that is the title in the summary, like `.h3` for a question of a FAQ. The heading is like the headings of the document (``HTMLRenderer/visitHeading(_:)``). Without it, the title is a `span`.
	*/
	func collapsibleSection(
		id: ElementID?,
		name: String?,
		headingLevel: HeadingLevel?,
		title: HTMLFragment,
		content: HTMLFragment
	) -> HTMLFragment {
		let idAttribute = id.map { #" id="\#($0.rawValue.escapedForHTML)""# } ?? ""
		let nameAttribute = name.map { #" name="\#($0.escapedForHTML)""# } ?? ""
		let titleTag = headingLevel.map { "h\($0.rawValue)" } ?? "span"
		return HTMLFragment(rawValue: #"<details\#(idAttribute)\#(nameAttribute)\#(classAttribute(.collapsibleSection))><summary\#(classAttribute(.collapsibleSummary))><\#(titleTag)\#(classAttribute(.collapsibleTitle))>\#(title)</\#(titleTag)><span\#(classAttribute(.collapsibleChevron)) aria-hidden="true"></span></summary><div\#(classAttribute(.collapsibleContent))>\#(content)</div></details>"#)
	}

	/**
	The link after the collapsible sections, like to more questions.
	*/
	func collapsibleMoreLink(_ link: MarkdownDocument.CollapsibleSections.MoreLink) -> HTMLFragment {
		HTMLFragment(rawValue: #"<a href="\#(link.destination.description.escapedForHTML)"\#(classAttribute(.collapsibleMoreLink))>\#(link.title.escapedForHTML)</a>"#)
	}

	/**
	The numbered reference to a footnote in the text: a button that opens the popover with the footnote.
	*/
	func footnoteReference(number: Int, popoverID: ElementID) -> HTMLFragment {
		HTMLFragment(rawValue: #"<sup><button type="button" popovertarget="\#(popoverID.rawValue.escapedForHTML)"\#(classAttribute(.footnoteReference)) aria-label="Footnote \#(number)">\#(number)</button></sup>"#)
	}

	/**
	A link that is a small tag, like “Guide” (``MarkdownElement/linkTag``). A name that is not the text, like “Guide: Find Screenshots on Mac”, is its name for screen readers, which starts with the text that the page shows.
	*/
	func linkTag(_ text: String, name: String, destination: String) -> HTMLFragment {
		let label = name == text ? "" : #" aria-label="\#(name.escapedForHTML)""#
		return HTMLFragment(rawValue: #"<a href="\#(destination.escapedForHTML)"\#(classAttribute(.linkTag))\#(label)>\#(text.escapedForHTML)</a>"#)
	}

	/**
	The text of an inline note: a button that opens the popover with the note.
	*/
	func inlineNote(text: HTMLFragment, popoverID: ElementID) -> HTMLFragment {
		HTMLFragment(rawValue: #"<button type="button" popovertarget="\#(popoverID.rawValue.escapedForHTML)"\#(classAttribute(.inlineNote))>\#(text)</button>"#)
	}

	/**
	A popover with a footnote or an inline note, which its reference or text opens.

	The popover gets the focus when it opens, as it is after the text, at the end of the document, so screen readers read it, and Tab goes to its links. Escape gives the focus back to what opened it.
	*/
	func popover(id: ElementID, element: MarkdownElement, content: HTMLFragment) -> HTMLFragment {
		HTMLFragment(rawValue: #"<div popover id="\#(id.rawValue.escapedForHTML)" role="note" tabindex="-1" autofocus\#(classAttribute(element))>\#(content)</div>"#)
	}

	/**
	A box with the look of a GitHub alert, like for a `@Tips` directive.

	- Parameter title: The title, which is the title of the kind by default, like “Note”.
	- Parameter iconShapes: The SVG shapes of the icon, on a grid of 24 by 24, like the price tag of a sale. By default, the icon of the kind.
	*/
	public func alert(
		_ kind: MarkdownAlert,
		title: String? = nil,
		iconShapes: HTMLFragment? = nil,
		content: HTMLFragment
	) -> HTMLFragment {
		HTMLFragment(rawValue: #"<div\#(classAttribute(.alert(kind))) dir="auto"><p\#(classAttribute(.alertTitle)) dir="auto"><svg\#(classAttribute(.alertIcon)) viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">\#(iconShapes?.rawValue ?? kind.iconShapes)</svg>\#((title ?? kind.title).escapedForHTML)</p>\#(content)</div>"#)
	}

	/**
	A keyboard shortcut as one `<kbd>` per key, with a `+` between them that screen readers skip, like GitHub. A shortcut of more than one key is in another `<kbd>`, which HTML defines as a key combination. Keys are not translated, as they are the names on the keyboard. A key with both a glyph and a name, like Command, has the class of its element (``KeyboardKey/element``).

	The outer `<kbd>` has the names of the keys as its tooltip (``Swift/Array/spokenName``), like “Shift+Command+Delete” for `Shift+Command+⌫`, so a reader who does not know a glyph finds its name. It is only an attribute, so it is not in a copy of the text.
	*/
	private func keyboardShortcutHTML(_ keys: [KeyboardKey]) -> String {
		let shortcutAttributes = #" title="\#(keys.spokenName.escapedForHTML)" translate="no""#
		// A single key is not in a key combination, so the key itself is the shortcut.
		let keyAttributes = keys.count > 1 ? "" : shortcutAttributes

		let keysHTML = keys.map { key in
			let classes = key.element.map(classAttribute) ?? ""
			return "<kbd\(classes)\(keyAttributes)>\(key.html)</kbd>"
		}

		guard keys.count > 1 else {
			return keysHTML.joined()
		}

		let combinedKeysHTML = keysHTML.joined(separator: #"<span\#(classAttribute(.keySeparator)) aria-hidden="true">+</span>"#)
		return #"<kbd\#(classAttribute(.keyboardShortcut))\#(shortcutAttributes)>\#(combinedKeysHTML)</kbd>"#
	}

	/**
	A keyboard shortcut, like `Shift+Command+⌫`, with one key cap per key, like `++Shift+Command+⌫++` in Markdown, for a component that shows a shortcut. The keys are not checked, so get the shortcut from content that the build checks.
	*/
	public func keyboardShortcut(_ shortcut: String) -> HTMLFragment {
		keyboardShortcut(KeyboardKey.keys(of: shortcut))
	}

	/**
	A keyboard shortcut as one `<kbd>` per key (``keyboardShortcutHTML(_:)``), with the HTML of each key (``KeyboardKey/html``).

	- Parameter openingPunctuation: The opening punctuation right before the shortcut, like `(`, which stays on the line of the shortcut, like the closing punctuation. A browser can break a line before the inline block of a key or a shortcut, also after a parenthesis.
	- Parameter punctuation: The closing punctuation right after the shortcut, like `,`, or the rest of a word, like `-click`, which stays on the line of the shortcut (``MarkdownElement/keyboardShortcutWithPunctuation``). A browser can break a line after the inline block of a key or a shortcut, also before a comma.
	*/
	func keyboardShortcut(_ keys: [KeyboardKey], openingPunctuation: Substring = "", punctuation: Substring = "") -> HTMLFragment {
		let html = String(openingPunctuation).escapedForHTML + keyboardShortcutHTML(keys) + String(punctuation).escapedForHTML

		guard !(openingPunctuation.isEmpty && punctuation.isEmpty) else {
			return HTMLFragment(rawValue: html)
		}

		return HTMLFragment(rawValue: #"<span\#(classAttribute(.keyboardShortcutWithPunctuation))>\#(html)</span>"#)
	}

	/**
	A menu path in typographic quotes, like “System Settings › General › Date & Time”, with the opening quote and a parenthesis before it, and the closing quote and the punctuation after it, like `”.`, which stay with the first and the last item (``menuPath(_:openingPunctuation:closingPunctuation:)``). A path that is not in one pair of quotes, like `“Remind Me” › “Tomorrow Morning”`, stays text.
	*/
	nonisolated(unsafe) public static let quotedMenuPath = /(?<opening>\(?“)(?<items>[^“”\n]+? › [^“”\n]+?)(?<closing>”[,.;:!?)]*)/

	/**
	A menu path in typographic quotes, like “System Settings › General › Date & Time”, as one inline block per item (``MarkdownElement/menuPathItem``), with the arrow (``MarkdownElement/menuPathSeparator``) at the end of the item before it, after a no-break space. So a line breaks only after an arrow, not inside the name of an item, like “Allow Access When Locked”. The copied text has the no-break spaces.

	- Parameter openingPunctuation: The opening quote, and a parenthesis before it, which are in the first item, as a browser can break a line after the punctuation before an inline block.
	- Parameter closingPunctuation: The closing quote, and the punctuation after it, like `”.`, which are in the last item, as a browser can break a line before the punctuation after an inline block.
	*/
	func menuPath(_ items: [Substring], openingPunctuation: Substring, closingPunctuation: Substring) -> HTMLFragment {
		let separatorHTML = "\u{00A0}\(menuPathSeparator)"
		let html = items.enumerated().map { index, item in
			let before = index == 0 ? String(openingPunctuation).escapedForHTML : ""
			let after = index == items.count - 1 ? String(closingPunctuation).escapedForHTML : separatorHTML
			return #"<span\#(classAttribute(.menuPathItem))>\#(before)\#(String(item).escapedForHTML)\#(after)</span>"#
		}
		.joined(separator: " ")

		return HTMLFragment(rawValue: html)
	}

	/**
	The arrow between the items of a menu path (``MarkdownElement/menuPathSeparator``).
	*/
	var menuPathSeparator: HTMLFragment {
		HTMLFragment(rawValue: "<span\(classAttribute(.menuPathSeparator))>›</span>")
	}

	/**
	A word with a hyphen between two letters or digits, like “To-Do”, “built-in”, “end-of-day”, or “20-20-20”.
	*/
	nonisolated(unsafe) private static let hyphenatedWord = /[\p{L}\p{N}]+(?:-[\p{L}\p{N}]+)+/

	/**
	The HTML of the text of a heading or a title, with each word that has a hyphen between two letters or digits on one line (``MarkdownElement/hyphenatedWord``), like “To-Do” and “20-20-20”. The pages use it for the titles that they show, so the titles and the headings of Markdown wrap the same way.
	*/
	public func headingTextHTML(_ text: some StringProtocol) -> HTMLFragment {
		// The escaped text has the same words, as an entity, like `&amp;`, has no hyphen.
		let html = String(text).escapedForHTML.replacing(Self.hyphenatedWord) { match in
			"<span\(classAttribute(.hyphenatedWord))>\(match.output)</span>"
		}

		return HTMLFragment(rawValue: html)
	}

	/**
	A product and its version, like “macOS 27.3” or “Node.js 22”, or else a short number, of 1 to 3 digits with an optional decimal part, like “30”, “1.5”, or “40,000”, and the space before the word after it. The version is a part of the match, so a version is not also tied to the word after it, like “or” in “macOS 15 or later”.
	*/
	nonisolated(unsafe) private static let numberBeforeWord = /\b(?:macOS|iOS|iPadOS|watchOS|iPhone|Node\.js) [0-9]+(?:\.[0-9]+)*|\b[0-9]{1,3}(?:[.,][0-9]+)? (?=\p{L})/

	/**
	Text in prose that stays on one line (``MarkdownElement/hyphenatedWord``): a word that ends with “-click”, like “double-click”, “right-clicks”, or “Control-clicking”, as “click” alone at the start of a line reads like a plain click, and a range of two numbers with an en dash, like “14:00–15:30”, “0–255”, or “10–20%”, as a range is one value. Other words with a hyphen can break at the hyphen in prose, like in a book.
	*/
	nonisolated(unsafe) private static let unbreakableText = /(?i)\p{L}+-click(?:s|ed|ing)?(?!\p{L})|[0-9]+(?:[.:,][0-9]+)*%?–[0-9]+(?:[.:,][0-9]+)*%?/

	/**
	The HTML of plain text in prose, with a no-break space between a short number and the word after it, like “30 days” and “1.5 seconds”, like in a book, so a line does not end with the number and the next line start with its word, and between a product and its version, like “macOS 27.3”, so a line does not start with the version. A version is not tied to the word after it, so “macOS 15 or later” breaks after “15”. A year, of 4 digits, does not change. A spaced en dash or em dash, like in “fast – and free”, has a no-break space before it, so a line does not start with the dash, which looks like the marker of a list. A “-click” word and a range of numbers stay on one line (``unbreakableText``). The copied text has the no-break spaces. Limitation: a number before a word that is not its unit, like “15 or” in “version 15 or later”, also stays with the word.
	*/
	func textHTML(_ text: some StringProtocol) -> HTMLFragment {
		// A no-break space is not escaped, so it is added before the text is escaped. The escaped text has the same words and ranges, as an entity, like `&amp;`, has no hyphen and no en dash.
		let html = String(text)
			.replacing(Self.numberBeforeWord) { $0.output.withNoBreakSpaces }
			.replacing(" – ", with: "\u{00A0}– ")
			.replacing(" — ", with: "\u{00A0}— ")
			.escapedForHTML
			.replacing(Self.unbreakableText) { "<span\(classAttribute(.hyphenatedWord))>\($0.output)</span>" }

		return HTMLFragment(rawValue: html)
	}

	/**
	Inline code. Code of 24 characters or less stays on one line (``MarkdownElement/shortCode``). Long code, like `com.sindresorhus.Dato.joinedVideoCall` or a path, can break only where a line of code reads well (``Swift/String/codeLineBreakParts``), like a URL in a book, instead of at any letter. `<wbr>` adds no text, so copying is the same. Code is not translated, as a translation would change it. Limitation: short code in a large heading can be wider than a phone, as it does not break, so keep code in headings short.
	*/
	func inlineCodeHTML(_ code: String) -> HTMLFragment {
		guard code.count > 24 else {
			return HTMLFragment(rawValue: #"<code\#(classAttribute(.shortCode)) translate="no">\#(colorSwatchHTML(code))\#(code.escapedForHTML)</code>"#)
		}

		let breakableHTML = code.codeLineBreakParts.map { String($0).escapedForHTML }.joined(separator: "<wbr>")
		return HTMLFragment(rawValue: #"<code translate="no">\#(breakableHTML)</code>"#)
	}

	/**
	A color in hex, like `#ff69b4` or `#f00`.
	*/
	nonisolated(unsafe) private static let hexColor = /\#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})/

	/**
	The dot of the color of code that is only a hex color (``MarkdownElement/colorSwatch``), or nothing. The color is in the `fill` of the SVG, not in a `style` attribute. Its size is also in attributes, for a reader of a feed without the styles of the site. The edge is in the color of the code, so white and black also show.
	*/
	private func colorSwatchHTML(_ code: String) -> String {
		guard code.wholeMatch(of: Self.hexColor) != nil else {
			return ""
		}

		return #"<svg\#(classAttribute(.colorSwatch)) width="12" height="12" viewBox="0 0 10 10" aria-hidden="true"><circle cx="5" cy="5" r="4.5" fill="\#(code)" stroke="currentColor" stroke-opacity="0.25"></circle></svg>"#
	}

	/**
	A link to the section, with a link icon, or a check icon after the script copied the URL (`data-copy-link`). The icons are in the styles, so a page with many headings has no copies of them. Its name has the text of the heading, so each link in a list of the links of the page has its own name.
	*/
	public func headingAnchor(for heading: Heading) -> HTMLFragment {
		HTMLFragment(rawValue: ##"<a href="\##(LinkDestination.fragment(heading.id).description.escapedForHTML)"\##(classAttribute(.headingAnchor)) data-copy-link="" aria-label="\##("Copy link to section: \(heading.text)".escapedForHTML)"></a>"##)
	}

	/**
	The container of a table, which scrolls a table that is wider than the content.

	- Parameter label: The name of the region, for screen readers.
	*/
	func tableContainer(label: String, table: HTMLFragment) -> HTMLFragment {
		HTMLFragment(rawValue: #"<div\#(classAttribute(.tableContainer)) tabindex="0" role="region" aria-label="\#(label.escapedForHTML)">"# + "\n" + table.rawValue + "</div>")
	}

	/**
	The `class` attribute with the classes of the element, with a space before it.
	*/
	func classAttribute(_ element: MarkdownElement) -> String {
		#" class="\#(classes(for: element).escapedForHTML)""#
	}
}

/**
The start of a URL up to the first dot of its host, when the first part of the host has more than 3 characters, like `https://generativelanguage`, but not `https://www`, for ``Swift/String/codeLineBreakParts``. Not a literal in the property, as Swift parses a regex literal each time the code runs.
*/
nonisolated(unsafe) private let longHostStart = /:\/\/[^\/.]{4,}(?=\.)/

/**
The dot and the name of a call, like `.encode(`, for ``Swift/String/codeLineBreakParts``.
*/
nonisolated(unsafe) private let methodCall = /\.\w+\(/

extension String {
	/**
	The parts of code between the places where a line of code can break and still read well, like a URL in a book:

	- Before a dot, but not before the first one, so a short first part, like `com` or `www`, stays with the next part. Also before the first dot of the host of a URL, when the part before it has more than 3 characters, like `https://generativelanguage`, and before the first dot of code with a call, like `new TextEncoder().encode(string)`, which reads as a chain of methods. In code with spaces, only before a call, like `.encode(`, as such code breaks at its spaces, and a property, like the `.env` of `process.env.HOME`, stays with its object.
	- After a slash, but not between two slashes, like in `https://`.
	- Before `?` and `&`, so a parameter of a URL stays with its value.
	- Before the `%` of a percent escape, but not after a number, like in `85%`.
	- Before a capital letter after two lowercase letters, like between the words of `NSShowAppCentricOpenPanel`, but not in `mDNSResponder`, and not in code with a call, which breaks at its dots.

	Limitation: an argument of a call that is wider than its line, like `DataView(array.buffer` in a narrow table, breaks at any letter.

	```swift
	"open?date=friday%20noon".codeLineBreakParts
	//=> ["open", "?date=friday", "%20noon"]
	```
	*/
	public var codeLineBreakParts: [Substring] {
		let hasCall = contains("(")
		let hasSpace = contains(" ")
		let firstHostDot = firstMatch(of: longHostStart)?.range.upperBound
		var parts = [Substring]()
		var partStart = startIndex
		var hasDot = false
		var beforePrevious: Character?
		var previous: Character?

		for index in indices {
			let character = self[index]
			let isAfterSlash = previous == "/" && character != "/"

			let startsPart = switch character {
			// Keep an ellipsis or spread operator together, also before a call.
			case "." where previous != ".":
				if hasSpace {
					index == firstHostDot || self[index...].prefixMatch(of: methodCall) != nil
				} else {
					hasDot || hasCall || index == firstHostDot
				}
			case "?", "&":
				true
			case "%":
				previous?.isNumber != true
			default:
				!hasCall && character.isUppercase && previous?.isLowercase == true && beforePrevious?.isLowercase == true
			}

			if
				index > partStart,
				isAfterSlash || startsPart
			{
				parts.append(self[partStart..<index])
				partStart = index
			}

			if character == "." {
				hasDot = true
			}

			beforePrevious = previous
			previous = character
		}

		parts.append(self[partStart...])
		return parts
	}
}
