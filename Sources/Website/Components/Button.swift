import Elementary
import SiteKit

/**
The tags that support the site's button appearance, without making that modifier available on unrelated elements.
*/
protocol ButtonStyleTag: HTMLTagDefinition, HTMLTrait.Attributes.Global {}

extension HTMLTag.a: ButtonStyleTag {}
extension HTMLTag.button: ButtonStyleTag {}

extension HTML where Tag: ButtonStyleTag {
	/**
	Makes a link or button look like a button, with white text on a fill. It sets no margins, so the parent places it. A button, like the submit button of a form, uses the same appearance as a link.

	```swift
	Link(destination: .path(.randomApp)) {
		Label("Another Random App", icon: .shuffle)
	}
	.buttonStyle(.secondary, size: .small)
	```
	*/
	func buttonStyle(_ fill: ButtonStyles.Fill = .primary, size: ButtonStyles.Size = .regular) -> _AttributedContent<Self> {
		style(ButtonStyles.root, fill.style, size.style)
	}
}

extension ButtonStyles {
	enum Fill: CaseIterable {
		/**
		The brand blue, for the main action, like downloading an app.
		*/
		case primary

		/**
		A light tint of the brand blue with blue text, for an action next to the main one, like a free trial.
		*/
		case secondary

		/**
		Near black, for a neutral action, like going back to the home page.
		*/
		case dark

		/**
		The blue to pink gradient of the site.
		*/
		case gradient

		fileprivate var style: ButtonStyles {
			switch self {
			case .primary:
				.primary
			case .secondary:
				.secondary
			case .dark:
				.dark
			case .gradient:
				.gradient
			}
		}
	}

	enum Size: CaseIterable {
		/**
		For a bar, like the header.
		*/
		case small

		case regular

		/**
		Like the App Store badge, for download links.
		*/
		case large

		fileprivate var style: ButtonStyles {
			switch self {
			case .small:
				.small
			case .regular:
				.regular
			case .large:
				.large
			}
		}
	}
}

/**
The styles of a link with ``Elementary/HTML/buttonStyle(_:size:)``. They are one style set, so a fill or size always wins over the base. They set no margins, so the parent places the button.
*/
enum ButtonStyles: String, StyleSet {
	case root
	case primary
	case secondary
	case dark
	case gradient
	case small
	case regular
	case large

	/**
	The accent of the page, with the lightness limited, so the white text of a primary button is readable.
	*/
	private static let primaryFill = Color.accent(fallback: .primary(700), maximumLightness: 0.55)

	var style: Style {
		switch self {
		case .root:
			Style()
				.hstack(
					alignment: .center,
					justification: .center,
					spacing: .rootEm(0.5),
					isInline: true
				)
				.cornerRadius(.capsule)
				.textAlign(.center)
				// On one line, unless it is wider than its container, like on a phone with large text, where even a long word breaks.
				.textWrap(.balance)
				.overflowWrap(.breakWord)
				.textSelection(.disabled)
				.color(.white)
				// Also in prose, where links are underlined.
				.noUnderline()
				.transition(.backgroundColor, .shadow, .filter, timing: .stateChange)
				// A little darker while it is pressed, like the App Store badge next to it, in every fill.
				.active {
					$0.filter(.brightness(0.92))
				}
				// Thicker lines than the icons next to regular text, as the text of every button is semibold or bold, like SF Symbols follow the weight of their text.
				.nested(Icon.selector) {
					$0.strokeWidth(2.5)
				}
		case .primary:
			// The accent of the page, like the color of the icon on an app page. It is dark enough for the white text. A soft light at the top, a thin light edge, and a small shadow in the accent give it some depth, like the glass of the cards.
			Style()
				.background(Self.primaryFill)
				.backgroundImage(.linearGradient(.toBottom, .white.opacity(0.16), .transparent))
				.shadow(
					BoxShadow(
						y: .pixels(6),
						blur: .pixels(16),
						spread: .pixels(-6),
						color: Self.primaryFill.opacity(0.6)
					),
					BoxShadow(y: .pixels(1), color: .white.opacity(0.25), isInset: true),
					// A thin edge, like the edge of the App Store and Setapp badges next to it.
					.edge(.white.opacity(0.12))
				)
				.hoverOrFocusVisible {
					$0.background(Self.primaryFill.lighter(0.06))
				}
		case .secondary:
			// A light tint of the accent of the page, with the depth of the primary button, but softer. In dark mode, the fill and the edge have the accent at the lightness of the selection (``Color/darkModeHighlightAccent``), so the button has a colored rim like in light mode, and a dark accent, like the purple of Short Run, still shows.
			Style()
				.background(Color.currentSectionFill)
				.backgroundImage(.linearGradient(.toBottom, .lightDark(.white.opacity(0.5), .white.opacity(0.06)), .transparent))
				.shadow(
					BoxShadow(
						y: .pixels(4),
						blur: .pixels(12),
						spread: .pixels(-6),
						color: Color.pageAccent.opacity(0.3)
					),
					BoxShadow(y: .pixels(1), color: .lightDark(.white.opacity(0.8), .white.opacity(0.1)), isInset: true),
					.edge(.lightDark(Color.pageAccent.opacity(0.15), Color.darkModeHighlightAccent.opacity(0.3)))
				)
				.color(.accentText)
				.hoverOrFocusVisible {
					$0.background(.lightDark(Color.pageAccent.opacity(0.24), Color.darkModeHighlightAccent.opacity(0.24)))
				}
		case .dark:
			Style()
				.background(.gray(900), dark: .gray(700))
				.shadow(.large)
				// Lighter in both modes, so the hover goes the same way.
				.hoverOrFocusVisible {
					$0.background(.gray(800), dark: .gray(600))
				}
		case .gradient:
			Style()
				.backgroundImage(.strongBrandGradient)
				.shadow(BoxShadow(y: .pixels(1), blur: .pixels(2), color: .black.opacity(0.05)))
				.hoverOrFocusVisible {
					$0
						.backgroundImage(.strongBrandGradientHover)
						.shadow(.medium)
				}
		case .small:
			Style()
				.padding(vertical: .rootEm(0.5), horizontal: .rootEm(1.25))
				.textStyle(.caption, weight: .semibold)
		case .regular:
			// A size of its own, like the other sizes, so a button in larger text, like the trial card of an app page, is as large as the other buttons.
			Style()
				.padding(vertical: .rootEm(0.625), horizontal: .rootEm(1.25))
				.font(.regular, weight: .semibold)
				.lineHeight(1.375)
		case .large:
			Style()
				.frame(width: .pixels(180), height: .pixels(60))
				// The corners of the App Store badge next to it (10 px, Apple’s file), and of the Setapp badge, which is our own file.
				.cornerRadius(.pixels(10))
				.font(.extraLarge, weight: .bold)
				// All the transitions of the button, as this list replaces the one of the root.
				.transition(.backgroundColor, .shadow, timing: .stateChange)
				.pressEffect()
		}
	}
}
