import Elementary
import Foundation
import Markdown
import SOML

/**
Rendered Markdown with the information pages need about it.

```swift
let document = MarkdownDocument(parsing: "## Install {#install}\n\nRun `brew install`.")
document.html // <h2 id="install">Install</h2>…
document.headings.first?.id // "install"
```
*/
public struct MarkdownDocument: Sendable {
	/**
	Which Markdown extensions are applied.
	*/
	enum Style: Sendable {
		/**
		GitHub-flavored Markdown with extensions: heading IDs (`{#id}`) and directives, GitHub alerts, footnotes and inline notes in popovers, bare URLs as links, keyboard shortcuts split into keys, and the options, like collapsible sections. The created HTML gets the classes of the theme in the options.

		Limitations: the parser reads the text between block directives on its own, so the definition of a footnote must be in the same part as its reference, before the next block directive, not at the end of a file that has a block directive after the reference. A popover is not printed, so a printed page has no footnotes and notes.
		*/
		case extended

		/**
		GitHub release notes: bare URLs and emails become links, raw HTML other than `<kbd>` is escaped, and links allow only HTTP, HTTPS, mailto, and relative destinations, so another link is only its text. Images allow only HTTP, HTTPS, and relative destinations. The safe destinations then go through ``Options/resolveLink``, like a relative link that is resolved against the page of the release. Tables are in the container of the theme in the options, like in the extended style, so a wide table scrolls. The headings go two levels down, like `#` as `<h3>`, as a page shows each release below a heading of its version (`<h2>`), so it has one `<h1>`. No other extensions apply.
		*/
		case releaseNotes
	}

	/**
	Options for the extended style. Release notes have their own narrower ``ReleaseNotesOptions``.
	*/
	public struct Options: Sendable {
		/**
		Renders a block directive, like `@Details(summary: "More") { … }`, from its arguments and the HTML of its content, and gives its blocks in plain Markdown, for readers that get the Markdown instead of the page (``plainBlocks(of:)``).

		The arguments are decoded strictly, like frontmatter. Each argument is a string, so a number or a flag is a `String` property that the renderer converts.

		```swift
		@Frontmatter
		struct DetailsArguments {
			@NonEmpty var summary: String
		}

		let details = BlockDirectiveRenderer { (arguments: DetailsArguments, content) in
			theme.collapsibleSection(title: HTMLFragment(text: arguments.summary), content: content)
		}
		```
		*/
		public struct BlockDirectiveRenderer: Sendable {
			/**
			What the content of a directive must be. Other content is a problem, with the line of the directive.
			*/
			public enum Content: Sendable {
				/**
				Any blocks, but not empty braces, like `@Tips {\n}`, which are a lost edit. A directive without braces has no content, like `@SocialLinks`.
				*/
				case blocks

				/**
				No content, like `@SocialLinks`.
				*/
				case empty

				/**
				Exactly one numbered list, like the steps of `@Steps { 1. … }`.
				*/
				case orderedList

				/**
				Exactly one bulleted list, like the cards of `@Cards { - … }`.
				*/
				case unorderedList
			}

			/**
			What a directive gets from the document while it renders, like the options of the document for the Markdown of an argument.
			*/
			public struct Context: Sendable {
				/**
				The options of the document without the ones for the whole document, like the block directives and ``Options/rewrite``.
				*/
				let inlineOptions: Options

				/**
				The heading that the directive is below, like “With Dato”, for the IDs and the names of the parts of the directive, like `with-dato-step-2`. `nil` without a heading above it, and for a directive after another directive with the same name below the same heading, so the IDs that the directives make from it are unique on the page.
				*/
				public let heading: Heading?

				init(documentOptions: Options, heading: Heading? = nil) {
					var options = documentOptions.forNestedMarkdown
					options.blockDirectives = [:]
					self.inlineOptions = options
					self.heading = heading
				}

				/**
				The inline Markdown of an argument, like the title of a section, with the options of the document, so it gets the same checks, like of links, keyboard shortcuts, and inline attributes, but no block directives. Requires one paragraph, ignoring comment-only blocks, without footnotes or inline notes. A problem is thrown, so the directive reports it at its line.

				The links of the rendered directive, like of the argument, are in the links of the document at the line of the directive, so a link to a page that does not exist, like `/datto`, is reported there. A link that ``Options/resolveLink`` resolves is checked here.
				*/
				public func inlineDocument(parsing markdown: String) throws(ContentError) -> MarkdownDocument {
					let document = MarkdownDocument(parsing: markdown, options: inlineOptions)

					if let problem = document.problems.first {
						throw ContentError(reason: problem.reason)
					}

					// Comment-only blocks show nothing and do not change the shape of an inline argument.
					guard document.singleInlineParagraph != nil else {
						throw ContentError(reason: "Expected one paragraph of inline Markdown without footnotes or inline notes.")
					}

					return document
				}
			}

			/**
			Whether each use of the directive shows the icons of its links for itself (``Options/linkIcon``), like a card that stands alone, so a card shows the icon of an app that another card also names. The icons in it do not count for the text around it.
			*/
			public var hasOwnLinkIcons = false

			let content: Content
			let rewriteContent: (@Sendable (_ content: [any BlockMarkup]) throws(ContentError) -> [any BlockMarkup])?
			// Decoding can report several ContentErrors; the public rendering callbacks throw a single ContentError.
			typealias WrapContent = @Sendable (_ arguments: [DirectiveArgument], _ content: HTMLFragment, _ context: Context) throws -> HTMLFragment

			enum Rendering: Sendable {
				case wrap(WrapContent)
				case replace(@Sendable (_ arguments: [DirectiveArgument]) throws -> HTMLFragment?)
			}

			let rendering: Rendering
			private let plain: @Sendable (_ arguments: [DirectiveArgument], _ content: [any BlockMarkup]) throws -> [any BlockMarkup]

			/**
			Uses the body when the callback returns `nil`, or the replacement HTML when it returns a fragment. A replaced body still has its links and diagnostics checked.
			*/
			public init<Arguments: Frontmatter>(replacingContent: @escaping @Sendable (Arguments) throws(ContentError) -> HTMLFragment?) {
				self.content = .blocks
				self.rewriteContent = nil
				self.rendering = .replace { arguments in
					try replacingContent(Arguments.decode(directiveArguments: arguments))
				}
				self.plain = { _, content in content }
			}

			/**
			- Parameter content: What the content of the directive must be.
			- Parameter rewriteContent: Changes the Markdown of valid content before it is rendered, like a word that becomes a badge. Throw a ``ContentError`` to report a problem with the content.
			- Parameter render: Throw a ``ContentError`` to report a problem with the directive.
			- Parameter plain: The blocks in plain Markdown, from the arguments and the content, like the title of a section as a heading above the content. Default: the content.
			*/
			public init<Arguments: Frontmatter>(
				content: Content = .blocks,
				rewriteContent: (@Sendable (_ content: [any BlockMarkup]) throws(ContentError) -> [any BlockMarkup])? = nil,
				render: @escaping @Sendable (_ arguments: Arguments, _ content: HTMLFragment) throws(ContentError) -> HTMLFragment,
				plain: @escaping @Sendable (_ arguments: Arguments, _ content: [any BlockMarkup]) -> [any BlockMarkup] = { $1 }
			) {
				self.init(
					content: content,
					rewriteContent: rewriteContent,
					render: { (arguments: Arguments, content: HTMLFragment, _: Context) throws(ContentError) in
						try render(arguments, content)
					},
					plain: plain
				)
			}

