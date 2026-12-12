import Elementary
import Foundation
import protocol Markdown.BlockMarkup
import protocol Markdown.InlineMarkup
import protocol Markdown.Markup
import protocol Markdown.MarkupRewriter
import struct Markdown.BlockDirective
import struct Markdown.Document
import struct Markdown.Emphasis
import struct Markdown.Heading
import struct Markdown.HTMLBlock
import struct Markdown.InlineCode
import struct Markdown.InlineHTML
import struct Markdown.LineBreak
import struct Markdown.Link
import struct Markdown.ListItem
import struct Markdown.OrderedList
import struct Markdown.Paragraph
import struct Markdown.SoftBreak
import struct Markdown.Strong
import struct Markdown.Text
import struct Markdown.UnorderedList
import SiteKit
import SOML

extension MarkdownDocument.Options {
	/**
	The site's classes, and no other options. For short texts, like frontmatter fields.
	*/
	static let site = Self(theme: .site)

	/**
	The options for a content file: the features of ``contentFeatures``, links to other content files (`[Dato](dato.md)`), and the sizes of local images.

	- Parameter sponsorTiers: The sponsors from the frontmatter, which `@Sponsors` shows.
	- Parameter today: The day of the build, which decides what `@Scheduled` shows. Without it, `@Scheduled` is an unknown directive.
	*/
	static func content(
		_ file: MarkdownFile,
		project: Project,
		sponsorTiers: [MarkdownPage.SponsorTier.Resolved] = [],
		today: SOML.Date? = nil
	) -> Self {
		var options = contentFeatures

		options.resolveLink = { (destination: String) throws(ContentError) in
			try file.resolvingLink(destination, project: project)
		}

		options.imageSize = { source in
			// An image from another site has no size, as it is not a file of this one, and a path from content is already checked by the link. A screenshot of a Retina display is shown at half its pixel size, so it is sharp.
			(try? RoutePath(validating: source)).flatMap { project.publicFile($0).displaySize }
		}

		// The Markdown arguments of the directives, like the summary of `@Details`, get the checks of the document when they render, like the names of keys, the links, and the platforms of badges (``MarkdownDocument/Options/BlockDirectiveRenderer/Context``).
		options.blockDirectives = .site(sponsorTiers: sponsorTiers, today: today)
		// The tags of guides are named with the titles of their guides.
		options.linkTags = .site(project: project)
		return options
	}

	/**
	Shows the small icon of one of my apps before the first link to its page in the text, like “Second Clock” on the page of Dato, and before each link that starts a list item with a `:: ` line, so a reader sees that the text names an app of mine, and how it looks (``MarkdownDocument/Options/linkIcon``). A link to the product of an app on Gumroad, like `https://sindresorhus.gumroad.com/l/supercharge/BLACKFRIDAY` in a list of a sale, counts as a link to its page. A link to one of the excluded apps has none, like the app of an app page, which the page already shows. The icon is only in the HTML, so the Markdown copy and the link previews do not change.

	On an app page, the first link in a sentence to a shared shortcut that loaded also shows its icon. A link that is a card already shows the icon (``ShortcutCard``).

	Limitation: The text renders before the other apps are loaded, so a link to an archived or unlisted app gets the icon too, and a Gumroad product is the app with the same slug, as the IDs of the products are the slugs of their apps.

	- Parameter iconCopies: The JPEG XL copies of the icons of the apps, by the path of the icon (``App/iconJPEGXLCopies(project:)``), which are made before the text renders.
	- Parameter excludedApps: The paths of the apps whose links get no icon, like `/dato` on the page of Dato.
	- Parameter shortcuts: The shared shortcuts that loaded. A link to a shortcut without data stays a link without an icon.
	*/
	mutating func addAppLinkIcons(
		project: Project,
		iconCopies: [RoutePath: JPEGXLCopy],
		excluding excludedApps: Set<RoutePath> = [],
		shortcuts: [Shortcut.ID: Shortcut] = [:]
	) {
		linkIcon = { destination in
			if
				!shortcuts.isEmpty,
				let shortcut = Shortcut.ID(link: destination).flatMap({ shortcuts[$0] })
			{
				return shortcut.linkIcon
			}

			let pagePath = URL(string: destination).flatMap(GumroadProductID.init(productURL:)).map { "/\($0)" } ?? String(destination.prefix { $0 != "#" && $0 != "?" })

			guard
				let path = try? RoutePath(validating: pagePath),
				!excludedApps.contains(path)
			else {
				return nil
			}

			let iconPath = path.appending("icon.png")
			let pageFile = App.directory.fileURL(in: project.root).appending(path: path.relativePath).pageBundleIndex

			guard
				pageFile.isFile,
				RoutePath(contentFile: pageFile, project: project) == path,
				project.existingPublicFile(iconPath) != nil
			else {
				return nil
			}

			// About as large as the capital letters, on the baseline, so the line keeps its height. It is in the link, so it opens the page too, and it is an inline block, so the underline is only below the name.
			let icon = App.IconImage(path: iconPath, iconCopies: iconCopies)
			return AppIcon(decorative: icon, size: 32)
				.style {
					$0.linkIconPlacement()
				}
				.renderFragment()
		}
	}

	/**
	Shows the small icon of each app before the heading of its section, which is “With” and the title of the app, like “With Dato” in a guide (``MarkdownDocument/Options/headingIcon``), so the sections of the apps look different from the built-in way at a glance, and a guide with several apps shows which app each section uses. The titles are read from the files of the apps, as the text renders before the apps are loaded, like the titles of the guide tags (``Guide/task(slug:project:)``).

	- Parameter iconCopies: The JPEG XL copies of the icons of the apps, by the path of the icon (``App/iconJPEGXLCopies(project:)``).
	- Parameter guide: The apps and device of the guide.
	*/
	mutating func addGuideHeadingIcons(
		project: Project,
		iconCopies: [RoutePath: JPEGXLCopy],
		guide: Guide.Frontmatter
	) {
		let iconsByHeading = Dictionary(
			guide.apps.compactMap { slug -> (String, App.IconImage)? in
				guard
					let file = App.sourceFile(for: slug, in: project),
					let title = (try? MarkdownFile(url: file).decodeFrontmatter(as: App.Frontmatter.self))?.title
				else {
					return nil
				}

				return ("With \(title)", App.IconImage(slug: slug, project: project, iconCopies: iconCopies))
			}
		) { first, _ in first }

		// The built-in way has the device of the guide in the place of the icon of an app, gray like its steps, on a quiet tile with the size and the shape of an app icon, so the headings of the two ways have marks of the same size.
		let device = guide.builtInPlatform.icon

		// The icon renders while the document renders, so the document collects its style.
		headingIcon = { text in
			if text == Guide.withoutAppTitle {
				return span {
					device
				}
				.style {
					$0
						.combined(with: StepListStyles.headingIcon)
						.display(.inlineFlex)
						.alignItems(.center)
						.justifyContent(.center)
						.background(.card)
						.shadow(.edge(.separator))
						.cornerRadius(.percent(22.5))
						.color(.secondaryText)
				}
				.renderFragment()
			}

			return iconsByHeading[text].map { icon in
				AppIcon(decorative: icon, size: 32)
					.style {
						$0.combined(with: StepListStyles.headingIcon)
					}
					.renderFragment()
			}
		}
	}

	/**
	The Markdown of content files without a file, for the samples in the gallery: the features of ``contentFeatures``, collapsible sections for level 3 headings, like the questions of an FAQ, and links that copy the URL of a section.
	*/
	static let gallery: Self = {
		var options = contentFeatures
		options.collapsibleSections = MarkdownDocument.CollapsibleSections(level: .h3)
		options.addsHeadingAnchors = true
		return options
	}()

	/**
	The options of ``gallery`` with `@Scheduled`, for the samples of the gallery page.

	- Parameter today: The day of the build, which decides what `@Scheduled` shows.
	*/
	static func gallery(today: SOML.Date) -> Self {
		var options = gallery
		options.blockDirectives = .site(today: today)
		return options
	}

	/**
	What content files and the samples of the gallery have: the site's classes, platform badges, the block directives, “Guide” and “Details” tags (`<guide:slug>` and `<section:id>`), inline notes as `InlineNote`, code blocks as `CodeBlock`, with a copy button and Swift and SOML highlighting, and the headings that `@Chips` links to as groups with a title that stays at the top of the screen.
	*/
	private static let contentFeatures: Self = {
		var options = Self(
			theme: .site,
			inlineAttributes: .init(render: renderPlatformBadge),
			// The content directives also have examples in the gallery.
			blockDirectives: .site(),
			linkTags: .site(project: nil),
			codeBlock: CodeBlock.render,
			inlineNote: InlineNote.render
		)
		options.groupedHeadingIDs = ChipsArguments.linkedHeadingIDs
		return options
	}()

