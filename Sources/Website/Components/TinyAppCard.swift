import Elementary
import Foundation
import SiteKit

/**
A small app without a page of its own, as a card (`@TinyApp`, ``TinyAppArguments``): the icon, the name, the text, a download button, and the requirement, like a small app card.

The tiny apps are zip files outside the App Store, like a trial (``AppDownloadCard``), so after a click on the download, the script of the card shows that the download started, in place of the requirement, and the same steps to install the app. The page cannot know when the download is done, so the card does not say it. Without JavaScript, the card only has the button.
*/
struct TinyAppCard: ScriptedElement {
	static let script = ElementScript()

	let arguments: TinyAppArguments

	/**
	The text of the card, which the Markdown of the directive renders.
	*/
	let text: HTMLFragment

	var content: some HTML {
		let isZip = arguments.download.isZipArchive

		// The icons load at once, as the first one is in the first screen, and a directive does not know whether it is the first. The tiny apps page has only a few.
		AppIcon(decorative: arguments.icon ?? App.placeholderIconPath, size: 128, isAboveFold: true)
			.style(Styles.icon)

		h2 {
			arguments.title
		}
		.style(Styles.title)

		div {
			text

			// The name of the app is in the links for screen readers, as a page has several cards, and a list of the links would have the same names.
			div {
				AppDownloadCard.downloadButton(
					"Download",
					url: arguments.download,
					accessibilityAppTitle: arguments.title,
					size: .small
				)

				if let source = arguments.source {
					Link(destination: .url(source)) {
						"Source Code"
						VisuallyHidden(" of \(arguments.title)")
					}
					.buttonStyle(.secondary, size: .small)
				}

				// Like a trial, the note that the download started takes the place of the requirement.
				AppDownloadCard.downloadStatus(appTitle: arguments.title, requirement: arguments.requirement, isZip: isZip)
			}
			.style(Styles.actions)

			// The steps of a trial (``AppDownloadCard``), as the visitor now needs them.
			if isZip {
				AppDownloadCard.installSteps(appTitle: arguments.title)
					.style(Styles.installSteps)
			}
		}
		.style(Styles.text)
	}

	typealias Parts = AppDownloadCard.Parts
	typealias States = AppDownloadCard.States

	enum Styles: String, ElementStyleSet {
		case root
		case icon
		case text
		case title
		case actions
		case installSteps

		var style: Style {
			switch self {
			case .root:
				// The icon is next to the title, and the text is below the title. On phones, the text is also below the icon, so it has the whole width.
				Style()
					.grid(columns: .auto, .fraction(1))
					.gap(row: .rootEm(1), column: .rootEm(1))
					.alignItems(.center)
					.proseCard()
					// Cards that follow each other are as far apart as the cards of a grid (``LengthPercentage/cardSpacing``), not as blocks of prose, so they read as one list. Both margins are smaller, as they collapse to the larger one.
					.directlyBefore(Self.root.selector) {
						$0.margin(.bottom, .length(.cardSpacing))
					}
					.directlyAfter(Self.root.selector) {
						$0.margin(.top, .length(.cardSpacing))
					}
					// Less padding on phones, so the text has more of the narrow width.
					.below(.smallTablet) {
						$0.padding(.rootEm(1.25))
					}
					.from(.smallTablet) {
						$0
							.gap(row: .rootEm(0.5), column: .rootEm(1.5))
							.alignItems(.start)
					}
			case .icon:
				// The icon is smaller on phones, where it is about as high as the title. In pixels, so it does not grow with larger text, which needs the room more than the icon.
				Style()
					.frame(size: .pixels(56))
					.from(.smallTablet) {
						$0
							.frame(size: .pixels(72))
							.gridRowSpan(2)
					}
			case .text:
				// The paragraphs are closer than in prose, so they read as one text, which is closer to the title than to the buttons.
				Style()
					.frame(minWidth: .zero)
					.children("p") {
						$0.margin(vertical: .em(0.5), horizontal: .zero)
					}
					.trimmingChildMargins()
					.below(.smallTablet) {
						$0.gridColumnSpan(2)
					}
			case .title:
				// Like the title of an app card. The margin of a heading in prose is reset.
				AppCard.Styles.title.style.margin(.zero)
			case .actions:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.75))
					.flexWrap()
					.margin(.top, .rootEm(1.5))
			case .installSteps:
				// Like the steps of a trial (``AppDownloadCard``), below the buttons. The margins of the lists of prose are reset.
				AppDownloadCard.Styles.installList
					.margin(top: .rootEm(1), horizontal: .zero, bottom: .zero)
			}
		}
	}
}