			/**
			A directive whose renderer needs the document, like for the Markdown of an argument (``Context/inlineDocument(parsing:)``).

			- Parameter content: What the content of the directive must be.
			- Parameter rewriteContent: Changes the Markdown of valid content before it is rendered, like a word that becomes a badge. Throw a ``ContentError`` to report a problem with the content.
			- Parameter render: Throw a ``ContentError`` to report a problem with the directive.
			- Parameter plain: The blocks in plain Markdown, from the arguments and the content, like the title of a section as a heading above the content. Default: the content.
			*/
			public init<Arguments: Frontmatter>(
				content: Content = .blocks,
				rewriteContent: (@Sendable (_ content: [any BlockMarkup]) throws(ContentError) -> [any BlockMarkup])? = nil,
				render: @escaping @Sendable (_ arguments: Arguments, _ content: HTMLFragment, _ context: Context) throws(ContentError) -> HTMLFragment,
				plain: @escaping @Sendable (_ arguments: Arguments, _ content: [any BlockMarkup]) -> [any BlockMarkup] = { $1 }
			) {
				self.content = content
				self.rewriteContent = rewriteContent
				self.rendering = .wrap { arguments, content, context in
					try render(Arguments.decode(directiveArguments: arguments), content, context)
				}
				self.plain = { arguments, content in
					try plain(Arguments.decode(directiveArguments: arguments), content)
				}
			}

			/**
			A directive without arguments, like `@Cards { … }`.

			- Parameter content: What the content of the directive must be.
			- Parameter rewriteContent: Changes the Markdown of valid content before it is rendered, like a word that becomes a badge. Throw a ``ContentError`` to report a problem with the content.
			- Parameter render: Throw a ``ContentError`` to report a problem with the directive.
			- Parameter plain: The blocks in plain Markdown, from the content. Default: the content.
			*/
			public init(
				content: Content = .blocks,
				rewriteContent: (@Sendable (_ content: [any BlockMarkup]) throws(ContentError) -> [any BlockMarkup])? = nil,
				render: @escaping @Sendable (_ content: HTMLFragment) throws(ContentError) -> HTMLFragment,
				plain: @escaping @Sendable (_ content: [any BlockMarkup]) -> [any BlockMarkup] = { $0 }
			) {
				self.init(
					content: content,
					rewriteContent: rewriteContent,
					render: { (content: HTMLFragment, _: Context) throws(ContentError) in
						try render(content)
					},
					plain: plain
				)
			}

			/**
			A directive without arguments whose renderer needs the document, like for the ID of the heading above it (``Context/heading``).

			- Parameter content: What the content of the directive must be.
			- Parameter rewriteContent: Changes the Markdown of valid content before it is rendered, like a word that becomes a badge. Throw a ``ContentError`` to report a problem with the content.
			- Parameter render: Throw a ``ContentError`` to report a problem with the directive.
			- Parameter plain: The blocks in plain Markdown, from the content. Default: the content.
			*/
			public init(
				content: Content = .blocks,
				rewriteContent: (@Sendable (_ content: [any BlockMarkup]) throws(ContentError) -> [any BlockMarkup])? = nil,
				render: @escaping @Sendable (_ content: HTMLFragment, _ context: Context) throws(ContentError) -> HTMLFragment,
				plain: @escaping @Sendable (_ content: [any BlockMarkup]) -> [any BlockMarkup] = { $0 }
			) {
				self.content = content
				self.rewriteContent = rewriteContent
				self.rendering = .wrap { arguments, content, context in
					guard arguments.isEmpty else {
						throw ContentError(reason: "It takes no arguments.")
					}

					return try render(content, context)
				}
				self.plain = { arguments, content in
					arguments.isEmpty ? plain(content) : content
				}
			}

			/**
			The blocks of the directive in plain Markdown (``PlainMarkdownRewriter``), or its content when its arguments are invalid, which the build already reported.
			*/
			public func plainBlocks(of directive: BlockDirective) -> [any BlockMarkup] {
				let content = Array(directive.blockChildren)
				return (try? plain(directive.parsedArguments(), content)) ?? content
			}
		}

		/**
		Renders text with inline attributes, like `^[macOS only](platform: "macOS")`, from the attributes and the HTML of the text.

		The attributes are decoded strictly, like frontmatter.
		*/
		public struct InlineAttributesRenderer: Sendable {
			// Decoding can report several ContentErrors; the public rendering callback throws a single ContentError.
			let render: @Sendable (_ attributes: SOML.Value, _ content: HTMLFragment) throws -> HTMLFragment

			/**
			The keys of the attributes, so an unknown key is reported before a missing one, as a misspelled key, like `notes`, is often the cause.
			*/
			let keys: [String]

			/**
			- Parameter render: Throw a ``ContentError`` to report a problem with the attributes.
			*/
			public init<Attributes: Frontmatter>(render: @escaping @Sendable (_ attributes: Attributes, _ content: HTMLFragment) throws(ContentError) -> HTMLFragment) {
				self.keys = Attributes.CodingKeys.allCases.map(\.stringValue)
				self.render = { value, content in
					try render(Attributes.decode(from: value, root: "attributes"), content)
				}
			}
		}

		public var theme: MarkdownTheme
		public var collapsibleSections: CollapsibleSections?

		/**
		Adds a link to each `##` to `####` heading that has an ID, and to each collapsible section. Clicking it copies the URL of the section (with a script).
		*/
		public var addsHeadingAnchors: Bool

		/**
		The known heading directives, like `<!-- @faq.keywords launch open -->`. A directive with another name or invalid values, or one that is not directly below a heading, is a problem. This is also true when the list is empty, so every comment like `<!-- @name … -->` in a document with heading IDs must be a known directive.
		*/
		public var headingDirectives: [any HeadingDirective.Type]

		/**
		Changes the Markdown tree before it is rendered, like adding a section.

		Build the added nodes with their initializers, or parse them with their file as the source (`Document(parsing:file:options:)`), so they have no lines in this document. The nodes of another parse without a source keep its source ranges, so their lines would be wrong.
		*/
		public var rewrite: (@Sendable (Document) -> Document)?

		/**
		Renders text with inline attributes, like `^[macOS only](platform: "macOS")`. Without it, the text is rendered without the attributes.
		*/
		public var inlineAttributes: InlineAttributesRenderer?

		/**
		The block directives (DocC syntax), by name. Other directives are problems. When it is empty, block directives are not parsed.
		*/
		public var blockDirectives: [String: BlockDirectiveRenderer]

		/**
		The destination of a link or image, like `/dato` for `dato.md`. Throw to report a broken link. It also applies to release notes, after their check of the destination.
		*/
		public var resolveLink: (@Sendable (String) throws(ContentError) -> String)?

		/**
		The size of an image by its source, for the `width` and `height` attributes, so the layout does not move while the image loads.
		*/
		public var imageSize: (@Sendable (String) -> PixelSize?)?

		/**
		The HTML of an icon before the text of a link, by its resolved destination, like the icon of an app before a link to its page, or `nil` for a link without an icon. Only the first link with each icon gets it, so a text that names an app many times shows its icon once, except a link that starts a list item with a `:: ` line, like `- [One Thing](/one-thing)` with `:: Control the menu bar` below it, which is the subject of its item, so the icons of such a list make a column. The icon stays on one line with the first word of the link (``MarkdownElement/linkIcon``). A link in a footnote or a note gets none (``forNestedMarkdown``). A link in the content of a block directive that the directive does not show, like a block that shows its content only on some days, is not the first, so the next link gets the icon. A directive that is a card of its own counts its links for itself (``BlockDirectiveRenderer/hasOwnLinkIcons``).
		*/
		public var linkIcon: (@Sendable (String) -> HTMLFragment?)?

		/**
		The button after a single command in a command list, like the URL scheme of an app (see ``MarkdownElement/commandList``).
		*/
		public var commandCopyButton: (@Sendable (String) -> HTMLFragment)?

