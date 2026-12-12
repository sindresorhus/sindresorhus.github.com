import Elementary
import Foundation
import SiteKit

/**
The list of how-to guides, grouped by topic (``Guide/Topic``), with the look of the blog index, and the icon of the app of each guide. Each topic also has a page of its own (``GuideTopicPage``), and the list ends with the apps that the guides are about.
*/
struct GuidesPage: Page {
	let content: SiteContent

	var path: RoutePath {
		.guides
	}

	var sitemapEntry: SitemapEntry {
		content.guides.map(\.guide).listSitemapEntry
	}

	var metadata: PageMetadata {
		PageMetadata(
			title: "Guides",
			description: Self.intro,
			feeds: [SiteFeed.newGuides.link]
		)
	}

	/**
	The introduction below the title, which is also in the Markdown copy of the page.
	*/
	static let intro = "Short how-to guides for tasks on the Mac and iPhone, with an app for the task and the built-in way."

	/**
	The most guides of a topic that all show. A topic with more shows its first 6, or its first 4 on phones (``Styles/shortList``), and a link to its page, as a row of 1 or 2 more guides saves almost no space.
	*/
	private static let shortListLimit = 6

	/**
	The icons of the apps with the most guides, and the introduction of the page.
	*/
	var socialImage: SocialImage {
		.card(OpenGraphCard(page: self, artwork: .icons(ofMostCommon: content.guides.map(\.app), project: content.project)))
	}

	var body: some HTML {
		let groups = content.guideTopicGroups

		return section {
			// A word with a hyphen, like “built-in”, stays on one line, like in the title.
			PageHeader(title: "Guides") {
				MarkdownTheme.site.headingTextHTML(Self.intro)
			}

			// A link to each topic, as the page is long, and then the pages with the guides for an audience, like for people who come from Windows, that have guides, and a random guide, like the random app, so a visitor can find a useful trick by chance.
			let topicLinks = groups.map { LabeledLink($0.topic.title, destination: .fragment($0.topic.id)) }
			let audienceLinks = content.audiencesWithGuides.map { ChipNavigation.PageLink(link: LabeledLink($0.chipTitle, destination: .path($0.path))) }
			let randomLink = ChipNavigation.PageLink(link: LabeledLink("Random Guide", destination: .path(.randomGuide)), icon: .shuffle)

			ChipNavigation(
				label: "Topics",
				links: topicLinks,
				lastChip: .pageLinks(audienceLinks + [randomLink]),
				scrollsOnPhones: true
			)
				.style {
					$0.textAlign(.leading)
				}

			// The guides with the most visits of the last 30 days, which answer the most common questions, so they are the best start. Only with the visits from GoatCounter (``SiteContent/mostReadGuides``).
			if !content.mostReadGuides.isEmpty {
				Section("Most Read This Month", id: ElementID("most-read")) {
					GuideList(guides: content.mostReadGuides, headingLevel: .h3, isAboveFold: true)
				}
			}

			for group in groups {
				let topic = group.topic
				let guides = group.guides

				// The title links to the page of the topic (``GuideTopicPage``).
				Section(topic.title, id: topic.id, link: topic.path) {
					// The first rows of the first section are in view when the page opens, also on phones.
					GuideList(guides: guides, headingLevel: .h3, isAboveFold: content.mostReadGuides.isEmpty && topic == groups.first?.topic)
						.style(Styles.shortList, when: guides.count > Self.shortListLimit)

					// A topic with many guides shows its first guides and a link to the page of the topic, so the page is not many screens tall for each topic, and the topics after the first are a short scroll away. The other guides stay in the HTML.
					if guides.count > Self.shortListLimit {
						p {
							a(.href(.path(topic.path))) {
								topic.allGuidesTitle(count: guides.count)
							}
							.style {
								$0.guideEndLink()
							}
						}
						.style {
							$0
								.margin(top: .rootEm(2), horizontal: .zero, bottom: .zero)
								.textStyle(.body)
								.hstack(justification: .center)
						}
					}
				}
			}

			// The apps that 2 or more guides are about, the app with the most guides first, so a user of an app finds its guides, which the end of its page lists by topic. The numbers are left out, like on the other lists.
			let appLinks = content.guides.flatMap(\.apps).mostCommonFirst
				.filter { $0.count >= 2 }
				.map { LabeledLink($0.app.title, destination: .path($0.app.path, fragment: App.Section.guides.id), iconOf: $0.app) }

			// Not a direct section of the list, so its title does not stay below the header (``Style/guideTopicSections()``): the section is short and the last one, so the title would stay over its first chips at the end of the page. The space above it is the space between two topics.
			if !appLinks.isEmpty {
				div {
					Section("Guides by App", id: ElementID("apps")) {
						ChipNavigation(label: "Guides by app", links: appLinks)
							.style {
								$0.textAlign(.leading)
							}
					}
				}
				.style {
					$0.margin(.top, .rootEm(5))
				}
			}
		}
		// The column of the blog index, and on laptops, the wide column of the open-source page, for the two columns of guides.
		.style(BlogIndexPage.Styles.root)
		.style {
			$0
				.guideListColumn(isWide: true)
				.guideTopicSections()
		}
	}

