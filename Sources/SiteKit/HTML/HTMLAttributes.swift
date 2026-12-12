import Elementary
import Foundation
import SOML

/**
A bare MIME media type shared by HTML resource hints and HTTP responses. Parameters such as `charset` belong to the response header, not this value.
*/
public struct MediaType: Hashable, Sendable, CustomStringConvertible, ValidatedValue {
	public let rawValue: String

	/**
	Creates a media type for a programmer-authored constant. Use ``init(validating:)`` for dynamic input.
	*/
	public init(_ rawValue: String) {
		do {
			try self.init(validating: rawValue)
		} catch {
			preconditionFailure(error.reason)
		}
	}

	/**
	Validates a bare `type/subtype` spelling and normalizes its ASCII letter case. Whitespace, wildcards, and parameters are not media types.
	*/
	public init(validating rawValue: String) throws(ContentError) {
		let parts = rawValue.split(separator: "/", omittingEmptySubsequences: false)
		let punctuation = "!#$%&'+-.^_`|~".utf8
		guard
			parts.count == 2,
			parts.allSatisfy({ part in
				!part.isEmpty && part.utf8.allSatisfy { byte in
					byte.isASCIILetter || byte.isASCIIDigit || punctuation.contains(byte)
				}
			})
		else {
			throw ContentError(reason: "A media type must be a bare type/subtype, got “\(rawValue)”.")
		}

		self.rawValue = rawValue.lowercased()
	}

	public var description: String {
		rawValue
	}

	public static let html = Self("text/html")
	public static let plainText = Self("text/plain")
	public static let markdown = Self("text/markdown")
	public static let css = Self("text/css")
	public static let javascript = Self("application/javascript")
	public static let json = Self("application/json")
	public static let rss = Self("application/rss+xml")
	public static let png = Self("image/png")
	public static let jpeg = Self("image/jpeg")
	public static let jpegXL = Self("image/jxl")
	public static let mpeg4 = Self("video/mp4")
	public static let octetStream = Self("application/octet-stream")
}

/**
Concrete ARIA roles used by site components, on Elementary's existing role value.
*/
extension MarkupAttributeValue.Role {
	public static let alertDialog = Self(rawValue: "alertdialog")
	public static let application = Self(rawValue: "application")
	public static let dialog = Self(rawValue: "dialog")
	public static let group = Self(rawValue: "group")
	public static let image = Self(rawValue: "img")
	public static let list = Self(rawValue: "list")
	public static let log = Self(rawValue: "log")
	public static let menu = Self(rawValue: "menu")
	public static let menuItem = Self(rawValue: "menuitem")
	public static let region = Self(rawValue: "region")
	public static let status = Self(rawValue: "status")
	public static let timer = Self(rawValue: "timer")
	public static let toolbar = Self(rawValue: "toolbar")
	public static let tooltip = Self(rawValue: "tooltip")
}

/**
The ID of an HTML element, kept as a distinct type when another attribute refers to it, like `for`, `aria-labelledby`, or `popovertarget`.
*/
public struct ElementID: Hashable, Sendable, CustomStringConvertible, ValidatedValue {
	public let rawValue: String

	/**
	Creates an ID from its raw HTML value, like `email-hint`. Empty text or ASCII whitespace is a programmer error; use ``init(validating:)`` for dynamic input.
	*/
	public init(_ rawValue: String) {
		do {
			try self.init(validating: rawValue)
		} catch {
			preconditionFailure(error.reason)
		}
	}

	/**
	Creates an ID that is nonempty and contains no ASCII whitespace, as HTML requires. Uniqueness and whether a referenced element exists are checked on the complete page.
	*/
	public init(validating rawValue: String) throws(ContentError) {
		guard
			!rawValue.isEmpty,
			!rawValue.unicodeScalars.contains(where: \.isHTMLWhitespace)
		else {
			throw ContentError(reason: "An element ID must not be empty or contain ASCII whitespace, got “\(rawValue)”.")
		}

		self.rawValue = rawValue
	}

