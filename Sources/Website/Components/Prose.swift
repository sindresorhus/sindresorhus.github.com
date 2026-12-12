import Elementary
import SiteKit

/**
Long-form text with typographic styles, like rendered Markdown.

Components inside it keep their own styles, because the prose styles are in an earlier cascade layer.
*/
struct Prose<Content: HTML>: HTML {
	enum Variant {
		case standard

		/**
		A blog post, with colored links and typographic refinements.
		*/
		case article
	}

	let variant: Variant
	let content: Content

	init(variant: Variant = .standard, @ContentBuilder content: () -> Content) {
		self.variant = variant
		self.content = content()
	}

	var body: some HTML<HTMLTag.div> {
		// A link in the text to an app page, a question of an FAQ, or a shared shortcut shows a preview of it under the pointer (``LinkPreview``).
		div(.hook(LinkPreview.Hooks.linkPreviews)) {
			content
		}
		.style(ProseStyles.root)
		.style(ProseStyles.article, when: variant == .article)
	}
}

extension Prose where Content == MarkdownContent {
	/**
	Rendered Markdown, which adds the styles of its block directives to the page.
	*/
	init(markdown: MarkdownContent, variant: Variant = .standard) {
		self.init(variant: variant) {
			markdown
		}
	}
}

/**
The styles of prose and of the markup that the Markdown renderer creates, like alerts and collapsible sections. ``SiteKit/MarkdownTheme/site`` gives the markup these classes.

The styles of each topic are in their own file.
*/
enum ProseStyles: String, StyleSet {
	case root
	case article

	case footnoteReference
	case popover
	case keySeparator
	case controlKey
	case optionKey
	case shiftKey
	case commandKey
	case functionKey
	case returnKey
	case tabKey
	case escapeKey
	case deleteKey
	case keyboardShortcut
	case keyboardShortcutWithPunctuation
	case menuPathItem
	case menuPathSeparator
	case hyphenatedWord
	case linkIcon
	case linkIconSpace
	case linkTag
	case shortCode
	case colorSwatch
	case tableContainer
	case alert
	case alertNote
	case alertTip
	case alertImportant
	case alertWarning
	case alertCaution
	case alertTitle
	case alertIcon
	case collapsibleSections
	case collapsibleSection
	case collapsibleSummary
	case collapsibleTitle
	case collapsibleChevron
	case collapsibleContent
	case collapsibleMoreLink
	case anchoredHeading
	case anchoredSection
	case headingAnchor
	case listSubtitle
	case listDescription
	case commandList
	case describedList
	case boldLabel
	case leadIn
	case sideNote
	case quoteSource
	case headingGroup

	/**
	Every style is scoped, so the closest one wins over the prose root, like an alert inside prose, as the nearest scope wins when specificity is equal.

	The prose stops at the box to get an app, which a guide shows between its paragraphs, so the box looks like at the end of the app page, and the images and text of the prose do not change its badges and spacing.
	*/
	var style: Style {
		definition.scoped(until: AppCallToAction.Styles.root.selector)
	}

	private var definition: Style {
		switch self {
		case .root:
			Self.typography
				.combined(with: Self.tables)
				.combined(with: Self.spacing)
				.combined(with: Self.keyboardKeys)
		case .article:
			Self.articleStyle
		case .footnoteReference:
			Self.footnoteReferenceStyle
		case .popover:
			Self.popoverStyle
		case .keySeparator:
			Self.keySeparatorStyle
		case .controlKey:
			Self.modifierKeyStyle(.control)
		case .optionKey:
			Self.modifierKeyStyle(.option)
		case .shiftKey:
			Self.modifierKeyStyle(.shift)
		case .commandKey:
			Self.modifierKeyStyle(.command)
		case .functionKey:
			Self.keyWithGlyphStyle(.function)
		case .returnKey:
			Self.keyWithGlyphStyle(.return)
		case .tabKey:
			Self.keyWithGlyphStyle(.tab)
		case .escapeKey:
			Self.keyWithGlyphStyle(.escape)
		case .deleteKey:
			Self.deleteKeyStyle
		case .keyboardShortcut:
			Self.keyboardShortcutStyle
		case .keyboardShortcutWithPunctuation:
			Self.keyboardShortcutWithPunctuationStyle
		case .menuPathItem:
			Self.menuPathItemStyle
		case .menuPathSeparator:
			Self.menuPathSeparatorStyle
		case .hyphenatedWord:
			Self.hyphenatedWordStyle
		// The icon of an app before a link to its page stays on one line with the first word of the link (``SiteKit/MarkdownElement/linkIcon``). Around a link with the parenthesis before it, the text of the link after its first word can still wrap.
		case .linkIcon:
			Style()
				.textWrap(.nowrap)
				.children("a") {
					$0.textWrap(.wrap)
				}
		// The space before that icon (``SiteKit/MarkdownElement/linkIconSpace``).
		case .linkIconSpace:
			Style().wordSpacing(.em(0.2))
		case .linkTag:
			Self.linkTagStyle
		// Short inline code stays on one line (``SiteKit/MarkdownElement/shortCode``).
		case .shortCode:
			Style().textWrap(.nowrap)
		// The dot of a hex color before its code (``SiteKit/MarkdownElement/colorSwatch``), about as high as the digits.
		case .colorSwatch:
			Style()
				.display(.inlineBlock)
				.frame(size: .em(0.75))
				.margin(.trailing, .em(0.3))
				.verticalAlign(.em(-0.05))
		case .tableContainer:
			Self.tableContainerStyle
		case .alert:
			Self.alertStyle
		case .alertNote:
			Self.alertStyle(.note)
		case .alertTip:
			Self.alertStyle(.tip)
		case .alertImportant:
			Self.alertStyle(.important)
		case .alertWarning:
			Self.alertStyle(.warning)
		case .alertCaution:
			Self.alertStyle(.caution)
		case .alertTitle:
			Self.alertTitleStyle
		case .alertIcon:
			Self.alertIconStyle
		case .collapsibleSections:
			Self.collapsibleSectionsStyle
		case .collapsibleSection:
			Self.collapsibleSectionStyle
		case .collapsibleSummary:
			Self.collapsibleSummaryStyle
		case .collapsibleTitle:
			Self.collapsibleTitleStyle
		case .collapsibleChevron:
			Self.collapsibleChevronStyle
		case .collapsibleContent:
			Self.collapsibleContentStyle
		case .collapsibleMoreLink:
			Self.collapsibleMoreLinkStyle
		case .anchoredHeading:
			Self.anchoredHeadingStyle
		case .anchoredSection:
			Self.anchoredSectionStyle
		case .headingAnchor:
			Self.headingAnchorStyle
		case .listSubtitle:
			Self.listSubtitleStyle
		case .listDescription:
			Self.listDescriptionStyle
		case .commandList:
			Self.commandListStyle
		// The space of its items is in the rules of the prose (``typography``), as the nested list of an item has the space of list items there.
		case .describedList:
			Style()
		case .boldLabel:
			Self.boldLabelStyle
		// A paragraph that ends with a colon has no style of its own, but the block below it has no space above it (``Style/proseBlockMargin()``).
		case .leadIn:
			Style()
		case .sideNote:
			Self.sideNoteStyle
		case .quoteSource:
			Self.quoteSourceStyle
		case .headingGroup:
			Self.headingGroupStyle
		}
	}
}