	enum Styles: String, StyleSet {
		/**
		The list of guides of a topic with many guides, which shows only its first guides, above the link to the page of the topic: 4 on phones, about a screen, and 6 from tablets, which are 3 rows of the two columns on laptops.
		*/
		case shortList

		var style: Style {
			switch self {
			case .shortList:
				Style()
					.children("li:nth-child(n + \(raw: String(GuidesPage.shortListLimit + 1)))") {
						$0.hidden()
					}
					.below(.tablet) {
						$0.children("li:nth-child(n + 5)") {
							$0.hidden()
						}
					}
			}
		}
	}
}

/**
A list of guides as rows with the icon of the app of each guide, like the guides of a topic: one column, and two columns on laptops.
*/
struct GuideList: HTML {
	let guides: [Guide.Resolved]

	/**
	The level of the titles: 3 below the heading of a topic, or 2 right below the title of the page.
	*/
	let headingLevel: ItemHeadingLevel

	/**
	Whether the first rows are in view when the page opens, so their icons load at once.
	*/
	let isAboveFold: Bool

	/**
	Whether the titles leave out “Mac” (``Guide/taskWithoutMac``), for a list whose title already says “Mac”, like “Mac Menu Bar Guides”, so most titles fit on one line.
	*/
	var omitsMac = false

	var body: some HTML<HTMLTag.ul> {
		// Keep the list semantics in Safari, as the styles remove its bullets.
		ul(.role(.list)) {
			for (index, guide) in guides.enumerated() {
				li {
					ArticleRow(.guide(guide, omitsMac: omitsMac), headingLevel: headingLevel, isAboveFold: isAboveFold && index < 3)
				}
			}
		}
		// Less space than between posts, as the titles of the guides are smaller. Two columns on laptops, so a whole topic fits on about one screen.
		.style {
			$0
				.vstack(spacing: .rootEm(2))
				.from(.tablet) {
					$0.gap(.rootEm(2.5))
				}
				.from(.laptop) {
					$0
						.grid(columns: 2)
						.gap(row: .rootEm(2.5), column: .rootEm(3))
				}
		}
	}
}

/**
A page with a part of the list of guides (``GuidesPage``), like the guides of a topic (``GuideTopicPage``) or of an audience (``AudienceGuidesPage``): a link back to all guides, the title, the content below it, and links to the other topics and lists of guides, in the column of the list of guides, for the two columns, or in the column of prose for a page without the two columns (`isWide`), like the table of the keyboard shortcuts.
*/
struct GuideListPage<Content: HTML>: HTML {
	let title: String
	var intro: String?
	var isWide = true

	/**
	The path of the page, which its chip below “More Topics” marks as the current page.
	*/
	let path: RoutePath

	/**
	The topics and the lists of guides for an audience that have guides, for the chips below “More Topics”.
	*/
	let siteContent: SiteContent

	@ContentBuilder let content: Content

