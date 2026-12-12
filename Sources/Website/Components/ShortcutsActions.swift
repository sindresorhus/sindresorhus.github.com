import Elementary
import SiteKit

/**
The actions of an app in the Shortcuts app, like `` @ShortcutsActions { - Get calendar event from `Input` } ``, as they look in the Shortcuts app: each item is a box with the icon of the app and the sentence of the action, and each code span is a field of the action, like the blue “Input”. So a buyer sees what the app can automate before the purchase, in the words that the Shortcuts app shows later. Write the sentence of the action in the app, with the default value or the name of each field. The boxes are in two columns where they fit. On an app page, the icon is the icon of the app (``MarkdownDocument/Options/appPage(_:project:frontmatter:sharedQuestions:shortcuts:appIconCopies:)``), and on other pages, like the gallery, the placeholder icon.

Limitation: the items cannot have nested lists, as each list item gets the icon.
*/
enum ShortcutsActionsStyles: String, StyleSet {
	case root
	case icon

	/**
	The renderer of `@ShortcutsActions` with the icon of the app.
	*/
	static func renderer(icon: App.IconImage) -> MarkdownDocument.Options.BlockDirectiveRenderer {
		.init(content: .unorderedList) { (content: HTMLFragment) in
			let iconHTML = AppIcon(decorative: icon, size: 48)
				.style(Self.icon)
				.renderFragment()
				.rawValue

			let html = content.rawValue.replacing(listItemStartTag) { match in
				String(match.output) + iconHTML
			}

			return HTMLFragment(rawValue: html).listDirective(style: Self.root)
		}
	}

	var style: Style {
		switch self {
		case .root:
			Style()
				.proseBlockMargin()
				.widerThanProse()
				.children("ul") {
					$0
						.plainList()
						.grid(minimumColumnWidth: .rootEm(17))
						.gap(.rootEm(0.75))
						.children("li") {
							// The icon is beside the sentence, not a flex item, so the words and the fields of the sentence wrap like text.
							$0
								.position(.relative)
								.cardSurface(isInteractive: false)
								.cornerRadius(.boxRadius)
								.padding(top: .rootEm(0.875), horizontal: .rootEm(1), bottom: .rootEm(0.875))
								.padding(.leading, .rootEm(3.375))
								.color(.primaryText)
								// The fields of the Shortcuts app: the text of the action in the blue of links, on a faint tint of it, not the font of code.
								.descendants("code") {
									$0
										.inheritsFont()
										.padding(vertical: .em(0.1), horizontal: .em(0.35))
										.cornerRadius(.rootEm(0.375))
										.background(Color.link.opacity(0.12))
										.color(.link)
										.textWrap(.nowrap)
								}
						}
				}
		case .icon:
			// In the middle of the first line, like the icons of the actions in the Shortcuts app, also when the fields of the line make it taller than the icon. Without the space of an image in prose, which would push it below the line.
			Style()
				.position(.absolute)
				.top(.length(.rootEm(0.875) + (.lineHeight(1) - .rootEm(1.5)) * 0.5))
				.leading(.rootEm(1))
				.frame(size: .rootEm(1.5))
				.margin(.zero)
				.descendants("img") {
					$0.margin(.zero)
				}
		}
	}
}

/**
The start tag of a list item, like `<li>`. Not a literal in the function, as Swift parses a regex literal each time the code runs.
*/
nonisolated(unsafe) private let listItemStartTag = /<li\b[^>]*>/
