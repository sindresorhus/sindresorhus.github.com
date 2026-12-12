import Foundation
import Elementary
import SiteKit

/**
A menu of links behind a “…” button. It is a native `<select>`, so it works with the keyboard and on touch devices, and looks native. Its script opens the chosen link, or shows an explicitly marked popover option, like the QR code of an app.

Search engines do not follow the options, so a page also links the pages somewhere else, like ``AppFooterLinks``.

Limitation: in Chrome and Firefox on Windows and Linux, the arrow keys change the value of a closed `<select>`, so the first arrow key press opens the first option. Keyboard users can open the menu with Space or Alt+Down first.

The links are in sections separated by a rule, or in titled groups, which become option groups.

A menu can also share a page, with a “Share…” option at the end. It is hidden until the script finds that the browser can share, so it is not there in browsers that cannot, like Firefox on desktop.
*/
struct OverflowMenu: ScriptedElement {
	static let script = ElementScript()

	enum Variant: Equatable {
		/**
		Next to a row of links.
		*/
		case inline

		/**
		Next to a page title.
		*/
		case title

		/**
		A chip at the end of a row of chips, like the section links of an app page.
		*/
		case chip

		/**
		A chip with a title and a down arrow, like “Choose an app…”, for a menu that picks one of many pages, like the FAQ of an app.
		*/
		case picker(title: String)
	}

	/**
	The links of a menu: sections separated by a rule, or titled groups.
	*/
	private enum Links {
		case sections([[Item]])
		case groups([LinkGroup])
	}

	/**
	A menu action distinguishes navigation from opening a named popover.
	*/
	enum Item: HTML {
		case link(LabeledLink)
		case popover(title: String, id: ElementID)

		/**
		Serializes explicit popover intent while leaving navigation destinations unchanged.
		*/
		var body: some HTML<HTMLTag.option> {
			let (title, destination, isPopover) = switch self {
			case .link(let link):
				(link.title, link.destination.description, false)
			case .popover(let title, let id):
				(title, "#\(id)", true)
			}

			return Elementary.option(.value(destination)) {
				title
			}
			.attributes(.hook(Hooks.popover), when: isPopover)
		}
	}

	let label: String
	private let links: Links
	private var variant = Variant.inline

	/**
	The page that the “Share…” option shares, and the ID of the popover that shows instead when the browser refuses to share from the menu, like Safari on the Mac.
	*/
	private var sharing: (page: SharedPage, popoverID: ElementID)?

	init(label: String, links: [LabeledLink]...) {
		self.label = label
		// An empty section would add a separator without links.
		self.links = .sections(links.filter { !$0.isEmpty }.map { $0.map(Item.link) })
	}

	/**
	Creates explicit action sections, including non-navigation popovers.
	*/
	init(label: String, items: [Item]...) {
		self.label = label
		self.links = .sections(items.filter { !$0.isEmpty })
	}

	init(label: String, links: [LabeledLink], variant: Variant) {
		self.init(label: label, links: links)
		self.variant = variant
	}

	init(label: String, groups: [LinkGroup], variant: Variant) {
		self.label = label
		self.links = .groups(groups)
		self.variant = variant
	}

	/**
	The menu of an app page: the pages about the app, the guides about it at the end of the page, a random app, and then the ways to pass the app on, the QR code and sharing. The random app is in its own group, as it is not about this app. An archived app is no longer available, so it is not passed on.

	- Parameter hasGuides: Whether the page has guides about the app (``AppFooterLinks/guides``), so the menu links to them.
	*/
	static func appPage(_ app: App, hasGuides: Bool, variant: Variant = .inline) -> Self {
		let guides: [LabeledLink] = hasGuides ? [LabeledLink(App.Section.guides.title, destination: .section(.guides))] : []
		let passingOn: [Item] = app.sharedPage == nil ? [] : [.popover(title: "Show QR Code", id: AppHero.qrCodeID)]

		// “Share…” comes after the QR code, as the menu adds it at the end.
		var menu = Self(
			label: "More about \(app.title)",
			items: (app.pageOverflowLinks + guides).map(Item.link),
			[.link(LabeledLink("Random App", path: .randomApp))],
			passingOn
		)
		menu.variant = variant
		menu.sharing = app.sharedPage.map { ($0, AppHero.sharePopoverID) }
		return menu
	}

	var rootAttributes: [HTMLAttribute<ElementTag<Self>>] {
		sharing?.page.attributes() ?? []
	}

