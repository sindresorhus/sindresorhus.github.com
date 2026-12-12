import Elementary
import Foundation
import SiteKit
import SOML

struct ReleaseNotesPage: Page {
	let app: App
	let releaseNotes: App.ReleaseNotes
	let releases: [GitHubRelease]
	let project: Project

	var path: RoutePath {
		releaseNotes.path
	}

	var navigation: SiteHeader.Variant {
		.appSubpage(app)
	}

	var breadcrumbTitle: String {
		"Release Notes"
	}

	/**
	A card of its own, with the latest version in the subtitle, so a link to the release notes does not look like a link to the app page, and each release gives the card a new URL. The title is only “Release Notes”, as the title of the page would break into two lines, and the subtitle and the icon name the app.
	*/
	var socialImage: SocialImage {
		.card(
			OpenGraphCard(
				path: OpenGraphCard.path(ofPage: path),
				title: "Release Notes",
				subtitle: description,
				artwork: .icon(of: app, project: project),
				description: metadata.title
			)
		)
	}

	/**
	An unlisted app is left out, as it is not indexed, like its app page.
	*/
	var sitemapEntry: SitemapEntry {
		SitemapEntry(lastModified: releases.first.map { SOML.Date($0.publishedAt) })
	}

	var metadata: PageMetadata {
		PageMetadata(
			// The app first, as people search for the changelog of an app, and a phone cuts a long title at the end.
			title: "\(app.title) Release Notes",
			description: description,
			isIndexed: app.isListed,
			favicon: app.iconPath,
			feeds: [releaseNotes.feed]
		)
	}

	var searchKeywords: [String] {
		["changelog", "what’s new", "version history"]
	}

	/**
	The latest version and its date, so search results show that the page is current.
	*/
	private var description: String {
		let summary = "What is new in each version of \(app.title)."

		guard let latest = releases.first else {
			return summary
		}

		return "\(summary) The latest is \(latest.version), from \(latest.publishedAt.formatted(.siteDay))."
	}

	var body: some HTML {
		ProsePage(app: app, title: "Release Notes") {
			for release in releases {
				article {
					div {
						// The tag is external data, so it is not validated as an element ID.
						h2(.id(release.version)) {
							release.version
						}
						.style(Styles.releaseTitle)

						DateText(day: SOML.Date(release.publishedAt), format: .siteDay)
							.style(Styles.releaseDate)
					}
					.style(Styles.releaseHeader)

					if !release.notes.rawValue.isEmpty {
						div {
							release.notes.formattedForPage(of: app)
						}
						.style(Styles.releaseNotes)
						// A rule inside the notes is only space, like above a bold label, as a line looks like the end of the release.
						.style {
							$0
								.descendants("hr") {
									$0.hidden()
								}
								.descendants("hr + *") {
									$0.margin(.top, .em(1.5))
								}
						}
					}
				}
				.style(Styles.release)
			}
		} accessory: {
			IconLink(
				"\(app.title) Release Notes RSS Feed",
				icon: .rss,
				destination: .path(releaseNotes.feed.path),
				iconSize: .rootEm(1),
				// The icon ends at the edge of the text, like the back link at the start of the row.
				isOutset: true
			)
				.help("RSS feed for release notes")
		}
	}

	enum Styles: String, StyleSet {
		case release
		case releaseHeader
		case releaseTitle
		case releaseDate
		case releaseNotes

		/**
		The width of the column of the versions on wide screens, and the space between it and the notes. Together, they are the 11rem of the column of ``Breakpoint/proseWithSideColumn``.
		*/
		private static let versionColumnWidth = LengthPercentage.rootEm(9)
		private static let versionColumnSpacing = LengthPercentage.rootEm(2)

