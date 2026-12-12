import Elementary
import Foundation
import Markdown
import SiteKit

/**
A small preview of what a link in prose goes to, which shows when the pointer rests on the link, like the page previews of Wikipedia. So a visitor sees what the link adds without leaving the page. It has four kinds of links (``Content``):

- A link to the page of an app, like “Velja” on the tiny apps page: the icon, the name, the subtitle, and the platforms, the price, and the trial.
- A link to a question of an FAQ, on the same page or on another page, like `/apps/faq#refund`: the question, the start of the answer (also when the answer starts with a list), and the name of the FAQ.
- A link to a guide, like `/guides/flush-dns-cache-mac`: the icon of its first app, the title, and the short answer (`description`).
- A link to a shared shortcut in a sentence, like “this (iOS)”: the icon and the name of the shortcut from iCloud (``Shortcut``).

`site.js` loads the previews at the first hover, from the path that the template has (``dataPath``), and shows a copy of the template next to the link. The preview only adds to the link, which still opens the page, so it is not focusable, and screen readers skip it. Only with a precise pointer that can hover: on a touch screen, a tap opens the page at once.
*/
struct LinkPreview: HTML {
	var body: some HTML {
		template(.id(IDs.template), .hook(Hooks.data, value: Self.dataPath.description)) {
			// A manual popover, so it does not close an open footnote or inline note.
			div(.popover(.manual)) {
				img(.part(Parts.icon), .alt(""), .width(48), .height(48))
					.style(Styles.icon)

				span {
					span(.part(Parts.name)) {}
						.style(Styles.name)

					span(.part(Parts.subtitle)) {}
						.style(Styles.subtitle)

					span(.part(Parts.facts)) {}
						.style(Styles.facts)
				}
			}
			.accessibilityHidden()
			.style(Styles.card)
		}
	}

	/**
	The IDs that the scripts of the component find elements by.
	*/
	enum IDs: String, ScriptIDSet {
		case template = "link-preview-template"
	}

	/**
	The data attributes that the scripts of the component find elements by.
	*/
	enum Hooks: String, ScriptDataAttributeSet {
		/**
		The text whose links show the preview, like prose.
		*/
		case linkPreviews = "link-previews"

		/**
		A box inside that text that already shows the app of its links, like the box to get the app of a guide, or a link that already shows what it goes to, like the card of a shortcut, so the links show no preview.
		*/
		case noLinkPreview = "no-link-preview"

		/**
		On the template, with the path of the data of the previews (``dataPath``), which `site.js` loads at the first hover, so the path is only in Swift.
		*/
		case data = "link-preview-data"
	}

	/**
	The elements in the template that `site.js` fills.
	*/
	enum Parts: String, ElementPartSet {
		case icon
		case name
		case subtitle

		/**
		What the link goes to: for an app, the platforms, the price, and the trial, like “macOS · $10 · Free Trial”, for a question, its FAQ, like “General FAQ”, for a guide, “Guide”, and for a shortcut, “Shortcut”.
		*/
		case facts
	}

	enum Styles: String, StyleSet {
		case card
		case icon
		case name
		case subtitle
		case facts

		var style: Style {
			switch self {
			case .card:
				// Below the link, or above it when there is no space below, like a note. It starts where the link starts, so it does not hang into the margin of the page, or it ends where the link ends when there is no space to the right. The width is the width of its content, as the area from the link to the edge of the window would make it narrower. In a window that is too narrow for the two, it is centered below or above the link. It fades in, but does not move, and closes at once, and the pointer goes through it, as it only adds to the link.
				Style()
					.positionArea(.bottomSpanRight)
					.positionTryFallbacks(
						.flipBlock,
						.flipInline,
						.flipBlockAndInline,
						.bottom,
						.top
					)
					.inset(.auto)
					.margin(vertical: .pixels(8), horizontal: .zero)
					.frame(width: .maximumContent, maxWidth: .length(.min(.rootEm(22), .viewportWidth(100) - .rootEm(2))))
					.padding(.rootEm(0.875))
					.popoverSurface()
					.hstack(alignment: .center, spacing: .rootEm(0.875))
					.color(.bodyText)
					.allowsHitTesting(false)
					.transition(.opacity, timing: .easeOut(duration: .milliseconds(150)))
					.startingStyle {
						$0.opacity(0)
					}
			case .icon:
				// The icon of a shortcut is a square, so it gets the corners of an icon of the Shortcuts app. An app icon has its shape, with transparent corners, so the corners do not change it.
				Style()
					.frame(size: .rootEm(3))
					.flexShrink(0)
					.cornerRadius(.percent(22.5))
			case .name:
				Style()
					.display(.block)
					.fontWeight(.semibold)
					.color(.primaryText)
					.textWrap(.balance)
			case .subtitle:
				Style()
					.display(.block)
					.textStyle(.caption)
			case .facts:
				Style()
					.display(.block)
					.margin(.top, .rootEm(0.25))
					.font(size: TextSize.footnote.size, lineHeight: 1.4)
					.color(.secondaryText)
			}
		}
	}
}

