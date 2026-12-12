import Foundation
import Markdown
import SiteKit
import SOML

/**
A standalone Markdown page, like `/about` or `/apps/faq`, loaded from `content/pages/<path>.md`.
*/
struct MarkdownPage: ContentDocument {
	let markdown: MarkdownDocument
	let decodedFile: DecodedMarkdownFile<Frontmatter>
	let sponsorTiers: [SponsorTier.Resolved]

	/**
	The offers visible on this page on the day that its Markdown was rendered.
	*/
	let sales: [Sale]

	/**
	How the site shows the page, by its path.
	*/
	let kind: Kind

	static let directory: Project.ContentDirectory = "content/pages"

	static let sortOrder = [KeyPathComparator(\MarkdownPage.path.description)]

	/**
	Standalone pages have no draft frontmatter.
	*/
	var isDraft: Bool {
		false
	}

	init(file decodedFile: DecodedMarkdownFile<Frontmatter>, project: Project) throws {
		try self.init(file: decodedFile, project: project, today: nil)
	}

	/**
	- Parameter today: The day of the build, which decides what `@Scheduled` shows. Without it, like in a test, `@Scheduled` is an unknown directive. The FAQ page cannot have it, as the feedback page would suggest a question that the page does not show.
	- Parameter appIconCopies: The JPEG XL copies of the icons of the apps (``App/iconJPEGXLCopies(project:)``), for the icons before the links to the app pages and the icons of `@Bundle`. Without them, like in a test, the icons are only PNG.
	*/
	init(
		file decodedFile: DecodedMarkdownFile<Frontmatter>,
		project: Project,
		today: SOML.Date?,
		appIconCopies: [RoutePath: JPEGXLCopy] = [:]
	) throws {
		let file = decodedFile.source
		let frontmatter = decodedFile.frontmatter
		let path = Self.path(slug: file.slug)

		// Only the now page shows it, so on another page it would be silently missing.
		if
			frontmatter.now != nil,
			path != .now
		{
			throw decodedFile.error(at: .now, "Only `content/pages/now.md` can have `now`.")
		}

		let kind: Kind = switch path {
		case .about:
			.about
		case .now:
			.now(
				Now.Resolved(
					status: try frontmatter.now?.status.map { status in
						let document = try MarkdownDocument(parsing: status, at: .now, of: decodedFile, project: project)

						guard document.singleInlineParagraph != nil else {
							let line = decodedFile.line(ofValueAt: [Frontmatter.CodingKeys.now, Now.CodingKeys.status])
							throw decodedFile.error(line: line, "`now.status` must be one paragraph of inline Markdown without footnotes or inline notes.")
						}

						return document
					},
					reading: frontmatter.now?.reading ?? [],
					listening: frontmatter.now?.listening ?? []
				)
			)
		case .faq:
			.faq
		default:
			.standard
		}

		self.kind = kind
		self.decodedFile = decodedFile

		do throws(ContentError) {
			self.sponsorTiers = try frontmatter.sponsorTiers.map { (tier: SponsorTier) throws(ContentError) in
				try tier.resolved
			}
		} catch {
			throw decodedFile.error(at: .sponsorTiers, error.reason)
		}

		var options: MarkdownDocument.Options = if case .faq = kind {
			.faqPage(file, project: project)
		} else {
			.content(
				file,
				project: project,
				sponsorTiers: sponsorTiers,
				today: today
			)
		}
		options.addAppLinkIcons(project: project, iconCopies: appIconCopies)
		options.blockDirectives[BlockDirectiveName.bundle.rawValue] = BundleArguments.renderer(iconCopies: appIconCopies)
		let parsed = file.parsedMarkdown(options: options)
		self.markdown = try parsed.rendered()
		self.sales = today.map {
			Sale.visible(
				in: parsed.document,
				of: file,
				on: $0,
				project: project
			)
		} ?? []

		// The feedback page suggests the general questions, so the directives of another heading would silently do nothing.
		if case .faq = kind {
			var errors = markdown.headings.compactMap { heading -> ContentError? in
				// A question with `@faq.compares` gets only the error below, as that directive is the one to remove.
				guard
					!heading.contains(FAQDirectives.General.self),
					!heading.contains(FAQDirectives.Compares.self),
					heading.hasFAQDirective
				else {
					return nil
				}

				return file.error(line: heading.line, "The feedback page suggests only the questions with `<!-- @\(FAQDirectives.General.name) -->`, so the directives of “\(heading.text)”, like `@\(FAQDirectives.Keywords.name)`, do nothing. Add it, or remove them.")
			}

			// Only an app page shows the chips of the compared apps (``AppPage``).
			errors += markdown.headings
				.filter { $0.contains(FAQDirectives.Compares.self) }
				.map { file.error(line: $0.line, "`@\(FAQDirectives.Compares.name)` is only for the FAQ questions of an app page. Remove it from “\($0.text)”.") }

			// Like the questions of an app (``App``), a question without an answer would open to an empty box.
			errors += parsed.document.descendants(of: Markdown.Heading.self)
				.filter { $0.headingLevel == .h3 && !$0.hasSectionContent }
				.map { file.missingAnswerError(question: $0.title, line: file.line(of: $0)) }

			guard errors.isEmpty else {
				throw ContentErrors(errors)
			}
		}

		// The page is split before the headings, so with a renamed ID, its parts would silently be at the end.
		if
			!kind.requiredHeadingIDs.isEmpty,
			markdown.contentSeparated(beforeHeadings: kind.requiredHeadingIDs) == nil
		{
			throw file.error(line: file.bodyStartLine, "The page needs level 2 headings with the IDs \(kind.requiredHeadingIDs.map { "`\($0)`" }.formattedList(.and)), in this order and not inside a block directive, as the page shows other parts before them, like `## Some Things About Me {#\(AboutPage.nowNextHeadingID)}`.")
		}

		// The sponsors are only shown where the Markdown places them, so without the directive they would be silently missing. The rendered blocks are checked, not the text, so a `@Sponsors` in a code block or a comment does not count.
		guard
			frontmatter.sponsorTiers.isEmpty
				|| markdown.blocks.contains(where: { $0.siteDirectiveName == .sponsors })
		else {
			throw decodedFile.error(at: .sponsorTiers, "The page has `sponsorTiers`, so the Markdown needs a `@Sponsors` line where the sponsors are shown.")
		}
	}