		/**
		The HTML of an icon before the text of a heading, by the text of the heading, like the icon of an app before “With Dato” in a guide, or `nil` for a heading without an icon. The icon is decoration, so the name of the heading stays its text. A collapsible section and a heading in a footnote or a note get none (``forNestedMarkdown``).
		*/
		public var headingIcon: (@Sendable (String) -> HTMLFragment?)?

		/**
		The custom IDs of the top-level headings that start a group, like the groups of a long list of features that links at its top go to. Each such heading and the blocks below it, up to the next heading with its level or a lower one, are one block in a `<section>` (``MarkdownElement/headingGroup``), so its title can stay at the top of the screen while the blocks of its group scroll.
		*/
		public var groupedHeadingIDs: (@Sendable (Document) -> Set<ElementID>)?

		/**
		The tag by the scheme of an autolink, like a “Guide” tag for `guide` in `<guide:find-screenshots-mac>`. Such an autolink is a small link with the text of its tag (``MarkdownElement/linkTag``), like after a feature that has a guide, named with the title of what it goes to when the tag has one, and the plain Markdown gives it that name as its text (``LinkTag/label``). Its destination goes through ``resolveLink``, like the destination of any link, so a link with its own text, like `[the guide](guide:find-screenshots-mac)`, is a normal link to the same page.
		*/
		public var linkTags: [String: LinkTag]

		/**
		Renders a fenced code block, like a component with syntax highlighting and a copy button. It gets the code, the language, which is the first word of the info string, like `swift`, and the name of the file of the code, which is the rest of the info string, like `Badge.swift` of `swift Badge.swift`. Throw to report a problem, like an unknown language, and the block is plain. Without it, a code block is `<pre><code class="language-swift">` with the code as text, without the name of the file.
		*/
		public var codeBlock: (@Sendable (_ code: String, _ language: String?, _ fileName: String?) throws(ContentError) -> HTMLFragment)?

		/**
		Renders the text of an inline note, like `^[Spotlight](note: "The search of macOS.")`. It gets the HTML of the text and the ID of the popover that the text opens, for a component with a script, so the text can wrap across lines. Without it, the text is a button with `popovertarget`, which needs no script, but does not wrap across lines, so the text of a note must be short.
		*/
		public var inlineNote: (@Sendable (_ text: HTMLFragment, _ noteID: ElementID) -> HTMLFragment)?

		public init(
			theme: MarkdownTheme = .default,
			collapsibleSections: CollapsibleSections? = nil,
			addsHeadingAnchors: Bool = false,
			headingDirectives: [any HeadingDirective.Type] = [],
			rewrite: (@Sendable (Document) -> Document)? = nil,
			inlineAttributes: InlineAttributesRenderer? = nil,
			blockDirectives: [String: BlockDirectiveRenderer] = [:],
			resolveLink: (@Sendable (String) throws(ContentError) -> String)? = nil,
			imageSize: (@Sendable (String) -> PixelSize?)? = nil,
			linkTags: [String: LinkTag] = [:],
			codeBlock: (@Sendable (_ code: String, _ language: String?, _ fileName: String?) throws(ContentError) -> HTMLFragment)? = nil,
			inlineNote: (@Sendable (_ text: HTMLFragment, _ noteID: ElementID) -> HTMLFragment)? = nil
		) {
			self.theme = theme
			self.collapsibleSections = collapsibleSections
			self.addsHeadingAnchors = addsHeadingAnchors
			self.headingDirectives = headingDirectives
			self.rewrite = rewrite
			self.inlineAttributes = inlineAttributes
			self.blockDirectives = blockDirectives
			self.resolveLink = resolveLink
			self.imageSize = imageSize
			self.linkTags = linkTags
			self.codeBlock = codeBlock
			self.inlineNote = inlineNote
		}
	}

	/**
	The options that apply to release notes: the table theme and resolution of safe link destinations.
	*/
	public struct ReleaseNotesOptions: Sendable {
		public var theme: MarkdownTheme
		public var resolveLink: (@Sendable (String) throws(ContentError) -> String)?

		/**
		Configures release notes without extended-only Markdown features.
		*/
		public init(theme: MarkdownTheme = .default, resolveLink: (@Sendable (String) throws(ContentError) -> String)? = nil) {
			self.theme = theme
			self.resolveLink = resolveLink
		}
	}

	/**
	A rendering mode together with only the options that apply to it.
	*/
	fileprivate enum Configuration: Sendable {
		case extended(Options)
		case releaseNotes(ReleaseNotesOptions)

		var style: Style {
			switch self {
			case .extended:
				.extended
			case .releaseNotes:
				.releaseNotes
			}
		}

		var options: Options {
			switch self {
			case .extended(let options):
				options
			case .releaseNotes(let options):
				Options(theme: options.theme, resolveLink: options.resolveLink)
			}
		}
	}

	/**
	A link in the Markdown, with its line, so a broken link can be reported where it is written.
	*/
	public struct Link: Hashable, Sendable {
		/**
		The destination in the HTML, after ``Options/resolveLink``.
		*/
		public let destination: String

		/**
		The site path of the resolved destination, without a query or fragment. An external link or a fragment alone has no site path.
		*/
		public var sitePath: RoutePath? {
			(try? LinkDestination(validating: destination))?.sitePath
		}

		/**
		The source document of a link, retaining the distinction between the current file and inserted content.
		*/
		public enum Source: Hashable, Sendable {
			case document(line: SourceLocation.Line?)
			case file(URL, line: SourceLocation.Line?)
		}

		public let source: Source

		/**
		The original source line, when available.
		*/
		public var line: SourceLocation.Line? {
			switch source {
			case .document(let line), .file(_, let line):
				line
			}
		}

		/**
		The file of a link that a rewrite adds from another file, like a shared answer of a FAQ (``Options/rewrite``), so it can be reported once, in that file. Its ``line`` is then the line in the Markdown of that file, as it was parsed. `nil` for a link in the Markdown of the document.
		*/
		public var otherFile: URL? {
			guard case .file(let file, _) = source else {
				return nil
			}

			return file
		}
	}

	/**
	A small link after a text, like “Guide” for `<guide:find-screenshots-mac>` after a feature (``Options/linkTags``).
	*/
	public struct LinkTag: Sendable {
		/**
		The text that the page shows and the name of a link with the tag, by the part of its destination after the scheme, like “Guide” and “Guide: Find Screenshots on Mac” for `find-screenshots-mac#steps`. Screen readers and the readers of the Markdown list the links by their names.
		*/
		let label: @Sendable (_ target: String) -> (text: String, name: String)

		/**
		A tag whose text depends on what a link goes to, like “Apple” and the name “Apple’s instructions” for a link to the support site of Apple.
		*/
		public init(label: @escaping @Sendable (_ target: String) -> (text: String, name: String)) {
			self.label = label
		}

		/**
		A tag with one text, named with the title of what a link goes to when it has one, like “Guide: Find Screenshots on Mac”, or else with the text.

		- Parameter text: The text that the page shows, like “Guide”.
		- Parameter title: The title of what a link goes to, by the part of its destination after the scheme, like the title of a guide for `find-screenshots-mac#steps`, or `nil` when it has none.
		*/
		public init(_ text: String, title: (@Sendable (_ target: String) -> String?)? = nil) {
			self.label = { target in
				(text, title?(target).map { "\(text): \($0)" } ?? text)
			}
		}
	}

	/**
	Headings of one level that become collapsible sections (`<details>`), with the content up to the next such heading, like the questions of a FAQ.
	*/
	public struct CollapsibleSections: Sendable {
		/**
		A link after the sections.
		*/
		public struct MoreLink: Sendable {
			public let title: String
			public let destination: LinkDestination