	/**
	The questions below the “Frequently Asked Questions” heading of an app page are collapsible, below links to ask an assistant about the page (``AssistantLinks``), and followed by a link to the general FAQ and, unless the app is archived, a link to send a message. A platform badge must be for a platform of the app. Each section has a link that copies its URL. The common questions that apply to the app (``CommonQuestion``), the shared questions that it picks, and, unless the app is archived, the feedback question are added to the questions, and the older versions get their section (``App/Frontmatter/addingGeneratedSections(to:sharedQuestions:faqIntroduction:renderComponent:)``). A link that is alone in its paragraph or list item to one of the shortcuts is a card (``ShortcutCard``).
	*/
	static func appPage(
		_ file: MarkdownFile,
		project: Project,
		frontmatter: App.Frontmatter,
		sharedQuestions: App.SharedQuestions,
		shortcuts: [Shortcut.ID: Shortcut],
		appIconCopies: [RoutePath: JPEGXLCopy]
	) -> Self {
		// Download cards come from typed metadata, rather than content directives.
		var options = content(file, project: project)

		// Only on the page, so the Markdown copy has only the commands.
		options.commandCopyButton = { command in
			CopyButton(title: "Copy \(command)", text: command, look: .commandIcon).renderFragment()
		}

		// The page already shows the icon of its own app.
		options.addAppLinkIcons(
			project: project,
			iconCopies: appIconCopies,
			excluding: [App.path(slug: file.slug)],
			shortcuts: shortcuts
		)

		// A badge for a platform that the app is not on would say that a part works on a platform where the app is not. The arguments of the directives get the check too.
		options.inlineAttributes = .init { (attributes: PlatformBadgeAttributes, content: HTMLFragment) throws(ContentError) in
			guard frontmatter.platforms.contains(attributes.platform) else {
				throw ContentError(reason: "The platform badge is for \(attributes.platform.rawValue), but the app is not on it. Add it to `platforms`, or remove the badge.")
			}

			return renderPlatformBadge(attributes: attributes, content: content)
		}

		// The feedback page suggests the questions of the FAQ section. The picked shared questions have their own directives too.
		options.headingDirectives = FAQDirectives.all + [App.SharedQuestions.First.self]

		// The actions of the app in the Shortcuts app have its icon, like in the Shortcuts app.
		let actionIcon = App.IconImage(slug: file.slug, project: project, iconCopies: appIconCopies)
		options.blockDirectives[BlockDirectiveName.shortcutsActions.rawValue] = ShortcutsActionsStyles.renderer(icon: actionIcon)

		// The end of the questions is where a visitor who did not find the answer gives up, so it says that a message is welcome. An archived app gets no support.
		// A note about the FAQ, like the line about the assistants below its heading (``AssistantLinks``), so it has the same look, and does not read as the start of the next section.
		let feedbackURL = App.feedbackURL(appTitle: frontmatter.title, referrer: .faq)
		let footer: @Sendable () -> HTMLFragment = {
			UnansweredQuestionNote(feedback: feedbackURL).renderFragment()
		}

		options.collapsibleSections = MarkdownDocument.CollapsibleSections(
			level: .h3,
			startHeadingID: App.Section.faq.id,
			moreLink: .init(title: "More FAQs", destination: .path(.faq)),
			footer: frontmatter.isArchived ? nil : footer
		)
		options.addsHeadingAnchors = true

		// An unlisted app has no Markdown copy for the assistant to read.
		let assistantLinks = frontmatter.isUnlisted ? nil : AssistantLinks(appTitle: frontmatter.title, markdownCopyURL: App.path(slug: file.slug).markdownCopy.absoluteURL)

		options.rewrite = { document in
			var faqIntroduction = assistantLinks.map { [HTMLBlock($0.render())] } ?? []

			// A long FAQ, like the 87 questions of Dato, gets a button that opens the search of the site with the name of the app, so a visitor finds an answer without reading the titles of all the questions. The line about the assistants is next to the button, as both are ways to find an answer, and wraps into two short lines there before it goes below the button, so a long name of an app does not push it below the button on a wide screen. It goes below the button where it has less than 24 rem next to it, like on phones.
			if Array(document.blockChildren).faqQuestionCount >= 20 {
				let introduction = div {
					SiteSearch.OpenButton(query: "\(frontmatter.title) ") {
						Icon.search.size(.rootEm(1))
						"Search Questions"
					}
					.style {
						$0.chip(hasIcon: true)
					}

					if let assistantLinks {
						assistantLinks
							.style {
								$0
									.margin(.zero)
									.flexGrow(1)
									.flexBasis(.rootEm(24))
									.frame(minWidth: .zero)
									.textWrap(.balance)
							}
					}
				}
				.style {
					$0
						.hstack(alignment: .center)
						.flexWrap()
						.gap(row: .rootEm(0.875), column: .rootEm(1))
						.margin(.bottom, .rootEm(0.875))
				}

				faqIntroduction = [HTMLBlock(introduction.render())]
			}

			return frontmatter
				.addingGeneratedSections(
					to: document.showingShortcutCards(shortcuts),
					sharedQuestions: sharedQuestions,
					faqIntroduction: faqIntroduction
				) { component in
					[HTMLBlock(component.render())]
				}
				.showingNumberedListsAsSteps
		}

		return options
	}

	/**
	Every question of the general FAQ is collapsible, and each has a link that copies its URL. Only this page can mark questions as useful for every app (`<!-- @faq.general -->`), which the feedback page suggests.
	*/
	static func faqPage(_ file: MarkdownFile, project: Project) -> Self {
		var options = content(file, project: project)
		options.headingDirectives = FAQDirectives.all + [FAQDirectives.General.self]
		options.collapsibleSections = MarkdownDocument.CollapsibleSections(level: .h3)
		options.addsHeadingAnchors = true
		return options
	}
}

extension Document {
	/**
	The document with each numbered list of the text, also of an FAQ answer, as `@Steps`, so the steps on an app page look like the steps of the guides. A list in a box, like `@Details`, and in another list keeps the plain look, and so does a list that does not start at 1, as the steps always do.
	*/
	fileprivate var showingNumberedListsAsSteps: Self {
		Self(blockChildren.map { block -> any BlockMarkup in
			guard
				let list = block as? OrderedList,
				list.startIndex == 1
			else {
				return block
			}

			return BlockDirective(name: BlockDirectiveName.steps.rawValue, children: [block])
		})
	}
}

private extension Shortcut {
	/**
	The small icon before a link in a sentence. It shows that the link adds a ready-made shortcut.
	*/
	var linkIcon: HTMLFragment {
		// Inline, like the icon of an app link, and with the corners of an icon of the Shortcuts app, like on the card, as the icon from iCloud is a square.
		JPEGXLPicture(copy: iconJPEGXL) {
			img(
				.src(iconPath),
				.alt(""),
				.width(32),
				.height(32),
				.lazyLoading,
				.asyncDecoding
			)
			.style {
				$0
					.plainImage()
					.display(.inlineBlock)
					.linkIconPlacement()
					.cornerRadius(.percent(22.5))
			}
		}
		.renderFragment()
	}
}

/**
The block directives of the content, like `@Details(summary: "More") { … }`. The raw value is the name in the Markdown.
*/
enum BlockDirectiveName: String, CaseIterable {
	case details = "Details"
	case feature = "Feature"
	case quickAnswer = "QuickAnswer"
	case tinyApp = "TinyApp"
	case bundle = "Bundle"
	case promoCode = "PromoCode"
	case liveFact = "LiveFact"
	case tips = "Tips"
	case cards = "Cards"
	case columns = "Columns"
	case chips = "Chips"
	case photos = "Photos"
	case steps = "Steps"
	case changelog = "Changelog"
	case socialLinks = "SocialLinks"
	case sponsors = "Sponsors"
	case scheduled = "Scheduled"
	case badgePreview = "BadgePreview"
	case shortcutsActions = "ShortcutsActions"

