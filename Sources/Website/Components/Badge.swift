import Elementary
import protocol Markdown.BlockMarkup
import struct Markdown.Paragraph
import struct Markdown.Text
import SiteKit

/**
A small colored label, like “Paid” or “macOS”.
*/
struct Badge: HTML {
	/**
	The color of the badge.
	*/
	enum Kind: String, StyleSet {
		case standard
		case new
		case platform
		case archived
		// The kinds of the entries of a changelog, like in `@Changelog`.
		case added
		case changed
		case fixed
		case removed

		var style: Style {
			switch self {
			case .standard:
				// Translucent, like in dark mode, so on a card it takes the color of the card, also the accent of the card under the pointer. In dark mode, a light gray is brighter than the colors of the other badges, so it is a weaker tint, and a colored badge next to it, like “New”, leads, like in light mode.
				Self.fill(.black.opacity(0.07), dark: .gray, darkOpacity: 0.13)
			case .new:
				// Translucent, like the gray badge next to it on a card, so it takes the accent of the card under the pointer too.
				Self.fill(.teal(300).opacity(0.28), dark: .teal)
			case .platform:
				Self.fill(.sky(100).opacity(0.9), dark: .sky)
			case .archived:
				Self.fill(.orange(300).opacity(0.28), dark: .orange)
			case .added:
				Self.fill(.emerald(100), dark: .emerald)
			case .changed:
				Self.fill(.indigo(100), dark: .indigo)
			case .fixed:
				Self.fill(.amber(100), dark: .amber)
			case .removed:
				Self.fill(.red(100), dark: .red)
			}
		}

		/**
		A light fill with dark text, and in dark mode a dark tint of the palette (the opacity of a light shade) with light text, so the badge does not outshine the card it is on. The text in dark mode is the lightest shade, so it is easy to read on the tint.
		*/
		private static func fill(_ light: Color, dark palette: Palette, darkOpacity: Double = 0.2) -> Style {
			Style()
				.background(light, dark: palette.color(200).opacity(darkOpacity))
				.color(.black.opacity(0.7), dark: palette.color(100))
		}
	}

	let title: String
	let kind: Kind

	init(_ title: String, kind: Kind = .standard) {
		self.title = title
		self.kind = kind
	}

	var body: some HTML {
		span {
			title
		}
		.style(Styles.root, kind)
	}

	/**
	The font size of the badges inside, which a parent can set, like for a larger badge.
	*/
	static let fontSize = StyleVariable<LengthPercentage>("badge-font-size")

	enum Styles: String, StyleSet {
		case root

		var style: Style {
			// A block container, so the text box can be trimmed.
			Style()
				.display(.inlineBlock)
				.padding(.horizontal, .rootEm(0.375))
				.cornerRadius(.capsule)
				.font(size: Badge.fontSize.value(default: .rootEm(0.6875)))
				.bold()
				// Its own line height, which the padding of the trimmed text comes from, so a badge has the same height in a card, a list, and a sentence.
				.lineHeight(1.5)
				.trimmedText()
		}
	}
}

/**
A kind of a badge in content, like `kind: "new"` of `@BadgePreview`.
*/
extension Badge.Kind: ContentEnum {}

/**
The arguments of `@BadgePreview(title: "New", kind: "new")`.
*/
@Frontmatter
struct BadgePreviewArguments {
	@PlainText var title: String

	/**
	The color of the badge. Without it, the badge is gray.
	*/
	var kind: Badge.Kind?
}

/**
A real badge of the site after the code that makes it, like `Badge("New", kind: .new)` in the post about the Swift code of the site, so the reader sees what the code makes, like the preview of a SwiftUI view. It has no content.
*/
extension BadgePreviewArguments: BlockDirectiveDefinition {
	typealias Arguments = Self
	static let name = BlockDirectiveName.badgePreview.rawValue
	static let content = MarkdownDocument.Options.BlockDirectiveRenderer.Content.empty

	static func render(arguments: Self, content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) -> HTMLFragment {
		p {
			"It renders as "
			Badge(arguments.title, kind: arguments.kind ?? .standard)
		}
		.style(BadgePreviewStyles.root)
		.renderFragment()
	}

	static func plainBlocks(arguments: Self, content: [any BlockMarkup]) -> [any BlockMarkup] {
		[Paragraph(Markdown.Text("It renders as the badge “\(arguments.title)”."))]
	}
}

/**
The styles of `@BadgePreview`.
*/
private enum BadgePreviewStyles: String, StyleSet {
	case root

	var style: Style {
		// A quiet label in the small gray text of a side note, and the badge larger than in a card, so it is large enough to see its color and its corners.
		Style()
			.hstack(alignment: .center, spacing: .rootEm(0.75))
			.font(.footnote)
			.color(.secondaryText)
			.setting(Badge.fontSize, to: .rootEm(0.875))
	}
}