			public init(title: String, destination: LinkDestination) {
				self.title = title
				self.destination = destination
			}
		}

		/**
		The level of the headings, like `.h4` for `####`.
		*/
		public let level: HeadingLevel

		/**
		The ID of the heading the sections follow. The sections end at the next heading with a lower level. When `nil`, every heading of the level in the document becomes a section.
		*/
		public let startHeadingID: ElementID?

		/**
		The `name` of the sections, so only one is open at a time.
		*/
		public let name: String?

		public let moreLink: MoreLink?

		/**
		HTML after the sections and the ``moreLink``, like a line that says where to ask what the sections do not answer. The content after the last heading is the content of its section, so the Markdown cannot add it. It renders with the document, so the document collects the styles of its components, like a style on an element.
		*/
		public let footer: (@Sendable () -> HTMLFragment)?

		public init(
			level: HeadingLevel,
			startHeadingID: ElementID? = nil,
			name: String? = nil,
			moreLink: MoreLink? = nil,
			footer: (@Sendable () -> HTMLFragment)? = nil
		) {
			self.level = level
			self.startHeadingID = startHeadingID
			self.name = name
			self.moreLink = moreLink
			self.footer = footer
		}
	}

	/**
	The HTML of the document. A page shows ``content``, which also adds the styles and scripts that the Markdown uses.
	*/
	public let html: HTMLFragment

	/**
	The styles and scripts that the Markdown uses, like those of its block directives, which render with the document, before the page.
	*/
	let resources: PageResources

	/**
	The headings in document order.

	Empty for the release notes style.
	*/
	public let headings: [Heading]

	/**
	The plain text of the first block, when it is a paragraph. HTML comments before it are skipped.
	*/
	public let introduction: String?

	/**
	The mistakes in the Markdown, like an image without a description, in document order, with their lines in the source, but without the file. For the release notes style, only an HTML comment that is not closed.
	*/
	public let problems: [ContentError]

	/**
	The links and images with their source locations. Links that a block directive renders from its arguments follow the links of its content.
	*/
	public let links: [Link]

	/**
	The top-level blocks with their HTML, in document order, so a page can split the document by its blocks, like the introduction of an app page, without searching the HTML. A group of collapsible sections is one block. The ``html`` is their HTML and then the popovers of the footnotes and the notes.
	*/
	public let blocks: [Block]

	/**
	The popovers of the footnotes and the notes, which are at the end of the HTML, after the blocks.
	*/
	private let popovers: HTMLFragment

	/**
	A top-level block of the document, with its HTML.
	*/
	public struct Block: Sendable {
		public enum Kind: Sendable, Equatable {
			/**
			A paragraph, with its HTML without the `<p>` tags, and whether it is a bold label (``MarkdownElement/boldLabel``), which has a class.
			*/
			case paragraph(inlineHTML: HTMLFragment, isBoldLabel: Bool)

			/**
			A heading, with its ID, like `faq`.
			*/
			case heading(level: HeadingLevel, id: ElementID)

			/**
			A block directive, like `@QuickAnswer`, with its lines in the file. The lines are `nil` for a directive that a rewrite adds.
			*/
			case directive(name: String, lines: ClosedRange<SourceLocation.Line>?)

			/**
			Raw HTML, like a comment. A block of only comments has no HTML.
			*/
			case html

			case other
		}

		public let kind: Kind

		/**
		The rendered block.
		*/
		public let html: HTMLFragment

		/**
		The level of the heading, or `nil` for another block.
		*/
		public var headingLevel: HeadingLevel? {
			guard case .heading(let level, _) = kind else {
				return nil
			}

			return level
		}

		/**
		The name of the block directive, like `QuickAnswer`, or `nil` for another block.
		*/
		public var directiveName: String? {
			guard case .directive(let name, _) = kind else {
				return nil
			}

			return name
		}

		/**
		Whether the block shows nothing, like an HTML comment, which is a note for the author.
		*/
		public var isEmpty: Bool {
			html.rawValue.allSatisfy(\.isWhitespace)
		}
	}

	/**
	Parses and renders extended Markdown.
	*/
	public init(parsing source: String, options: Options = Options()) {
		self.init(rendering: ParsedMarkdown(parsing: source, options: options))
	}

	/**
	Renders constructed Markdown blocks without serializing and parsing them as text. The blocks have no source locations unless they came from a parsed document.
	*/
	public init(blocks: [any BlockMarkup], options: Options = Options()) {
		self.init(rendering: ParsedMarkdown(blocks: blocks, options: options))
	}

	/**
	Parses and renders GitHub release notes with their restricted HTML and link rules.
	*/
	public init(releaseNotes source: String, options: ReleaseNotesOptions = .init()) {
		self.init(rendering: ParsedMarkdown(releaseNotes: source, options: options))
	}

	/**
	- Parameter firstLine: The line of the source in its file, so the lines of problems, headings, and links are lines in the file.
	*/
	init(
		parsing source: String,
		firstLine: SourceLocation.Line,
		options: Options
	) {
		self.init(rendering: ParsedMarkdown(parsing: source, file: nil, firstLine: firstLine, options: options))
	}

	/**
	Renders a parsed document with the source and options that produced it, keeping its source identity for diagnostics and inserted blocks. The source text is used to preserve the introduction’s punctuation, and to find what the parsed tree leaves out, like an unclosed code fence or the extra cells of a table row.
	*/
	fileprivate init(rendering parsed: ParsedMarkdown) {
		let parsedDocument = parsed.document
		let source = parsed.source
		let firstLine = parsed.firstLine
		let style = parsed.configuration.style
		let options = parsed.configuration.options
		let convertOptions = ConvertOptions(style: style, options: options)
		var document = parsedDocument
		// The styles and scripts of generated content are collected too, as a rewrite can render components into HTML blocks.
		let resources = PageResources()

		if
			style == .extended,
			let rewrite = options.rewrite
		{
			document = PageResources.$current.withValue(resources) {
				rewrite(document)
			}
		}

		// The styles and scripts that the Markdown uses, like those of its block directives. The page that shows the document adds them (``content``), like a preference in SwiftUI.
		var renderer = HTMLRenderer(
			style: style,
			options: options,
			footnoteDefinitions: document.footnoteDefinitions,
			origin: .document(lineOffset: firstLine.rawValue - 1),
			sourceURL: parsedDocument.range?.lowerBound.source,
			sourceLines: source?.split(separator: "\n", omittingEmptySubsequences: false) ?? []
		)

		PageResources.$current.withValue(resources) {
			renderer.visit(document)
		}

		// A document inside another one, like the summary of a collapsible section, adds them to the outer one.
		PageResources.current?.include(resources)

		self.resources = resources
		// The popovers of the footnotes and the notes are at the end, as they can have paragraphs, which a paragraph cannot contain. Limitation: like on GitHub, a footnote definition without a reference is not shown, and the parser leaves it out, so it is not reported.
		self.popovers = HTMLFragment(rawValue: renderer.popovers.joined())
		self.html = HTMLFragment(rawValue: renderer.html + popovers.rawValue)
		self.blocks = renderer.blocks
		self.headings = renderer.headings
		self.problems = renderer.problems
		self.links = renderer.links
		// The introduction keeps the source punctuation, while the HTML gets smart punctuation. Smart punctuation only adds typographic quotes, dashes, and ellipses, so the source is only parsed again without it when the introduction has one. Footnote references are left out, as they have no text.
		let introduction = parsedDocument.introduction
		if
			let source,
			introduction?.contains(where: "‘’“”–—…".contains) == true
		{
			self.introduction = Document(parsing: source, options: convertOptions.parseOptions.union(.disableSmartOpts)).introduction
		} else {
			self.introduction = introduction
		}
	}
}