	/**
	The metadata of a page that shows the document: its title and description.
	*/
	var metadata: PageMetadata {
		PageMetadata(title: frontmatter.title, description: frontmatter.description)
	}

	/**
	The sitemap entry of a page that shows the document, which changes when the content file does.
	*/
	var sitemapEntry: SitemapEntry {
		SitemapEntry(lastModified: lastCommitDate.map(SOML.Date.init))
	}
}

extension MarkdownPage {
	/**
	The pages that the site shows in their own way, so the page and what it needs have one owner, not a compare of paths in each place.
	*/
	enum Kind: Sendable {
		/**
		The about page (``AboutPage``), which shows the numbers and the projects between its sections.
		*/
		case about

		/**
		The now page (``NowPage``), the only page with `now`, with what Sindre is up to. It is empty when the file has no `now`.
		*/
		case now(Now.Resolved)

		/**
		The general FAQ (``RoutePath/faq``), with collapsible questions, which the feedback page suggests.
		*/
		case faq

		case standard

		/**
		The IDs of the level 2 headings that the page is split before, in their order, which the page must have.
		*/
		var requiredHeadingIDs: [ElementID] {
			if case .about = self {
				AboutPage.splitHeadingIDs
			} else {
				[]
			}
		}
	}
}

extension MarkdownPage {
	@Frontmatter
	struct Frontmatter: DocumentFrontmatter {
		@PlainText var title: String
		@Snippet var description: String?

		/**
		A round photo next to the title on larger screens, like a portrait.
		*/
		var photo: ImageSource?

		/**
		Old paths of the page, like `/thanks`. They redirect to the page.
		*/
		var redirectFrom = [RoutePath]()
		static let redirectFromKey = CodingKeys.redirectFrom

		/**
		More words that the search of the site finds the page by, like “coupon” for the discounts (``Page/searchKeywords``). Only words that are not in the title or the headings.
		*/
		var searchKeywords = [String]()

		/**
		The sponsors, by tier, for the supporters page. The Markdown places them with `@Sponsors`.
		*/
		var sponsorTiers = [SponsorTier]()

		/**
		What Sindre is up to now. Only the now page can have it.
		*/
		var now: Now?

		var proseTexts: [ProseText] {
			[
				(title, [CodingKeys.title]),
				(description, [CodingKeys.description]),
			]
		}

		func validate(into problems: inout FrontmatterProblems<Self>) {
			problems.validate(sponsorTiers, at: .sponsorTiers)
		}
	}

	/**
	What Sindre is up to now, for the now page (`now` in the frontmatter of `content/pages/now.md`).
	*/
	@Frontmatter
	struct Now {
		/**
		What Sindre is up to, in one line of inline Markdown, for the now page, which shows its links, and for the about page, which shows its text in a card that links to the now page.
		*/
		@NonEmpty var status: String?

