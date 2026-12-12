import Elementary
import Foundation
import SiteKit
import SOML

/**
Every component of the site, for checking how they look after a change. It is only published by `serve`, and is the page to compare with the computed-style tool. The dark mode styles follow the system appearance.
*/
struct GalleryPage: Page {
	let content: SiteContent

	var path: RoutePath {
		#path("/_gallery")
	}

	var metadata: PageMetadata {
		PageMetadata(title: "Component Gallery", isIndexed: false)
	}

	var body: some HTML {
		section {
			PageHeader(title: "Component Gallery", intro: "Every component of the site. Switch the appearance of the system to see dark mode.")

			Section("Buttons", id: ElementID("buttons")) {
				div {
					for fill in ButtonStyles.Fill.allCases {
						div {
							for size in ButtonStyles.Size.allCases {
								Link("\(fill)".capitalized, destination: .fragment("buttons"))
									.buttonStyle(fill, size: size)
							}
						}
						.style(Styles.row)
					}
				}
				.vstack(spacing: .rootEm(1))
			}

			Section("Badges", id: ElementID("badges")) {
				div {
					Badge("Free")
					Badge("New", kind: .new)
					Badge("macOS", kind: .platform)
					Badge("Archived", kind: .archived)
				}
				.style(Styles.row)
			}

			Section("Icons", id: ElementID("icons")) {
				ul {
					for icon in Icon.allCases {
						li {
							icon
							span {
								String(describing: icon)
							}
						}
						.style(Styles.icon)
					}
				}
				.style(Styles.icons)
			}

			Section("Labels and Icon Links", id: ElementID("labels")) {
				div {
					a(.href(.fragment("labels"))) {
						Label("Leading icon", icon: .arrowLeft)
					}
					.style(Styles.labelLink)

					a(.href(.fragment("labels"))) {
						Label("Trailing icon", icon: .arrowRight, iconPosition: .trailing)
					}
					.style(Styles.labelLink)

					IconLink("RSS", icon: .rss, destination: .fragment("labels"))
					IconLink("Mail", icon: .mail, destination: .fragment("labels"))
				}
				.style(Styles.row)
			}

			Section("Overflow Menu", id: ElementID("overflow-menu")) {
				div {
					OverflowMenu(label: "Gallery menu", links: [LabeledLink("First", path: path), LabeledLink("Second", path: path)], [LabeledLink("After a rule", path: path)])
					OverflowMenu(label: "Gallery title menu", groups: [LinkGroup(title: "Group", links: [LabeledLink("Link", path: path)])], variant: .title)
				}
				.style(Styles.row)
			}

			Section("Form Field", id: ElementID("form-field")) {
				FormField(
					label: "Email",
					controlID: ElementID("gallery-email"),
					hint: "A hint",
					errorMessage: "Shown after an invalid value is entered."
				) {
					input(
						.type(.email),
						.required,
						.placeholder("Type and leave the field")
					)
				}
			}

			if let app = content.activeApps.first {
				Section("Apps", id: ElementID("apps")) {
					div {
						AppIcon(app, size: 64)
						AppIcon(decorative: app, size: 32)
					}
					.style(Styles.row)

					AppCard(app: app, isNew: true)

					ul {
						LinkRow(app: app)
					}

					p {
						DateText(day: app.publicationDate, format: .siteDay)
					}

					BackLink(app: app)
				}

				Section("Related Apps", id: ElementID("related")) {
					RelatedApps(relatedApps: Array(content.activeApps.prefix(4)), content: content)
				}
			}

			if let announcement = content.activeApps.lazy.compactMap(\.announcement).first {
				Section("Announcement", id: ElementID("announcement")) {
					AnnouncementBanner(announcement: announcement)
				}
			}

			Section("App Downloads", id: ElementID("app-downloads")) {
				if let trialCard = content.activeApps.lazy.compactMap({ $0.frontmatter.trialCard }).first {
					trialCard
				}

				if let nonAppStoreCard = content.activeApps.lazy.compactMap({ $0.frontmatter.nonAppStoreCard }).first {
					nonAppStoreCard
				}
			}

			Section("Text", id: ElementID("text")) {
				p {
					GradientText("Gradient text")
				}

				if let post = content.posts.first {
					p {
						PublicationInfo(post: post)
					}
				}
			}

			if let tiers = content.pages.lazy.map(\.sponsorTiers).first(where: { !$0.isEmpty }) {
				Section("Sponsors", id: ElementID("sponsors")) {
					Prose {
						SponsorList(tiers: tiers)
					}
				}
			}

			if let app = content.activeApps.first(where: { !$0.pressQuotes.isEmpty }) {
				Section("Press Quotes", id: ElementID("press-quotes")) {
					PressQuotes(quotes: app.pressQuotes)
				}
			}

			Section("Reviews", id: ElementID("reviews")) {
				AppReviews(
					reviews: [
						StoreReview(
							title: "Exactly what I needed",
							text: "A review that is long enough to show how the text wraps across a few lines in the card.",
							author: "A reviewer",
							rating: .five,
							date: content.buildDate
						),
						StoreReview(
							title: "Great",
							text: "A shorter review, with\na line break.",
							author: "Another reviewer",
							rating: .five,
							date: content.buildDate
						),
						StoreReview(
							title: Self.longWord,
							text: "A title with a long word that cannot break must not overflow the card: \(Self.longWord)",
							author: "A reviewer with a very long name",
							rating: .four,
							date: content.buildDate
						),
					]
				)

				// A rating on Setapp is a compact fact, with no stars.
				if let app = content.activeApps.first {
					AppFacts(listing: AppListing(app: app, setappRating: SetappRating(ratingValue: 99, bestRating: 100, count: 877)), buildDate: content.buildDate)
				}
			}

			// With sample data, as the pages only show these with the data of npm and GitHub.
			Section("Stats and Projects", id: ElementID("stats")) {
				StatCard(
					stats: [
						Stat(count: 1234, noun: "package"),
						Stat(perSecond: 30_000, label: "downloads of my packages while you have been here"),
					]
				)

				ProjectOfTheDay(
					source: .packages,
					projects: [ProjectOfTheDay.Project(
						name: "ky",
						description: "Tiny and elegant HTTP client based on the Fetch API",
						detail: "4.2M+ downloads a week",
						url: #URL("https://www.npmjs.com/package/ky")
					)],
					date: content.buildDate
				)

				NPMPackageList(
					packages: [
						NPMStatistics.Package(
							name: "ky",
							version: "1.0.0",
							description: "Tiny and elegant HTTP client based on the Fetch API",
							date: content.buildDate,
							weeklyDownloads: 4_200_000,
							dependentCount: nil,
							repository: nil
						),
						NPMStatistics.Package(
							name: "@sindresorhus/a-package-with-a-very-long-name-that-must-break",
							version: "1.0.0",
							description: nil,
							date: content.buildDate,
							weeklyDownloads: nil,
							dependentCount: nil,
							repository: nil
						),
					],
					ranks: ["ky": 640]
				)
			}

			Section("Prose", id: ElementID("prose")) {
				Prose(markdown: MarkdownDocument(parsing: Self.markdownSample, options: .gallery(today: content.today)).content)
			}

			Section("Sudoku", id: ElementID("sudoku")) {
				p {
					// The code of `53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79`.
					a(.href(.path(path, query: [URLQueryItem(name: "p", value: "yE4YURlMRQw5CYBTdhlZhoY0gxcmYoQZWHkZ")], fragment: "sudoku"))) {
						"Show a sample puzzle"
					}
				}

				SudokuBoard()
			}

			// Without footnotes and notes, as their IDs would be the same as the ones of the sample above.
			Section("Article Prose", id: ElementID("article-prose")) {
				Prose(markdown: MarkdownDocument(parsing: "“The text of a blog post”, with an opening quote that hangs into the margin in Safari, and a [colored link](#article-prose).", options: .gallery).content, variant: .article)
			}
		}
		.style(Styles.root)
	}

