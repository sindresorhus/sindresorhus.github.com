import Elementary
import Foundation
import SiteKit

/**
The guides of one topic (``Guide/Topic``), like the menu bar guides, in one list with the rows of the list of guides (``GuideList``), like a category page of the apps (``AppCategoryPage``), so a search for the guides of a topic lands on a short list, not on the long list of all guides. It has no introduction, as the title says what the guides are about. It ends with links to the other topics and lists of guides.

The site only has the page when the topic has guides (``Site/specialPages``).
*/
struct GuideTopicPage: Page {
	let group: Guide.TopicGroup<Guide.Resolved>
	let content: SiteContent

	var path: RoutePath {
		group.topic.path
	}

	var sitemapEntry: SitemapEntry {
		group.guides.map(\.guide).listSitemapEntry
	}

	/**
	The description says what the guides do (``Guide/Topic/summary``), as the title above it names the topic, like on the social card. It does not have the number of guides, which changes.
	*/
	var metadata: PageMetadata {
		PageMetadata(
			title: group.topic.guidesTitle,
			description: "\(group.topic.summary) Each guide has an app and the built-in way.",
			feeds: [SiteFeed.newGuides.link]
		)
	}

	/**
	The list of guides, as the page is a part of it, like a category page is a part of the apps.
	*/
	var parents: [LabeledLink] {
		[.guides]
	}

	/**
	The icons of the apps with the most guides on the page, and the title of the page.
	*/
	var socialImage: SocialImage {
		.card(OpenGraphCard(page: self, artwork: .icons(ofMostCommon: group.guides.map(\.app), project: content.project)))
	}

	var body: some HTML {
		GuideListPage(title: group.topic.guidesTitle) {
			GuideList(guides: group.guides, headingLevel: .h2, isAboveFold: true)
				// From tablets, the space below the title is larger than the space between the guides, so the title does not read as one more row.
				.style {
					$0.from(.tablet) {
						$0.margin(.top, .rootEm(2.5))
					}
				}

			// The other topics and the pages for an audience, so a visitor who read the guides goes on to another list without going back to all guides. Centered below a quiet title, like the other extra content at the end of a page.
			section {
				h2 {
					"More Topics"
				}
				.style(SectionStyles.label)

				ChipNavigation(
					label: "Topics",
					links: content.guideTopicGroups.map { LabeledLink($0.topic.title, path: $0.topic.path) } + content.audiencesWithGuides.map { LabeledLink($0.chipTitle, path: $0.path) },
					scrollsOnPhones: true,
					currentPath: path
				)
			}
			.style {
				$0.margin(.top, .length(.partSpacing(rootEm: 5)))
			}
		}
	}
}