	/**
	The renderer of the directive, or `nil` when the page cannot have it.

	- Parameter sponsorTiers: The sponsors that `@Sponsors` shows. Without them, `@Sponsors` is an unknown directive.
	- Parameter today: The day of the build, which decides what `@Scheduled` shows. Without it, `@Scheduled` is an unknown directive.
	*/
	fileprivate func renderer(sponsorTiers: [MarkdownPage.SponsorTier.Resolved], today: SOML.Date?) -> MarkdownDocument.Options.BlockDirectiveRenderer? {
		switch self {
		case .details:
			DetailsArguments.renderer
		case .feature:
			FeatureArguments.renderer
		case .quickAnswer:
			.quickAnswer()
		case .tinyApp:
			TinyAppArguments.cardRenderer
		case .bundle:
			BundleArguments.renderer()
		case .promoCode:
			PromoCodeArguments.renderer
		case .liveFact:
			LiveFactArguments.renderer
		case .badgePreview:
			BadgePreviewArguments.renderer
		case .tips:
			.init(rewriteContent: unwrappingSingleTip, render: renderTips) { arguments, content in
				// Without a title, the box is “Tips”, which the heading above it often says already.
				(arguments.title.map { [Paragraph(Strong(Markdown.Text($0)))] } ?? []) + content
			}
		case .cards:
			cardsRenderer
		case .columns:
			.init(content: .unorderedList, render: renderColumns)
		case .chips:
			.init(content: .unorderedList, rewriteContent: ChipsArguments.checkingLinks, render: ChipsArguments.render)
		case .photos:
			.init(content: .unorderedList, render: renderPhotos)
		case .steps:
			.init(content: .orderedList, render: renderSteps)
		case .changelog:
			.init(content: .unorderedList, rewriteContent: addingChangeBadges, render: renderChangelog)
		case .socialLinks:
			.init(content: .empty, render: renderSocialLinks) { _ in
				[UnorderedList(Site.author.socialLinks.map { ListItem(Paragraph(Markdown.Link(destination: .url($0.url), text: $0.name))) })]
			}
		case .sponsors:
			sponsorTiers.isEmpty ? nil : .init(content: .empty) { _ in
				SponsorList(tiers: sponsorTiers).renderFragment()
			}
		case .scheduled:
			today.map { today in
				.init(replacingContent: { (arguments: ScheduledArguments) -> HTMLFragment? in
					switch arguments.display(on: today) {
					case .content:
						nil
					case .saleAnnouncement(let announcement):
						// The price tag of the note of a sale on the app pages (``AnnouncementBanner``), so a sale has one sign on the whole site.
						MarkdownTheme.site.alert(
							.tip,
							title: announcement.dates,
							iconShapes: HTMLFragment(rawValue: Icon.tag.shapes),
							content: SaleAnnouncementNote(announcement: announcement).renderFragment()
						)
					case .hidden:
						.empty
					}
				})
			}
		case .shortcutsActions:
			// An app page shows the icon of its app (``MarkdownDocument/Options/appPage(_:project:frontmatter:sharedQuestions:shortcuts:appIconCopies:)``).
			ShortcutsActionsStyles.renderer(icon: App.IconImage(path: App.placeholderIconPath))
		}
	}
}

extension BlockDirective {
	/**
	The directive of the site, or `nil` for another name, which the build reports as unknown.
	*/
	var siteName: BlockDirectiveName? {
		BlockDirectiveName(rawValue: name)
	}

	/**
	The arguments of a `@Scheduled` block, or `nil` for another directive, and for arguments that are not valid, which the build already reported.
	*/
	var scheduled: ScheduledArguments? {
		guard siteName == .scheduled else {
			return nil
		}

		return try? arguments(as: ScheduledArguments.self)
	}

	/**
	The blocks of the directive in plain Markdown, with what the page shows from its arguments, like the title of `@Feature` as a heading (``MarkdownDocument/Options/BlockDirectiveRenderer/plainBlocks(of:)``). A list, like the cards of `@Cards`, is only its list, and a directive that is not of the site is its content.
	*/
	var plainBlocks: [any BlockMarkup] {
		Self.siteRenderers[name]?.plainBlocks(of: self) ?? Array(blockChildren)
	}

	/**
	The renderers for ``plainBlocks``, which do not depend on the page.
	*/
	private static let siteRenderers = [String: MarkdownDocument.Options.BlockDirectiveRenderer].site()
}

extension PlainMarkdownRewriter {
	/**
	A rewriter with the tags of links of the site (``Swift/Dictionary/site(project:)``), so no text for readers outside the site has a tag as raw text, like `<guide:find-screenshots-mac>`.

	- Parameter project: Names a “Guide” tag with the task of its guide, like `[Guide: Find Screenshots on Mac](guide:find-screenshots-mac)`. Without it, like in the link previews, the tag is only its text.
	- Parameter linkDestination: Resolves the destinations of links and images, like to absolute URLs.
	- Parameter blockDirective: The blocks of a block directive, by default what the page shows from it (``Markdown/BlockDirective/plainBlocks``).
	*/
	static func site(
		project: Project?,
		linkDestination: ((String) -> String)? = nil,
		blockDirective: @escaping (BlockDirective) -> [any BlockMarkup] = { $0.plainBlocks }
	) -> Self {
		Self(linkDestination: linkDestination, linkTags: .site(project: project), blockDirective: blockDirective)
	}
}

/**
The inline Markdown of an argument of a directive in plain Markdown, like the title of `@Feature`. The build already checked it.
*/
private func inlineMarkup(_ markdown: String) -> [any InlineMarkup] {
	Document(parsing: markdown).blockChildren.compactMap { $0 as? Paragraph }.first.map { Array($0.inlineChildren) } ?? []
}

extension MarkdownDocument.Block {
	/**
	The directive of the site that the block is, like `.quickAnswer`, or `nil` for another block.
	*/
	var siteDirectiveName: BlockDirectiveName? {
		directiveName.flatMap(BlockDirectiveName.init(rawValue:))
	}
}

extension [String: MarkdownDocument.Options.BlockDirectiveRenderer] {
	/**
	The block directives of the site, by name (``BlockDirectiveName``).

	- Parameter sponsorTiers: The sponsors that `@Sponsors` shows. Without them, `@Sponsors` is an unknown directive.
	- Parameter today: The day of the build, which decides what `@Scheduled` shows. Without it, `@Scheduled` is an unknown directive.
	*/
	static func site(sponsorTiers: [MarkdownPage.SponsorTier.Resolved] = [], today: SOML.Date? = nil) -> Self {
		Dictionary(uniqueKeysWithValues: BlockDirectiveName.allCases.compactMap { name in
			name.renderer(sponsorTiers: sponsorTiers, today: today).map { (name.rawValue, $0) }
		})
	}
}

/**
The inline attributes of a platform badge, like `^[macOS only](platform: "macOS")`.
*/
@Frontmatter
private struct PlatformBadgeAttributes {
	var platform: Platform
}

/**
A platform badge, like `^[macOS only](platform: "macOS")`.
*/
@Sendable
private func renderPlatformBadge(attributes: PlatformBadgeAttributes, content: HTMLFragment) -> HTMLFragment {
	span {
		content
	}
	.style(Badge.Styles.root, Badge.Kind.platform)
	.attributes(.data("platform", value: attributes.platform.rawValue))
	.renderFragment()
}

/**
The arguments of `@Details(summary: "Why?") { … }`.
*/
@Frontmatter
struct DetailsArguments {
	/**
	Inline Markdown.
	*/
	@NonEmpty var summary: String
}

/**
A collapsible section, like `@Details(summary: "Why?") { … }`, with the look of the FAQ questions.
*/
extension DetailsArguments: BlockDirectiveDefinition {
	typealias Arguments = Self
	static let name = BlockDirectiveName.details.rawValue

	static func render(
		arguments: DetailsArguments,
		content: HTMLFragment,
		context: MarkdownDocument.Options.BlockDirectiveRenderer.Context
	) throws(ContentError) -> HTMLFragment {
		let summary = try context.inlineDocument(parsing: arguments.summary)

		// A click on the summary opens the section, so a link in it could not be followed.
		guard summary.links.isEmpty else {
			throw ContentError(reason: "The `summary` cannot have links, as a click on it opens the section. Put the link in the section.")
		}

		return MarkdownTheme.site.collapsibleSection(title: summary.inlineHTML, content: content)
	}

	static func plainBlocks(arguments: Self, content: [any BlockMarkup]) -> [any BlockMarkup] {
		[Paragraph(Strong(inlineMarkup(arguments.summary)))] + content
	}
}

/**
The arguments of `@Feature(title: "Open links in the right browser", label: "Browsers") { … }`.
*/
@Frontmatter
struct FeatureArguments {
	/**
	Inline Markdown.
	*/
	@NonEmpty var title: String

	/**
	The plain name of what the feature is about, like “Calendar”, after the number, like “01 · CALENDAR”, so a visitor who scans the sections for a noun finds it, and the title can be about what the feature does for the visitor. Without it, the number is alone.
	*/
	@PlainText var label: String?
}

/**
A main feature of an app, like `@Feature(title: "Open links in the right browser") { … }`: a section with a numbered title, like “01”, so a few main features stand out from the rest of the page. With a `label`, the number and the label are a line above the title, like “01 · CALENDAR”.
*/
extension FeatureArguments: BlockDirectiveDefinition {
	typealias Arguments = Self
	static let name = BlockDirectiveName.feature.rawValue

	static func render(
		arguments: FeatureArguments,
		content: HTMLFragment,
		context: MarkdownDocument.Options.BlockDirectiveRenderer.Context
	) throws(ContentError) -> HTMLFragment {
		let title = try context.inlineDocument(parsing: arguments.title).inlineHTML
		let heading = SiteKit.Heading(level: .h2, sluggingText: Paragraph(inlineMarkup(arguments.title)).plainText(includingImageDescriptions: true))

		return section {
			// The label is text, not generated content, so find in the page finds it, and screen readers say it before the title.
			if let label = arguments.label {
				p {
					label
				}
				.style(FeatureSectionStyles.label)
			}

			// With an ID and the link that copies the URL of the section, like the other headings of an app page, so a reply to a question can link to a feature. A title with the ID of another heading is a problem of the page (``SiteKit/LinkValidator``).
			h2(.id(heading.id), .ariaLabel(heading.text)) {
				title
				MarkdownTheme.site.headingAnchor(for: heading)
			}
			.style(ProseStyles.anchoredHeading)
			.style(FeatureSectionStyles.title, when: arguments.label == nil)
			.style(FeatureSectionStyles.labeledTitle, when: arguments.label != nil)

			content
		}
		.style(FeatureSectionStyles.root)
		.renderFragment()
	}