extension LinkPreview {
	/**
	What the preview shows for a link, in `/link-previews.json`. The keys are the names of the ``Parts`` that `site.js` fills.
	*/
	struct Content: Encodable {
		/**
		The path of the icon. A question has none.
		*/
		var icon: RoutePath?

		let name: String
		var subtitle: String?

		/**
		The small text at the end, like “macOS · $10 · Free Trial”, “General FAQ”, or “Guide”.
		*/
		let facts: String
	}

	static let dataPath = #path("/link-previews.json")

	/**
	The previews by the link that shows them: the path of an app page, like `/dato`, the path and the fragment of a question, like `/apps/faq#refund`, the path of a guide, like `/guides/flush-dns-cache-mac`, or the link of a shared shortcut. Only the questions and the guides that a link in the content goes to have a preview, as the pages have more than a thousand questions, and the lists of guides show no preview.
	*/
	static func data(for content: SiteContent) -> Data {
		var previews = [String: Content]()

		for app in content.activeAppsWithPages {
			let facts = [
				app.operatingSystems,
				content.listing(of: app).paidPriceText ?? (app.isPaid ? nil : "Free"),
				app.hasTrial ? "Free Trial" : nil,
			]

			previews[LinkDestination.path(app.path).description] = Content(
				icon: app.iconPath,
				name: app.title,
				subtitle: app.subtitle,
				facts: facts.compactMap(\.self).joined(separator: " · ")
			)
		}

		for shortcut in content.apps.flatMap(\.shortcuts) {
			previews[shortcut.id.url.absoluteString] = Content(icon: shortcut.iconPath, name: shortcut.name, facts: "Shortcut")
		}

		var linkedPages = Set<RoutePath>()
		var linkedSections = Set<LinkDestination>()

		func collectReferences(in markdown: MarkdownDocument, on page: RoutePath) {
			for link in markdown.links {
				guard let destination = try? LinkDestination(validating: link.destination) else {
					continue
				}

				switch destination {
				case .path(let path, _, let fragment):
					// A guide preview uses its page path. A question preview also needs the fragment. The browser ignores the query for both.
					linkedPages.insert(path)
					if let fragment {
						linkedSections.insert(.path(path, fragment: fragment))
					}
				case .fragment(let fragment):
					// A same-page link, like `#refresh-interval` on the page of Dato, can show a question without requesting a page preview.
					linkedSections.insert(.path(page, fragment: fragment))
				case .url:
					if
						let id = Shortcut.ID(link: link.destination),
						let preview = previews[id.url.absoluteString]
					{
						previews[link.destination] = preview
					}
				}
			}
		}

		for document in content.documents {
			collectReferences(in: document.markdown, on: document.path)
		}

		// The feedback page shows the notes of the apps.
		for note in content.apps.compactMap(\.feedbackNote) {
			collectReferences(in: note, on: .feedback)
		}

		// The short answer of a guide (`description`), which the list of guides also shows, and the icon of the app that it is about. The lists of guides show no preview, so only the guides that a link in the content goes to are needed.
		for resolved in content.guides where linkedPages.contains(resolved.guide.path) {
			let guide = resolved.guide

			previews[LinkDestination.path(guide.path).description] = Content(
				icon: resolved.app.iconPath,
				name: guide.title,
				subtitle: guide.description,
				facts: "Guide"
			)
		}

		func addQuestions(_ questions: [SectionPreview], facts: String) {
			for question in questions {
				previews[question.destination.description] = Content(name: question.heading.text, subtitle: question.snippet, facts: facts)
			}
		}

		for app in content.activeAppsWithPages {
			addQuestions(app.faqQuestionPreviews(matching: linkedSections.contains), facts: "\(app.title) FAQ")
		}

		if let faq = content.page(.faq) {
			addQuestions(faq.faqQuestionPreviews(matching: linkedSections.contains), facts: "General FAQ")
		}

		return Data(JSONEncoder.pageJSON(previews).utf8)
	}
}

/**
A question or tip and its section. Search and link previews each read the text they need.
*/
struct SectionPreview {
	let heading: SiteKit.Heading
	let destination: LinkDestination
	fileprivate let blocks: ArraySlice<any BlockMarkup>

	var snippet: String? {
		blocks.previewText
	}

	/**
	The text of the whole section, including its subsections, for the site search.
	*/
	var searchText: String {
		blocks.map(\.searchText).joined(separator: " ")
	}
}