	public var description: String {
		rawValue
	}
}

/**
The source of an image: a site path or an absolute URL. A fragment alone names part of the current document, not an image. Paths can retain queries and image fragments, like an SVG view.
*/
public struct ImageSource: ValidatedValue, Hashable, Sendable, CustomStringConvertible {
	private let destination: LinkDestination

	private init(destination: LinkDestination) {
		self.destination = destination
	}

	/**
	Parses an authored source, rejecting fragment-only navigation destinations.
	*/
	public init(validating source: String) throws(ContentError) {
		let destination = try LinkDestination(validating: source)
		guard !destination.isFragment else {
			throw ContentError(reason: "An image source must be a site path or an absolute URL, got “\(source)”.")
		}

		self.init(destination: destination)
	}

	/**
	An image published on the site, with an optional query and fragment, like an SVG view.
	*/
	public static func path(_ path: RoutePath, query: [URLQueryItem] = [], fragment: String? = nil) -> Self {
		Self(destination: .path(path, query: query, fragment: fragment))
	}

	/**
	An image at an absolute URL.
	*/
	public static func url(_ url: AbsoluteURL) -> Self {
		Self(destination: .url(url))
	}

	public var description: String {
		destination.description
	}
}

/**
A nonempty responsive image candidate list. Density and width factories keep descriptor families separate; candidate order is preserved.

Sources must serialize to URL tokens without ASCII whitespace or a leading or trailing comma. Internal commas, including data-URL separators, remain unchanged. Percent-encode boundary commas explicitly when the URL's resource supports that spelling.
*/
public struct ImageSourceSet: Sendable, CustomStringConvertible {
	public let description: String

	private init(description: String) {
		self.description = description
	}

	/**
	A single image without a descriptor, equivalent to a `1x` candidate.
	*/
	public init(_ source: ImageSource) {
		precondition(source.isSourceSetURL, "An image candidate URL must not contain ASCII whitespace or start or end with a comma.")
		self.init(description: source.description)
	}

	/**
	Images at distinct, positive finite pixel densities, like `2x` and `3x`. At least one candidate is required.
	*/
	public static func density(_ candidates: [(source: ImageSource, density: Double)]) -> Self {
		precondition(!candidates.isEmpty, "An image source set must contain at least one candidate.")
		precondition(candidates.allSatisfy { $0.density.isFinite && $0.density > 0 }, "Image candidate densities must be positive and finite.")
		precondition(Set(candidates.map(\.density)).count == candidates.count, "Image candidate densities must be unique.")
		precondition(candidates.allSatisfy { $0.source.isSourceSetURL }, "An image candidate URL must not contain ASCII whitespace or start or end with a comma.")
		return Self(description: candidates.map { source, density in
			// Keep the full precision of the descriptor, so tiny positive densities do not round to zero or distinct values to duplicates.
			let value = String(density)
			let descriptor = value.hasSuffix(".0") ? String(value.dropLast(2)) : value
			return "\(source) \(descriptor)x"
		}.joined(separator: ", "))
	}

	/**
	Images at distinct positive intrinsic widths in pixels, like `320w` and `640w`. At least one candidate is required; callers must supply each resource's actual width.
	*/
	public static func width(_ candidates: [(source: ImageSource, width: Int)]) -> Self {
		precondition(!candidates.isEmpty, "An image source set must contain at least one candidate.")
		precondition(candidates.allSatisfy { $0.width > 0 }, "Image candidate widths must be positive.")
		precondition(Set(candidates.map(\.width)).count == candidates.count, "Image candidate widths must be unique.")
		precondition(candidates.allSatisfy { $0.source.isSourceSetURL }, "An image candidate URL must not contain ASCII whitespace or start or end with a comma.")
		return Self(description: candidates.map { "\($0.source) \($0.width)w" }.joined(separator: ", "))
	}
}

