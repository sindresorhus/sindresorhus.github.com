import Elementary
import Foundation
import protocol Markdown.BlockMarkup
import struct Markdown.Link
import struct Markdown.Paragraph
import SiteKit

/**
A download card generated from the typed metadata of an app: its trial or its version outside the App Store. The text, download link, and requirement also provide the plain Markdown export.

A click on a zip download changes nothing on the page by itself, so the script of the card then shows that the download started, and how to install the app as steps. The page cannot know when or where the browser saves the file, so the card does not say that it is done. The button stays, to start the download again. Without JavaScript, the card only has the short sentence about how to install it.
*/
struct AppDownloadCard: ScriptedElement {
	static let script = ElementScript()

	let appTitle: String
	let text: [any BlockMarkup]
	let buttonTitle: String
	let url: AbsoluteURL
	var requirement: OSRequirement?
	var setappURL: URL?

	/**
	How to install a zip file of an app, which the card shows below a zip download, the “Older Versions” section of an app page below its list, and the top of the page of older versions. It names the zip file and the app, so it reads well without a sentence about an app before it. The folder is its name in Finder, not its path.
	*/
	static let installSentence = "Download the zip file to the Downloads folder, double-click it to unzip, and then move the app to the “Applications” folder."

	private var isZip: Bool {
		url.value.pathExtension == "zip"
	}

	var content: some HTML {
		MarkdownDocument(blocks: text, options: .site).content

		// The requirement is next to the button, as it decides whether the download is any use.
		div {
			Link(buttonTitle, destination: .url(url))
				.attributes(.part(Parts.download), when: isZip)
				.buttonStyle()

			// The note that the download started takes the place of the requirement, so the card does not move. Screen readers announce it.
			div(.role(.status)) {
				if let requirement {
					span {
						requirement.sentence
					}
					.style(Styles.requirement)
				}

				if isZip {
					span {
						Icon.check.size(.rootEm(1.125), strokeWidth: 2.5)
						"The \(appTitle) download started"
					}
					.style(Styles.startedNote)
				}
			}
		}
		.style(Styles.actions)

		// How to install the download, and the trial on Setapp, which are both about how to try the app.
		if isZip || setappURL != nil {
			div {
				if isZip {
					p {
						// “double-click” stays on one line, like in prose (``SiteKit/MarkdownTheme/textHTML(_:)``).
						MarkdownTheme.site.headingTextHTML(Self.installSentence)
					}
					.style(Styles.installSentence)

					ol {
						for step in installSteps {
							li {
								MarkdownTheme.site.headingTextHTML(step)
							}
						}
					}
					.style(Styles.installSteps)
				}

				if let setappURL {
					p {
						"You can also "
						a(.href(.url(setappURL))) {
							"try it on Setapp"
						}
						" for 7 days for free."
					}
				}
			}
			.style(Styles.footer)
		}
	}

	/**
	The ``installSentence`` as steps with the name of the app, for after the click on the download.
	*/
	private var installSteps: [String] {
		[
			"When the download is done, double-click the zip file in the Downloads folder to unzip it.",
			"Move \(appTitle) to the “Applications” folder.",
			"Open \(appTitle).",
		]
	}

	enum Parts: String, ElementPartSet {
		case download
	}

	enum States: String, ElementStateSet {
		case started
	}

	/**
	The same text, download link, and requirement as plain Markdown, without the card presentation.
	*/
	var plainBlocks: [any BlockMarkup] {
		text + [
			Paragraph(Markdown.Link(destination: .url(url), text: buttonTitle)),
			requirement?.markdownParagraph,
		].compactMap(\.self)
	}
}

/**
The styles of the generated download cards. The card has a soft light of the accent of the app in its corner, so it stands out from the text around it as the place to get the app.
*/
extension AppDownloadCard {
	enum Styles: String, ElementStyleSet {
		case root
		case actions
		case requirement
		case startedNote
		case footer
		case installSentence
		case installSteps

		var style: Style {
			switch self {
			case .root:
				// The stack has the space between the blocks, so the margins of the paragraphs of prose are reset.
				// Directly in prose below tablets, as wide as the screen, like the Quick Answer of a guide, so its text starts where the paragraphs start. Not in another place, like the trial dialog of the app page.
				Style()
					.vstack(alignment: .start, spacing: .rootEm(1.25))
					.proseCard()
					.directlyInside(ProseStyles.root.selector) {
						$0.screenWideBelowTablet()
					}
					// In dark mode, a dark accent gets the lightness of the selection (``Color/darkModeHighlightAccent``), so its light shows on the dark card.
					.backgroundImage(Self.light(Color.pageAccent.opacity(0.1)), dark: Self.light(Color.darkModeHighlightAccent.opacity(0.16)))
					.directlyAfter(":target") {
						$0.targetHighlight()
					}
					.children("p") {
						$0.margin(.zero)
					}
			case .actions:
				Style()
					.hstack(alignment: .center)
					.flexWrap()
					.gap(row: .rootEm(0.75), column: .rootEm(1.25))
			case .requirement:
				Style()
					.secondaryText()
					.when(ancestorHas: States.started) {
						$0.hidden()
					}
			case .startedNote:
				// The checkmark is in the accent for marks, so a light accent shows on the light card.
				Style()
					.hidden()
					.textStyle(.caption, weight: .semibold)
					.color(.primaryText)
					.when(ancestorHas: States.started) {
						$0.hstack(alignment: .center, spacing: .rootEm(0.375))
					}
					.children(Icon.selector) {
						$0
							.flexShrink(0)
							.color(.accentMark)
					}
			case .footer:
				// Below a line, as it is about what to do after the download, or another way to try the app. The margins of the paragraphs of prose are reset.
				Style()
					.vstack(spacing: .rootEm(0.5))
					.frame(width: .percent(100))
					.padding(.top, .rootEm(1))
					.border(.top, .separator)
					.secondaryText()
					.children("p") {
						$0.margin(.zero)
					}
			case .installSentence:
				Style()
					.when(ancestorHas: States.started) {
						$0.hidden()
					}
			case .installSteps:
				// In the size and the color of the text of the card, as the steps are now what the visitor needs. The margins of the lists of prose are reset.
				Style()
					.hidden()
					.margin(top: .zero, horizontal: .zero, bottom: .rootEm(0.25))
					.padding(.leading, .rootEm(1.5))
					.listStyle(.decimal)
					.textStyle(.body)
					.color(.bodyText)
					.when(ancestorHas: States.started) {
						$0.display(.block)
					}
					.children("li") {
						$0
							.margin(vertical: .rootEm(0.25), horizontal: .zero)
							.padding(.leading, .rootEm(0.25))
					}
			}
		}

		/**
		The light of a tint of the accent in the top leading corner, like the light of an interactive card under the pointer.
		*/
		private static func light(_ color: Color) -> CSSImage {
			.radialGradient(.circle(at: .init(x: .percent(0), y: .percent(0))), color.at(.percent(0)), Color.transparent.at(.percent(60)))
		}
	}
}
