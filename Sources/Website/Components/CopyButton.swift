import Elementary
import SiteKit

/**
A button that copies a text, like an email address or a link, and shows a checkmark instead of its title for a moment. It is hidden until its script finds that the browser can copy.

The text is the `text` attribute of the element, which the script reads on click, so another script can change it.
*/
struct CopyButton: ScriptedElement {
	static let script = ElementScript()

	enum Look {
		/**
		A small secondary button, which shows a checkmark instead of its title for a moment after copying.
		*/
		case standard

		/**
		A small gray chip, for a button in a box with other chips, like the steps to attach a crash report. After copying, it is like the standard button.
		*/
		case chip

		/**
		A small square button with a copy icon, on the dark bar of a code block, which shows a checkmark instead of the icon for a moment after copying. The title is only its name for screen readers.
		*/
		case icon

		/**
		A small square gray button with a copy icon at the end of the first line of an item of a list of commands, like the URL scheme of an app (``ProseStyles/commandListStyle``). It shows at all times, as a button that only shows under the pointer does not help on a phone. The title is only its name for screen readers.
		*/
		case commandIcon

		/**
		The raised gray button of the 1999 page.
		*/
		case retro
	}

	let title: String
	let text: String
	var look = Look.standard

	var rootAttributes: [HTMLAttribute<ElementTag<Self>>] {
		[.hidden, .custom(name: "text", value: text)]
	}

	var content: some HTML {
		switch look {
		case .standard:
			titleButton
				.buttonStyle(.secondary, size: .small)
		case .chip:
			titleButton
				.style {
					$0.chip()
				}
		case .icon:
			iconButton
				.style(Styles.iconButton)
		case .commandIcon:
			iconButton
				.style(Styles.commandIconButton)
		case .retro:
			button(.type(.button)) {
				title
			}
			.style(GeoCitiesPage.Styles.retroButton)
		}
	}

	private var iconButton: some HTML<HTMLTag.button> {
		// The icon and the checkmark share one grid cell.
		button(.type(.button)) {
			span {
				Icon.copy.size(.rootEm(0.875))
			}
			.style(Styles.icon)

			span {
				Icon.check.size(.rootEm(0.875), strokeWidth: 2.75)
			}
			.style(Styles.iconCheckmark)
		}
		.accessibilityLabel(title)
	}

	private var titleButton: some HTML<HTMLTag.button> {
		// The title and the checkmark share one grid cell, so the button keeps its width when it shows the checkmark.
		button(.type(.button)) {
			span {
				span {
					title
				}
				.style(Styles.label)

				// A thicker line than other icons, so the checkmark is easy to see in the small button, with each look of it.
				span {
					Icon.check.size(.rootEm(1.125), strokeWidth: 2.5)
				}
				.style(Styles.checkmark)
			}
			.style(Styles.labels)
		}
	}

	enum States: String, ElementStateSet {
		case copied
	}

	enum Styles: String, ElementStyleSet {
		case root
		case labels
		case label
		case checkmark
		case iconButton
		case commandIconButton
		case icon
		case iconCheckmark

		var style: Style {
			switch self {
			case .root:
				// The element only adds the behavior, so the button is laid out as if it were not there.
				Style().display(.contents)
			case .labels:
				Style().display(.grid)
			case .label:
				// The title fades out, and the checkmark grows in, centered in the space of the title.
				Style().copyLabel(hiddenWhen: States.copied)
			case .checkmark:
				Style().copiedCheckmark(when: States.copied)
			case .iconButton:
				// After copying, the icon fades out, and a green checkmark grows in.
				Style()
					.display(.grid)
					.frame(size: .rootEm(1.75))
					.cornerRadius(CodeBlock.Styles.barRadius)
					.color(.gray(300))
					.background(.white.opacity(0.08))
					.shadow(.edge(.white.opacity(0.1)))
					.hoverFill(.white.opacity(0.16), color: .white)
					.minimumTapArea()
			case .commandIconButton:
				// In the gray of the code before it. In the space at the end of the item that the list keeps for it, at the top, so it is on the line of the command, also when the command wraps.
				Style()
					.display(.grid)
					.frame(size: .rootEm(1.75))
					.cornerRadius(CodeBlock.Styles.barRadius)
					.color(.secondaryText)
					.background(.lightDark(.black.opacity(0.04), .white.opacity(0.08)))
					.hoverFill(.cardHover, color: .primaryText)
					.minimumTapArea()
					.position(.absolute)
					.top(.zero)
					.trailing(.zero)
					// The tap area makes the button relative on touch screens, which would put it in the line.
					.media(.coarsePointer) {
						$0.position(.absolute)
					}
					// The green of the checkmark of the dark bar of a code block is too light on white.
					.nested(Styles.iconCheckmark.selector) {
						$0.color(.lightDark(.emerald(600), .emerald(400)))
					}
			case .icon:
				Style()
					.hstack(alignment: .center, justification: .center)
					.copyLabel(hiddenWhen: States.copied)
			case .iconCheckmark:
				// Lighter than the checkmark of the standard look, for the dark bar.
				Style()
					.color(.emerald(400))
					.copiedCheckmark(when: States.copied)
			}
		}
	}
}