private extension ImageSource {
	/**
	Whether the serialized URL is one unambiguous srcset token. Commas inside the URL are allowed by HTML; boundary commas and ASCII whitespace are not.
	*/
	var isSourceSetURL: Bool {
		let url = description
		return !url.isEmpty && url.first != "," && url.last != "," && !url.unicodeScalars.contains(where: \.isHTMLWhitespace)
	}
}

extension Unicode.Scalar {
	/**
	Whether the scalar is ASCII whitespace as defined by HTML: tab, line feed, form feed, carriage return, or space.
	*/
	var isHTMLWhitespace: Bool {
		"\t\n\u{C}\r ".unicodeScalars.contains(self)
	}
}

/**
The supported attributes whose values refer to element IDs. Rendering and link validation share this list so a new attribute cannot silently escape reference checks.
*/
public enum IDReferenceAttribute: String, CaseIterable, Sendable {
	case ariaControls = "aria-controls"
	case ariaDescribedBy = "aria-describedby"
	case ariaLabelledBy = "aria-labelledby"
	case ariaOwns = "aria-owns"
	case `for`
	case list
	case popoverTarget = "popovertarget"
	case commandFor = "commandfor"

	/**
	The IDs in the value, preserving their order. The `for` attribute takes a list on `output` and a single ID on `label`.
	*/
	func ids(in value: String, on elementName: String) -> [String] {
		let takesList = switch self {
		case .ariaControls, .ariaDescribedBy, .ariaLabelledBy, .ariaOwns:
			true
		case .for:
			elementName == "output"
		case .list, .popoverTarget, .commandFor:
			false
		}

		guard takesList else {
			return [value]
		}

		return value.unicodeScalars.split(whereSeparator: \.isHTMLWhitespace).map { String(String.UnicodeScalarView($0)) }
	}
}

extension LinkDestination {
	/**
	A link to an element of the current page.
	*/
	public static func fragment(_ id: ElementID) -> Self {
		.fragment(id.rawValue)
	}

	/**
	A link to an element of another page of the site.
	*/
	public static func path(_ path: RoutePath, query: [URLQueryItem] = [], fragment: ElementID) -> Self {
		.path(path, query: query, fragment: fragment.rawValue)
	}
}

extension HTMLAttribute where Tag: HTMLTrait.Attributes.Global {
	/**
	The ID of this element, which links and other attributes can refer to.
	*/
	public static func id(_ id: ElementID) -> Self {
		.id(id.rawValue)
	}

	/**
	Tells the translation of browsers, like Safari and Chrome, to leave the text as it is (`translate="no"` in HTML), like code, keys, and names, which a translation would change, like a command that then fails when it is copied, or an app name that then cannot be found on the App Store.
	*/
	public static var notTranslated: Self {
		.custom(name: "translate", value: "no")
	}

	/**
	The kind of current item in a navigation or sequence.
	*/
	public static func ariaCurrent(_ value: ARIACurrent) -> Self {
		.custom(name: "aria-current", value: value.rawValue)
	}

	public static func ariaControls(_ id: ElementID, _ moreIDs: ElementID...) -> Self {
		.idReferences(.ariaControls, [id] + moreIDs)
	}

	public static func ariaDescribedBy(_ id: ElementID, _ moreIDs: ElementID...) -> Self {
		.idReferences(.ariaDescribedBy, [id] + moreIDs)
	}

	/**
	Names the element with the text of another element, like a section with its heading.
	*/
	public static func ariaLabelledBy(_ id: ElementID, _ moreIDs: ElementID...) -> Self {
		.idReferences(.ariaLabelledBy, [id] + moreIDs)
	}

	/**
	The elements controlled by this element, omitted when the list is empty.
	*/
	public static func ariaControls(_ ids: [ElementID]) -> Self? {
		ids.isEmpty ? nil : .idReferences(.ariaControls, ids)
	}