extension MarkdownTheme {
	/**
	The classes of the site's styles for the markup that the Markdown renderer creates.
	*/
	static let site = Self { element in
		switch element {
		case .alert(let kind):
			"\(ProseStyles.alert.className) \(kind.style.className)"
		case .alertTitle:
			ProseStyles.alertTitle.className
		case .alertIcon:
			ProseStyles.alertIcon.className
		case .footnoteReference:
			ProseStyles.footnoteReference.className
		// The text of a note is an `InlineNote`, with its own styles.
		case .inlineNote:
			""
		// A note has the popover of a footnote.
		case .footnotePopover, .inlineNotePopover:
			ProseStyles.popover.className
		case .keySeparator:
			ProseStyles.keySeparator.className
		case .modifierKey(let modifier):
			modifier.style.className
		case .keyWithGlyph(let key):
			key.style.className
		case .deleteKey:
			ProseStyles.deleteKey.className
		case .keyboardShortcut:
			ProseStyles.keyboardShortcut.className
		case .keyboardShortcutWithPunctuation:
			ProseStyles.keyboardShortcutWithPunctuation.className
		case .menuPathItem:
			ProseStyles.menuPathItem.className
		case .menuPathSeparator:
			ProseStyles.menuPathSeparator.className
		case .hyphenatedWord:
			ProseStyles.hyphenatedWord.className
		case .linkIcon:
			ProseStyles.linkIcon.className
		case .linkIconSpace:
			ProseStyles.linkIconSpace.className
		case .linkTag:
			ProseStyles.linkTag.className
		case .shortCode:
			ProseStyles.shortCode.className
		case .colorSwatch:
			ProseStyles.colorSwatch.className
		case .tableContainer:
			ProseStyles.tableContainer.className
		case .collapsibleSections:
			ProseStyles.collapsibleSections.className
		case .collapsibleSection:
			ProseStyles.collapsibleSection.className
		case .collapsibleSummary:
			ProseStyles.collapsibleSummary.className
		case .collapsibleTitle:
			ProseStyles.collapsibleTitle.className
		case .collapsibleChevron:
			ProseStyles.collapsibleChevron.className
		case .collapsibleContent:
			ProseStyles.collapsibleContent.className
		case .collapsibleMoreLink:
			ProseStyles.collapsibleMoreLink.className
		case .anchoredHeading:
			ProseStyles.anchoredHeading.className
		case .anchoredSection:
			ProseStyles.anchoredSection.className
		case .headingAnchor:
			ProseStyles.headingAnchor.className
		case .listSubtitle:
			ProseStyles.listSubtitle.className
		case .listDescription:
			ProseStyles.listDescription.className
		case .commandList:
			ProseStyles.commandList.className
		case .describedList:
			ProseStyles.describedList.className
		case .boldLabel:
			ProseStyles.boldLabel.className
		case .leadIn:
			ProseStyles.leadIn.className
		case .sideNote:
			ProseStyles.sideNote.className
		case .quoteSource:
			ProseStyles.quoteSource.className
		case .headingGroup:
			ProseStyles.headingGroup.className
		}
	}
}
