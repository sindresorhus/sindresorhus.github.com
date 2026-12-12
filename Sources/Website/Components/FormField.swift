import Elementary
import SiteKit

/**
The tags that a form field can label and describe directly.
*/
protocol FormFieldControlTag: HTMLTagDefinition, HTMLTrait.Attributes.Global {}

extension HTMLTag.input: FormFieldControlTag {}
extension HTMLTag.textarea: FormFieldControlTag {}
extension HTMLTag.select: FormFieldControlTag {}

/**
A labeled input or text area, with an optional hint next to the label. The field owns the control's base style, ID and descriptions. When the control is invalid after the visitor used it (`:user-invalid`), the field shows the error message, without JavaScript.

```swift
FormField(label: "Email", controlID: ElementID("email"), hint: "Only used for replying to you", errorMessage: "Enter a valid email address.") {
	input(.type(.email), .required)
}
```
*/
struct FormField<Control: HTML, Accessory: HTML>: HTML where Control.Tag: FormFieldControlTag {
	let label: String
	let controlID: ElementID
	let hint: String?
	let errorMessage: String?
	let additionalDescriptionIDs: [ElementID]
	let control: Control
	let accessory: Accessory

	/**
	Creates a field with a single root control and separate content next to it, like suggestions or a live warning.
	*/
	init(label: String, controlID: ElementID, hint: String? = nil, errorMessage: String? = nil, additionalDescriptionIDs: [ElementID] = [], @ContentBuilder control: () -> Control, @ContentBuilder accessory: () -> Accessory) {
		self.label = label
		self.controlID = controlID
		self.hint = hint
		self.errorMessage = errorMessage
		self.additionalDescriptionIDs = additionalDescriptionIDs
		self.control = control()
		self.accessory = accessory()
	}

	/**
	The ID of the hint, for the `aria-describedby` of the control.
	*/
	private var hintID: ElementID {
		ElementID("\(controlID)-hint")
	}

	/**
	The ID of the error message, for the `aria-describedby` of the control, so screen readers say what a valid value is, like “Write at least 20 characters.”, also while the message is hidden. It is the ID of the control with `-error`.
	*/
	private var errorID: ElementID {
		ElementID("\(controlID)-error")
	}

	/**
	The descriptions that exist in this field, followed by any additional descriptions of the control.
	*/
	private var descriptionIDs: [ElementID] {
		var ids = [ElementID]()

		if hint != nil {
			ids.append(hintID)
		}

		if errorMessage != nil {
			ids.append(errorID)
		}

		return ids + additionalDescriptionIDs
	}

	var body: some HTML {
		div {
			div {
				Elementary.label(.for(controlID)) {
					label
				}
				.style(FormFieldStyles.label)

				// The control names it in `aria-describedby`, with ``hintID``, like the error message below, with ``errorID``.
				if let hint {
					span(.id(hintID)) {
						hint
					}
					.style(FormFieldStyles.hint)
				}
			}
			.style(FormFieldStyles.labelRow)

			control
				.style(FormFieldStyles.control)
				.attributes(.id(controlID))
				.attributes(optional: .ariaDescribedBy(descriptionIDs))

			// Directly below the control, before the accessory, like the related help of the message field, so the reason for the red border is next to it.
			if let errorMessage {
				p(.id(errorID)) {
					errorMessage
				}
				.style(FormFieldStyles.errorMessage)
			}

			accessory
		}
		.style(FormFieldStyles.root)
	}
}

extension FormField where Accessory == EmptyHTML {
	/**
	Creates a field without accessory content.
	*/
	init(label: String, controlID: ElementID, hint: String? = nil, errorMessage: String? = nil, additionalDescriptionIDs: [ElementID] = [], @ContentBuilder control: () -> Control) {
		self.init(label: label, controlID: controlID, hint: hint, errorMessage: errorMessage, additionalDescriptionIDs: additionalDescriptionIDs, control: control) {
			EmptyHTML()
		}
	}
}

/**
The styles of ``FormField``. They are not nested in the generic type, as each specialization would be another style set with the same class names (``StyleSet``).
*/
enum FormFieldStyles: String, StyleSet {
	case root
	case labelRow
	case label
	case hint

	/**
	A text input or text area in the field.
	*/
	case control

	case errorMessage

	/**
	The close icon, for the clear button of a search field.
	*/
	private static let closeMask = CSSImage.url(svg: Icon.close.standaloneSVG)

