import Elementary
import struct Markdown.Link
import struct Markdown.Paragraph
import SiteKit

/**
The arguments of `@Bundle(apps: "/default-browser /supercharge", link: "https://example.com/bundle") { … }`.
*/
@Frontmatter
struct BundleArguments {
	/**
	The pages of the apps of a bundle, like `/default-browser /supercharge`, with a space between them, as the arguments of a directive are strings, not lists. A part that is not a path is a content error.
	*/
	struct AppPaths: Decodable, Sendable {
		let paths: [RoutePath]

		init(from decoder: any Decoder) throws {
			let container = try decoder.singleValueContainer()
			let text = try container.decode(String.self)

			self.paths = try text.split(separator: " ").map { part in
				guard let path = try? RoutePath(validating: String(part)) else {
					throw DecodingError.dataCorruptedError(in: container, debugDescription: "An app of a bundle is a path, like `/supercharge`, with a space between the apps, but found “\(part)”.")
				}

				return path
			}
		}
	}

	/**
	The pages of the apps of the bundle, like `/supercharge`, whose icons the card shows, in their order. The text of the card links to them, which checks the paths.
	*/
	var apps: AppPaths

	/**
	The page that sells the bundle.
	*/
	var link: LinkDestination

	func validate(into problems: inout FrontmatterProblems<Self>) {
		if !link.isOtherSite {
			problems.add("A bundle link must be an absolute URL.", at: .link)
		}

		if apps.paths.count < 2 {
			problems.add("A bundle has 2 or more apps.", at: .apps)
		}

		problems.addRepeatedItems(of: apps.paths, at: .apps)
	}
}

/**
A bundle of apps that a visitor can buy at once, like the Power User Bundle of the discounts page: `@Bundle(apps: "/default-browser /shortcutie /supercharge", link: "https://sindresorhus.gumroad.com/l/power-user") { Default Browser, Shortcutie, and Supercharge together for 30% off. }`. A card with the icons of the apps in the fan of the category pages (``IconArc``), the text, and a “Get the Bundle” button, so the offer is not a link in a sentence. It has no price, as the store shows it.
*/
extension BundleArguments {
	/**
	The renderer of `@Bundle`.

	- Parameter iconCopies: The JPEG XL copies of the icons of the apps, by the path of the icon (``App/iconJPEGXLCopies(project:)``). Without them, like in the gallery, the icons are only PNG.
	*/
	static func renderer(iconCopies: [RoutePath: JPEGXLCopy] = [:]) -> MarkdownDocument.Options.BlockDirectiveRenderer {
		.init(render: { (arguments: Self, content: HTMLFragment) in
			arguments.render(content: content, iconCopies: iconCopies)
		}, plain: { arguments, content in
			// The text and a link to the bundle.
			content + [Paragraph(Markdown.Link(destination: arguments.link, text: "Get the Bundle"))]
		})
	}

	private func render(content: HTMLFragment, iconCopies: [RoutePath: JPEGXLCopy]) -> HTMLFragment {
		section {
			// Screen readers skip the icons, as the text names the apps.
			div {
				for (index, app) in apps.paths.enumerated() {
					AppIcon(decorative: App.IconImage(path: app.appending("icon.png"), iconCopies: iconCopies), size: 128)
						.style(BundleCardStyles.icon)
						.style(IconArc(index: index, count: apps.paths.count).apply)
				}
			}
			.accessibilityHidden()
			.style(BundleCardStyles.icons)

			div {
				content
			}
			.style(BundleCardStyles.text)

			Link("Get the Bundle", destination: link)
				.buttonStyle()
		}
		.style(BundleCardStyles.root)
		.renderFragment()
	}
}

/**
The styles of `@Bundle` cards.
*/
enum BundleCardStyles: String, StyleSet {
	case root
	case icons
	case icon
	case text

	var style: Style {
		switch self {
		case .root:
			// The icons, the text, and the button in a row from small tablets, and below each other on phones.
			Style()
				.vstack(alignment: .start, spacing: .rootEm(1.25))
				.proseCard()
				.from(.smallTablet) {
					$0
						.flexDirection(.row)
						.alignItems(.center)
						.gap(.rootEm(1.75))
				}
		case .icons:
			// The space below has room for the lower icons at the ends of the fan, like at the top of a category page.
			Style()
				.display(.flex)
				.alignItems(.start)
				.flexShrink(0)
				.padding(.bottom, .pixels(4))
		case .icon:
			// Slightly overlapped, like the icons at the top of a category page. In pixels, like the icons of lists on iOS, so they do not grow with larger text.
			Style()
				.frame(size: .pixels(64))
				.margin(.leading, .pixels(-10))
				.firstChild {
					$0.margin(.leading, .zero)
				}
		case .text:
			// The text takes the room between the icons and the button. The margins of the paragraphs of prose are reset.
			Style()
				.flex(1)
				.frame(minWidth: .zero)
				.trimmingChildMargins()
		}
	}
}