/**
A parsed Markdown tree with the source, source location, style, and options that produced it. Inspect ``document`` before rendering, like to check the shape of an FAQ, without pairing the tree with another source or another set of options.

```swift
let parsed = file.parsedMarkdown(options: options)
let headings = parsed.document.descendants(of: Markdown.Heading.self)
let document = try parsed.rendered()
```
*/
public struct ParsedMarkdown {
	public let document: Document
	fileprivate let source: String?
	fileprivate let firstLine: SourceLocation.Line
	fileprivate let configuration: MarkdownDocument.Configuration
	private let file: URL?

	/**
	Parses source text and retains it with its parsing and rendering options. Use ``MarkdownFile/parsedMarkdown(options:)`` for a content file, so diagnostics use its original file and lines.
	*/
	public init(parsing source: String, options: MarkdownDocument.Options = .init()) {
		self.init(parsing: source, file: nil, firstLine: 1, options: options)
	}

	/**
	Parses release notes while retaining their narrow configuration for rendering.
	*/
	public init(releaseNotes source: String, options: MarkdownDocument.ReleaseNotesOptions = .init()) {
		self.init(parsing: source, file: nil, firstLine: 1, configuration: .releaseNotes(options))
	}

	/**
	Parses the body of a file at its original source location.
	*/
	init(parsing source: String, file: URL?, firstLine: SourceLocation.Line, options: MarkdownDocument.Options) {
		self.init(parsing: source, file: file, firstLine: firstLine, configuration: .extended(options))
	}

	private init(parsing source: String, file: URL?, firstLine: SourceLocation.Line, configuration: MarkdownDocument.Configuration) {
		let source = source.normalizingMarkdownLineEndings
		self.document = Document(parsing: source, source: file, convertOptions: ConvertOptions(style: configuration.style, options: configuration.options))
		self.source = source
		self.firstLine = firstLine
		self.configuration = configuration
		self.file = file
	}

	/**
	A document made from constructed blocks, without source text or a source location. For parsed Markdown, use ``init(parsing:options:)`` instead, so source-based checks and diagnostic lines remain available.
	*/
	public init(blocks: [any BlockMarkup], options: MarkdownDocument.Options = .init()) {
		self.document = Document(blocks)
		self.source = nil
		self.firstLine = 1
		self.configuration = .extended(options)
		self.file = nil
	}

	/**
	Renders with the original options and throws all content mistakes together, at their original file and lines when parsed from a file.
	*/
	public func rendered() throws(ContentErrors) -> MarkdownDocument {
		let rendered = MarkdownDocument(rendering: self)

		guard rendered.problems.isEmpty else {
			throw ContentErrors(rendered.problems.map { problem in
				ContentError(file: problem.file ?? file, line: problem.line, reason: problem.reason)
			})
		}

		return rendered
	}
}

extension MarkdownDocument.Options {
	/**
	The options for Markdown inside the document, like a footnote definition or an inline note: without the options for the whole document, which are the collapsible sections, the heading anchors, the rewrite, the heading icons, and the link icons, which are only on the first link of the document to each page.
	*/
	var forNestedMarkdown: Self {
		var options = self
		options.collapsibleSections = nil
		options.addsHeadingAnchors = false
		options.rewrite = nil
		options.linkIcon = nil
		options.headingIcon = nil
		return options
	}
}

extension MarkdownDocument {
	/**
	The HTML without the paragraph around it, for a short text, like a frontmatter field.

	Limitation: a short text with footnotes or inline notes is not one paragraph, as their popovers are after it, so they are not supported.
	*/
	public var inlineHTML: HTMLFragment {
		singleInlineParagraph ?? HTMLFragment(rawValue: html.rawValue.trimmingCharacters(in: .newlines))
	}

	/**
	The inline HTML of exactly one visible paragraph without trailing popovers.
	*/
	public var singleInlineParagraph: HTMLFragment? {
		// Comments render as nothing, so they are not blocks of the text.
		let visibleBlocks = blocks.filter { !$0.isEmpty }
		guard
			visibleBlocks.count == 1,
			popovers.rawValue.isEmpty
		else {
			return nil
		}

		return visibleBlocks.first?.inlineParagraphContentHTML
	}
}

extension MarkdownDocument.Block {
	/**
	The inline content of a paragraph, including a bold label whose class belongs to the paragraph rather than its text.
	*/
	fileprivate var inlineParagraphContentHTML: HTMLFragment? {
		guard case .paragraph(let inlineHTML, _) = kind else {
			return nil
		}

		return inlineHTML
	}

	/**
	The HTML of a paragraph without its `<p>` tags. `nil` for another block, and for a paragraph with a class, like a bold label, which is not plain text.
	*/
	fileprivate var paragraphContentHTML: HTMLFragment? {
		guard case .paragraph(let inlineHTML, isBoldLabel: false) = kind else {
			return nil
		}

		return inlineHTML
	}
}

public struct Heading: Sendable {
	public let level: HeadingLevel

	/**
	The plain text of the heading without the custom ID suffix.
	*/
	public let text: String

	/**
	An authored identifier or a slug generated from the heading text.
	*/
	public enum Identity: Sendable {
		case authored(ElementID)
		case generated(ElementID)

		/**
		The element ID regardless of its origin.
		*/
		public var id: ElementID {
			switch self {
			case .authored(let id), .generated(let id):
				id
			}
		}
	}

	public let identity: Identity

	/**
	The identifier used by links to the heading.
	*/
	public var id: ElementID {
		identity.id
	}

	/**
	Whether the ID is a custom ID (`{#id}`), not a slug of the text, so it does not change with the text.
	*/
	public var hasCustomID: Bool {
		if case .authored = identity {
			return true
		}

		return false
	}

	/**
	The line in the Markdown source, starting at 1. `nil` for headings that are not in the source, like the ones that ``Options/rewrite`` adds.
	*/
	public let line: SourceLocation.Line?

	/**
	The values of the directives directly below the heading, by directive type.
	*/
	private var directives = [ObjectIdentifier: any Sendable]()

	/**
	Records a heading with a single source of truth for the ID and its provenance.
	*/
	init(level: HeadingLevel, text: String, identity: Identity, line: SourceLocation.Line?) {
		self.level = level
		self.text = text
		self.identity = identity
		self.line = line
	}

	/**
	A heading that a block directive renders itself, like the title of `@Feature`, with a slug of its text as the ID, like a heading of the text. It is not in the headings of the document.
	*/
	public init(level: HeadingLevel, sluggingText text: String) {
		var slugger = HeadingSlugger()
		self.init(
			level: level,
			text: text,
			identity: .generated(ElementID(slugger.slug(for: text))),
			line: nil
		)
	}

	/**
	Decodes metadata under the identity of the type that owns its value.
	*/
	mutating func setDirective<Directive: HeadingDirective>(_ directive: Directive.Type, values: [String]) throws(ContentError) {
		directives[ObjectIdentifier(directive)] = try Directive.decode(values: values)
	}

	/**
	The value of a directive comment directly below the heading, like the platforms of `<!-- @faq.platforms macOS iOS -->`. `nil` when the heading does not have the directive.
	*/
	public subscript<Directive: HeadingDirective>(directive: Directive.Type) -> Directive.Value? {
		directives[ObjectIdentifier(Directive.self)] as? Directive.Value
	}

	/**
	Whether the heading has the directive, like a flag such as `<!-- @faq.general -->`.
	*/
	public func contains<Directive: HeadingDirective>(_ directive: Directive.Type) -> Bool {
		directives[ObjectIdentifier(Directive.self)] != nil
	}
}