		/**
		What Sindre is reading, one line each, for the now page.
		*/
		var reading = [NonEmptyString]()

		/**
		What Sindre is listening to, one line each, for the now page.
		*/
		var listening = [NonEmptyString]()

		/**
		What Sindre is up to, with the status rendered, as the pages show its links. The lists are empty when the file does not have them.
		*/
		struct Resolved: Sendable {
			/**
			The status, which is inline Markdown, so it can have links, like the text of the page.
			*/
			let status: MarkdownDocument?

			let reading: [NonEmptyString]
			let listening: [NonEmptyString]
		}
	}

	/**
	A level of sponsorship, like “Silver Sponsors”, with its sponsors.
	*/
	@Frontmatter
	struct SponsorTier {
		@NonEmpty var title: String

		/**
		Like `$100/month`.
		*/
		@NonEmpty var price: String

		var sponsors: [Sponsor]

		/**
		A logo tier has a destination for every sponsor; a text tier allows unlinked names.
		*/
		enum Presentation: Sendable {
			case logos([Sponsor.Linked])
			case text([Sponsor])
		}

		/**
		The tier's heading and complete presentation, resolved at the content-loading boundary.
		*/
		struct Resolved: Sendable {
			let title: String
			let price: String
			let presentation: Presentation
		}

		/**
		Whether this tier uses the shared logo-grid presentation.
		*/
		private var hasLogos: Bool {
			sponsors.contains { $0.logo != nil }
		}

		/**
		Resolves the presentation before rendering so a logo-grid entry always has a link.
		*/
		var resolved: Resolved {
			get throws(ContentError) {
				let presentation: Presentation

				if hasLogos {
					presentation = .logos(try sponsors.map { (sponsor: Sponsor) throws(ContentError) in
						try sponsor.linked
					})
				} else {
					presentation = .text(sponsors)
				}

				return Resolved(title: title, price: price, presentation: presentation)
			}
		}

		func validate(into problems: inout FrontmatterProblems<Self>) {
			// A tier with logos is a list of links, also to the sponsors without a logo.
			guard hasLogos else {
				return
			}

			for (index, sponsor) in sponsors.enumerated() {
				do {
					_ = try sponsor.linked
				} catch {
					problems.add(error.reason, at: .sponsors, index: index)
				}
			}
		}
	}

	@Frontmatter
	struct Sponsor {
		@NonEmpty var name: String
		var url: AbsoluteURL?

		/**
		The logo, made for a light background, which it is shown on in both modes. Without a logo, the name is shown.
		*/
		var logo: Logo?

		/**
		Shows the name next to the logo, for a logo without the name in it.
		*/
		@TrueOrAbsent var showsName = false

		/**
		A sponsor with the required destination for the logo grid.
		*/
		struct Linked: Sendable {
			let sponsor: Sponsor
			let url: AbsoluteURL
		}

		/**
		Checks the one link requirement shared by validation and presentation resolution.
		*/
		var linked: Linked {
			get throws(ContentError) {
				guard let url else {
					throw ContentError(reason: "The sponsor “\(name)” is in a tier with logos, which is a list of links, so it needs `url`.")
				}

				return Linked(sponsor: self, url: url)
			}
		}
	}

	/**
	The logo of a sponsor, with its size, which a logo needs, so the layout does not move while it loads, and the logos can have about the same area (``relativeHeight``).
	*/
	@Frontmatter
	struct Logo {
		var path: RoutePath

		/**
		The width, in pixels, at the aspect ratio of the image.
		*/
		var width: Pixels

		/**
		The height, in pixels, at the aspect ratio of the image.
		*/
		var height: Pixels

		/**
		A positive image size in pixels, checked when it enters the model.
		*/
		struct Pixels: PlainValidatedValue, Sendable {
			let value: Int

			init(validating value: Int) throws(ContentError) {
				guard value > 0 else {
					throw ContentError(reason: "The size of a logo must be a positive number of pixels, got \(value).")
				}

				self.value = value
			}
		}

		/**
		The height of the logo in its box, from 0 to 1, so the logos have about the same area, and a wide logo does not look much larger than a square one. A logo up to twice as wide as it is high fills the height, and a wider one is lower, like a logo four times as wide as it is high at 71%.
		*/
		var relativeHeight: Double {
			let aspectRatio = Double(width.value) / Double(height.value)
			return min(1, (2 / aspectRatio).squareRoot())
		}
	}
}