	/**
	The descriptions of this element, omitted when the list is empty. Reference order is preserved.
	*/
	public static func ariaDescribedBy(_ ids: [ElementID]) -> Self? {
		ids.isEmpty ? nil : .idReferences(.ariaDescribedBy, ids)
	}

	/**
	The labels of this element, omitted when the list is empty. Reference order is preserved.
	*/
	public static func ariaLabelledBy(_ ids: [ElementID]) -> Self? {
		ids.isEmpty ? nil : .idReferences(.ariaLabelledBy, ids)
	}

	/**
	Serializes a list of HTML ID references with its meaningful order.
	*/
	private static func idReferences(_ attribute: IDReferenceAttribute, _ ids: [ElementID]) -> Self {
		.custom(name: attribute.rawValue, value: ids.map(\.rawValue).joined(separator: " "))
	}

	public static func ariaExpanded(_ isExpanded: Bool) -> Self {
		.custom(name: "aria-expanded", value: isExpanded ? "true" : "false")
	}

	/**
	Whether a toggle button is on, like a tool of a drawing program.
	*/
	public static func ariaPressed(_ isPressed: Bool) -> Self {
		.ariaPressed(isPressed ? .on : .off)
	}

	/**
	Whether a toggle button is on, off, or represents a mixture of pressed and unpressed items. Omit the attribute for a button that is not a toggle.
	*/
	public static func ariaPressed(_ state: ARIAPressed) -> Self {
		.custom(name: "aria-pressed", value: state.rawValue)
	}

	/**
	Marks a dialog that covers the page, so screen readers keep to it while it is open.
	*/
	public static var ariaModal: Self {
		.custom(name: "aria-modal", value: "true")
	}

	/**
	What screen readers call the kind of the element, instead of its role, like “carousel” for a section of slides (`aria-roledescription` in HTML).
	*/
	public static func ariaRoleDescription(_ description: String) -> Self {
		.custom(name: "aria-roledescription", value: description)
	}

	/**
	How the element announces a change while the visitor reads the page, like a status line that a script fills.
	*/
	public static func ariaLive(_ value: ARIALive) -> Self {
		.custom(name: "aria-live", value: value.rawValue)
	}

	/**
	Whether the content is still loading, so screen readers wait for it.
	*/
	public static func ariaBusy(_ isBusy: Bool = true) -> Self {
		.custom(name: "aria-busy", value: isBusy ? "true" : "false")
	}

	/**
	The label of the Enter key of the keyboard on a phone, like “Send” for the last field of a form.
	*/
	public static func enterKeyHint(_ hint: EnterKeyHint) -> Self {
		.custom(name: "enterkeyhint", value: hint.rawValue)
	}

	/**
	Whether the browser checks the spelling of the text, like `false` for a field that filters names.
	*/
	public static func spellcheck(_ isEnabled: Bool) -> Self {
		.custom(name: "spellcheck", value: isEnabled ? "true" : "false")
	}

	/**
	Which letters the keyboard on a phone writes as capitals, like the first letter of each sentence of a message.
	*/
	public static func autocapitalize(_ value: Autocapitalize) -> Self {
		.custom(name: "autocapitalize", value: value.rawValue)
	}
}

extension HTML where Tag: HTMLTrait.Attributes.Global {
	/**
	Adds an attribute when it is present, like `.attributes(optional: id.map { .id($0) })` for an optional element ID.
	*/
	public func attributes(optional attribute: HTMLAttribute<Tag>?) -> _AttributedContent<Self> {
		attributes(contentsOf: attribute.map { [$0] } ?? [])
	}

