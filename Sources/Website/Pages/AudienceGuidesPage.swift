import Elementary
import Foundation
import SiteKit

/**
The guides for one audience (``Guide/Audience``), like the guides for people who come from Windows, the settings that most people change on a new Mac, the things that a Mac does without being asked, or the built-in keyboard shortcuts: the guides with the key of the audience in their frontmatter, like `isForWindowsUsers: true` or a `shortcut`, in a list (``GuideList``) or a table with a row for each guide (``Guide/Audience/Presentation``). The guides stay in their topics on ``GuidesPage``, which links to this page.

The site only has the page when a guide is for it (``Site/specialPages``).
*/
struct AudienceGuidesPage: Page {
	let audience: Guide.Audience
	let content: SiteContent

	var path: RoutePath {
		audience.path
	}

	var searchKeywords: [String] {
		audience.searchKeywords
	}

	private var guides: [Guide.Resolved] {
		content.guides(for: audience)
	}

	/**
	The list, table, or both, as shown on the page and in its Markdown copy.
	*/
	var presentation: Guide.Audience.Presentation {
		audience.presentation(guides: guides)
	}

	/**
	The table above the guides, with the tags and the links of the guides by their slugs, like `<guide:cut-and-paste-files-mac>`, which go to the pages of the guides (``publishedGuideReference(to:)``). The table is Markdown of code, so it has no file to resolve its links, and a link to a guide that is not published is a problem of the document, which a test checks.
	*/
	func renderedTable(_ markdown: String) -> MarkdownDocument {
		var options = MarkdownDocument.Options.site
		options.linkTags = .site(project: content.project)
		options.resolveLink = { [self] (destination: String) throws(ContentError) in
			try publishedGuideReference(to: destination)?.href ?? destination
		}

		return MarkdownDocument(parsing: markdown, options: options)
	}

	/**
	The published guide reference, with its fragment, like `#steps` (``Guide/LinkReference``). Returns `nil` for other links, and throws when a guide reference is invalid or its guide is not published.
	*/
	func publishedGuideReference(to destination: String) throws(ContentError) -> Guide.LinkReference? {
		guard
			let tag = LinkTagScheme.split(destination),
			tag.scheme == .guide
		else {
			return nil
		}

		let reference = try Guide.LinkReference(target: tag.target)

		guard content.guides.contains(where: { $0.guide.slug == reference.slug }) else {
			throw ContentError(reason: "The link `\(destination)` goes to a guide that is not published.")
		}

		return reference
	}

	var sitemapEntry: SitemapEntry {
		guides.map(\.guide).listSitemapEntry
	}

	var metadata: PageMetadata {
		PageMetadata(
			title: audience.title,
			description: audience.intro,
			feeds: [SiteFeed.newGuides.link]
		)
	}

	/**
	The list of guides, as the page is a part of it, like a category page is a part of the apps (``AppCategoryPage``).
	*/
	var parents: [LabeledLink] {
		[.guides]
	}

	/**
	The icons of the apps with the most guides on the page, or for the keyboard shortcuts, the keys of Shift+Command+5, which takes a screenshot, so a shared link looks like what it is, and the introduction of the page.
	*/
	var socialImage: SocialImage {
		let artwork: OpenGraphCard.Artwork = audience == .keyboardShortcuts ? .keys(["⇧", "⌘", "5"]) : .icons(ofMostCommon: guides.map(\.app), project: content.project)
		return .card(OpenGraphCard(page: self, artwork: artwork))
	}