extension ConvertOptions {
	/**
	The options to parse Markdown in the style: block directives when the options have them, footnotes only in the extended style, and bare URLs and emails as links, like on GitHub, with its autolink extension.

	Limitation: like on GitHub, a file name with an at sign, like `icon@2x.png`, is an email link. Write it as code.
	*/
	init(style: MarkdownDocument.Style, options: MarkdownDocument.Options) {
		let commonmarkOptions = style == .extended ? Self.defaultCommonmarkOptions : Self.defaultCommonmarkOptions.subtracting(.footnotes)

		self.init(
			parseOptions: style == .extended && !options.blockDirectives.isEmpty ? .parseBlockDirectives : [],
			commonmarkOptions: commonmarkOptions,
			extensions: Self.defaultCommonmarkExtensions + ["autolink"]
		)
	}
}

extension Document {
	/**
	Parses the Markdown of another file, like the part that a ``MarkdownDocument/Options/rewrite`` adds, with the parse options of the document, and the file as its source, so its nodes have no lines in the document.
	*/
	public init(parsing source: String, file: URL, options: MarkdownDocument.Options) {
		self.init(parsing: source.normalizingMarkdownLineEndings, source: file, convertOptions: ConvertOptions(style: .extended, options: options))
	}

	/**
	The footnote definitions, by ID, also the ones in block directives. The parser moves the definitions to the end of their container. Of two definitions with the same ID, the first is used, and the renderer reports the second.
	*/
	fileprivate var footnoteDefinitions: [String: FootnoteDefinition] {
		func definitions(in markup: any Markup) -> [FootnoteDefinition] {
			markup.children.flatMap { child -> [FootnoteDefinition] in
				switch child {
				case let definition as FootnoteDefinition:
					[definition]
				// A definition is a block, so the inline content of a paragraph or a heading has none.
				case is any InlineContainer:
					[]
				default:
					definitions(in: child)
				}
			}
		}

		return definitions(in: self).keyed(by: \.footnoteID)
	}

	/**
	The plain text of the first paragraph. Limitation: a tag link (``MarkdownDocument/Options/linkTags``), like `<guide:check-ping-mac>`, is its destination, as the text of a document has no options. The pages that start with a tag have their own description.
	*/
	fileprivate var introduction: String? {
		let firstBlock = blockChildren.first { !$0.isCommentOnly }

		guard let paragraph = firstBlock as? Paragraph else {
			return nil
		}

		// A footnote reference has no text, and the whitespace is collapsed after, so a reference between spaces leaves one space.
		return paragraph.plainText(includingImageDescriptions: false)
			.replacing(Self.whitespaceRun, with: " ")
			.trimmingCharacters(in: .whitespaces)
			.nilIfEmpty
	}

	/**
	A run of whitespace, which the introduction collapses to one space. Stored, as the introduction is made for each document.
	*/
	nonisolated(unsafe) private static let whitespaceRun = /\s+/
}

/**
A block directive's name, argument model, and rendering behavior, shared by rendering and Markdown-tree analysis.
*/
public protocol BlockDirectiveDefinition: SendableMetatype {
	associatedtype Arguments: Frontmatter

	static var name: String { get }
	static var content: MarkdownDocument.Options.BlockDirectiveRenderer.Content { get }

	/**
	Renders decoded arguments and the HTML of the directive's content.
	*/
	static func render(arguments: Arguments, content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) throws(ContentError) -> HTMLFragment

	/**
	The directive as ordinary Markdown, for readers without its HTML presentation.
	*/
	static func plainBlocks(arguments: Arguments, content: [any BlockMarkup]) -> [any BlockMarkup]
}

extension BlockDirectiveDefinition {
	public static var content: MarkdownDocument.Options.BlockDirectiveRenderer.Content {
		.blocks
	}

	public static func plainBlocks(arguments: Arguments, content: [any BlockMarkup]) -> [any BlockMarkup] {
		content
	}

	/**
	Erases a definition only after binding its renderer to its own argument model.
	*/
	public static var renderer: MarkdownDocument.Options.BlockDirectiveRenderer {
		.init(content: content, render: { (arguments: Arguments, content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) throws(ContentError) in
			try render(arguments: arguments, content: content, context: context)
		}, plain: { arguments, content in
			plainBlocks(arguments: arguments, content: content)
		})
	}
}

extension BlockDirective {
	/**
	The arguments, like `title: "Text"` of `@Feature(title: "Text")`. A mistake in the syntax, like a missing quote, is an error.
	*/
	func parsedArguments() throws(ContentError) -> [DirectiveArgument] {
		var parseErrors = [DirectiveArgumentText.ParseError]()
		let arguments = argumentText.parseNameValueArguments(parseErrors: &parseErrors)

		// One mistake, like a missing quote, gives several parse errors and arguments that are read wrong, so only the first error is reported.
		if let parseError = parseErrors.first {
			throw ContentError(reason: "The arguments of `@\(name)` are invalid: \(parseError.message). Write them like `name: \"Value\"`, with a comma between them.")
		}

		return arguments
	}

	/**
	The arguments decoded as the type, like the renderer of the directive decodes them (``MarkdownDocument/Options/BlockDirectiveRenderer``), for code that reads the Markdown tree without rendering it, like a plain text version of a page or a check of the content (``Markdown/Markup/blockDirectives``).

	```swift
	let details = try directive.arguments(for: DetailsDirective.self)
	```
	*/
	public func arguments<Definition: BlockDirectiveDefinition>(for definition: Definition.Type) throws(ContentErrors) -> Definition.Arguments {
		guard name == Definition.name else {
			throw ContentErrors([ContentError(reason: "Expected `@\(Definition.name)`, got `@\(name)`.")])
		}

		return try arguments(as: Definition.Arguments.self)
	}

	/**
	Decodes the argument model after its owning definition has been selected.
	*/
	public func arguments<Arguments: Frontmatter>(as type: Arguments.Type) throws(ContentErrors) -> Arguments {
		let arguments: [DirectiveArgument]

		do {
			arguments = try parsedArguments()
		} catch {
			throw ContentErrors([error])
		}

		return try Arguments.decode(directiveArguments: arguments)
	}

	/**
	The blocks of the content, without HTML blocks that are only comments, like a note for the author, which the page does not show.
	*/
	var visibleBlockChildren: [any BlockMarkup] {
		blockChildren.filter { !$0.isCommentOnly }
	}
}

extension Markup {
	/**
	Whether the markup is an HTML block containing only comments and whitespace.
	*/
	public var isCommentOnly: Bool {
		(self as? HTMLBlock)?.rawHTML.isOnlyHTMLComments ?? false
	}

	/**
	The block directives inside the markup, in document order, also the ones inside other directives, like a `@Tips` inside `@Details`.

	```swift
	let tips = Document(parsing: source, options: .parseBlockDirectives).blockDirectives.filter { $0.name == "Tips" }
	```
	*/
	public var blockDirectives: [BlockDirective] {
		descendants(of: BlockDirective.self)
	}

	/**
	The descendants of the kind, in document order, excluding the markup itself. This visits every descendant without pruning containers.
	*/
	public func descendants<Kind: Markup>(of type: Kind.Type) -> [Kind] {
		var result = [Kind]()

		func appendDescendants(of markup: any Markup) {
			for child in markup.children {
				if let match = child as? Kind {
					result.append(match)
				}

				appendDescendants(of: child)
			}
		}

		appendDescendants(of: self)
		return result
	}
}