	/**
	The role and the name that screen readers say for an element whose tag has no role that can have a name (``HTMLTrait/Attributes/Nameable``), like a `div` of an image that CSS draws (`.image`), or a `div` that groups the buttons of a tool (`.group`). Screen readers ignore the label of a `div` or a `span` without a role. Without a label, the element gets neither, like a decorative image.
	*/
	public func accessibilityLabel(_ label: String?, role: MarkupAttributeValue.Role) -> _AttributedContent<Self> {
		attributes(contentsOf: label.map { [.role(role), .custom(name: "aria-label", value: $0)] } ?? [])
	}

	/**
	Hides decorative content from screen readers, like SwiftUI's `accessibilityHidden(_:)`. Passing `false` resets an earlier value on this element; it does not unhide content inside a hidden ancestor.
	*/
	public func accessibilityHidden(_ isHidden: Bool = true) -> _AttributedContent<Self> {
		attributes(.custom(name: "aria-hidden", value: isHidden ? "true" : "false"))
	}

	/**
	The tooltip, like SwiftUI's `help(_:)`.
	*/
	// TODO: Use an interest invoker (`interestfor`) with a styled popover instead of `title` when Safari and Firefox support it.
	public func help(_ text: String) -> _AttributedContent<Self> {
		attributes(.title(text))
	}

	/**
	Hides the element with the `hidden` attribute when the condition is true, like content that a script shows.
	*/
	public func hidden(when condition: Bool) -> _AttributedContent<Self> {
		attributes(.hidden, when: condition)
	}

	/**
	Leaves the text of the element out of the snippets that search engines show for the page, like navigation and footers, with `data-nosnippet`.
	*/
	public func hiddenFromSearchSnippets() -> _AttributedContent<Self> {
		attributes(.data("nosnippet", value: ""))
	}
}

extension HTML where Tag == HTMLTag.input {
	/**
	Turns off the corrections of the text, like SwiftUI's `autocorrectionDisabled()`, for a field of names that are not in a dictionary, like the names of apps and packages: no automatic capitals, no autocorrection, and no spell check. Else the keyboard of a phone would correct a name, like “Plash” to “Flash”.
	*/
	public func autocorrectionDisabled() -> _AttributedContent<Self> {
		attributes(
			.autocapitalize(.none),
			.custom(name: "autocorrect", value: "off"),
			.spellcheck(false)
		)
	}
}

/**
HTML elements whose intrinsic dimensions can be set together.
*/
extension HTML where Tag: HTMLTrait.Attributes.dimensions & MarkupTrait.AllowsAttributes {
	/**
	Sets the HTML `width` and `height` attributes from a validated pixel size, independently of CSS sizing. On a canvas, these attributes also set the bitmap resolution.
	*/
	public func intrinsicSize(_ size: PixelSize) -> _AttributedContent<Self> {
		attributes(.width(size.width), .height(size.height))
	}
}

extension HTMLAttribute where Tag: HTMLTrait.Attributes.href {
	/**
	A link to a page of the site.
	*/
	public static func href(_ path: RoutePath) -> Self {
		.href(path.percentEncodedPath)
	}

	/**
	A link to a page of the site, a page elsewhere, or a section of the same page.
	*/
	public static func href(_ destination: LinkDestination) -> Self {
		.href(destination.description)
	}
}

extension HTMLAttribute where Tag: HTMLTrait.Attributes.src {
	/**
	A file of the site, like an image.
	*/
	public static func src(_ path: RoutePath) -> Self {
		.src(path.percentEncodedPath)
	}

	/**
	An image published on the site or at an absolute URL.
	*/
	public static func src(_ source: ImageSource) -> Self {
		.src(source.description)
	}
}

extension HTMLTrait.Attributes {
	/**
	The elements with a `media` attribute.
	*/
	public protocol media {}
}

extension HTMLTag.meta: HTMLTrait.Attributes.media {}
extension HTMLTag.source: HTMLTrait.Attributes.media {}

extension HTMLAttribute where Tag: HTMLTrait.Attributes.media {
	/**
	The media that the element applies to, like the dark theme color, or the dark image of a `<picture>`.
	*/
	public static func media(_ query: MediaQuery) -> Self {
		HTMLAttribute(name: "media", value: query.description)
	}