	static func plainBlocks(arguments: Self, content: [any BlockMarkup]) -> [any BlockMarkup] {
		// The label is text on the page, so the copy has it before the title, like “Calendar: Your week in the menu bar”.
		let title = arguments.label.map { "\($0): \(arguments.title)" } ?? arguments.title
		return [Markdown.Heading(level: .h2, inlineMarkup(title))] + content
	}
}

/**
The styles of `@Feature` sections. The sections of a page are numbered in order with a CSS counter.
*/
private enum FeatureSectionStyles: String, StyleSet {
	case root
	case title
	case label
	case labeledTitle

	enum Counters: String, CounterSet {
		case feature
	}

	var style: Style {
		switch self {
		case .root:
			// The margin separates the last section from the content after it, with the space between two sections (the space above a title of prose), so the content after it does not look like a part of the last section. Between sections, it collapses into the same top margin of the next title.
			Style()
				.counterIncrement(Counters.feature)
				.margin(.bottom, .length(.partSpacing(rootEm: 5)))
				// What comes after the text has its own space above it, like “Compared with”.
				.lastChild {
					$0.margin(.bottom, .zero)
				}
				// The screenshot of a feature is as wide as the text, also when its file is a little narrower, so the pictures of the features line up. Only an image in a paragraph, not the icon in a link.
				.descendants("p > img") {
					$0.frame(width: .percent(100))
				}
		case .title:
			// The number is in the accent of the page, like the color of the icon on an app page. Screen readers skip it, as the title says what the section is, and “zero one” before it is noise.
			Style()
				.before {
					$0
						.content(counter: Counters.feature, style: .decimalLeadingZero, alternativeText: "")
						.display(.block)
						.margin(.bottom, .rootEm(0.75))
						.featureNumber()
				}
				// The link that copies the URL is next to the last line of the title, not between the number and the title.
				.children(ProseStyles.headingAnchor.selector) {
					$0
						.top(.auto)
						.frame(height: .lineHeight(1))
				}
		case .label:
			// The number and the label are one line with the look of the number alone, and the space above a title of prose, as the line is the start of the section. The number is before the label, and screen readers skip it, like the number of a title without a label.
			Style()
				.margin(top: .length(.partSpacing(rootEm: 5)), horizontal: .zero, bottom: .rootEm(0.75))
				.featureNumber()
				// The label is text, so it has the accent for text, which has the contrast of text, also for a light accent in light mode or a dark accent in dark mode. The number alone is a mark (``Color/accentMark``).
				.color(.accentText)
				.textCase(.uppercase)
				// Capitals need more space between the letters than the digits of the number alone.
				.letterSpacing(.em(0.06))
				.before {
					$0.content(counter: Counters.feature, style: .decimalLeadingZero, suffix: " · ", alternativeText: "")
				}
		case .labeledTitle:
			// Close to the label above it, which has the space above the section.
			Style().margin(.top, .zero)
		}
	}
}

extension Style {
	/**
	The look of the number of a `@Feature` section, and of the label after it: small, bold, and in the accent of the page.
	*/
	fileprivate func featureNumber() -> Self {
		fontFamily(.rounded)
			.font(.callout)
			.fontWeight(.bold)
			.letterSpacing(.em(0.02))
			.monospacedDigit()
			.color(.accentMark)
	}
}

extension MarkdownDocument.Options.BlockDirectiveRenderer {
	/**
	The short answer at the top of a guide, like `@QuickAnswer { Hold Fn and click the link. }`, in a box with a “Quick Answer” label, for readers who only want the answer.

	When the text links to a pane of System Settings, like “System Settings › Menu Bar”, the box ends with a button with the name of the first such pane, like “Open Menu Bar Settings”, with the same link, so the shortest answer is one click on a Mac. On another device, `site.js` turns the links to System Settings into text, so the button is hidden there.

	- Parameter shortcut: The keyboard shortcut that is the whole answer, like `Shift+Command+.` (``Guide/Frontmatter/shortcut``), which the box shows in large keys above the text, so the reader sees the answer before reading.
	- Parameter command: The Terminal command that is the whole answer (``Guide/Frontmatter/command``), which the box shows in a code block with a copy button above the text, like a shortcut.
	*/
	static func quickAnswer(shortcut: String? = nil, command: String? = nil) -> Self {
		.init(render: { (content: HTMLFragment) in
			// The first link to System Settings in the short answer supplies the button.
			let settingsLink = content.anchorLinks.lazy
				.compactMap { try? LinkDestination(validating: $0) }
				.first { $0.systemSettingsPane != nil }

			return aside {
				p {
					"Quick Answer"
				}
				.style(QuickAnswerStyles.label)

				if let shortcut {
					p {
						MarkdownTheme.site.keyboardShortcut(shortcut)
					}
					.style(QuickAnswerStyles.shortcut)
					.style(QuickAnswerStyles.longShortcut, when: shortcut.split(separator: "+").count > 3)
				}

				if let command {
					div {
						CodeBlock(source: command, language: .console)
					}
					.style(QuickAnswerStyles.command)
				}

				content

				// After the text, as it is the next step of a reader who read the answer, which says what to do in the pane.
				if
					let settingsLink,
					let settingsPane = settingsLink.systemSettingsPane
				{
					p {
						a(.href(settingsLink)) {
							"Open \(settingsPane.name) Settings"
						}
						.buttonStyle(.secondary, size: .small)
					}
					.style(QuickAnswerStyles.settingsButton)
				}
			}
			.style(QuickAnswerStyles.root)
			.renderFragment()
		})
	}
}

extension LinkDestination.SystemSettingsPane {
	/**
	The name of the pane, which is the last item of its path, like “Menu Bar”, or “Date & Time” for “General › Date & Time”.
	*/
	fileprivate var name: String {
		pathItems.last ?? rawValue
	}
}

/**
The styles of `@QuickAnswer` boxes.
*/
private enum QuickAnswerStyles: String, StyleSet {
	case root
	case label
	case shortcut
	case longShortcut
	case command
	case settingsButton

	/**
	The space of the shortcut and the command to the label above and to the text below, and of the settings button to the text above.
	*/
	private static let blockSpacing = LengthPercentage.rootEm(1.125)

	var style: Style {
		switch self {
		case .root:
			// On phones, as wide as the screen, like the box to get the app below it, so its text starts where the paragraphs start. It has no corners there, and only the edges at its top and bottom.
			Style()
				.proseCard()
				.color(.primaryText)
				.screenWideOnPhones()
				// The button has the space between the text and itself, so the text has no space below it where the button is hidden.
				.children(":has(+ \(Self.settingsButton.selector))") {
					$0.margin(.bottom, .zero)
				}
		case .label:
			// A block as wide as its text, not an inline block, so its margin and the margin of the answer below it collapse into one space, a little less than the padding of the box, so the label stays with the answer.
			Style()
				.frame(width: .fitContent)
				.margin(.bottom, .rootEm(1))
				.padding(vertical: .rootEm(0.125), horizontal: .rootEm(0.625))
				.cornerRadius(.capsule)
				// The size and weight of the other short labels above content (``Style/eyebrow()``).
				.textStyle(.caption, weight: .semibold)
				// Not the color of links, as it is not a link, but the accent for text, so the small text has the contrast of text on the tint of the accent, also on a guide in the color of its app.
				.color(.accentText)
				// In dark mode, a dark accent gets the lightness of the selection (``Color/darkModeHighlightAccent``), so the tint shows on the dark box.
				.background(Color.pageAccent.opacity(0.1), dark: Color.darkModeHighlightAccent.opacity(0.1))
		case .shortcut:
			// The space to the label and to the text is the same at each width, as the line is as high as the keys. On phones, not larger than a part of the width of the screen, so a shortcut of three keys, like “Option+Command+⌫”, whose last key also shows its name, stays on one line.
			Style()
				.margin(.vertical, .length(Self.blockSpacing))
				.lineHeight(1)
				.font(size: .min(.em(1.4), .viewportWidth(5.7)))
				.from(.smallTablet) {
					$0.font(size: .em(1.6))
				}
		case .longShortcut:
			// Four keys, like “Option+Shift+Command+V”, on one line.
			Style()
				.below(.smallTablet) {
					$0.font(size: .min(.em(1.4), .viewportWidth(5.2)))
				}
		case .command:
			// The space of the large keys of a shortcut to the label and to the text.
			Style()
				.margin(.vertical, .length(Self.blockSpacing))
				.children("*") {
					$0.margin(.zero)
				}
		case .settingsButton:
			// On another device than a Mac, `site.js` turns the link into text, which does nothing, so the button is hidden.
			Style()
				.margin(top: .length(Self.blockSpacing), bottom: .zero)
				.nested("&:not(:has(a))") {
					$0.hidden()
				}
		}
	}
}