	var body: some HTML {
		let presentation = presentation
		let table = presentation.tableMarkdown
		let list = presentation.guideList
		// The title says “Mac”, so the titles of the guides leave it out.
		let omitsMac = audience.title.hasWord("Mac")

		// A page without the list of guides has only the table, so it is in the column of prose, like a guide.
		return GuideListPage(title: audience.title, intro: audience.intro, isWide: list != nil, path: path, siteContent: content) {
			if let keyboardNote = audience.keyboardNote {
				KeyboardComparison(note: keyboardNote)
			}

			if let table {
				// At the start of the column, like the title and the guides, not in the centered column of prose with its own space at the sides.
				Prose(markdown: renderedTable(table).content)
					.style {
						let style = $0
							.margin(.horizontal, .zero)
							.padding(.horizontal, .zero)
							.from(.tablet) {
								$0.margin(.top, .rootEm(5))
							}

						// In the column of prose, the table hangs into the space at its sides, like the tables of the guides.
						guard list != nil else {
							return style.shortcutTables()
						}

						// The wide column has no space at its sides for the table to hang into (``Style/widerThanProse()``), so its edges line up with the title and the guides.
						return style.from(.proseWithGutters) {
							$0.nested(ProseStyles.tableContainer.selector) {
								$0.margin(.horizontal, .zero)
							}
						}
					}
			}

			// The first rows are in view when the page opens, unless a table is above them. A table with a row for each guide, like the shortcuts, is the list.
			// A long list is in groups by topic, with the titles of the topics of the list of all guides (``Guide/Audience/Presentation/guideGroups``), which also keep the guides apart from the table above them.
			if let groups = presentation.guideGroups {
				div {
					for (index, group) in groups.enumerated() {
						Section(group.topic?.title ?? "Other Guides", id: group.topic?.id ?? ElementID("other-guides"), link: group.topic?.path) {
							GuideList(guides: group.guides, headingLevel: .h3, isAboveFold: table == nil && index == 0, omitsMac: omitsMac)
						}
					}
				}
				.style {
					$0
						.guideTopicSections()
						.from(.tablet) {
							$0.margin(.top, .rootEm(5))
						}
				}
			} else if let list {
				GuideList(guides: list, headingLevel: .h2, isAboveFold: table == nil, omitsMac: omitsMac)
					// From tablets, the space below the introduction is larger than the space between the guides, like on the blog index.
					.style {
						$0.from(.tablet) {
							$0.margin(.top, .rootEm(5))
						}
					}
			}

			// The next page for the same visitor (``Guide/Audience/next``), like the links at the end of a guide, when that page has guides.
			if
				let next = audience.next,
				content.audiencesWithGuides.contains(next)
			{
				p {
					a(.href(.path(next.path))) {
						next.title
					}
					.style {
						$0.guideEndLink()
					}
				}
				.style {
					$0
						.margin(top: .rootEm(4), horizontal: .zero, bottom: .zero)
						.textStyle(.body)
						.hstack(justification: .center)
				}
			}
		}
	}
}

extension Style {
	/**
	The tables of the keyboard shortcuts, one for each topic, which read as one table with the topics as its headings. The column of the shortcuts is a little wider than its longest shortcut, `Option+Shift+Command+V`, in all the tables, so the tasks start at the same place and have the rest of the width. A longer shortcut would make the column of only its table wider, so make the width larger for it. Only the first table shows the header, as the others have the same columns, and screen readers still read it in each table.
	*/
	fileprivate func shortcutTables() -> Self {
		descendants(":is(th, td):first-child") {
			$0
				// On phones, where the modifier keys show only their glyphs.
				.frame(width: .rootEm(9.5))
				// The space to the tasks is the padding of their column.
				.padding(.trailing, .zero)
				.from(.smallTablet) {
					$0.frame(width: .rootEm(18.5))
				}
		}
		.descendants("\(class: ProseStyles.tableContainer) ~ \(class: ProseStyles.tableContainer) thead") {
			$0.visuallyHidden()
		}
	}
}

/**
The bottom row of the keyboard of a Windows PC above the bottom row of the keyboard of a Mac laptop, with Ctrl and Command in the same accent, so a person who comes from Windows sees where Ctrl has moved, and the sentence that says it below them (``Guide/Audience/keyboardNote``). The keys are HTML, not an image, so they follow dark mode. They only show what the sentence says, so screen readers read only the sentence. On phones, the modifier keys of the Mac show only their glyphs, so the row fits.
*/
private struct KeyboardComparison: HTML {
	private enum Key {
		case key(String, glyph: String? = nil, isHighlighted: Bool = false)
		case spaceBar
	}