	var body: some HTML<HTMLTag.section> {
		section {
			// A visitor from a search result or a shared link can get to the other guides, like from a category page to the other apps (``AppCategoryPage``).
			BackLinkRow(BackLink(title: "All Guides", path: .guides))

			// A word with a hyphen, like “built-in”, stays on one line, like in the title.
			if let intro {
				PageHeader(title: title) {
					MarkdownTheme.site.headingTextHTML(intro)
				}
			} else {
				PageHeader(title: title)
			}

			content

			// The other topics and the pages for an audience, so a visitor who read the guides goes on to another list without going back to all guides, also from a page that is one table, like the keyboard shortcuts. Centered below a quiet title, like the other extra content at the end of a page.
			section {
				h2 {
					"More Topics"
				}
				.style(SectionStyles.label)

				ChipNavigation(
					label: "Topics",
					links: siteContent.guideTopicGroups.map { LabeledLink($0.topic.title, path: $0.topic.path) } + siteContent.audiencesWithGuides.map { LabeledLink($0.chipTitle, path: $0.path) },
					scrollsOnPhones: true,
					currentPath: path
				)
					.attributes(.id(IDs.topics))

				// On phones, where the chips are one row that scrolls, the row starts with the chip of this page in the middle, so the reader sees where the page is in the list. Where the row does not scroll, this does nothing. Not `scroll-initial-target`, which only Chrome has, and not `scrollIntoView()`, which can also scroll the page.
				script {
					HTMLRaw(#"""
					{
						const row = document.querySelector('#\#(IDs.topics.id)');
						const chip = row.querySelector('[aria-current="page"]');

						if (chip) {
							const chipBounds = chip.getBoundingClientRect();
							row.scrollLeft += chipBounds.left - row.getBoundingClientRect().left - ((row.clientWidth - chipBounds.width) / 2);
						}
					}
					"""#)
				}
			}
			.style {
				$0.margin(.top, .length(.partSpacing(rootEm: 5)))
			}
		}
		// The column of the blog index, and on laptops, the wide column of the list of guides, for the two columns.
		.style(BlogIndexPage.Styles.root)
		.style {
			$0.guideListColumn(isWide: isWide)
		}
	}

	/**
	The IDs that the script of the page finds elements by.
	*/
	private enum IDs: String, ScriptIDSet {
		/**
		The chips below “More Topics”.
		*/
		case topics = "more-topics"
	}
}

extension Style {
	/**
	The column of a list of guides with the style of the blog index (``BlogIndexPage``): on laptops, the wide column of the page (`isWide`) or the column of prose. The introduction has lines of about the same length, without a short word alone on the last line, like “way.”.
	*/
	func guideListColumn(isWide: Bool) -> Self {
		from(.laptop) {
			$0.frame(maxWidth: .length((isWide ? ColumnWidth.page : .prose).maximum))
		}
		.nested(PageHeaderStyles.intro.selector) {
			$0.textWrap(.balance)
		}
	}

	/**
	The sections of the topics of a list of guides, like on the list of all guides (``GuidesPage``) and the groups of a list for an audience (``AudienceGuidesPage``), for the parent of the sections (``Section``). Twice the space between the guides is between two sections, so a new topic reads as a new group, not as one more row. The title of a topic stays at the top of the screen, below the header of the site, while its guides scroll, so a visitor in the middle of the long list sees which topic it is. It is in the section of its topic, so the title of the next topic pushes it away. It is opaque and as wide as the screen, so the guides scroll under it, with a line below it that keeps it apart from them (``stickySectionTitle()``).
	*/
	func guideTopicSections() -> Self {
		children("section + section") {
			$0.margin(.top, .rootEm(5))
		}
		.children("section") {
			// On phones, one step smaller, like the years of the app timeline, so the long titles, like “Lock Screen and Home Screen”, are one line, and the title that stays takes less of the screen.
			$0.children(SectionStyles.title.selector) {
				$0
					.stickySectionTitle()
					.below(.smallTablet) {
						$0.textStyle(.title3)
					}
			}
			// A guide that the keyboard focuses scrolls into view below the title, also a title on two lines on a small phone, not under it.
			.descendants("a") {
				$0.scrollMargin(top: .rootEm(4.5))
			}
		}
	}

	/**
	The title of a section of a long list, which stays at the top of the screen, below the header of the site, while the items of its section scroll, like the topics of the guides and the years of the app timeline, so a visitor in the middle of the list sees which section it is. It is in the element of its section, so the title of the next section pushes it away. It is opaque, so the items scroll under it, with a line below it that keeps it apart from them.
	*/
	func stickySectionTitle() -> Self {
		stickyBelowSiteHeader()
			.padding(.vertical, .rootEm(0.5))
			// The width of the items, so its line is the edge of the list, like a rule between sections. As faint as the line of the header of the site above it, so the two lines match in dark mode.
			.border(.bottom, .stickyEdge)
	}

	/**
	An element that stays at the top of the screen, below the header of the site, while the rest of its parent scrolls under it, like the title of a section of a long list (``stickySectionTitle()``) or the filter field of a long list. It is opaque, with the background of the page, so the items scroll under it. It stops at the end of its parent.
	*/
	func stickyBelowSiteHeader() -> Self {
		position(.sticky)
			.top(.length(SiteHeader.height))
			// Above the items, like their icons, which scroll under it.
			.zIndex(1)
			.background(.pageBackground)
			// The header scrolls with the page on short screens (``SiteHeader``), so the element stays at the top of the screen there.
			.media(.shortScreen) {
				$0.top(.zero)
			}
	}
}

extension Color {
	/**
	The line below an element that stays at the top of the screen while the page scrolls under it, like the header of the site (``SiteHeader``) and the title of a section of a long list (``Style/stickySectionTitle()``): the separator, but fainter in dark mode, where the separators are too strong on the near-black background, but still a clear edge for the text that scrolls under it.
	*/
	static let stickyEdge = Color.lightDark(.separator, .white.opacity(0.07))
}