extension OSRequirement {
	/**
	The requirement below a download link in a Markdown copy, like of a download card (``AppDownloadCard/plainBlocks``) or a tiny app.
	*/
	var markdownParagraph: Paragraph {
		Paragraph(Emphasis(Markdown.Text(sentence)))
	}
}

/**
The arguments of `@TinyApp(title: "Copy URL", download: "https://example.com/Copy-URL.zip") { … }`.
*/
@Frontmatter
struct TinyAppArguments {
	@PlainText var title: String

	/**
	Without an icon, the card shows the placeholder icon, so the titles of all cards line up.
	*/
	var icon: RoutePath?

	/**
	The app, or the page of its latest release.
	*/
	var download: AbsoluteURL

	var source: AbsoluteURL?

	/**
	The oldest macOS version that the app runs on, like `macOS: "15"`, which the card shows as “Requires macOS 15 or later”.
	*/
	var macOS: OSVersion?

	/**
	The optional macOS requirement shared by the card and its Markdown copy.
	*/
	var requirement: OSRequirement? {
		macOS.map(OSRequirement.macOS)
	}
}

/**
A small app without a page of its own, like `@TinyApp(title: "Copy URL", download: "https://example.com/Copy-URL.zip") { What it does. }`: a card with the icon, the name, the text, a download button, and the requirement, like a small app card (``TinyAppCard``).
*/
extension TinyAppArguments: BlockDirectiveDefinition {
	typealias Arguments = Self
	static let name = BlockDirectiveName.tinyApp.rawValue

	/**
	The renderer, with the icons of the links of each card for itself, as a visitor reads one card, not the page from its top.
	*/
	fileprivate static var cardRenderer: MarkdownDocument.Options.BlockDirectiveRenderer {
		var renderer = Self.renderer
		renderer.hasOwnLinkIcons = true
		return renderer
	}

	static func render(arguments: Self, content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) -> HTMLFragment {
		TinyAppCard(arguments: arguments, text: content).renderFragment()
	}

	/**
	A `@TinyApp` card in plain Markdown: the name as a heading, the text, the links, and the requirement.
	*/
	static func plainBlocks(arguments: Self, content: [any BlockMarkup]) -> [any BlockMarkup] {
		let links = [
			Markdown.Link(destination: .url(arguments.download), text: "Download"),
			arguments.source.map { Markdown.Link(destination: .url($0), text: "Source Code") },
		]
		.compactMap(\.self)

		let requirement: [any BlockMarkup] = [arguments.requirement?.markdownParagraph].compactMap(\.self)
		return [Markdown.Heading(level: .h2, Markdown.Text(arguments.title))] + content + [UnorderedList(links.map { ListItem(Paragraph($0)) })] + requirement
	}
}

/**
The arguments of `@Tips(title: "Hidden features") { … }`.
*/
@Frontmatter
struct TipsArguments {
	/**
	The title of the box, for a box below a heading that already says “Tips”. Without it, the box is “Tips”.
	*/
	@PlainText var title: String?
}

/**
A box of tips, like `@Tips { - Tip }`, with the look of a tip alert. A box with one tip, which has no list (``unwrappingSingleTip(_:)``), is “Tip”, as “Tips” above one tip looks like a list that lost its other items.
*/
@Sendable
private func renderTips(arguments: TipsArguments, content: HTMLFragment) -> HTMLFragment {
	MarkdownTheme.site.alert(.tip, title: arguments.title ?? (content.rawValue.hasPrefix("<ul") ? "Tips" : "Tip"), content: content)
}

/**
The text of the one tip of a box of tips with a list of one item, like `@Tips { - Tip }`, without the list, so it has no bullet, like the text of an alert. The Markdown copy keeps the list.
*/
@Sendable
private func unwrappingSingleTip(_ content: [any BlockMarkup]) -> [any BlockMarkup] {
	guard
		content.count == 1,
		let list = content.first as? UnorderedList,
		list.childCount == 1,
		let item = list.child(at: 0)?.detachedFromParent as? ListItem
	else {
		return content
	}

	// Detach the item from its list so paragraphs keep their tags and the item still gives meaning to description lines.
	return Array(item.blockChildren)
}

extension HTMLFragment {
	/**
	The list of a directive, like the steps of `@Steps`, with `role="list"`, so VoiceOver in Safari still says that it is a list and how many items it has, as the styles remove its bullets. The content is the one list that the renderer checked, so the first list tag is its own.
	*/
	func addingListRole() -> Self {
		let html = rawValue.replacing(listStartTag, maxReplacements: 1) { match in
			"<\(match.1) role=\"list\""
		}

		return Self(rawValue: html)
	}

	/**
	The list of a directive, like the steps of `@Steps`, with its list role (``addingListRole()``) in a box with the style of the directive.
	*/
	func listDirective(style: some StyleSet) -> Self {
		div {
			addingListRole()
		}
		.style(style)
		.renderFragment()
	}
}

/**
The start of the tag of a list, like `<ol` of `<ol start="2">`, for ``HTMLFragment/addingListRole()``. Not a literal in the function, as Swift parses a regex literal each time the code runs, and it runs for each directive.
*/
nonisolated(unsafe) private let listStartTag = /<(ol|ul)\b/

/**
A list as cards, like `@Cards { - Focus is a feature }`, so a list of short points is easy to scan. The text of each item is the title of its card, and a nested list is smaller text below it. From small tablets, the cards flow through two columns, so cards of different heights fit together.
*/
@Sendable
private func renderCards(content: HTMLFragment) -> HTMLFragment {
	content.listDirective(style: CardListStyles.root)
}

/**
The renderer of `@Cards`, with the icons of its links for itself, like `@TinyApp`, as a visitor reads a card alone, so a card that names an app shows its icon also when the text above it already named the app, like the card about the name of Dato below the Changelog of the about page. Limitation: the icons count for all the cards of one `@Cards`, not for each card.
*/
private var cardsRenderer: MarkdownDocument.Options.BlockDirectiveRenderer {
	var renderer = MarkdownDocument.Options.BlockDirectiveRenderer(content: .unorderedList, rewriteContent: markingLinkCards, render: renderCards)
	renderer.hasOwnLinkIcons = true
	return renderer
}

/**
Marks the title of each card of `@Cards` that is only a link, like `- [Random color](https://www.color.pizza)`, also with tags after it, like `<guide:bing-wallpaper-mac>`, so the whole card is the link (``LinkCard``).

- Parameter content: One bulleted list, the cards, which the renderer checked (`.unorderedList`).
*/
@Sendable
private func markingLinkCards(in content: [any BlockMarkup]) -> [any BlockMarkup] {
	content.map { (block: any BlockMarkup) -> any BlockMarkup in
		guard var cards = block as? UnorderedList else {
			return block
		}

		cards.setListItems(cards.listItems.map(LinkCard.markingTitle(of:)))
		return cards
	}
}

/**
A card that is a link as a whole, while the link is only its title, like a card of `@Cards` that is only a link, “Random color” of the use cases of Plash. The link of the title covers the card (``Style/cardCoveringLink()``), and the card lights up under the pointer and with the focus of the keyboard, like other cards that are links (``Style/cardSurface(isInteractive:)``). An arrow after the title says where the link goes: “↗” to another site, and “→” to a page of the site. Other links in the card, like a “Guide” tag, stay above the covering link, so they keep working.

Give the title the ``title`` class, and the card the look of ``card``.
*/
enum LinkCard: String, StyleSet {
	case title

	/**
	The look of the card around a ``title``: the positioned parent of the covering link, with the light of an interactive card. Its other links are above the covering link.
	*/
	static let card = Style()
		.position(.relative)
		.cardSurface()
		.children("a") {
			$0.position(.relative)
		}

	var style: Style {
		switch self {
		case .title:
			// The arrow is after the link, so the underline of a link does not go under it, and screen readers skip it.
			Style()
				// The weight of the title of the card, like a link in a title of a card that is not a link card.
				.children("a") {
					$0
						.cardCoveringLink()
						.inherits(.fontWeight)
				}
				.after {
					$0
						.content(" →", alternativeText: "")
						.fontFamily(.system)
						.fontWeight(.regular)
						.color(.secondaryText)
				}
				.hasChild("a[href^='https:']") {
					$0.after {
						$0.content(" ↗", alternativeText: "")
					}
				}
		}
	}