	var content: some HTML {
		div {
			select {
				// Selected, so choosing any link changes the value. An option without text must have a label (HTML spec), and a short one, as screen readers read it after the label of the menu. A picker has its title, which is on the screen.
				option(
					.value(""),
					.label(pickerTitle ?? "More"),
					.disabled,
					.selected
				) {
					""
				}

				switch links {
				case .sections(let sections):
					for (index, section) in sections.enumerated() {
						if index > 0 {
							hr()
						}

						for item in section {
							item
						}
					}
				case .groups(let groups):
					for group in groups {
						optgroup(.label(group.title)) {
							for link in group.links {
								Item.link(link)
							}
						}
					}
				}

				// Disabled too, as Safari on iOS shows hidden options. Its value is the popover that shows when the browser refuses to share from the menu. The script reads the shared page from the attributes of the element.
				if let sharing {
					option(
						.value("#\(sharing.popoverID)"),
						.hidden,
						.disabled,
						.part(Parts.share),
						.hook(Hooks.popover)
					) {
						"Share…"
					}
				}
			}
			.accessibilityLabel(label)
			.style(Styles.select)

			if let pickerTitle {
				// Screen readers read the title as the selected option of the select, so not twice.
				span {
					pickerTitle
				}
				.accessibilityHidden()

				// The arrow of a native menu, which the chevron of the site gives when it points down.
				span {
					Icon.chevronRight.size(.rootEm(0.875))
				}
				.style {
					$0
						.display(.flex)
						.rotationEffect(.degrees(90))
				}
			} else {
				// The dots without a circle, as a circle in a chip looks doubled, and the round fill of the button under the pointer would draw a circle around a circle.
				Icon.ellipsis.size(variant == .chip ? .rootEm(1.125) : .rootEm(1.25))
			}
		}
		.style(Styles.container)
		.style(Styles.title, when: variant == .title)
		.style(variant == .chip || pickerTitle != nil ? Styles.chip : Styles.dots)
		.style(Styles.roundChip, when: variant == .chip)
	}

	/**
	The title of a picker (``Variant/picker(title:)``), or `nil` for the other variants.
	*/
	private var pickerTitle: String? {
		guard case .picker(let title) = variant else {
			return nil
		}

		return title
	}

	/**
	The color of the “…” icon, which a parent can set, like to match the links next to it.
	*/
	static let color = StyleVariable<Color>("overflow-menu-color")

	/**
	The explicit non-navigation action that the script opens as a popover.
	*/
	enum Hooks: String, ScriptDataAttributeSet {
		case popover = "menu-popover"
	}

	enum Parts: String, ElementPartSet {
		case share
	}

	enum Styles: String, ElementStyleSet {
		case root
		case container
		case title
		case chip

		/**
		The “…” alone as a chip (``chip``), round, like the round icon buttons of the header.
		*/
		case roundChip

		/**
		The “…” without a chip, next to a row of links or a title.
		*/
		case dots

		/**
		The invisible `<select>` over the icon, so the native menu opens on click.
		*/
		case select

		var style: Style {
			switch self {
			case .root:
				// The element only adds the behavior, so the menu is laid out as if it were not there.
				Style().display(.contents)
			case .container:
				Style()
					.position(.relative)
					.hstack(alignment: .center)
					.padding(.top, .pixels(2))
					.cornerRadius(.capsule)
					.nested(Icon.selector) {
						$0
							.allowsHitTesting(false)
							.color(OverflowMenu.color.value(default: .link))
					}
					// The select is invisible, so its container shows keyboard focus with a fill. Chrome also shows the focus of a clicked `<select>` as `:focus-visible`.
					.descendantFocusVisible {
						$0.background(.cardHover)
					}
					// A larger target for fingers, without moving the layout.
					.media(.coarsePointer) {
						$0
							.padding(.rootEm(0.75))
							.margin(.rootEm(-0.75))
					}
			case .title:
				Style()
					// The menu would otherwise get the large font of the title.
					.nested(Self.select.selector) {
						$0.font(size: .rootEm(1.25))
					}
					.nested(Icon.selector) {
						$0
							.frame(size: .rootEm(1.75))
							.color(.secondary(600), dark: .secondary(400))
							.from(.smallTablet) {
								$0.frame(size: .rootEm(1.25))
							}
					}
			case .chip:
				// The whole chip opens the menu, as the select covers it. The chip is a large enough target for fingers, so it does not get the negative margin of the root, which would make it overlap the chip before it.
				Style()
					.chip(hasIcon: true)
					.margin(.zero)
					.setting(OverflowMenu.color, to: .currentColor)
			case .roundChip:
				// As wide as it is high, which is the height of a chip with text.
				Style()
					.padding(.horizontal, .zero)
					.frame(size: .length(LengthPercentage.lineHeight(1) + .rootEm(0.75)))
					.justifyContent(.center)
			case .dots:
				// A round fill under the pointer, like the links next to it in the bar of an app page. A ring of the same fill makes the circle larger than the icon without moving the layout. The ring is always there, so only its color fades.
				Style()
					.hoverFill(.card, color: .primaryText)
					.shadow(BoxShadow(y: .zero, spread: .rootEm(0.375), color: .transparent))
					.transition(.shadow, timing: .stateChange)
					.hover {
						$0.shadow(BoxShadow(y: .zero, spread: .rootEm(0.375), color: .card))
					}
			case .select:
				Style()
					.position(.absolute)
					.inset(.zero)
					.frame(size: .percent(100))
					.padding(.zero)
					.opacity(0)
					.cursor(.pointer)
					.fontFamily(.systemUI)
					.fontWeight(.regular)
					// At least 16 px on touch screens, as Safari on iPhone zooms in on a form control with smaller text when it gets focus. The select is invisible, so only the menu changes.
					.media(.coarsePointer) {
						$0.font(size: .max(.rootEm(1), .percent(100)))
					}
					// Chrome and Firefox on Windows and Linux draw the menu with the colors of the select. The base styles make it transparent and give it the color of the text around it, so in dark mode, the options were light text on white.
					.color("FieldText")
					.background("Field")
			}
		}
	}
}