extension App {
	/**
	Previews of the questions of the app, including the questions the build adds.
	*/
	func faqQuestionPreviews(matching includes: (LinkDestination) -> Bool = { _ in true }) -> [SectionPreview] {
		file.sectionPreviews(
			faqHeadings,
			on: path,
			in: documentWithGeneratedSections,
			matching: includes
		)
	}

	/**
	Previews of the tips with a custom ID (``tipHeadings``), whose sections have the shape of a question and its answer.
	*/
	var tipPreviews: [SectionPreview] {
		file.sectionPreviews(tipHeadings, on: path, in: documentWithGeneratedSections)
	}
}

extension MarkdownPage {
	/**
	Previews of the level 3 questions of the general FAQ page.
	*/
	func faqQuestionPreviews(matching includes: (LinkDestination) -> Bool = { _ in true }) -> [SectionPreview] {
		file.sectionPreviews(
			markdown.headings.filter { $0.level == .h3 },
			on: path,
			in: file.parsedBody,
			matching: includes
		)
	}
}

extension MarkdownFile {
	/**
	Extracts previews only for the selected links, so pages without a match do not need to parse their answers.
	*/
	fileprivate func sectionPreviews(
		_ headings: [SiteKit.Heading],
		on page: RoutePath,
		in document: @autoclosure () -> Document,
		matching includes: (LinkDestination) -> Bool = { _ in true }
	) -> [SectionPreview] {
		let sections = headings.compactMap { heading -> (heading: SiteKit.Heading, destination: LinkDestination)? in
			let destination = LinkDestination.path(page, fragment: heading.id)
			return includes(destination) ? (heading, destination) : nil
		}

		guard !sections.isEmpty else {
			return []
		}

		let blocks = Array(document().blockChildren)
		return sections.map { heading, destination in
			SectionPreview(
				heading: heading,
				destination: destination,
				blocks: blocks.section(of: heading, in: self)
			)
		}
	}
}

extension [any BlockMarkup] {
	/**
	The blocks of the section, including its subsections. An authored heading without a custom ID is found by its source line, so questions with the same title keep their own answers.
	*/
	fileprivate func section(of section: SiteKit.Heading, in file: MarkdownFile) -> SubSequence {
		guard let heading = firstIndex(where: { block in
			guard let heading = block as? Markdown.Heading else {
				return false
			}

			if let id = heading.customID {
				return id == section.id
			}

			return section.line == file.line(of: heading)
		}) else {
			return []
		}

		return contentOfSection(afterHeadingAt: heading, level: section.level) { ($0 as? Markdown.Heading)?.headingLevel }
	}
}

extension ArraySlice<any BlockMarkup> {
	/**
	The start of a section as text for a preview, like the start of the answer of a question: the paragraphs and list items before the first subheading, shortened to a few lines. A list item is its first paragraph, and it gets a period when it has no punctuation mark at its end, so the items read as sentences. `nil` when the section has no such text, like an answer that is only an image. The site search shows it below a question too (``SiteSearch/Index``).
	*/
	fileprivate var previewText: String? {
		let paragraphs = prefix { !($0 is Markdown.Heading) }.flatMap { block -> [Paragraph] in
			switch block {
			// A paragraph that is only bold text is a label for the text below it, like `**macOS**`, not the start of the answer (the rule of the `boldLabel` class of the renderer).
			case let paragraph as Paragraph:
				paragraph.isBoldLabel ? [] : [paragraph]
			case let list as any ListItemContainer:
				list.children.compactMap { $0.child(at: 0) as? Paragraph }
			default:
				[]
			}
		}

		return paragraphs
			.map(\.previewText)
			.filter { !$0.isEmpty }
			.map { text in text.last.map { ".!?:…".contains($0) } == true ? text : "\(text)." }
			.joined(separator: " ")
			.nilIfEmpty?
			.shortenedForSnippet
	}
}

extension Markup {
	/**
	The text of the paragraphs in the markup, or of the paragraph itself, for the words of the site search, without code blocks and the syntax of the site (``Markdown/Paragraph/previewText``).
	*/
	var searchText: String {
		if let paragraph = self as? Paragraph {
			return paragraph.previewText
		}

		return descendants(of: Paragraph.self).map(\.previewText).joined(separator: " ")
	}
}

extension Paragraph {
	/**
	The text of the paragraph for a preview: without the syntax of the site, like a keyboard shortcut, and without the backticks of inline code. A tag is only its text, like “Guide”, as a preview is short.
	*/
	fileprivate var previewText: String {
		var rewriter = PlainMarkdownRewriter.site(project: nil)
		return ((rewriter.visit(self) as? Paragraph) ?? self).plainText(includingImageDescriptions: false)
	}
}