	/**
	The card with its link in a span of ``title`` when it is only a link, also with tags after it, like “Guide”, and has nothing below it, or the card as it is.
	*/
	static func markingTitle(of card: ListItem) -> ListItem {
		guard
			card.childCount == 1,
			var paragraph = card.child(at: 0) as? Paragraph,
			let link = paragraph.child(at: 0) as? Markdown.Link,
			paragraph.inlineChildren.dropFirst().allSatisfy({ $0.isSpaceOrTag })
		else {
			return card
		}

		let title: [any InlineMarkup] = [
			// Collected, as the page does not collect a class in the text of HTML.
			InlineHTML(#"<span class="\#(Self.title.collectedClassName)">"#),
			link,
			InlineHTML("</span>"),
		]

		paragraph.setInlineChildren(title + paragraph.inlineChildren.dropFirst())
		var card = card
		card.replaceChildrenInRange(0..<1, with: [paragraph] as [any BlockMarkup])
		return card
	}
}

extension InlineMarkup {
	/**
	Whether the markup is only whitespace, or a link whose text is its destination, like a tag (`<guide:slug>`).
	*/
	fileprivate var isSpaceOrTag: Bool {
		if let text = self as? Markdown.Text {
			return text.string.allSatisfy(\.isWhitespace)
		}

		guard let link = self as? Markdown.Link else {
			return false
		}

		return link.plainText == link.destination
	}
}

/**
A list of short items in columns, like `@Columns { - Zoom }`, so a long list of names, like the services that an app supports, does not make a narrow column several screens tall. It is opt-in, as a list of sentences reads better in one column.
*/
@Sendable
private func renderColumns(content: HTMLFragment) -> HTMLFragment {
	content.listDirective(style: ColumnListStyles.root)
}

/**
The styles of `@Columns` lists.
*/
private enum ColumnListStyles: String, StyleSet {
	case root

	var style: Style {
		// As many columns of at least 7.75 rem as fit, at most four, so a column is not wider than its names, and a phone of 360 px has two columns. An item is not split across two columns.
		Style()
			.proseBlockMargin()
			.children("ul") {
				$0
					.margin(.zero)
					.columns(4, minimumWidth: .rootEm(7.75))
					// The bullet of a column hangs in the gap, so the gap is the space of the bullet and 1.5 rem.
					.gap(column: .rootEm(2.25))
					.children("li") {
						$0
							.keepsTogether()
							.margin(top: .zero, horizontal: .zero, bottom: .rootEm(0.5))
							// A wrapped name has its lines closer than the items, so it reads as one item.
							.lineHeight(1.35)
					}
			}
	}
}

/**
A row of three small photos with captions, like `@Photos { - [![Me at the family computer](family-computer.jpg)](family-computer.jpg) }` with a nested item as the caption, so a few old photos are visible in the text, not only links. Each photo links to the full image.
*/
@Sendable
private func renderPhotos(content: HTMLFragment) -> HTMLFragment {
	content.listDirective(style: PhotoListStyles.root)
}

/**
The styles of `@Photos` lists.
*/
private enum PhotoListStyles: String, StyleSet {
	case root

	var style: Style {
		// Three columns at all widths, so the photos are a row. Each photo is cut to 4:3, so the captions start on one line, also with a tall photo. A nested list is the caption, in the small text of a caption.
		Style()
			.proseBlockMargin()
			.children("ul") {
				$0
					.plainList()
					.grid(columns: 3)
					.gap(row: .rootEm(1), column: .rootEm(0.75))
					.from(.tablet) {
						$0.gap(row: .rootEm(1), column: .rootEm(1.25))
					}
					.children("li") {
						$0
							.descendants("p") {
								$0.margin(.zero)
							}
							.descendants("img") {
								$0
									.display(.block)
									.frame(width: .percent(100), height: .auto)
									.margin(.zero)
									.aspectRatio(4.0 / 3)
									.objectFit(.cover)
							}
							.children("ul") {
								$0
									.detailsList()
									.secondaryText()
							}
					}
			}
	}
}

/**
The styles of `@Cards` lists.
*/
enum CardListStyles: String, StyleSet {
	case root

	var style: Style {
		// The items are blocks instead of list items, so they have no bullets.
		Style()
			.proseBlockMargin()
			.widerThanProse()
			.children("ul") {
				$0
					// The list ends at its last card, without the margin below it, so the block below the cards has the space of a block.
					.margin(top: .zero, horizontal: .zero, bottom: .length(-.cardSpacing))
					.padding(.zero)
					.from(.smallTablet) {
						$0
							.columns(2, minimumWidth: .rootEm(15))
							.gap(column: .cardSpacing)
					}
					// Not a stack, so the links in the text stay in its lines. An inline block as wide as its column keeps its bottom margin in its column, as Safari otherwise moves the margin of the last card of a column to the top of the next column.
					.children("li") {
						$0
							.display(.inlineBlock)
							.frame(width: .percent(100))
							.verticalAlign(.top)
							.margin(top: .zero, horizontal: .zero, bottom: .length(.cardSpacing))
							.plainCard()
							.keepsTogether()
							.textStyle(.body, weight: .semibold)
							.color(.primaryText)
							// The title is balanced, so it does not end with one word, like “most-starred”. The text below it keeps its wrap.
							.textWrap(.balance)
							// A link in the title has the weight of the title, as the underline already shows it.
							.children("a") {
								$0.inherits(.fontWeight)
							}
							// A card that is only a link is the link as a whole.
							.hasChild(LinkCard.title.selector) {
								$0.combined(with: LinkCard.card)
							}
							.children("ul") {
								$0
									.detailsList()
									.secondaryText()
									.fontWeight(.regular)
									.textWrap(.pretty)
							}
					}
			}
	}
}

/**
A numbered list as steps, with each number in a circle in the accent of the page and a line to the next, like `@Steps { 1. Write down every idea }`, for a short list of steps in order, like how I make an app. A nested list is smaller text below its item. Below a heading, each step has an ID and a link that copies its URL (``HTMLFragment/addingStepLinks(heading:)``).
*/
@Sendable
private func renderSteps(content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) -> HTMLFragment {
	(context.heading.map { content.addingStepLinks(heading: $0) } ?? content).listDirective(style: StepListStyles.root)
}

/**
The tag of a list or a list item, like `<ol>`, `</ul>`, or `<li>`, for ``HTMLFragment/addingStepLinks(heading:)``. Not a literal in the function, as Swift parses a regex literal each time the code runs.
*/
nonisolated(unsafe) private let listOrListItemTag = /<(\/?)(ol|ul|li)\b[^>]*>/

extension HTMLFragment {
	/**
	The steps with IDs from the heading above them and their numbers, like `with-dato-step-2`, so a reader can send one step, like the one that does not work, and the link goes to it. The number of each step is a link that copies its URL, like the link of a heading (`data-copy-link`). Its name has the text of the heading, like “Copy link to step 1 of With Dato”, as a page can have several lists of steps. Only the items of the list get IDs, not the items of a nested list.

	Limitation: A second list of steps below the same heading has no IDs, as its IDs would be the IDs of the first list (``SiteKit/MarkdownDocument/Options/BlockDirectiveRenderer/Context/heading``).
	*/
	fileprivate func addingStepLinks(heading: SiteKit.Heading) -> Self {
		var listDepth = 0
		var stepNumber = 0

		let html = rawValue.replacing(listOrListItemTag) { match -> String in
			let (tag, closingSlash, name) = match.output

			guard name == "li" else {
				listDepth += closingSlash.isEmpty ? 1 : -1
				return String(tag)
			}

			guard
				closingSlash.isEmpty,
				listDepth == 1
			else {
				return String(tag)
			}

			stepNumber += 1
			let id = ElementID("\(heading.id)-step-\(stepNumber)")

			let link = a(.href(.fragment(id)), .hook(ProseStyles.Hooks.copyLink), .ariaLabel("Copy link to step \(stepNumber) of \(heading.text)")) {}
				.style(StepListStyles.link)
				.renderFragment()

			return #"<li id="\#(id.rawValue.escapedForHTML)""# + tag.dropFirst("<li".count) + link.rawValue
		}

		return Self(rawValue: html)
	}
}

/**
The styles of `@Steps` lists. The items are numbered with a CSS counter, like `@Feature` sections, as items that are not list items have no markers.
*/
enum StepListStyles: String, StyleSet {
	case root

	/**
	The link over the number of a step that copies the URL of the step (``HTMLFragment/addingStepLinks(heading:)``).
	*/
	case link

	enum Counters: String, CounterSet {
		case step
	}

	var style: Style {
		switch self {
		case .root:
			Self.rootStyle
		case .link:
			Self.linkStyle
		}
	}

	/**
	From the edge of the circles to the text of the steps, and the same on phones, where the narrow column needs the space for the text.
	*/
	static let indent = LengthPercentage.rootEm(3)
	private static let phoneIndent = LengthPercentage.rootEm(2.5)

	/**
	The space between two steps, which the line from one circle to the next goes through.
	*/
	private static let stepSpacing = LengthPercentage.rootEm(1.75)

	/**
	The icon of the app in the heading above the steps, like “With Dato” (``SiteKit/MarkdownDocument/Options/addGuideHeadingIcons(project:iconCopies:guide:)``): as large as a circle, which is as high as a line of the text (``ProseStyles/textLine``), and above it, so the text of the heading starts where the text of the steps starts, and the icon is the top of the rail. It is in the middle of the capital letters of the heading, which are about 0.7 em high. The negative margins keep the height of the line of the heading, as the icon is higher than it on phones.
	*/
	static let headingIcon: Style = {
		func style(size: LengthPercentage, indent: LengthPercentage) -> Style {
			Style()
				.frame(size: .length(size))
				.margin(.trailing, .length(indent - size))
				.verticalAlign(LengthPercentage.em(0.35) - size * 0.5 + headingIconOverlap)
		}

		return style(size: ProseStyles.textLine, indent: indent)
			.margin(.vertical, .length(-headingIconOverlap))
			.below(.smallTablet) {
				$0.combined(with: style(size: ProseStyles.phoneTextLine, indent: phoneIndent))
			}
			.from(.proseWithHangingSteps) {
				$0.directlyInside("\(ProseStyles.root.selector) > *") {
					$0.margin(.leading, .length(-indent))
				}
			}
	}()

