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
	The icons of the apps with the most guides on the page, and the introduction of the page.
	*/
	var socialImage: SocialImage {
		.card(OpenGraphCard(page: self, artwork: .icons(ofMostCommon: guides.map(\.app), project: content.project)))
	}

	var body: some HTML {
		let presentation = presentation
		let table = presentation.tableMarkdown
		let list = presentation.guideList

		// A page without the list of guides has only the table, so it is in the column of prose, like a guide.
		return GuideListPage(title: audience.title, intro: audience.intro, isWide: list != nil) {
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
							return style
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
			if let list {
				GuideList(guides: list, headingLevel: .h2, isAboveFold: table == nil)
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