extension Frontmatter {
	/**
	Decodes the arguments of a block directive. Each argument is a string, so a number or a flag is a `String` property, or a type that decodes from a string.
	*/
	fileprivate static func decode(directiveArguments: [DirectiveArgument]) throws(ContentErrors) -> Self {
		try decode(from: .object(SOML.Object(directiveArguments.map { ($0.name, SOML.Value.string($0.value)) })), root: "arguments")
	}
}

extension DirectiveArgumentText.ParseError {
	/**
	The mistake in the arguments of a block directive, like “a `:` is missing”.
	*/
	fileprivate var message: String {
		switch self {
		case .duplicateArgument(let name, _, _):
			"`\(name)` is given twice"
		case .missingExpectedCharacter(let character, _):
			"a `\(character)` is missing"
		case .unexpectedCharacter(let character, _):
			"a `\(character)` is not expected"
		}
	}
}

extension Markdown.Link {
	/**
	The text and the name of the tag of the link (``MarkdownDocument/Options/linkTags``) when it is an autolink with the scheme of a tag, like `Guide` and `Guide: Find Screenshots on Mac` for `<guide:find-screenshots-mac>`. A link with its own text, like `[the guide](guide:find-screenshots-mac)`, is not a tag.
	*/
	func tag(in linkTags: [String: MarkdownDocument.LinkTag]) -> (text: String, name: String)? {
		guard
			let destination,
			let separator = destination.firstIndex(of: ":"),
			let tag = linkTags[String(destination[..<separator])],
			isAutolink
		else {
			return nil
		}

		return tag.label(String(destination[destination.index(after: separator)...]))
	}
}

extension InlineAttributes {
	/**
	What the attributes of `^[text](attributes)` are.
	*/
	enum Parsed {
		/**
		An inline note, like `^[Spotlight](note: "The search of macOS.")`, with the Markdown of the note.
		*/
		case note(String)

		/**
		Other attributes, like `platform: "macOS"`, for the renderer of the options (``MarkdownDocument/Options/inlineAttributes``).
		*/
		case attributes(SOML.Value)
	}

	/**
	The attributes, parsed and checked in one place, so the renderer and the plain Markdown agree on what a note is. The attributes are an object without the braces, which is a SOML object with them. Attributes with a `note` are a note, which must have only a `note` with text.
	*/
	var parsed: Parsed {
		get throws(ContentErrors) {
			let value: SOML.Value

			do throws(SOML.ParseError) {
				value = try SOML.Value(parsing: "{\(attributes)}")
			} catch {
				throw ContentErrors([ContentError(reason: "\(error.message). Write them like `note: \"…\"` or `platform: \"macOS\"`.")])
			}

			guard value[InlineNoteAttributes.CodingKeys.note.stringValue] != nil else {
				return .attributes(value)
			}

			return try .note(InlineNoteAttributes.decode(from: value, root: "attributes").note)
		}
	}
}

/**
The inline attributes of a note, like `^[Spotlight](note: "The search of macOS.")`.
*/
@Frontmatter
struct InlineNoteAttributes {
	@NonEmpty var note: String
}

extension Markdown.Text {
	/**
	The text with each keyboard shortcut, like `++Command+K++`, as its keys, like `Command+K`.
	*/
	var plainString: String {
		string[...].keyboardShortcutParts.map { part in
			switch part {
			case .text(let text):
				String(text)
			case .shortcut(let text, let openingPunctuation, let punctuation):
				String(openingPunctuation + text + punctuation)
			}
		}.joined()
	}
}

extension Substring {
	/**
	A fragment of text or a complete keyboard shortcut with the opening and closing punctuation that stays on its line. The closing punctuation can start with the rest of a word, like `-click`.
	*/
	enum KeyboardShortcutPart {
		case text(Substring)
		case shortcut(text: Substring, openingPunctuation: Substring, closingPunctuation: Substring)
	}

	/**
	The punctuation that must not end a line, like the parenthesis before a keyboard shortcut.
	*/
	private static let openingShortcutPunctuation: Set<Character> = ["(", "“", "‘"]

	/**
	The text that must not start a line after a keyboard shortcut: the rest of a word, like `-click` in `++Command++-click`, and the closing punctuation, like a comma.
	*/
	nonisolated(unsafe) private static let closingShortcutText = /(?:-\p{L}[\p{L}\-]*)?[,.;:!?)”’]*/

	// The rest of the keys is lazy too, so a shortcut of one key, like `++Q++`, ends at its own plus signs, not at the ones of the next shortcut on the line. Public, so the checks of the content find the same shortcuts.
	nonisolated(unsafe) public static let keyboardShortcut = /\+\+(\S(?:[^\n]*?\S)??)\+\+/

	/**
	The text in parts: plain text, and the keys of each keyboard shortcut written as `++Command+K++`. The `++` must not touch a letter, a digit, or another `+`, so `C++` stays text.
	*/
	var keyboardShortcutParts: [KeyboardShortcutPart] {
		// Most text has no shortcut, and the search is slow.
		guard contains("++") else {
			return [.text(self)]
		}

		var parts = [KeyboardShortcutPart]()
		var remainder = self

		while let match = remainder.firstMatch(of: Self.keyboardShortcut) {
			let before = remainder[..<match.range.lowerBound].last
			let after = remainder[match.range.upperBound...].first

			guard
				before.map({ !$0.isLetter && !$0.isNumber && $0 != "+" }) ?? true,
				after.map({ !$0.isLetter && !$0.isNumber && $0 != "+" }) ?? true
			else {
				// Only the opening `++` is text, as the closing one can open a shortcut.
				let openingEnd = remainder.index(match.range.lowerBound, offsetBy: 2)
				parts.append(.text(remainder[..<openingEnd]))
				remainder = remainder[openingEnd...]
				continue
			}

			let beforeShortcut = remainder[..<match.range.lowerBound]
			let openingPunctuation = beforeShortcut.suffix(beforeShortcut.reversed().prefix { Self.openingShortcutPunctuation.contains($0) }.count)
			let text = beforeShortcut.dropLast(openingPunctuation.count)
			if !text.isEmpty {
				parts.append(.text(text))
			}

			let afterShortcut = remainder[match.range.upperBound...]
			let punctuation = afterShortcut.prefixMatch(of: Self.closingShortcutText)?.output ?? ""
			parts.append(.shortcut(text: match.1, openingPunctuation: openingPunctuation, closingPunctuation: punctuation))
			remainder = afterShortcut.dropFirst(punctuation.count)
		}

		if !remainder.isEmpty {
			parts.append(.text(remainder))
		}

		return parts
	}

	/**
	Whether the text has a `++` that starts a keyboard shortcut without its closing `++`, like in `Press ++Command+N to …`: a `++` that does not touch a letter, a digit, or another `+` before it, with a key right after it. So `C++` and `a ++ b` are text. For the plain parts of ``keyboardShortcutParts``. Limitation: a `++` before a word in plain text, like the increment `++index`, is reported too. Write it as code.
	*/
	var hasUnclosedKeyboardShortcut: Bool {
		ranges(of: "++").contains { range in
			let before = self[..<range.lowerBound].last
			let after = self[range.upperBound...].first

			guard
				let after,
				!after.isWhitespace,
				after != "+"
			else {
				return false
			}

			return before.map { !$0.isLetter && !$0.isNumber && $0 != "+" } ?? true
		}
	}
}

extension String {
	/**
	CommonMark accepts LF, CRLF, and lone CR as line endings. Use LF so the source lines match the parsed tree.
	*/
	fileprivate var normalizingMarkdownLineEndings: String {
		normalizingWindowsLineEndings.replacing("\r", with: "\n")
	}