	/**
	How far the icon of a heading goes out of its line, above and below.
	*/
	private static let headingIconOverlap = LengthPercentage.rootEm(0.25)

	/**
	The circle of the number of a step, as high as a line of the text, so it lines up with the first line.
	*/
	private static let numberCircle = Style()
		.position(.absolute)
		.top(.zero)
		.leading(.zero)
		.frame(size: .lineHeight(1))
		.cornerRadius(.circle)

	/**
	The link is a circle over the number, which the pointer and the keyboard focus make darker, like a button. After a copy, the circle is filled, with a checkmark in place of the number, like the link of a heading (`site.js`).
	*/
	private static let linkStyle = numberCircle
		.cursor(.pointer)
		.transition(.backgroundColor, timing: .stateChange)
		.hoverOrFocusVisible {
			$0.background(.accentMark.opacity(0.14))
		}
		.when(ProseStyles.States.copied) {
			$0
				.background(.accentMark)
				.after {
					$0
						.content("")
						.position(.absolute)
						.inset(.percent(22))
						.background(.pageBackground)
						.maskImage(.url(#path("/assets/check.svg")))
				}
		}

	private static var rootStyle: Style {
		Style()
			.proseBlockMargin()
			// No space below steps at the end, like the last block of prose (``Style/proseCard()``).
			.lastChild {
				$0.margin(.bottom, .zero)
			}
			// Where there is space at the sides of the text, the circles hang into it, so the text of the steps starts where the paragraphs start, like the questions and the code. Only directly in the prose, as steps in a box, like an answer of an FAQ, have no such space.
			.from(.proseWithHangingSteps) {
				$0.directlyInside(ProseStyles.root.selector) {
					$0.margin(.leading, .length(-indent))
				}
			}
			.children("ol") {
				$0
					.counterReset(Counters.step)
					.margin(.zero)
					.padding(.zero)
					.children("li") {
						$0
							.counterIncrement(Counters.step)
							.display(.block)
							.position(.relative)
							// The space between the steps is a margin, not a padding, so the box of a step ends with its text, and the highlight of a linked step does not cover the space below it.
							.margin(top: .zero, horizontal: .zero, bottom: .length(stepSpacing))
							.padding(.zero)
							.padding(.leading, indent)
							.below(.smallTablet) {
								$0.padding(.leading, phoneIndent)
							}
							// The paragraphs of a list with blank lines, or a block at the end of a step, like code, add no space to a step, so the line touches both circles and the steps have the same space between them.
							.children("p:first-child, \(StepListStyles.link.selector) + p") {
								$0.margin(.top, .zero)
							}
							.children(":last-child") {
								$0.margin(.bottom, .zero)
							}
							// The step that a link goes to, like `#with-dato-step-2`, is highlighted for a moment, like a heading (``HTMLFragment/addingStepLinks(heading:)``). The highlight ends with the text of the step, and its start is round around the circle.
							.cornerRadius(.rootEm(0.125))
							.target {
								$0
									.cornerRadius(.lineHeight(0.5))
									.targetHighlight(.headingTargetHighlight)
							}
							.before {
								$0
									.content(counter: Counters.step, style: .decimal)
									.combined(with: numberCircle)
									.background(.accentMark.opacity(0.14))
									.fontFamily(.rounded)
									.bold()
									.monospacedDigit()
									.textAlign(.center)
									.color(.accentMark)
							}
							// The line from the circle to the next one, so the items read as steps in order. It touches both circles, so the steps are one rail, also when a step is one line and the line is short. The next circle is at the top of the next item, so the line goes through the space below this one.
							.after {
								$0
									.content("")
									.position(.absolute)
									.top(.length(.lineHeight(1)))
									.bottom(.length(-stepSpacing))
									.leading(.length(.lineHeight(0.5) - .pixels(1)))
									.frame(width: .pixels(2))
									.cornerRadius(.capsule)
									.background(.accentMark.opacity(0.14))
							}
							.lastChild {
								$0
									.margin(.bottom, .zero)
									.after {
										$0.display(.none)
									}
							}
							.children("ul") {
								$0
									.detailsList()
									.secondaryText(.body)
							}
					}
			}
	}
}

/**
A list of years with the changes of each, as a timeline, like `@Changelog { - 2014 }` with a nested `- Added: Awesome`. The kind before the colon of a change, like “Added”, becomes a badge. A change can also have no kind. Only the changes, the second level of the list, can have a kind.
*/
@Sendable
private func renderChangelog(content: HTMLFragment) -> HTMLFragment {
	content.listDirective(style: ChangelogStyles.root)
}

/**
The list of `@Changelog` with the kind at the start of each change, like “Added: ”, as a badge (``ChangeKind``). Only the changes, the second level of the list, can have a kind, so a year or a nested note, like “Note: …”, stays text.

- Parameter content: One bulleted list, the years, which the renderer checked (`.unorderedList`).
*/
@Sendable
private func addingChangeBadges(to content: [any BlockMarkup]) throws(ContentError) -> [any BlockMarkup] {
	try content.map { (block: any BlockMarkup) throws(ContentError) -> any BlockMarkup in
		guard var years = block as? UnorderedList else {
			return block
		}

		years.setListItems(try years.listItems.map { (year: ListItem) throws(ContentError) in
			var year = year
			year.setBlockChildren(try year.blockChildren.map { (child: any BlockMarkup) throws(ContentError) -> any BlockMarkup in
				guard var changes = child as? UnorderedList else {
					return child
				}

				changes.setListItems(try changes.listItems.map(ChangeKind.addingBadge(to:)))
				return changes
			})
			return year
		})
		return years
	}
}

/**
The kinds of changes of `@Changelog`, like in a changelog of software. The raw value is the word in the Markdown, like “Added”.
*/
private enum ChangeKind: String, CaseIterable {
	case added = "Added"
	case changed = "Changed"
	case fixed = "Fixed"
	case removed = "Removed"
	case deprecated = "Deprecated"

	/**
	A capitalized word and a colon at the start of a change, like “Added: ”, which must be a kind.
	*/
	nonisolated(unsafe) private static let prefix = #/^([A-Z][a-z]+): /#

	/**
	The change with its kind as a badge, or the change as it is without a kind. A capitalized word and a colon that is not a kind is an error, as it is likely a typo, like “Add: ”, and so is a kind in another case, like “added: ”.

	Limitation: the text after the kind is a new node, so a problem in it, like an invalid keyboard shortcut, is reported at the page without its line.
	*/
	static func addingBadge(to change: ListItem) throws(ContentError) -> ListItem {
		// A change of a list with blank lines between the changes is a paragraph too.
		guard
			var paragraph = change.child(at: 0) as? Paragraph,
			let text = paragraph.child(at: 0) as? Markdown.Text
		else {
			return change
		}

		// A kind in another case, like “added: ”, is not a capitalized word (``prefix``), so it would silently lose its badge.
		if let kind = allCases.first(where: { text.string.lowercased().hasPrefix("\($0.rawValue.lowercased()): ") && !text.string.hasPrefix($0.rawValue) }) {
			throw ContentError(reason: "Write the kind “\(text.string.prefix(kind.rawValue.count))” as “\(kind.rawValue)”.")
		}

		guard let match = text.string.prefixMatch(of: prefix) else {
			return change
		}

		let title = String(match.1)

		guard let kind = Self(rawValue: title) else {
			throw ContentError(reason: "“\(title)” is not a kind of change. Use \(allCases.map(\.rawValue).formattedList(.or)).")
		}

		let badge: [any InlineMarkup] = [
			InlineHTML(Badge(title, kind: kind.badgeKind).render() + " "),
			Markdown.Text(String(text.string[match.range.upperBound...])),
		]

		paragraph.setInlineChildren(badge + paragraph.inlineChildren.dropFirst())
		var change = change
		change.replaceChildrenInRange(0..<1, with: [paragraph] as [any BlockMarkup])
		return change
	}

	/**
	The color of the badge of the kind.
	*/
	var badgeKind: Badge.Kind {
		switch self {
		case .added:
			.added
		case .changed:
			.changed
		case .fixed:
			.fixed
		case .removed:
			.removed
		case .deprecated:
			.standard
		}
	}
}

/**
The styles of `@Changelog` lists, like a timeline: a line on the leading side that fades out at the oldest year, a ring at each year, and the year as a label above its changes. The newest year has a filled dot with a soft halo, like the present.
*/
enum ChangelogStyles: String, StyleSet {
	case root

	var style: Style {
		// The size of the dot of a year, and the space from its center to the changes.
		let dotSize = 0.75
		let indent = 1.75

		// The items are blocks instead of list items, so they have no bullets.
		return Style()
			.proseBlockMargin()
			.children("ul") {
				$0
					.position(.relative)
					.margin(.zero)
					.padding(.zero)
					.padding(.leading, .rootEm(indent))
					// The line, through the centers of the dots, from the newest year.
					.before {
						$0
							.content("")
							.position(.absolute)
							.top(.rootEm(dotSize))
							.bottom(.zero)
							.leading(.length(.rootEm(dotSize / 2) - .pixels(1)))
							.frame(width: .pixels(2))
							.cornerRadius(.capsule)
							.backgroundImage(
								.linearGradient(
									.toBottom,
									Color.accentMark.opacity(0.3).at(.percent(0)),
									Color.accentMark.opacity(0.3).at(.percent(90)),
									Color.transparent.at(.percent(100))
								)
							)
					}
					.children("li") {
						$0
							.display(.block)
							.position(.relative)
							.margin(.zero)
							.padding(.bottom, .rootEm(2.25))
							// The year.
							.fontFamily(.rounded)
							.textStyle(.headline, weight: .bold)
							.monospacedDigit()
							.color(.primaryText)
							.lastChild {
								$0.padding(.bottom, .zero)
							}
							// The ring of the year, in the middle of the first line, with a gap of the page color around it, so it stands apart from the line.
							.before {
								$0
									.content("")
									.position(.absolute)
									.top(.length(.lineHeight(0.5) - .rootEm(dotSize / 2)))
									.leading(.rootEm(-indent))
									.frame(size: .rootEm(dotSize))
									.cornerRadius(.circle)
									.border(.accentMark, width: .pixels(2))
									.background(.pageBackground)
									.shadow(BoxShadow(y: .zero, spread: .pixels(4), color: .pageBackground))
							}
							.firstChild {
								$0.before {
									$0
										.background(.accentMark)
										.shadow(BoxShadow(y: .zero, spread: .pixels(3), color: .pageBackground), BoxShadow(y: .zero, spread: .pixels(7), color: .accentMark.opacity(0.2)))
								}
							}
							.children("ul") {
								$0
									.detailsList()
									.fontFamily(.system)
									.textStyle(.body, weight: .regular)
									// Not the letter spacing and the digits of the year.
									.letterSpacing(.zero)
									.fontVariantNumeric([])
									.color(.bodyText)
									// The badge hangs on the leading side, so the lines of a long change start after it, also on phones. The text starts 0.75 after the badge.
									.children("li") {
										$0
											.position(.relative)
											.padding(.leading, .rootEm(5.75))
											// The paragraph of a change in a list with blank lines, so it lines up with its badge like the others.
											.children("p") {
												$0.margin(.zero)
											}
									}
									// The badges have the same width, so the changes line up. The middle of the badge is in the middle of the capital letters of the first line, which is a little below the middle of the line (1.55rem high), whatever the size of the badge.
									.nested(Badge.Styles.root.selector) {
										$0
											.position(.absolute)
											.top(.rootEm(0.79))
											.offset(y: .percent(-50))
											.leading(.zero)
											.frame(width: .rootEm(5))
											.textAlign(.center)
									}
							}
					}
			}
	}
}

/**
A calendar date as an argument of a block directive, like `from: 2026-11-27`: a date of SOML, written without quotes, like in frontmatter. An argument of a directive is always text, also with quotes, so the date is read from the text.
*/
struct DirectiveDate: Decodable, Sendable {
	let date: SOML.Date

	init(from decoder: any Decoder) throws {
		let container = try decoder.singleValueContainer()
		let text = try container.decode(String.self)

		guard case .date(let date)? = try? SOML.Value(parsingValue: text) else {
			throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected a date, like 2026-11-27, but found “\(text)”.")
		}

		self.date = date
	}
}

/**
The arguments of `@Scheduled(from: 2026-11-27, until: 2026-11-30) { … }`, or with the name of a sale, `@Scheduled(from: 2026-11-27, until: 2026-11-30, sale: "Black Friday") { … }`.

The directive shows its content only in a build from the first day through the last day, and nothing before or after, like the text of a sale. So the text shows and goes away by itself at the nightly build. The content is always rendered, so a mistake that the renderer finds, like an unknown directive or a relative link to a file that does not exist, is found before the first day, and the ID of a heading in it must be unique on the page, also while the page does not show it. Its links to other pages and to sections are always checked too, as the build checks the links of the Markdown of each page of `content/pages`, not only the links of the published page (``Site/build(project:output:externalData:buildDate:isPreview:onPublished:)``). So a wrong link does not first fail the build of the first day.

Limitation: the days are days in UTC, and the text changes at the next build, not at an exact hour. The content must not have footnotes or inline notes, as their popovers stay on the page while the block is not shown. A link to a heading in the block only works while the page shows it, so it is a broken link on the other days, also when the link is in the block itself. A link in raw HTML in the block is only checked while the page shows it.
*/
@Frontmatter
struct ScheduledArguments {
	enum Display {
		case content
		case saleAnnouncement(SaleAnnouncement)
		case hidden
	}

	/**
	The first day that the page shows the content.
	*/
	var from: DirectiveDate

	/**
	The last day that the page shows the content.
	*/
	var until: DirectiveDate

	/**
	The name of the sale, like `sale: "Black Friday"`, when the content is the text of a sale. Then the page of each paid and active app that the content links to, like `[Dato](/dato)` or its product on Gumroad, shows a note about the sale on the same days, with a link to the page of the block (``Sale``). A free or archived app gets no note. Before the first day, the page shows the dates of the sale in place of the content (``display(on:)``).
	*/
	@PlainText var sale: String?

	func validate(into problems: inout FrontmatterProblems<Self>) {
		if until.date < from.date {
			problems.add("`until` must not be before `from`.", at: .until)
		}
	}

	/**
	Whether a build on the day shows the content.
	*/
	func contains(_ day: SOML.Date) -> Bool {
		from.date <= day && day <= until.date
	}

	/**
	What the HTML and Markdown show on the build day. Between the first and last day, both show the content. Before a named sale starts, both show its dates, a sentence, and a link to its calendar event (``SaleAnnouncement``). The page shows it in an alert with the dates as its title, and the Markdown copy puts the dates in bold before the sentence. Otherwise the block is hidden.
	*/
	func display(on day: SOML.Date) -> Display {
		if contains(day) {
			return .content
		}

		guard
			day < from.date,
			let sale
		else {
			return .hidden
		}

		return .saleAnnouncement(
			SaleAnnouncement(
				name: sale,
				firstDay: from.date,
				lastDay: until.date,
				isInLaterYear: until.date.year > day.year
			)
		)
	}
}

/**
The social links of the author, the same links as the footer, as chips with icons, like `@SocialLinks`. It has no content.
*/
@Sendable
private func renderSocialLinks(content: HTMLFragment) -> HTMLFragment {
	ul {
		for link in Site.author.socialLinks {
			li {
				ProfileLink(profile: link, iconSize: .rootEm(1))
					.style(SocialLinksStyles.link)
			}
			.style(SocialLinksStyles.item)
		}
	}
	.style(SocialLinksStyles.root)
	.renderFragment()
}

/**
The styles of `@SocialLinks`.
*/
private enum SocialLinksStyles: String, StyleSet {
	case root
	case item
	case link

	var style: Style {
		switch self {
		case .root:
			// Inline chips in a balanced block, like the chips of ``ChipNavigation``, so the rows have about the same number of links, and “GitHub” is not alone on the last row.
			// The space between the chips is a margin after each chip and below it. The negative margins of the block remove it after the last chip of a row and below the last row.
			Style()
				.textWrap(.balance)
				// The space of a block, like the cards, so the links are apart from the text above them.
				.proseBlockMargin()
				.margin(.trailing, .rootEm(-0.5))
				.margin(.bottom, .length(ProseStyles.blockSpacing - .rootEm(0.5)))
				.padding(.zero)
		// An inline flex container, so it has no bullet.
		case .item:
			Style()
				.display(.inlineFlex)
				.verticalAlign(.middle)
				.margin(.zero)
				.margin([.trailing, .bottom], .rootEm(0.5))
				.padding(.zero)
		case .link:
			// The chips with icons have a little less padding than other chips, so all the links fit on one line next to the prose.
			Style().chip(hasIcon: true)
		}
	}
}

extension Style {
	/**
	The nested list of an item of a block directive, like the details of a card or a step, or the changes of a year: no bullets, in a column, a little below the item.
	*/
	fileprivate func detailsList() -> Self {
		plainList()
			.vstack(spacing: .rootEm(0.5))
			.margin(top: .rootEm(0.625), horizontal: .zero, bottom: .zero)
	}

	/**
	The size and the place of the icon before the text of a link (``SiteKit/MarkdownDocument/Options/linkIcon``): about as large as the capital letters, on the baseline, so the line keeps its height. The renderer makes the space before it wider (``SiteKit/MarkdownElement/linkIconSpace``), so the icon does not touch the word before the link, and an icon at the start of a line is at the edge of the text.
	*/
	fileprivate func linkIconPlacement() -> Self {
		frame(size: .em(1.1))
			.verticalAlign(.em(-0.18))
			.margin(.trailing, .em(0.3))
	}
}
