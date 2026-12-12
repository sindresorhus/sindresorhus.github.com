import Elementary
import Foundation
import SiteKit

/**
Free older versions of the apps for older macOS versions, grouped by version, with direct downloads.
*/
struct OlderVersionsPage: Page {
	let content: SiteContent

	var path: RoutePath {
		.olderVersions
	}

	/**
	The icons of the apps with the most older versions.
	*/
	var socialImage: SocialImage {
		.card(OpenGraphCard(page: self, artwork: .icons(ofMostCommon: content.listedApps.flatMap { Array(repeating: $0, count: $0.olderVersions.count) }, project: content.project)))
	}

	var metadata: PageMetadata {
		PageMetadata(title: "Older Versions", description: "Free older versions of apps by Sindre Sorhus for older macOS versions.")
	}

	var body: some HTML {
		// In the order of the alphabet, as a visitor looks for one app by its name.
		let alphabeticalApps = content.listedApps.sorted(using: KeyPathComparator(\.title, comparator: .localizedStandard))
		let versions = content.macOSVersionsWithOlderDownloads

		ProsePage(
			title: .plain("Older Versions", intro: "Free versions of my Mac apps for older macOS versions, also of the paid apps."),
			backLink: .allApps
		) {
			// How to install the zip files, like below the “Older Versions” section of an app page.
			p {
				MarkdownTheme.site.headingTextHTML(AppDownloadCard.installSentence)
			}
			.style(ProseStyles.sideNote)

			// A link to each version, as the page is long, and a visitor only needs the version of their Mac.
			ChipNavigation(
				label: "macOS versions",
				links: versions.map { LabeledLink($0.rawValue, destination: .fragment($0.olderDownloadsSectionID)) },
				sharedPrefix: "macOS",
				scrollsOnPhones: true
			)
				.style {
					$0.textAlign(.leading)
				}

			for version in versions {
				Section(version.title, id: version.olderDownloadsSectionID) {
					// Keep the list semantics in Safari, as the styles remove its bullets.
					ul(.role(.list)) {
						for app in alphabeticalApps {
							if let olderVersion = content.listing(of: app).olderVersion(for: version) {
								// A version for an older macOS version has no note about it, as the title of the section already says the macOS version that it runs on.
								LinkRow(link: LabeledLink("\(app.title) \(olderVersion.version)", destination: .url(olderVersion.url), description: app.displaySubtitle))
							}
						}
					}
					// Two columns from small tablets, like the cards and the press quotes, as the rows are short, so the page is much shorter, and a visitor finds the version of an app sooner. Each row stays in one column.
					// The space below each row is padding, not a margin, as browsers leave out a margin at the top of a column, or Safari moves it to the next column, so the columns would not start at the same height.
					.style {
						$0
							.linkRowList()
							.from(.smallTablet) {
								$0
									.columns(2, minimumWidth: .rootEm(16))
									.gap(column: .rootEm(2.5))
									.children("li") {
										$0
											.keepsTogether()
											.margin(.zero)
											.padding(.bottom, ProseStyles.listItemSpacing)
									}
							}
					}
				}
				// The title stays at the top of the screen while its list scrolls, like the years of the app timeline, as the list of a version can be taller than the screen, and the same app is in many sections, with other versions, so a visitor in the middle of a list sees for which macOS its downloads are.
				.style {
					$0.children(SectionStyles.title.selector) {
						$0.stickySectionTitle()
					}
				}
			}
		}
	}
}