	var style: Style {
		switch self {
		case .root:
			// The parent state: the label and the message turn red when the control is invalid.
			Style()
				.margin(.bottom, .rootEm(1.5))
				.hasDescendant(":user-invalid") {
					$0
						.nested(Self.label.selector) {
							$0.color(.red(600), dark: .red(400))
						}
						.nested(Self.errorMessage.selector) {
							$0.display(.block)
						}
				}
		case .labelRow:
			Style()
				.hstack(alignment: .baseline, justification: .spaceBetween)
				.margin(.bottom, .rootEm(0.5))
		case .label:
			Style()
				.textStyle(.caption, weight: .medium)
				.color(.bodyText)
		case .hint:
			Style()
				.secondaryText(.extraSmall)
		case .control:
			Style()
				.display(.block)
				.frame(width: .percent(100))
				.padding(.rootEm(0.625))
				.border()
				// In dark mode as visible as in light mode, so an empty field does not look like a card.
				.borderColor(.gray(300), dark: .white.opacity(0.16))
				.cornerRadius(.fieldRadius)
				.textStyle(.lead)
				.color(.primaryText)
				.background(.white.opacity(0.6), dark: .white.opacity(0.06))
				.declaration(raw: .appearance, .none)
				.placeholder {
					$0
						.color(.secondaryText)
						.opacity(1)
				}
				// The clear button of a search field, like the filters of the feedback page and the open source page, is the thin close icon of the site in the color of the placeholder, not the bold blue × of Chrome. Firefox has no clear button.
				.searchCancelButton {
					$0
						.declaration(raw: .appearance, .none)
						.frame(size: .rootEm(1.125))
						.cursor(.pointer)
						.background(.secondaryText)
						.maskImage(Self.closeMask)
				}
				// The ring covers the border, so the focused field has one thicker line, not two lines with a gap.
				.focus {
					$0
						.borderColor(.primary(500))
						.focusRing(.primary(500), width: .pixels(1), offset: .pixels(-1))
				}
				.userInvalid {
					$0.borderColor(.red(500))
				}
		case .errorMessage:
			Style()
				.hidden()
				.margin(.top, .rootEm(0.375))
				.textStyle(.caption)
				.color(.red(600), dark: .red(400))
		}
	}
}

/**
The field that filters a long list, like the apps of the feedback page, in a box with ``Style/stickyFilterField()``.
*/
struct FilterField: HTML {
	private let label: String
	private let attribute: HTMLAttribute<HTMLTag.input>

	/**
	- Parameter attribute: How the script of the list finds the field, like `.part(Parts.filter)`.
	*/
	init(_ label: String, attribute: HTMLAttribute<HTMLTag.input>) {
		self.label = label
		self.attribute = attribute
	}

	var body: some HTML<HTMLTag.input> {
		input(
			attribute,
			.type(.search),
			.placeholder(label),
			.autocomplete("off"),
			.enterKeyHint(.go)
		)
		.autocorrectionDisabled()
		.accessibilityLabel(label)
		.style(FormFieldStyles.control)
	}
}

extension Style {
	/**
	The box around the filter field of a long list, like the apps of the feedback page and the npm packages of the open source page, which stays below the header of the site while the list scrolls (``stickyBelowSiteHeader()``), so a visitor far down the list can change the words without scrolling back. The space above and below the field is in the box, so the rows scroll under it, and not next to the field. Below the box, the rows fade out under it, so they are not cut. The fade is as tall as the space below the box, so at rest, it covers no row, and the field has no line below it, as a line would show also before the visitor scrolls. It keeps the field where it would be without it, with the space of 1rem below.
	*/
	func stickyFilterField() -> Self {
		let spaceBelow = LengthPercentage.rootEm(0.5)

		return stickyBelowSiteHeader()
			.padding(.vertical, .rootEm(0.5))
			.margin(top: .rootEm(-0.5), bottom: .length(spaceBelow))
			.after {
				$0
					.content("")
					.position(.absolute)
					.top(.percent(100))
					.leading(.zero)
					.trailing(.zero)
					.frame(height: .length(spaceBelow))
					.backgroundImage(
						.linearGradient(
							.angle(.degrees(180)),
							Color.pageBackground.at(.percent(0)),
							Color.transparent.at(.percent(100))
						)
					)
					.allowsHitTesting(false)
			}
	}
}