	private static let rows: [(label: String, keys: [Key])] = [
		(
			label: "On a Windows PC",
			keys: [
				.key("Ctrl", isHighlighted: true),
				.key("Win"),
				.key("Alt"),
				.spaceBar,
				.key("Alt"),
				.key("Ctrl", isHighlighted: true),
			]
		),
		(
			label: "On a Mac laptop",
			keys: [
				.key("fn"),
				.key("Control", glyph: "⌃"),
				.key("Option", glyph: "⌥"),
				.key("Command", glyph: "⌘", isHighlighted: true),
				.spaceBar,
				.key("Command", glyph: "⌘", isHighlighted: true),
				.key("Option", glyph: "⌥"),
			]
		),
	]

	let note: String

	var body: some HTML<HTMLTag.figure> {
		figure {
			div {
				for row in Self.rows {
					p {
						row.label
					}
					.style(Styles.label)

					div {
						for key in row.keys {
							KeyCap(key: key)
						}
					}
					.style(Styles.row)
				}
			}
			.accessibilityHidden()

			figcaption {
				note
			}
			.style {
				$0
					.margin(.top, .rootEm(1.25))
					.secondaryText(.body)
					// Two lines of about the same length, so a word or two are not alone on the second.
					.textWrap(.balance)
			}
		}
		// Apart from the introduction above it, and as wide as the column of prose, like the table of the Mac words below it.
		.style {
			$0
				.margin(top: .rootEm(2), horizontal: .zero, bottom: .zero)
				.frame(maxWidth: .rootEm(48))
				.padding(vertical: .rootEm(1.5), horizontal: .boxInset)
				.from(.tablet) {
					$0.margin(.top, .rootEm(4))
				}
				.cardSurface(isInteractive: false)
				.cornerRadius(.boxRadius)
		}
	}

	private struct KeyCap: HTML {
		let key: Key

		var body: some HTML {
			switch key {
			case .key(let name, let glyph, let isHighlighted):
				span {
					if let glyph {
						span {
							glyph
						}
					}

					span {
						name
					}
					.style(Styles.name, when: glyph != nil)
				}
				.style(Styles.key)
				.style(Styles.highlighted, when: isHighlighted)
			case .spaceBar:
				span {}
					.style(Styles.key)
					.style(Styles.spaceBar)
			}
		}
	}

	private enum Styles: String, StyleSet {
		case label
		case row
		case key
		case name
		case spaceBar
		case highlighted

		var style: Style {
			switch self {
			case .label:
				Style()
					.margin(top: .zero, horizontal: .zero, bottom: .rootEm(0.5))
					.secondaryText()
			case .row:
				// Less space between the keys on phones, so the seven keys of the Mac fit.
				Style()
					.hstack(spacing: .rootEm(0.375))
					.margin(.bottom, .rootEm(1.25))
					.lastChild {
						$0.margin(.bottom, .zero)
					}
					.below(.smallTablet) {
						$0.gap(.rootEm(0.25))
					}
			case .key:
				// A key cap: a lighter face than the box, with a thicker edge at the bottom, like the keys of the text (``ProseStyles``).
				Style()
					.flex(1)
					// As wide as its name at least, like “Command”, so the name stays in the key on a narrow screen.
					.frame(minWidth: .minimumContent, minHeight: .rootEm(3.25))
					.vstack(alignment: .center, justification: .center)
					.padding(.horizontal, .rootEm(0.25))
					.border(.separator)
					.border(.bottom, .separator, width: .pixels(3))
					.cornerRadius(.rootEm(0.5))
					.background(.pageBackground)
					.font(.footnote)
					.lineHeight(1.25)
					.textAlign(.center)
					.color(.bodyText)
					.below(.smallTablet) {
						$0.frame(minHeight: .rootEm(2.5))
					}
			case .name:
				// On phones, a modifier key of the Mac shows only its glyph, like the keys of a table of shortcuts.
				Style().below(.smallTablet) {
					$0.hidden()
				}
			case .spaceBar:
				Style().flex(4)
			case .highlighted:
				Style()
					.borderColor(.accentMark)
					.background(Color.pageAccent.opacity(0.12), dark: Color.darkModeHighlightAccent.opacity(0.2))
					.color(.accentText)
					.fontWeight(.semibold)
			}
		}
	}
}