	/**
	The media condition that the element applies to.
	*/
	public static func media(_ condition: MediaCondition) -> Self {
		.media(MediaQuery(condition))
	}
}

extension HTMLTrait.Attributes {
	/**
	The image elements that accept responsive candidates.
	*/
	public protocol srcset {}
}

extension HTMLTag.img: HTMLTrait.Attributes.srcset {}
extension HTMLTag.source: HTMLTrait.Attributes.srcset {}

extension HTMLAttribute where Tag: HTMLTrait.Attributes.srcset {
	/**
	The image of the source of a `<picture>`, like a still image for visitors who prefer reduced motion.
	*/
	public static func srcset(_ path: RoutePath) -> Self {
		.srcset(ImageSourceSet(.path(path)))
	}

	/**
	Responsive image candidates with one consistent descriptor family.
	*/
	public static func srcset(_ sources: ImageSourceSet) -> Self {
		HTMLAttribute(name: "srcset", value: sources.description)
	}
}

extension HTMLAttribute where Tag == HTMLTag.source {
	/**
	The media type of the image of the source, like `image/jxl`, so a browser that cannot show it uses the next source, or the image of the `<picture>`.
	*/
	public static func type(_ mediaType: MediaType) -> Self {
		.custom(name: "type", value: mediaType.rawValue)
	}
}

extension HTMLAttribute where Tag == HTMLTag.input {
	/**
	The suggestions of the field, a `datalist` with this ID.
	*/
	public static func list(id: ElementID) -> Self {
		.custom(name: IDReferenceAttribute.list.rawValue, value: id.rawValue)
	}
}

extension HTMLAttribute where Tag == HTMLTag.time {
	/**
	The date and the time for machines, in UTC, like `2026-10-30T12:00:00Z`.
	*/
	public static func dateTime(_ date: Date) -> Self {
		.custom(name: "datetime", value: date.ISO8601Format())
	}

	/**
	The day for machines, in UTC, like `2026-10-30`.
	*/
	public static func dateTime(_ day: SOML.Date) -> Self {
		.custom(name: "datetime", value: day.description)
	}
}

extension HTMLAttribute where Tag == HTMLTag.button {
	/**
	Shows or hides the popover with the ID when the button is pressed, without a script.
	*/
	public static func popoverTarget(_ id: ElementID) -> Self {
		.custom(name: IDReferenceAttribute.popoverTarget.rawValue, value: id.rawValue)
	}
}

extension HTMLAttribute where Tag == HTMLTag.label {
	/**
	The form control that this label names.
	*/
	public static func `for`(_ id: ElementID) -> Self {
		.custom(name: IDReferenceAttribute.for.rawValue, value: id.rawValue)
	}
}

extension HTMLAttribute where Tag == HTMLTag.video {
	public static var loop: Self {
		.custom(name: "loop", value: "")
	}

	/**
	Plays without sound. Browsers only allow muted videos to play without a click.
	*/
	public static var muted: Self {
		.custom(name: "muted", value: "")
	}

	/**
	Plays in the page on iPhone, instead of full screen.
	*/
	public static var playsInline: Self {
		.custom(name: "playsinline", value: "")
	}

	public enum Preload: String, Sendable {
		case none
		case metadata
		case auto
	}

	/**
	How much of the video loads before it plays.
	*/
	public static func preload(_ preload: Preload) -> Self {
		.custom(name: "preload", value: preload.rawValue)
	}

	/**
	An image that shows until the video plays, like its first frame.
	*/
	public static func poster(_ path: RoutePath) -> Self {
		.custom(name: "poster", value: path.percentEncodedPath)
	}
}

extension HTMLAttribute where Tag == HTMLTag.img {
	/**
	Loads the image when it is about to scroll into view.
	*/
	public static var lazyLoading: Self {
		.custom(name: "loading", value: "lazy")
	}