	/**
	A word that cannot break, which shows text that overflows its box.
	*/
	private static let longWord = "Supercalifragilisticexpialidociouslyunbreakablewordwithoutanyhyphens"

	private static let markdownSample = """
	Text with **bold**, *italic*, `code`, a [link](#prose), a footnote[^note], an ^[inline note that wraps like the text around it](note: "A note with *Markdown* and a [link](#prose), in a popover.\\n\\nA second paragraph."), the shortcut ++Command+Shift+K++, a ^[platform badge](platform: "macOS"), and a long word: \(longWord).

	[^note]: The footnote, in a popover. Its definition is before the first block directive, as the parser reads the text between block directives on its own.

	> A quote, with “quotes” around it.

	> [!NOTE]
	> A note.

	> [!NOTE] Update, October 2026
	> A note with its own title, in place of “Note”.

	> [!TIP]
	> A tip.

	> [!IMPORTANT]
	> Something important.

	> [!WARNING]
	> A warning.

	> [!CAUTION]
	> A caution.

	- A list item
	- A list item with a subtitle and a description
		: The subtitle
		:: The description, which is smaller after a subtitle.
	- A list item with a description
		:: The description.

	| Column | Another |
	| --- | --- |
	| Cell | Cell |
	| ++Command+K++ | A shortcut in a table |

	```swift
	@MainActor
	struct Greeting {
		// Every kind of highlighted token.
		let text: String = "Hello".uppercased()
		var count = 1
	}
	```

	```soml
	# Every kind of highlighted token.
	name: "Hello\\tWorld"
	"is enabled": true
	count: 1
	timeout: 1h30m
	updated: 2026-09-19T14:00:00Z
	```

	@Details(summary: "A collapsible section") {
		The content of the section.
	}

	@Columns {
	- 8x8
	- Amazon Chime
	- BlueJeans
	- Google Meet
	- Microsoft Teams
	- Webex
	- Whereby
	- Zoom
	}

	@Chips(label: "Sections") {
	- [Prose](#prose)
	- [Article prose](#article-prose)
	}

	@Photos {
	- [![A photo](/assets/sindre-sorhus.jpg)](/assets/sindre-sorhus.jpg)
		- A caption below the photo
	- [![Another photo](/assets/sindre-sorhus.jpg)](/assets/sindre-sorhus.jpg)
		- Another caption
	- [![A third photo](/assets/sindre-sorhus.jpg)](/assets/sindre-sorhus.jpg)
		- A third caption
	}

	@Tips {
		- A tip.
		- Another tip.
	}

	@QuickAnswer {
		The short answer at the top of a guide.
	}

	@Scheduled(from: 2000-01-01, until: 9999-12-31) {
		A text that the page shows only from a day through a day, like a sale.
	}

	@Feature(title: "A main feature") {
		The first main feature of an app, with a number above its title.
	}

	@Feature(title: "Another main feature", label: "Label") {
		The second main feature, with a label after its number.
	}

	@TinyApp(title: "A tiny app", download: "https://example.com/Tiny-App.zip", source: "https://github.com/sindresorhus", macOS: "26") {
		A small app without a page of its own, with the placeholder icon.
	}

	@Bundle(apps: "/dato /velja /supercharge", link: "https://example.com/bundle") {
		Three apps together for less, with their icons and a button.
	}

	@PromoCode(code: "EXAMPLE1")

	@Cards {
	- A card
		- A point below its title.
	- Another card
	- [A card that is a link](https://example.com)
	}

	@Steps {
	1. A numbered item
	1. Another numbered item
		- A note below it.
	}

	@Changelog {
	- 2026
		- Added: Something new
		- Changed: Something that is different now
	- 2025
		- Fixed: Something that was broken
		- Removed: Something old
		- Deprecated: Something on its way out
	}

	@SocialLinks

	@LiveFact(kind: "week-number")

	@LiveFact(kind: "utc-time")

	@BadgePreview(title: "New", kind: "new")

	@ShortcutsActions {
	- Do something with `Input`
	- Open `Item` in `View`
	}

	### A collapsible question

	The answer, which opens like the questions of an FAQ.

	### Another question

	Another answer.
	"""
}

extension GalleryPage {
	enum Styles: String, StyleSet {
		case root
		case row
		case icons
		case icon
		case labelLink

		var style: Style {
			switch self {
			case .root:
				Style()
					.pageColumn(.wide)
			case .row:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(1))
					.flexWrap()
			case .icons:
				Style()
					.grid(minimumColumnWidth: .rootEm(8))
					.gap(.rootEm(0.75))
			case .icon:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.5))
					.textStyle(.caption)
					.color(.bodyText)
			case .labelLink:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.5), isInline: true)
					.color(.link)
			}
		}
	}
}