		var style: Style {
			switch self {
			case .release:
				// On wide screens, the version and the date are in a column in the empty space at the left of the notes, so the versions make a line to scan down, and the notes stay in line with the text above them. Not on smaller screens, which have no space for it.
				// The padding is the only space between releases, as the notes have no margins at their ends, so each release has the same space, whichever column is taller.
				Style()
					.padding(.vertical, .rootEm(1.5))
					.from(.proseWithSideColumn) {
						$0
							.grid(columns: .fixed(Self.versionColumnWidth), .fraction(1))
							.gap(Self.versionColumnSpacing)
							// The version and the first note share a baseline.
							.alignItems(.baseline)
							.margin(.leading, .length(-(Self.versionColumnWidth + Self.versionColumnSpacing)))
					}
			case .releaseHeader:
				// In the column, it stays in view while its notes scroll, below the header of the site.
				Style()
					.hstack(alignment: .baseline, spacing: .rootEm(1))
					.from(.proseWithSideColumn) {
						$0
							.vstack(alignment: .end, spacing: .rootEm(0.25))
							.position(.sticky)
							.top(.length(SiteHeader.height + .rootEm(1)))
							.textAlign(.trailing)
							// The site header is not sticky on a short screen, so nothing is above it.
							.media(.shortScreen) {
								$0.top(.rootEm(1))
							}
					}
			case .releaseTitle:
				// Not the margins of a prose heading, which add space in the flex row.
				Style()
					.margin(.zero)
					.font(.extraLarge2)
					// Digits of one width, so the dates after versions of the same length line up.
					.monospacedDigit()
					// In the column, its line is about as high as a line of the notes, so the version and the first note are on one line.
					.from(.proseWithSideColumn) {
						$0.lineHeight(1.2)
					}
			case .releaseNotes:
				// Next to the version in the column, the first note starts on the line of the version. Below the version, the margin of the first note is the space between them. At the end, also the margin of the last item of a list, which is inside the notes in the grid.
				Style()
					.descendants(":last-child") {
						$0.margin(.bottom, .zero)
					}
					.from(.proseWithSideColumn) {
						$0.children(":first-child") {
							$0.margin(.top, .zero)
						}
					}
			case .releaseDate:
				Style()
					.secondaryText()
			}
		}
	}
}

extension HTMLFragment {
	/**
	The release notes from GitHub as the page shows them, like the text of the other pages of the site. The releases on GitHub and the feed stay as they are written.

	- The name at the start of an item, before “ — ”, like the name of a new feature or a fix, is in bold, with a colon for the dash, like “**Mute microphone while typing**: Automatically mutes…”, so a reader finds the new features without reading each sentence. Only a name of at most 70 characters without a period or markup. In “Added tweak: Name — …” and “Added name — …”, only the name is bold.
	- A shortcut in modifier glyphs, like `⇧⌘T`, is key caps, like `++Shift+Command+T++` in the content, and screen readers read the names of its keys.
	- A note like “(macOS 26 only)” stays on one line.
	- “On the app’s website” and “from the app’s website”, where the last version for an older macOS is, become a link to the “Older Versions” section of the app page, as the reader is already on the website.

	A shortcut in words, like “Control + Option”, stays text, as the page cannot know which words are keys. Keep code, existing key caps, links, and HTML attributes as written.
	*/
	fileprivate func formattedForPage(of app: App) -> Self {
		let html = rawValue
			.replacing(Self.featureName) { match in
				"\(match.start)\(match.lead ?? "")<strong>\(match.name)</strong>: "
			}
			.replacing(Self.releaseNotePart) { match in
				if let shortcut = match.shortcut {
					return MarkdownTheme.site.keyboardShortcut(KeyboardKey.correctedShortcut(String(shortcut))).rawValue
				}

				if let note = match.note {
					return note.withNoBreakSpaces
				}

				if
					let version = match.version,
					!app.frontmatter.olderVersions.isEmpty
				{
					let section = App.Section.olderVersions
					return "\(version) in <a href=\"\(LinkDestination.path(app.path, fragment: section.id))\">\(section.title)</a>"
				}

				return String(match.0)
			}

		return Self(rawValue: html)
	}

	/**
	The name of a feature at the start of a list item, before “ — ” (``formattedForPage(of:)``). Stored, as it runs for each release.
	*/
	nonisolated(unsafe) private static let featureName = #/(?<start><li>\n?(?:<p>)?)(?<lead>Added (?:[^:<.\n]+: )?)?(?<name>[^<.\n]{1,70}?) — /#

	/**
	Skip code, key caps, links, and tags before matching a shortcut like `⇧⌘T` or `⌘⌫` (``SiteKit/KeyboardKey/Glyph``), a note like “(macOS 26 only)”, or the place of the last version for an older macOS (``formattedForPage(of:)``). The release notes renderer escapes angle brackets in text and attributes.
	*/
	nonisolated(unsafe) private static let releaseNotePart = #/(?s)<code\b[^>]*>.*?</code>|<kbd>.*?</kbd>|<a\b[^>]*>.*?</a>|<[^>]+>|(?<shortcut>[⌃⌥⇧⌘]+[A-Z0-9◀▶▲▼⌫⌦↩⇥⎋](?![\p{L}\p{N}]))|(?<note>\((?:macOS|iOS) \d+ only\))|(?<version>last (?:version for macOS \d+|macOS \d+ compatible version)) (?:on|from) the app’s website\b/#.matchingSemantics(.unicodeScalar)
}