	/**
	Decodes the image off the main thread, so a large image does not delay other content.
	*/
	public static var asyncDecoding: Self {
		.custom(name: "decoding", value: "async")
	}

	/**
	How soon the browser loads the image compared to other resources, like `high` for the main image of the page.
	*/
	public static func fetchPriority(_ priority: FetchPriority) -> Self {
		.custom(name: "fetchpriority", value: priority.rawValue)
	}
}

extension HTMLAttribute where Tag == HTMLTag.script {
	/**
	How soon the browser loads the script compared to other resources, like `low` for a script in the head that can load after the main image of the page.
	*/
	public static func fetchPriority(_ priority: FetchPriority) -> Self {
		.custom(name: "fetchpriority", value: priority.rawValue)
	}
}

/**
How soon the browser loads a resource compared to other resources of its kind.
*/
public enum FetchPriority: String, Sendable {
	case high
	case low
	case auto
}

/**
The kind of current item for `aria-current`, so a misspelled state cannot silently lose its accessibility meaning.
*/
public enum ARIACurrent: String, Sendable {
	case page
	case step
	case location
	case date
	case time
	case item = "true"
}

/**
The pressed state of an ARIA toggle button. A mixed state represents an aggregate of pressed and unpressed items; omitting aria-pressed describes an ordinary button.
*/
public enum ARIAPressed: String, Sendable {
	case off = "false"
	case on = "true"
	case mixed
}

/**
How a live region announces its changes, for `aria-live`.
*/
public enum ARIALive: String, Sendable {
	case off
	case polite
	case assertive
}

/**
The label of the Enter key of the keyboard on a phone, for `enterkeyhint`.
*/
public enum EnterKeyHint: String, Sendable {
	case enter
	case done
	case go
	case next
	case previous
	case search
	case send
}

/**
Which letters the keyboard on a phone writes as capitals, for `autocapitalize`.
*/
public enum Autocapitalize: String, Sendable {
	case none
	case sentences
	case words
	case characters
}

/**
Media type hints for linked resources, such as RSS feeds.
*/
extension HTMLAttribute where Tag == HTMLTag.link {
	/**
	The bare media type of the linked resource.
	*/
	public static func type(_ mediaType: MediaType) -> Self {
		.custom(name: "type", value: mediaType.rawValue)
	}
}

extension HTMLTrait.Attributes {
	/**
	A marker for the tags whose role can have a name that screen readers say (`aria-label`), like a link, a button, a heading, a list, or a landmark. A `div`, a `span`, a `p`, or a `pre` has no such role, so it needs one with its label: ``HTML/accessibilityLabel(_:role:)``.
	*/
	public protocol Nameable: Global {}
}

extension HTMLTag.a: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.article: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.aside: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.audio: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.button: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.dialog: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.fieldset: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.figure: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.form: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.h2: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.iframe: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.img: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.input: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.main: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.meter: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.nav: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.output: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.ol: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.progress: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.section: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.select: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.table: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.textarea: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.th: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.ul: HTMLTrait.Attributes.Nameable {}
extension HTMLTag.video: HTMLTrait.Attributes.Nameable {}

extension HTMLAttribute where Tag: HTMLTrait.Attributes.Nameable {
	/**
	The name that screen readers say for the element, like for an icon or a region.
	*/
	public static func ariaLabel(_ label: String) -> Self {
		.custom(name: "aria-label", value: label)
	}
}

extension HTML where Tag: HTMLTrait.Attributes.Nameable {
	/**
	The name that screen readers say for the element, like SwiftUI's `accessibilityLabel(_:)`. Use it when the visible content does not describe the element, like an icon.
	*/
	public func accessibilityLabel(_ label: String) -> _AttributedContent<Self> {
		attributes(.ariaLabel(label))
	}
}