	/**
	The text with the punctuation of the source, which smart punctuation changed: `…` to `...`, dashes to `--` and `---`, and typographic quotes to straight quotes. For text that is not prose, like a key.
	*/
	public var removingSmartPunctuation: String {
		replacing("…", with: "...")
			.replacing("—", with: "---")
			.replacing("–", with: "--")
			.replacing("‘", with: "'")
			.replacing("’", with: "'")
			.replacing("“", with: "\"")
			.replacing("”", with: "\"")
	}

	fileprivate var isOnlyHTMLComments: Bool {
		removingHTMLComments.allSatisfy(\.isWhitespace)
	}
}

extension Markup {
	/**
	The text content: text, inline code, and the text inside emphasis and links. HTML tags are left out.
	*/
	public func plainText(includingImageDescriptions: Bool) -> String {
		switch self {
		// A keyboard shortcut in text, like `++Command+K++`, is its keys.
		case let text as Markdown.Text:
			text.plainString
		case let code as InlineCode:
			code.code
		case is SoftBreak, is LineBreak:
			" "
		case is InlineHTML:
			""
		case is Markdown.Image where !includingImageDescriptions:
			""
		default:
			children.map { $0.plainText(includingImageDescriptions: includingImageDescriptions) }.joined()
		}
	}
}

extension MarkdownDocument {
	/**
	The HTML as content of a page, which adds the styles and scripts that the Markdown uses to the page.
	*/
	public var content: MarkdownContent {
		MarkdownContent(blocks: blocks[...], trailingHTML: popovers, resources: resources)
	}

	/**
	The ``inlineHTML`` as content of a page.
	*/
	public var inlineContent: MarkdownContent {
		MarkdownContent(html: inlineHTML, resources: resources)
	}

	/**
	The content as the items of a list: each paragraph starts an item, and the blocks after it, like a list, stay in its item. An item that is only a paragraph is without the paragraph around it, like ``inlineContent``.
	*/
	public var paragraphItems: [MarkdownContent] {
		var items = [[Block]]()

		for block in blocks where !block.isEmpty {
			if items.isEmpty || block.inlineParagraphContentHTML != nil {
				items.append([block])
			} else {
				items[items.count - 1].append(block)
			}
		}

		return items.enumerated().map { index, item in
			let inlineHTML = item.count == 1 ? item[0].inlineParagraphContentHTML : nil
			let blocks = inlineHTML.map { [Block(kind: .other, html: $0)] } ?? item

			return MarkdownContent(
				blocks: blocks[...],
				trailingHTML: index == items.count - 1 ? popovers : .empty,
				resources: resources
			)
		}
	}

	/**
	The first paragraph without the `<p>` tags, and the content after it, so a page can show the introduction apart from the rest, like at the top of an app page. `nil` when the document does not start with a paragraph. HTML comments before the paragraph do not count, as the renderer leaves out comments. Each part adds the styles and scripts of the whole document, so either part can be shown alone.
	*/
	public var contentSeparatingIntroduction: (introduction: MarkdownContent, remainder: MarkdownContent)? {
		guard introduction != nil else {
			return nil
		}

		return content.separatingIntroduction
	}

	/**
	The content before the level 2 heading with the ID, and the content from that heading on (``MarkdownContent/separated(beforeHeading:)``).
	*/
	public func contentSeparated(beforeHeading id: ElementID) -> (before: MarkdownContent, after: MarkdownContent)? {
		content.separated(beforeHeading: id)
	}

	/**
	The content separated before each level 2 heading with one of the IDs (``MarkdownContent/separated(beforeHeadings:)``).
	*/
	public func contentSeparated(beforeHeadings ids: [ElementID]) -> [MarkdownContent]? {
		content.separated(beforeHeadings: ids)
	}
}

/**
Rendered Markdown as content of a page. It adds the styles and scripts that the Markdown uses, like those of its block directives, to the page that shows it, like a preference in SwiftUI, as the Markdown renders before the page.

It keeps the top-level blocks of the document (``MarkdownDocument/blocks``), so a page can split it by its blocks, not by searching the HTML. Each part adds the styles and scripts of the whole document, so any part can be shown alone.
*/
public struct MarkdownContent: HTML, Sendable {
	let blocks: ArraySlice<MarkdownDocument.Block>

	/**
	The HTML after the blocks, like the popovers of the footnotes, which stays with the last part when the content is split.
	*/
	let trailingHTML: HTMLFragment

	let resources: PageResources

	init(blocks: ArraySlice<MarkdownDocument.Block>, trailingHTML: HTMLFragment, resources: PageResources) {
		self.blocks = blocks
		self.trailingHTML = trailingHTML
		self.resources = resources
	}

	/**
	Content that is not split, like a short inline text.
	*/
	init(html: HTMLFragment, resources: PageResources) {
		self.init(blocks: [MarkdownDocument.Block(kind: .other, html: html)], trailingHTML: .empty, resources: resources)
	}

	public var html: HTMLFragment {
		HTMLFragment(rawValue: blocks.map(\.html.rawValue).joined() + trailingHTML.rawValue)
	}

	public var body: HTMLRaw {
		PageResources.current?.include(resources)
		return HTMLRaw(html.rawValue)
	}

	/**
	The first paragraph without the `<p>` tags, and the content after it. `nil` when the first block that shows something is not a paragraph.
	*/
	var separatingIntroduction: (introduction: Self, remainder: Self)? {
		guard
			let index = blocks.firstIndex(where: { !$0.isEmpty }),
			let introduction = blocks[index].paragraphContentHTML
		else {
			return nil
		}

		return (Self(html: introduction, resources: resources), Self(blocks: blocks[(index + 1)...], trailingHTML: trailingHTML, resources: resources))
	}

	/**
	The content before the level 2 heading with the ID, and the content from that heading on, so a page can show something between them, like the reviews of an app after its description. `nil` when the content has no level 2 heading with the ID at the top level. A heading inside other markup, like a block directive, is not a place to split.
	*/
	public func separated(beforeHeading id: ElementID) -> (before: Self, after: Self)? {
		guard let index = blocks.firstIndex(where: { $0.kind == .heading(level: .h2, id: id) }) else {
			return nil
		}

		return split(at: index)
	}

	/**
	The content before the first level 2 heading at the top level, like the description of an app before its first section, and the content from that heading on. `nil` without one.
	*/
	public var separatedBeforeFirstSection: (before: Self, after: Self)? {
		guard let index = blocks.firstIndex(where: { $0.headingLevel == .h2 }) else {
			return nil
		}

		return split(at: index)
	}

	/**
	The content separated before each level 2 heading with one of the IDs, in their order, so a page can show something between several sections, like the numbers and the projects on the about page. It has one part more than the IDs: the content before the first heading, and the content from each heading to the next. `nil` when one of the IDs has no level 2 heading at the top level, or the headings are in another order.
	*/
	public func separated(beforeHeadings ids: [ElementID]) -> [Self]? {
		var parts = [Self]()
		var remainder = self

		for id in ids {
			guard let index = remainder.blocks.firstIndex(where: { $0.kind == .heading(level: .h2, id: id) }) else {
				return nil
			}

			let (before, after) = remainder.split(at: index)
			parts.append(before)
			remainder = after
		}

		return parts + [remainder]
	}

	/**
	Splits without losing collected styles or duplicating trailing popovers, which belong only to the last part of a document.
	*/
	private func split(at index: ArraySlice<MarkdownDocument.Block>.Index) -> (before: Self, after: Self) {
		(Self(blocks: blocks[..<index], trailingHTML: .empty, resources: resources), Self(blocks: blocks[index...], trailingHTML: trailingHTML, resources: resources))
	}
}

extension Markdown.Link {
	/**
	Creates a Markdown link from a typed destination and a plain-text label.
	*/
	public init(destination: LinkDestination, text: String) {
		self.init(destination: destination.description, Markdown.Text(text))
	}
}
