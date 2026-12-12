import SiteKit

// MARK: Colors

/**
The color palettes of the site, mostly from the Tailwind v4 palette, in OKLCH, which uses the wider P3 color range on screens that have it.

Each shade is a custom property on `:root`, like `--gray-900`, so the stylesheet defines each color once. Use a shade with ``Color/gray(_:)`` and the other palette functions.
*/
enum Palette: String, CaseIterable, Sendable {
	case gray

	/**
	Blue, the main brand color.
	*/
	case primary

	/**
	Pink, the second brand color.
	*/
	case secondary

	case red
	case amber
	case orange
	case teal
	case sky
	case indigo
	case violet
	case emerald
	case purple
	case rose

	/**
	The shades of the palette, from light (50) to dark (950).
	*/
	var shades: KeyValuePairs<Int, Color> {
		// The table is populated from every enum case below.
		Self.shadesByPalette[self]!
	}

	/**
	Builds the immutable palette values once. Constructing typed OKLCH colors formats their numeric components, so a shade lookup must not rebuild its whole palette.
	*/
	private static let shadesByPalette = Dictionary(uniqueKeysWithValues: allCases.map { palette in
		let shades: KeyValuePairs<Int, Color> = switch palette {
		case .gray:
			// Near-neutral grays, like the system grays of Apple platforms, so gray surfaces do not look blue next to the brand blue.
			[50: .oklch(lightness: .percent(98.5), chroma: 0.002, hue: .degrees(286)), 100: .oklch(lightness: .percent(97.1), chroma: 0.003, hue: .degrees(286)), 200: .oklch(lightness: .percent(93.2), chroma: 0.007, hue: .degrees(286)), 300: .oklch(lightness: .percent(87), chroma: 0.006, hue: .degrees(286)), 400: .oklch(lightness: .percent(71.1), chroma: 0.007, hue: .degrees(286)), 500: .oklch(lightness: .percent(54), chroma: 0.008, hue: .degrees(286)), 600: .oklch(lightness: .percent(44.5), chroma: 0.008, hue: .degrees(286)), 700: .oklch(lightness: .percent(37), chroma: 0.006, hue: .degrees(286)), 800: .oklch(lightness: .percent(27.4), chroma: 0.006, hue: .degrees(286)), 900: .oklch(lightness: .percent(23.2), chroma: 0.004, hue: .degrees(286)), 950: .oklch(lightness: .percent(18.8), chroma: 0.004, hue: .degrees(286))]
		case .primary:
			[50: .oklch(lightness: .percent(97), chroma: 0.014, hue: .degrees(254.604)), 100: .oklch(lightness: .percent(93.2), chroma: 0.032, hue: .degrees(255.585)), 200: .oklch(lightness: .percent(88.2), chroma: 0.059, hue: .degrees(254.128)), 300: .oklch(lightness: .percent(80.9), chroma: 0.105, hue: .degrees(251.813)), 400: .oklch(lightness: .percent(70.7), chroma: 0.165, hue: .degrees(254.624)), 500: .oklch(lightness: .percent(62.3), chroma: 0.214, hue: .degrees(259.815)), 600: .oklch(lightness: .percent(54.6), chroma: 0.245, hue: .degrees(262.881)), 700: .oklch(lightness: .percent(48.8), chroma: 0.243, hue: .degrees(264.376)), 800: .oklch(lightness: .percent(42.4), chroma: 0.199, hue: .degrees(265.638)), 900: .oklch(lightness: .percent(37.9), chroma: 0.146, hue: .degrees(265.522)), 950: .oklch(lightness: .percent(28.2), chroma: 0.091, hue: .degrees(267.935))]
		case .secondary:
			[50: .oklch(lightness: .percent(97.1), chroma: 0.014, hue: .degrees(343.198)), 200: .oklch(lightness: .percent(89.9), chroma: 0.061, hue: .degrees(343.231)), 400: .oklch(lightness: .percent(71.8), chroma: 0.202, hue: .degrees(349.761)), 500: .oklch(lightness: .percent(65.6), chroma: 0.241, hue: .degrees(354.308)), 600: .oklch(lightness: .percent(59.2), chroma: 0.249, hue: .degrees(0.584)), 800: .oklch(lightness: .percent(45.9), chroma: 0.187, hue: .degrees(3.815)), 900: .oklch(lightness: .percent(40.8), chroma: 0.153, hue: .degrees(2.432))]
		case .red:
			[100: .oklch(lightness: .percent(93.6), chroma: 0.032, hue: .degrees(17.717)), 200: .oklch(lightness: .percent(88.5), chroma: 0.062, hue: .degrees(18.334)), 300: .oklch(lightness: .percent(80.8), chroma: 0.114, hue: .degrees(19.571)), 400: .oklch(lightness: .percent(70.4), chroma: 0.191, hue: .degrees(22.216)), 500: .oklch(lightness: .percent(63.7), chroma: 0.237, hue: .degrees(25.331)), 600: .oklch(lightness: .percent(57.7), chroma: 0.245, hue: .degrees(27.325)), 700: .oklch(lightness: .percent(50.5), chroma: 0.213, hue: .degrees(27.518))]
		case .amber:
			[50: .oklch(lightness: .percent(98.7), chroma: 0.022, hue: .degrees(95.277)), 100: .oklch(lightness: .percent(96.2), chroma: 0.059, hue: .degrees(95.617)), 200: .oklch(lightness: .percent(92.4), chroma: 0.12, hue: .degrees(95.746)), 300: .oklch(lightness: .percent(87.9), chroma: 0.169, hue: .degrees(91.605)), 400: .oklch(lightness: .percent(82.8), chroma: 0.189, hue: .degrees(84.429)), 600: .oklch(lightness: .percent(66.6), chroma: 0.179, hue: .degrees(58.318)), 700: .oklch(lightness: .percent(55.5), chroma: 0.163, hue: .degrees(48.998)), 800: .oklch(lightness: .percent(47.3), chroma: 0.137, hue: .degrees(46.201)), 900: .oklch(lightness: .percent(41.4), chroma: 0.112, hue: .degrees(45.904)), 950: .oklch(lightness: .percent(27.9), chroma: 0.077, hue: .degrees(45.635))]
		case .orange:
			[100: .oklch(lightness: .percent(95.4), chroma: 0.038, hue: .degrees(75.164)), 200: .oklch(lightness: .percent(90.1), chroma: 0.076, hue: .degrees(70.697)), 300: .oklch(lightness: .percent(83.7), chroma: 0.128, hue: .degrees(66.29))]
		case .teal:
			[100: .oklch(lightness: .percent(95.3), chroma: 0.051, hue: .degrees(180.801)), 200: .oklch(lightness: .percent(91), chroma: 0.096, hue: .degrees(180.426)), 300: .oklch(lightness: .percent(85.5), chroma: 0.138, hue: .degrees(181.071))]
		case .sky:
			[100: .oklch(lightness: .percent(95.1), chroma: 0.026, hue: .degrees(236.824)), 200: .oklch(lightness: .percent(90.1), chroma: 0.058, hue: .degrees(230.902)), 300: .oklch(lightness: .percent(82.8), chroma: 0.111, hue: .degrees(230.318)), 400: .oklch(lightness: .percent(74.6), chroma: 0.16, hue: .degrees(232.661))]
		case .indigo:
			[50: .oklch(lightness: .percent(96.2), chroma: 0.018, hue: .degrees(272.314)), 100: .oklch(lightness: .percent(93), chroma: 0.034, hue: .degrees(272.788)), 200: .oklch(lightness: .percent(87), chroma: 0.065, hue: .degrees(274.039)), 500: .oklch(lightness: .percent(58.5), chroma: 0.233, hue: .degrees(277.117)), 950: .oklch(lightness: .percent(25.7), chroma: 0.09, hue: .degrees(281.288))]
		case .violet:
			[500: .oklch(lightness: .percent(60.6), chroma: 0.25, hue: .degrees(292.717))]
		case .emerald:
			[50: .oklch(lightness: .percent(97.9), chroma: 0.021, hue: .degrees(166.113)), 100: .oklch(lightness: .percent(95), chroma: 0.052, hue: .degrees(163.051)), 200: .oklch(lightness: .percent(90.5), chroma: 0.093, hue: .degrees(164.15)), 400: .oklch(lightness: .percent(76.5), chroma: 0.177, hue: .degrees(163.223)), 500: .oklch(lightness: .percent(69.6), chroma: 0.17, hue: .degrees(162.48)), 600: .oklch(lightness: .percent(59.6), chroma: 0.145, hue: .degrees(163.225)), 700: .oklch(lightness: .percent(50.8), chroma: 0.118, hue: .degrees(165.612)), 950: .oklch(lightness: .percent(26.2), chroma: 0.051, hue: .degrees(172.552))]
		case .purple:
			[50: .oklch(lightness: .percent(97.7), chroma: 0.014, hue: .degrees(308.299)), 400: .oklch(lightness: .percent(71.4), chroma: 0.203, hue: .degrees(305.504)), 700: .oklch(lightness: .percent(49.6), chroma: 0.265, hue: .degrees(301.924)), 950: .oklch(lightness: .percent(29.1), chroma: 0.149, hue: .degrees(302.717))]
		case .rose:
			[50: .oklch(lightness: .percent(96.9), chroma: 0.015, hue: .degrees(12.422)), 400: .oklch(lightness: .percent(71.2), chroma: 0.194, hue: .degrees(13.428)), 700: .oklch(lightness: .percent(51.4), chroma: 0.222, hue: .degrees(16.935)), 950: .oklch(lightness: .percent(27.1), chroma: 0.105, hue: .degrees(12.094))]
		}
		return (palette, shades)
	})

	func color(_ shade: Int) -> Color {
		precondition(shades.contains { $0.key == shade }, "The \(rawValue) palette has no shade \(shade).")
		return variable(shade).value
	}

	/**
	The custom property of a shade, like `--gray-900`.
	*/
	private func variable(_ shade: Int) -> StyleVariable<Color> {
		StyleVariable("\(rawValue)-\(shade)")
	}

	/**
	The custom properties of every shade, for `:root`.
	*/
	static var customProperties: Style {
		allCases.reduce(Style()) { style, palette in
			palette.shades.reduce(style) { $0.setting(palette.variable($1.key), to: $1.value) }
		}
	}
}

/**
Colors named by their role, with a light and a dark value, like SwiftUI's semantic colors. Each is a custom property on `:root`, like `--primary-text`.
*/
enum SemanticColor: String, CaseIterable {
	/**
	Headings and other emphasized text.
	*/
	case primaryText

	/**
	Running text, like paragraphs.
	*/
	case bodyText

	/**
	Less important text, like captions and metadata.
	*/
	case secondaryText

	case link

	/**
	Lines between content, like borders of table rows.
	*/
	case separator

	case pageBackground

	/**
	The see-through fill of a card or a panel, a little darker than the page in light mode and a little lighter in dark mode.
	*/
	case card

	/**
	The fill of a card while the pointer is over it, with a light tint of the accent of the page.
	*/
	case cardHover

	/**
	The light and dark colors, and the colors when the visitor asks for more contrast in the system settings, when they differ. Body text, secondary text, links, and separators get darker in light mode and lighter in dark mode, and the fills of cards get stronger, so a card stands out from the page.
	*/
	private var definition: (color: Color, moreContrast: Color?) {
		switch self {
		case .primaryText:
			(.lightDark(.gray(900), .white), nil)
		case .bodyText:
			(.lightDark(.gray(700), .gray(300)), .lightDark(.gray(800), .gray(200)))
		case .secondaryText:
			(.lightDark(.gray(500), .gray(400)), .lightDark(.gray(700), .gray(300)))
		case .link:
			(.lightDark(.primary(600), .primary(400)), .lightDark(.primary(700), .primary(300)))
		case .separator:
			// Faint, between two shades in light mode, so the lines set things apart without drawing the eye.
			(.lightDark(.gray(200).mix(with: .gray(100), amount: .percent(50)), .gray(800)), .lightDark(.gray(500), .gray(400)))
		// In dark mode, a near black with a tiny blue tint.
		case .pageBackground:
			(Color.lightDark(Self.pageBackgroundColors.light, Self.pageBackgroundColors.dark), nil)
		// See-through, so a card takes a little of the color behind it.
		case .card:
			(.lightDark(.black.opacity(0.035), .white.opacity(0.065)), .lightDark(.black.opacity(0.07), .white.opacity(0.12)))
		// A tint of the accent of the page, like the underlines and the buttons, so an app page in purple does not get blue or gray fills (in dark mode, the accent at the lightness of the selection, ``Color/darkModeHighlightAccent``), on a gray that is a little darker than the card, so the fill under the pointer is a darker step, also with more contrast. An app page sets the accent on the root, where the custom property of the fill is, so the fill follows it. A card with an accent of its own, like an app card, declares the property again (``customProperty``).
		case .cardHover:
			(.lightDark(Color.black.opacity(0.045).mix(with: Color.lightModeTintAccent, amount: .percent(6)), Color.white.opacity(0.095).mix(with: Color.darkModeHighlightAccent, amount: .percent(10))), .lightDark(Color.black.opacity(0.09).mix(with: Color.lightModeTintAccent, amount: .percent(12)), Color.white.opacity(0.17).mix(with: Color.darkModeHighlightAccent, amount: .percent(10))))
		}
	}

	/**
	The page background colors before composition, for browser theme-color metadata. The dark color is `oklch(14% .012 264)` written as hex, as Discord reads only a hex `theme-color`.
	*/
	static let pageBackgroundColors = Color.LightDark(light: .white, dark: "#07090e")

	/**
	The colors when the visitor asks for more contrast, or `nil` when they are the same as the ordinary color.
	*/
	fileprivate var moreContrast: Color? {
		definition.moreContrast
	}

	fileprivate var variable: StyleVariable<Color> {
		StyleVariable("\(rawValue.kebabCased)")
	}

	var color: Color {
		variable.value
	}

	/**
	The custom property of the color, with its color when the visitor asks for more contrast. A `var()` in a custom property gets its value where the property is declared, so an element with an accent of its own (``HTML/tint(_:fileID:)``), like an app card, declares the fill under the pointer again, so the fill has the accent of the element: `.combined(with: SemanticColor.cardHover.customProperty)`.
	*/
	var customProperty: Style {
		let style = Style().setting(variable, to: definition.color)

		guard let moreContrast else {
			return style
		}

		return style.media(.moreContrast) {
			$0.setting(variable, to: moreContrast)
		}
	}

	/**
	The custom properties of every semantic color, for `:root`, and the colors that change when the visitor asks for more contrast.
	*/
	static var customProperties: Style {
		allCases.reduce(Style()) { $0.combined(with: $1.customProperty) }
	}
}

extension Color {
	/**
	The accent of the page, which an app page sets to the color of its icon. The styles that use it give the brand color as the fallback, so other pages look the same.
	*/
	static let accent = StyleVariable<Color>("accent")

	/**
	The accent, or the fallback, with the lightness limited, so it works as a fill with white text or as a line on white.
	*/
	static func accent(fallback: Color, maximumLightness: Double) -> Self {
		accent.value(default: fallback).withMaximumLightness(maximumLightness)
	}

	/**
	The accent, or the fallback, with at least the lightness, so a see-through tint of a dark accent shows on the dark page. With the chroma, it is a light tint with at most that chroma, so it works as text on a dark tint of the accent, like the text of a secondary button in dark mode.
	*/
	static func accent(fallback: Color, minimumLightness: Double, maximumChroma: Double? = nil) -> Self {
		accent.value(default: fallback).withMinimumLightness(minimumLightness, maximumChroma: maximumChroma)
	}

	/**
	The accent for text on the page background or on a tint of the accent, like the text of a secondary button and the link below the reviews of an app. It is dark in light mode, and a light tint in dark mode, so it has the contrast of text in both, also for a dark accent. The fallback in dark mode is the light blue of the site, which the tint keeps as it is.
	*/
	static let accentText = lightDark(.accent(fallback: .primary(700), maximumLightness: 0.5), .accent(fallback: .primary(200), minimumLightness: 0.86, maximumChroma: 0.09))

	/**
	The accent for small marks on the page background, like the numbers of steps and the current dot of a carousel. It is dark enough on white, and the accent itself in dark mode, so an app page shows the color of its icon in both.
	*/
	static let accentMark = lightDark(.accent(fallback: .primary(600), maximumLightness: 0.6), darkModeAccent)

	/**
	The accent in dark mode, where the lighter brand color is the fallback, so it stands out on the dark background.
	*/
	static let darkModeAccent = accent.value(default: .primary(400))

	/**
	The accent of a see-through tint on the light page, like the underline of a link and the fill of a card under the pointer, with the brand color as the fallback. The lightness is limited, so a light accent, like yellow, still shows on white.
	*/
	static let lightModeTintAccent = accent(fallback: .primary(500), maximumLightness: 0.65)

	/**
	The accent of a see-through highlight on the dark page, like the selection and the section that a link opens (``Style/targetHighlight(_:)``). A dark accent, like the purple of Short Run, gets some lightness, so the highlight shows, but does not glare. The blue of the site and the light accents keep their color.
	*/
	static let darkModeHighlightAccent = accent(fallback: .primary(400), minimumLightness: 0.6)

	/**
	The see-through fill of the selection, in the accent of the page, so the text keeps its color. Also for text that the page marks, like the section that a link opens (``Style/targetHighlight(_:)``) and the words of a filter.
	*/
	static let selectionFill = lightDark(pageAccent.opacity(0.22), darkModeHighlightAccent.opacity(0.35))

	/**
	The see-through fill of the section of an app page that the visitor is in, like “FAQ” in the navigation of the app (``AppSecondaryNavigation``) and in the menu of the site header on phones. In dark mode, a dark accent gets the lightness of the selection (``darkModeHighlightAccent``), so the fill shows on all app pages.
	*/
	static let currentSectionFill = lightDark(pageAccent.opacity(0.16), darkModeHighlightAccent.opacity(0.16))

	/**
	The accent, with the brand color as the fallback, for tints of the accent in both modes, like the light of a card and the fill of a secondary button.
	*/
	static let pageAccent = accent.value(default: .primary(500))

	/**
	A color for light mode and one for dark mode.
	*/
	struct LightDark {
		let light: Color
		let dark: Color
	}

	/**
	The value of a palette shade, like `oklch(18.8% .004 286)` for `.gray(950)`, for places that cannot use custom properties, like the `theme-color` meta tag. Other colors are returned as they are.
	*/
	var resolved: Self {
		for palette in Palette.allCases {
			for (shade, value) in palette.shades where palette.color(shade) == self {
				return value
			}
		}

		return self
	}

	static let primaryText = SemanticColor.primaryText.color
	static let bodyText = SemanticColor.bodyText.color
	static let secondaryText = SemanticColor.secondaryText.color
	static let link = SemanticColor.link.color
	static let separator = SemanticColor.separator.color
	static let pageBackground = SemanticColor.pageBackground.color
	static let card = SemanticColor.card.color
	static let cardHover = SemanticColor.cardHover.color

	/**
	The fill of a block of code in dark mode (``Style/codeSurface()``): the dark page (``SemanticColor/pageBackgroundColors``) with a little more lightness, in its blue hue. So the box is a little lighter than the page, like the other surfaces, and not a black hole, but much darker than a card, as the code is light on dark.
	*/
	static let darkCodeBackground: Self = "oklch(17.5% .012 264)"

	/**
	The fill of a popover in dark mode (``Style/popoverSurface()``): the dark page (``SemanticColor/pageBackgroundColors``) with more lightness, in its blue hue, so a popover looks like part of the page, not a neutral gray box.
	*/
	static let darkPopoverBackground: Self = "oklch(23.2% .012 264)"

	static func gray(_ shade: Int) -> Self {
		Palette.gray.color(shade)
	}

	static func primary(_ shade: Int) -> Self {
		Palette.primary.color(shade)
	}

	static func secondary(_ shade: Int) -> Self {
		Palette.secondary.color(shade)
	}

	static func red(_ shade: Int) -> Self {
		Palette.red.color(shade)
	}

	static func amber(_ shade: Int) -> Self {
		Palette.amber.color(shade)
	}

	static func orange(_ shade: Int) -> Self {
		Palette.orange.color(shade)
	}

	static func teal(_ shade: Int) -> Self {
		Palette.teal.color(shade)
	}

	static func sky(_ shade: Int) -> Self {
		Palette.sky.color(shade)
	}

	static func indigo(_ shade: Int) -> Self {
		Palette.indigo.color(shade)
	}

	static func violet(_ shade: Int) -> Self {
		Palette.violet.color(shade)
	}

	static func emerald(_ shade: Int) -> Self {
		Palette.emerald.color(shade)
	}
}

extension CSSImage {
	/**
	The blue to pink gradient of the site.
	*/
	static let brandGradient = linearGradient(
		.toRight,
		.primary(500),
		.secondary(500),
		in: .oklch
	)

	/**
	The brand gradient, dark enough for white text, like the fill of a gradient button.
	*/
	static let strongBrandGradient = linearGradient(
		.toRight,
		.primary(600),
		.secondary(600),
		in: .oklch
	)

	/**
	The strong brand gradient, darker, for a gradient button under the pointer.
	*/
	static let strongBrandGradientHover = linearGradient(
		.toRight,
		.primary(700),
		.secondary(800),
		in: .oklch
	)

	/**
	The colors of the brand around a circle, through violet, like the ring around my photo on the home page and the about page.
	*/
	static let brandRing = conicGradient(
		.primary(500),
		.violet(500),
		.secondary(500),
		.violet(500),
		.primary(500)
	)
}

// MARK: Text

/**
The text sizes, each with its line height, from the Tailwind scale, and two steps between them that many components use: ``footnote`` (13 px) and ``callout`` (15 px). Use a step, not a new raw size.
*/
enum TextSize {
	case extraSmall

	/**
	Between ``extraSmall`` and ``small``, like the source of a press quote.
	*/
	case footnote

	case small

	/**
	Between ``small`` and ``regular``, like the text of the announcement banner.
	*/
	case callout

	case regular
	case large
	case extraLarge
	case extraLarge2
	case extraLarge3
	case extraLarge4
	case extraLarge5
	case extraLarge6
	case extraLarge8
	case extraLarge9

	/**
	The size and line height of each step of the scale, kept together.
	*/
	private var metrics: (size: LengthPercentage, lineHeight: Double) {
		switch self {
		case .extraSmall:
			(.rootEm(0.75), 1.3333)
		case .footnote:
			(.rootEm(0.8125), 1.5)
		case .small:
			(.rootEm(0.875), 1.4286)
		case .callout:
			(.rootEm(0.9375), 1.5)
		case .regular:
			(.rootEm(1), 1.5)
		case .large:
			(.rootEm(1.125), 1.5556)
		case .extraLarge:
			(.rootEm(1.25), 1.4)
		case .extraLarge2:
			(.rootEm(1.5), 1.3333)
		case .extraLarge3:
			(.rootEm(1.875), 1.2)
		case .extraLarge4:
			(.rootEm(2.25), 1.1111)
		case .extraLarge5:
			(.rootEm(3), 1)
		case .extraLarge6:
			(.rootEm(3.75), 1)
		case .extraLarge8:
			(.rootEm(6), 1)
		case .extraLarge9:
			(.rootEm(8), 1)
		}
	}

	var size: LengthPercentage {
		metrics.size
	}

	var lineHeight: Double {
		metrics.lineHeight
	}
}

/**
The roles of text outside of prose, like the title of a page or the text of a card, so the same kind of text looks the same on every page. Each has a size, a line height, a weight, and a letter spacing that gets tighter for larger text, like the system fonts of Apple platforms. The sizes of titles grow with the screen.
*/
enum TextStyle {
	/**
	The title of a page, like the name of an app.
	*/
	case largeTitle

	/**
	The title of a large part of a page, like the “Get” block at the end of an app page.
	*/
	case title

	/**
	The title of a section, like a heading in prose (`h2`) and ``Section``, so a section in prose looks the same as one outside it.
	*/
	case sectionTitle

	/**
	The title of a small part of a page, like a year of the App Timeline or the newest app on the now page.
	*/
	case title3

	/**
	The title of a part of a section, like a level 3 heading in prose, or of a large card.
	*/
	case title4

	/**
	The title of a card.
	*/
	case headline

	/**
	A short text below a title that says what the page is about.
	*/
	case lead

	/**
	Running text outside of prose, like the text of a card or a quote.
	*/
	case body

	/**
	Small text, like details and captions.
	*/
	case caption

	/**
	The related typography values of each semantic role.
	*/
	private var definition: (size: LengthPercentage, lineHeight: Double, weight: FontWeight?, letterSpacing: Length?) {
		switch self {
		case .largeTitle:
			(.clamp(.rootEm(2.5), .viewportWidth(6), .rootEm(3.75)), 1.04, .bold, .em(-0.032))
		case .title:
			(.clamp(.rootEm(1.875), .viewportWidth(4), .rootEm(2.5)), 1.08, .bold, .em(-0.026))
		case .sectionTitle:
			// 1.5 rem on phones, so “Frequently Asked Questions” fits on one line, and the full size from about 500 px.
			(.clamp(.rootEm(1.5), .viewportWidth(6), .rootEm(1.875)), 1.15, .bold, .em(-0.025))
		case .title3:
			(.rootEm(1.5), 1.3333, .bold, .em(-0.02))
		case .title4:
			(.rootEm(1.375), 1.3, .semibold, .em(-0.015))
		case .headline:
			(.rootEm(1.1875), 1.3, .semibold, .em(-0.01))
		case .lead:
			(.rootEm(1.125), 1.55, nil, nil)
		case .body:
			(.rootEm(1), 1.55, nil, nil)
		case .caption:
			(.rootEm(0.875), 1.5, nil, nil)
		}
	}

	var size: LengthPercentage {
		definition.size
	}

	var lineHeight: Double {
		definition.lineHeight
	}

	/**
	The weight of titles. Running text has none, so it keeps the weight of its parent, like bold text in a bold link.
	*/
	var weight: FontWeight? {
		definition.weight
	}

	/**
	The letter spacing of titles. Running text has none, so it keeps the letter spacing of its parent.
	*/
	var letterSpacing: Length? {
		definition.letterSpacing
	}

	/**
	The extra space between the words of the titles with the tightest letter spacing, as the letter spacing also makes each space narrower, so the words of a large title, like “Goodbye, Node.js Buffer”, do not almost touch.
	*/
	var wordSpacing: Length? {
		switch self {
		case .largeTitle, .title, .sectionTitle:
			.em(0.08)
		case .title3, .title4, .headline, .lead, .body, .caption:
			nil
		}
	}
}

extension Style {
	/**
	Less important text, like captions and metadata: a smaller size and the secondary text color.
	*/
	func secondaryText(_ textStyle: TextStyle = .caption) -> Self {
		self.textStyle(textStyle).color(.secondaryText)
	}

	/**
	Less important text in a size that no role has, like very small text.
	*/
	func secondaryText(_ size: TextSize) -> Self {
		font(size).color(.secondaryText)
	}

	/**
	A text size from the scale, with its line height.
	*/
	func font(_ size: TextSize, weight: FontWeight? = nil) -> Self {
		let style = font(size: size.size, lineHeight: CSSNumber(size.lineHeight))
		return weight.map { style.fontWeight($0) } ?? style
	}

	/**
	The size, line height, weight, and letter spacing of a role of text. Prefer it to ``font(_:weight:)`` when a role fits.

	- Parameter weight: Another weight than the one of the role, like a semibold caption.
	*/
	func textStyle(_ textStyle: TextStyle, weight: FontWeight? = nil) -> Self {
		var style = font(size: textStyle.size, lineHeight: CSSNumber(textStyle.lineHeight))

		if let weight = weight ?? textStyle.weight {
			style = style.fontWeight(weight)
		}

		if let letterSpacing = textStyle.letterSpacing {
			style = style.letterSpacing(letterSpacing)
		}

		if let wordSpacing = textStyle.wordSpacing {
			style = style.wordSpacing(wordSpacing)
		}

		return style
	}

	/**
	The faint edge of a card, with the light at the top in dark mode, and the separator color with more contrast. It is one shadow, so a style that sets its own shadow replaces all of it.
	*/
	func cardEdge() -> Self {
		shadow(.edge(.cardEdge), .cardTopLight)
			.media(.moreContrast) {
				$0.shadow(.edge(.separator))
			}
	}

	/**
	The edges of a card that is as wide as the screen, like a question of a FAQ or the Quick Answer of a guide on a phone: thin lines at its top and bottom, not at the edges of the screen, with the light at the top in dark mode, and the separator color with more contrast.
	*/
	func screenWideCardEdges() -> Self {
		shadow([BoxShadow].horizontalEdges(.cardEdge) + [.cardTopLight])
			.media(.moreContrast) {
				$0.shadow(.horizontalEdges(.separator))
			}
	}

	/**
	On phones, a box in prose as wide as the screen, like the Quick Answer of a guide, an alert, or the trial card, so its text starts where the paragraphs start when its padding is the space of the page: no corners, and only the edges at its top and bottom (``screenWideCardEdges()``). From small tablets, it is an inset box with corners, like code and tables.
	*/
	func screenWideOnPhones() -> Self {
		below(.smallTablet) {
			$0
				.margin(.horizontal, .length(-.pageGutter))
				.cornerRadius(.zero)
				.screenWideCardEdges()
		}
	}

	/**
	Breaks a word that is wider than its column, like a long name in a large title on a phone with large text: with a hyphen where the browser can hyphenate the word, else anywhere. A title that wraps can also get a hyphen at a line break when its words fit, so use it only on titles, where long names are the problem.
	*/
	func breaksLongWords() -> Self {
		hyphenation(true)
			.overflowWrap(.breakWord)
	}

	/**
	The expanded width of SF Pro on Apple platforms, for large display text, like the name on the home page. Other platforms show their regular sans-serif font.
	*/
	func expandedFont() -> Self {
		fontFamily(.expandable)
			.fontWidth(.expanded)
	}

	/**
	A short label above a title, like “Newest App” on a card: small, semibold, and in the link color, not the accent, as small text in the color of some icons is hard to read.
	*/
	func eyebrow() -> Self {
		textStyle(.caption, weight: .semibold)
			.color(.link)
	}

	/**
	The small title of a group of cards in a section, like “Apps” above the numbers of the about page and “Latest Posts” on the now page: the size of the text, semibold, without the tighter letter spacing of headings in prose.
	*/
	func cardGroupTitle() -> Self {
		textStyle(.body, weight: .semibold)
			.letterSpacing(.zero)
			.color(.primaryText)
	}
}

extension FontFamily {
	static let system = Self(raw: #"-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", "Noto Sans", Arial, sans-serif, "Apple Color Emoji", "Segoe UI Emoji", "Segoe UI Symbol", "Noto Color Emoji""#)
	static let monospace = Self.stack(.uiMonospace, .named("SFMono-Regular"), .named("Menlo"), .named("Monaco"), .named("Consolas"), .named("Liberation Mono"), .named("Courier New"), .genericMonospace)

	/**
	SF Pro on Apple platforms, which can be expanded with `font-stretch`.
	*/
	static let expandable = Self.stack(.uiSansSerif, .init(raw: "-apple-system"), .systemUI, .genericSansSerif)

	/**
	SF Pro Rounded on Apple platforms, for numbers that stand out, like the numbers of feature sections.
	*/
	static let rounded = Self.stack(.uiRounded, .named("SF Pro Rounded"), .init(raw: "-apple-system"), .systemUI, .genericSansSerif)

	/**
	New York on Apple platforms, for names in the look of a masthead, like the publications of the press quotes.
	*/
	static let serif = Self.stack(.uiSerif, .named("New York"), .named("Georgia"), .genericSerif)
}

// MARK: Layout

/**
The screen widths where the layout changes, named after the devices that are about that wide. Use them with ``Style/from(_:_:)`` and ``Style/below(_:_:)``, like `.below(.smallTablet)` for phones.
*/
extension Breakpoint {
	/**
	The width of a small phone, where fluid sizes start to grow (384px).
	*/
	static let phone = Self(minimumWidthInRem: 24)

	/**
	A small tablet, or a phone in landscape (640px).
	*/
	static let smallTablet = Self(minimumWidthInRem: 40)

	/**
	A tablet in portrait (768px).
	*/
	static let tablet = Self(minimumWidthInRem: 48)

	/**
	The width where prose (``Style/ColumnWidth/prose``, 48rem) has the space of the page at its sides (``LengthPercentage/pageGutter``), so its boxes can hang into that space and still keep it from the edges of the screen (816px). See ``Style/widerThanProse()``.
	*/
	static let proseWithGutters = Self(minimumWidthInRem: 51)

	/**
	The width where prose has the space at its sides for the numbers of steps, so the circles and the icons of the headings above them hang into it and the text of the steps starts where the paragraphs start, and for the link of a heading before the icon (896px). See ``StepListStyles``.
	*/
	static let proseWithHangingSteps = Self(minimumWidthInRem: 56)

	/**
	A tablet in landscape, or a small laptop (1024px).
	*/
	static let laptop = Self(minimumWidthInRem: 64)

	/**
	The width where prose (``Style/ColumnWidth/prose``, 48rem) has a column of 11rem at its start, and the space of the page (``LengthPercentage/pageGutter``) before that column, like the versions of the release notes (1120px).
	*/
	static let proseWithSideColumn = Self(minimumWidthInRem: 70)

	/**
	A desktop or a large laptop (1280px).
	*/
	static let desktop = Self(minimumWidthInRem: 80)

	/**
	A large desktop screen (1536px).
	*/
	static let largeDesktop = Self(minimumWidthInRem: 96)
}

extension LengthPercentage {
	/**
	The space between the edge of the screen and the content, like the text of a page, the site name in the header, and the footer (1.5rem, 24px). Inside the width of the header and the footer (``Style/pageWidth()``), it is the space at their sides, so the content lines up with theirs.

	It does not grow with larger text, like the margins of iOS do not grow with Dynamic Type, as on a phone, wider margins would leave the larger text less space.
	*/
	static let pageGutter = min(.rootEm(1.5), .pixels(24))

	/**
	The space between the edge of a box in prose and its text, like the FAQ, a table, code, or an alert. A box hangs into the space at the sides of the text by it (``Style/widerThanProse()``), so its text starts where the paragraphs start. It is the space of the page, so a box that is full width on a phone also has its text in line with the text around it.
	*/
	static let boxInset = pageGutter

	/**
	The space between the parts of a page, like the screenshots, the reviews, and the box to get an app on an app page, from the size in `rem` on larger screens. On phones, where a large space is much of the screen, it is 80% of that, and it grows with the width of the screen to the full size at small tablets (``Breakpoint/smallTablet``).
	*/
	static func partSpacing(rootEm size: Double) -> Self {
		.clamp(.rootEm(size * 0.8), .viewportWidth(size / Breakpoint.smallTablet.minimumWidthInRem * 100), .rootEm(size))
	}
}

extension Style {
	/**
	Replaces a semantic color in the element and its descendants, like a darker secondary text on a tinted background, where the ordinary one has too little contrast. The color for more contrast stays, as it is already strong.
	*/
	func replacing(_ semanticColor: SemanticColor, with color: Color) -> Self {
		let style = setting(semanticColor.variable, to: color)

		guard let moreContrast = semanticColor.moreContrast else {
			return style
		}

		return style.media(.moreContrast) {
			$0.setting(semanticColor.variable, to: moreContrast)
		}
	}

	enum ColumnWidth {
		/**
		48rem, the width of prose, so the text is 45rem wide, about 87 characters per line (90 or less on most lines, measured on the general FAQ at 1440 px). The measure is longer than the common 80 characters on purpose, as the long lines suit the text of the site and use the space of large screens. Headers of prose pages use it, so they line up with the text.
		*/
		case prose

		/**
		48rem, for text with other content, like quote cards.
		*/
		case standard

		/**
		64rem, for grids and galleries.
		*/
		case wide

		/**
		72rem, the width of the header and the footer (``Style/pageWidth()``), so the content lines up with theirs, like the app cards.
		*/
		case page

		var maximum: LengthPercentage {
			switch self {
			case .prose:
				.rootEm(48)
			case .standard:
				.rootEm(48)
			case .wide:
				.rootEm(64)
			case .page:
				.rootEm(72)
			}
		}
	}

	/**
	Wider than the prose it is in by ``LengthPercentage/boxInset`` at each side, for boxes, like tables, code, the FAQ, and alerts. With the inset as the padding of the box, its text starts where the paragraphs start. Below ``Breakpoint/proseWithGutters``, the box is as wide as the text, as the space at the sides of the text is then the space of the page, and a box in it would touch the edges of the screen. On phones, code, tables, alerts, and download cards directly in the text go to the edges of the screen instead, without corners, so they have more room (``CodeBlock``, ``ProseStyles/tableContainerStyle``, and ``screenWideOnPhones()``).
	*/
	func widerThanProse() -> Self {
		from(.proseWithGutters) {
			$0.margin(.horizontal, .length(-.boxInset))
		}
	}

	/**
	A centered column of a width, without space at the sides, like a block inside a page that already has it.
	*/
	func centeredColumn(_ width: ColumnWidth) -> Self {
		frame(maxWidth: .length(width.maximum))
			.margin(.horizontal, .auto)
	}

	/**
	The centered column of the content of a page, with the space of the page at the sides (``LengthPercentage/pageGutter``).
	*/
	func contentColumn(_ width: ColumnWidth = .standard) -> Self {
		centeredColumn(width)
			.padding(.horizontal, .pageGutter)
	}

	/**
	A grid of columns where the items of a last row that is not full are centered below the others, like the last two of five items in three columns, so the row has no hole at one side. Each item spans two of twice as many columns, so the items of the last row can start in the middle of a column. A grid can have a smaller count at a smaller screen, like two columns on tablets and three on laptops, as the rules of the larger count replace the rules of the smaller.
	*/
	func balancedColumns(_ count: Int) -> Self {
		var style = gridColumns(count * 2)
			.children("*") {
				$0.gridColumnSpan(2)
			}

		// The rules of the last row are in `:where()`, so they are as specific as the rule of all the items, and the rule of all the items of a larger count replaces them.
		for itemsInLastRow in 1..<count {
			style = style.children(":where(:nth-last-child(\(raw: String(itemsInLastRow))):nth-child(\(raw: String(count))n + 1))") {
				$0.gridColumnSpan(2, from: count - itemsInLastRow + 1)
			}
		}

		return style
	}

	/**
	A row of cards that the visitor swipes on phones, so a few cards do not fill several screens, like the press quotes and the reviews of an app page. Each card is a little narrower than the row, so the next one shows at the side, and the cards snap to the space of the page in front of them (``LengthPercentage/pageGutter``), so the row reaches the edges of the screen when it has the space of the page as its padding. It does not scroll by itself.

	The component makes the row a Tab stop with a name (`tabindex="0"` and `aria-label`), so keyboard users can scroll it, also to a card without a link. The focus of the keyboard shows as a thin edge around the row, as there are no focus rings.
	*/
	func swipeRow(spacing: LengthPercentage) -> Self {
		focusVisible {
			$0.shadow(.edge(.secondaryText))
		}
		.below(.smallTablet) {
			$0
				.hstack(alignment: .start, spacing: spacing)
				.overflow(horizontal: .auto)
				.scrollSnapType(.horizontal, isMandatory: true)
				.scrollPadding(horizontal: .pageGutter)
				// A horizontal swipe on a trackpad at the end does not go back in the history.
				.overscrollBehavior(horizontal: .contain)
				// Room for the shadows of the cards, which the scrolling would cut off.
				.padding(.vertical, .rootEm(1))
				.margin(.vertical, .rootEm(-1))
				.children("*") {
					$0
						.flexShrink(0)
						.frame(width: .percent(84))
						.scrollSnapAlign(.start)
				}
		}
	}

	/**
	Reaches the edges of the screen, out of the space of the page around it (``LengthPercentage/pageGutter``), and has that space as its padding, so its content still starts at the edge of the page, like a row that scrolls sideways on phones, where a cut-off item at the edge of the screen shows that it scrolls.
	*/
	func fullBleed() -> Self {
		padding(.horizontal, .pageGutter)
			.margin(.horizontal, .length(-.pageGutter))
	}

	/**
	The column of the wide parts of an app page, like the press quotes and the reviews in more than two columns, and the box to get the app, so they all have one edge: where there is space at the sides of the text (``Breakpoint/proseWithGutters``), as wide as the content of the header (``ColumnWidth/page``), less the space of the page at the sides (``LengthPercentage/pageGutter``), so they line up with the app cards and the footer below them, also on an iPad in portrait. In a window narrower than the header, the window is the width, so the parts keep the space of the page from its edges. It is the window and not the parent, as a part in a narrower column, like the box to get the app in a guide, keeps the width of its column. With scroll bars that always show, the parts are a few pixels wider than the cards from 816 to about 1170 px, as the width of the window includes the scroll bar. The edge is the edge of the box, so a part that has the space of the page as its padding (``contentColumn(_:)``) has no padding there.
	*/
	func wideAppPartColumn() -> Self {
		from(.proseWithGutters) {
			$0
				.frame(maxWidth: .length(.min(ColumnWidth.page.maximum, .viewportWidth(100)) - .pageGutter * 2))
				.margin(.horizontal, .auto)
		}
	}

	/**
	The centered width of the header, the footer, and other parts that line up with them, 72rem.
	*/
	func pageWidth() -> Self {
		centeredColumn(.page)
			.margin(.vertical, .zero)
	}

	/**
	The space above and below the content of a page, which grows on larger screens. The space below is larger, so the end of the content is clearly apart from the footer.
	*/
	func pagePadding() -> Self {
		padding(top: .rootEm(2), bottom: .rootEm(4))
			.from(.smallTablet) {
				$0.padding(top: .rootEm(4), bottom: .rootEm(6))
			}
			.from(.laptop) {
				$0.padding(top: .rootEm(5), bottom: .rootEm(7))
			}
	}

	/**
	The root of a page with a ``PageHeader``: the centered column, the space of the page, and the space between its parts, so the title and the space below it are the same on every page.
	*/
	func pageColumn(_ width: ColumnWidth = .standard) -> Self {
		contentColumn(width)
			.pagePadding()
			.flowSpacing(.rootEm(2.5))
	}
}

// MARK: Corners, shadows, and motion

/**
The corner radii, from large to small. A box inside a box uses the radius of the outer box minus the padding between them, so the corners stay parallel.
*/
extension LengthPercentage {
	/**
	Large panels, like the “Get” block at the end of an app page (1.75rem).
	*/
	static let panelRadius = rootEm(1.75)

	/**
	The space between the edge of a panel (``panelRadius``) and its content at the sides (2rem).
	*/
	static let panelPadding = rootEm(2)

	/**
	Cards, like app cards and quotes (1.5rem).
	*/
	static let cardRadius = rootEm(1.5)

	/**
	The space between the edge of a card (``cardRadius``) and its content, like in a quote, a link card, and the cards of the now page, so cards of the same kind look the same (1.5rem). It is as large as the radius, so the corners of the content are in the curve of the card. Cards with much content, like app cards, and compact cards, like the apps of the feeds page, have their own.
	*/
	static let cardPadding = rootEm(1.5)

	/**
	The space between the cards of a grid, like the app cards and the cards of the feeds page, so every grid of cards has the same room (1.25rem). The lists in two columns near the cards, like the link lists of the apps page and the guides of an app page, have it between their columns too, so their second column starts where the second column of cards starts.
	*/
	static let cardSpacing = rootEm(1.25)

	/**
	Smaller boxes, like questions in a FAQ (1.25rem).
	*/
	static let boxRadius = rootEm(1.25)

	/**
	Screenshots and other pictures of windows, and blocks of code (0.75rem).
	*/
	static let windowRadius = rootEm(0.75)

	/**
	Form fields, and the boxes of a form next to them, like the files to attach and the help that the feedback page suggests, so they look like one form (0.75rem).
	*/
	static let fieldRadius = rootEm(0.75)

	/**
	Small boxes in a line of text or in a row, like keyboard keys, version numbers, and thumbnails (0.375rem).
	*/
	static let smallRadius = rootEm(0.375)
}

/**
The shadow sizes, from the Tailwind scale.
*/
extension [BoxShadow] {
	static let small = [BoxShadow(y: .pixels(1), blur: .pixels(3), color: .black.opacity(0.1)), BoxShadow(
		y: .pixels(1),
		blur: .pixels(2),
		spread: .pixels(-1),
		color: .black.opacity(0.1)
	)]
	static let medium = [BoxShadow(
		y: .pixels(4),
		blur: .pixels(6),
		spread: .pixels(-1),
		color: .black.opacity(0.1)
	), BoxShadow(
		y: .pixels(2),
		blur: .pixels(4),
		spread: .pixels(-2),
		color: .black.opacity(0.1)
	)]
	static let large = [BoxShadow(
		y: .pixels(10),
		blur: .pixels(15),
		spread: .pixels(-3),
		color: .black.opacity(0.1)
	), BoxShadow(
		y: .pixels(4),
		blur: .pixels(6),
		spread: .pixels(-4),
		color: .black.opacity(0.1)
	)]
	static let extraLarge = extraLarge(color: .black.opacity(0.1))

	/**
	A soft, wide shadow with a thin outline, for things that look like windows, like screenshots and popovers.
	*/
	static let window = [
		// Small enough to fit the padding of the media carousel, which would otherwise cut it off at the sides.
		BoxShadow(
			y: .pixels(16),
			blur: .pixels(40),
			spread: .pixels(-16),
			color: .lightDark("oklch(25% .05 264 / 30%)", .black.opacity(0.7))
		),
		BoxShadow(y: .zero, spread: .pixels(1), color: .lightDark(.black.opacity(0.08), .white.opacity(0.1))),
	]

	static func extraLarge(color: Color) -> Self {
		[BoxShadow(
			y: .pixels(20),
			blur: .pixels(25),
			spread: .pixels(-5),
			color: color
		), BoxShadow(
			y: .pixels(8),
			blur: .pixels(10),
			spread: .pixels(-6),
			color: color
		)]
	}
}

extension BoxShadow {
	/**
	A thin line inside the edge of the element, like the faint edge of a card, which gives a light fill a clear outline, like the materials of Apple platforms.
	*/
	static func edge(_ color: Color) -> Self {
		Self(
			y: .zero,
			spread: .pixels(1),
			color: color,
			isInset: true
		)
	}

	/**
	In dark mode, the top edge of a card catches a little light, like the glass of the primary button (``Style/cardSurface(isInteractive:)``).
	*/
	static let cardTopLight = Self(y: .pixels(1), color: .lightDark(.transparent, .white.opacity(0.08)), isInset: true)
}

extension [BoxShadow] {
	/**
	Thin lines inside the top and bottom edges of the element, like ``BoxShadow/edge(_:)`` without the sides, for a box that is as wide as the screen.
	*/
	static func horizontalEdges(_ color: Color) -> Self {
		[
			BoxShadow(y: .pixels(1), color: color, isInset: true),
			BoxShadow(y: .pixels(-1), color: color, isInset: true),
		]
	}
}

extension Color {
	/**
	The faint edge of a card (``Style/cardSurface(isInteractive:)``).
	*/
	static let cardEdge = lightDark(.black.opacity(0.04), .white.opacity(0.06))
}

/**
The theme’s one-run timing values, shared with its animation factories.
*/
extension AnimationTiming {
	/**
	A quick color or state change.
	*/
	static let stateChange = Self.default(duration: .milliseconds(150))

	/**
	A quick overshooting change with the default duration.
	*/
	static let pop = pop(duration: .milliseconds(250))

	/**
	An overshooting change with the given duration.
	*/
	static func pop(duration: Duration) -> Self {
		timingCurve(
			0.34,
			1.56,
			0.64,
			1,
			duration: duration
		)
	}

	/**
	The timing of a collapsible section opening or closing.
	*/
	static let disclosure = Self.default(duration: .milliseconds(250))
}

extension Animation {
	/**
	A quick change from one state to another, like the color of a link while the pointer is over it.
	*/
	static let stateChange = Self(timing: .stateChange)

	/**
	A quick change that goes a little past the end and settles back, like the checkmark of a copy button that grows in.
	*/
	static let pop = Self(timing: .pop)

	/**
	A change that goes a little past the end and settles back (``pop``), with another duration, like a very quick one that follows the pointer.
	*/
	static func pop(duration: Duration) -> Self {
		Self(timing: .pop(duration: duration))
	}

	/**
	Opening and closing something, like a question of a FAQ, so its height and its chevron move together.
	*/
	static let disclosure = Self(timing: .disclosure)
}

// MARK: Surfaces

/**
How strong the light of a hovered card is, from 0 to 1. It is registered, so it can fade.
*/
private let cardLight = RegisteredProperty<CSSNumber>(
	"card-light",
	initialValue: 0,
	inherits: false
)

extension Style {
	/**
	The look of a card: a light, see-through fill with a faint edge. A card that links somewhere looks like glass while the pointer is over it, or while the keyboard is on it or on a link in it, like the link of the title of an app card: a soft light in the accent color shines through it, and it glows around its edges. The accent can be set on the card, like the color of the icon of an app card. Nothing moves. A card that links somewhere has no underline, like a link in prose has.
	*/
	func cardSurface(isInteractive: Bool = true) -> Self {
		// TODO: Add `corner-shape: squircle` when Safari and Firefox support it.
		// A faint edge gives the light fill a clear outline, like the materials of Apple platforms. With more contrast, the edge has the color of the separators, which is strong then.
		let style = background(.card)
			.cornerRadius(.cardRadius)
			// In dark mode, the top edge catches a little light, like the glass of the primary button. It is in the same shadow, so a style that sets its own shadow replaces it too.
			.cardEdge()

		guard isInteractive else {
			return style
		}

		// The light is a gradient in the background of the card, which fades in with a registered property. It is not a layer of its own, as Safari moves the text a little while it animates a layer above or below it.
		let accent = Color.pageAccent

		func light(strength: Int) -> CSSImage {
			CSSImage(raw: "radial-gradient(circle at 15% 40%, color-mix(in oklab, \(accent) calc(\(cardLight.value) * \(strength)%), transparent), transparent 70%)")
		}

		// The same look for the pointer, and for the keyboard on the card or on a link in it.
		func lit(_ style: Style) -> Style {
			style
				.setting(cardLight, to: 1)
				.background(.cardHover)
				// The glow around the card, and a thin light edge, like the rim of glass.
				// In dark mode, the edge has the accent at the lightness of the selection, so a dark accent still shows.
				.shadow(.extraLarge(color: .lightDark(accent.opacity(0.07), accent.opacity(0.12))) + [.edge(.lightDark(accent.opacity(0.12), Color.darkModeHighlightAccent.opacity(0.3)))])
		}

		return style
			.noUnderline()
			.setting(cardLight, to: 0)
			.backgroundImage(light(strength: 10), dark: light(strength: 17))
			.transition(.backgroundColor, .shadow, timing: .stateChange)
			.transition(TransitionProperty(cardLight), timing: .default(duration: .milliseconds(300)))
			.hoverOrFocusVisible(lit)
			.descendantFocusVisible(lit)
	}

	/**
	A box next to the fields of a form, like a notice or a file to attach: the fill and the faint edge of a card, with the corners of the fields (``LengthPercentage/fieldRadius``), so they look like one form.
	*/
	func fieldBox() -> Self {
		cardSurface(isInteractive: false)
			.cornerRadius(.fieldRadius)
	}

	/**
	The corners and the soft shadow of a window, with its thin outline, for a picture of a window, a screenshot of an app, or a popover.
	*/
	func windowSurface() -> Self {
		cornerRadius(.windowRadius)
			.shadow(.window)
	}

	/**
	The look of a popover, like a footnote or a QR code: an opaque background, the corners of a window, and the soft shadow and thin outline of a window.
	*/
	func popoverSurface() -> Self {
		windowSurface()
			.background(.white, dark: .darkPopoverBackground)
	}

	/**
	The dark box of a block of code, like a code block: light text on dark, in both modes.
	*/
	func codeSurface() -> Self {
		padding(vertical: .em(1), horizontal: .boxInset)
			.cornerRadius(.windowRadius)
			.overflow(horizontal: .auto)
			// A horizontal swipe on a trackpad at the end does not go back in the history.
			.overscrollBehavior(horizontal: .contain)
			.font(size: ProseStyles.smallTextSize, lineHeight: 1.5)
			.fontWeight(.regular)
			// Keep opening quotes in code from hanging into the preceding space.
			.hangingPunctuation([])
			// Code is often indented with tabs, which are 8 spaces wide by default.
			.declaration(raw: .tabSize, 4)
			.color(.gray(200))
			.background(.gray(800))
			// The code is light on dark in both modes, so the scroll bar is too. The dark background is not `light-dark()`, as that would follow this color scheme.
			.colorScheme(.dark)
			.dark {
				// A little lighter than the page, like the other surfaces, but much darker than a card, with the faint edge of the cards, as the near black page and the box are almost the same.
				$0
					.background(.darkCodeBackground)
					.shadow(.edge(.white.opacity(0.06)))
			}
	}

	/**
	A see-through fill that blurs what is behind it, like the materials of Apple platforms, such as the bar of the site header. The colors behind it are more saturated, like the bars of Apple, so the fill does not wash them out to gray. When the visitor prefers reduced transparency, the fill is opaque and nothing is blurred.

	- Parameter opaque: The fill with reduced transparency, usually the see-through fill without its opacity.
	*/
	func frostedBackground(_ fill: Color, opaque: Color, blur radius: Length) -> Self {
		background(fill)
			.backdropFilter(.saturation(1.8), .blur(radius: radius))
			.reducedTransparency {
				$0
					.background(opaque)
					.backdropFilter()
			}
	}
}

// MARK: Interaction

extension Style {
	/**
	Changes the text color while the pointer is over the element, with a quick transition.
	*/
	func hoverColor(_ color: Color) -> Self {
		transition(.color, timing: .stateChange)
			.hoverOrFocusVisible {
				$0.color(color)
			}
	}

	/**
	Changes the text color while the pointer is over the element, to one color in light mode and another in dark mode.
	*/
	func hoverColor(_ light: Color, dark: Color) -> Self {
		hoverColor(.lightDark(light, dark))
	}

	/**
	Fills the element while the pointer is over it, while it has the focus of the keyboard, or while it is pressed, with a quick transition, like a chip or a row of a list. So a tap on a phone, where nothing hovers, shows the fill too.

	- Parameter color: The text color with the fill, like the primary text color for a control in the secondary color.
	*/
	func hoverFill(_ fill: Color, color: Color? = nil) -> Self {
		let style = transition(.backgroundColor, timing: .stateChange)
			.hoverOrFocusVisibleOrActive {
				$0.background(fill)
			}

		guard let color else {
			return style
		}

		return style.transition(.color, timing: .stateChange)
			.hoverOrFocusVisibleOrActive {
				$0.color(color)
			}
	}

	/**
	The fill and the primary text color of the current item of a set (`aria-current`), like the current page in the navigation. The fill replaces the fill of the focus, so the focus of the keyboard shows as a thin edge.
	*/
	func currentFill(_ fill: Color = .cardHover) -> Self {
		current {
			$0
				.background(fill)
				.color(.primaryText)
				.focusVisible {
					$0.shadow(.edge(.secondaryText))
				}
		}
	}

	/**
	A round card fill with the focus of the keyboard, for a link or a button whose look cannot show the focus in another way, like the site name, which already has the strongest text color. There are no focus rings (``SiteLayout``).
	*/
	func focusFill() -> Self {
		cornerRadius(.capsule)
			.focusVisible {
				$0.background(.card)
			}
	}

	/**
	Brightens the element a little while the pointer is over it, and shrinks and darkens it a little while it is pressed, like the App Store badge. Download badges and large buttons use it, so they feel the same next to each other. It does not grow on hover, as that moves the page.

	- Parameter filters: Filters that the element always has, like a drop shadow, as the brightness replaces the filter of the element.
	*/
	func pressEffect(keeping filters: Filter...) -> Self {
		(filters.isEmpty ? self : filter(filters))
			.transition(.scaleEffect, .filter, timing: .default(duration: .milliseconds(200)))
			.hoverOrFocusVisible {
				$0.filter(filters + [.brightness(1.08)])
			}
			.active {
				$0
					.filter(filters + [.brightness(0.95)])
					.scaleEffect(0.985)
			}
	}

	/**
	On touch screens, a tap area of at least 2.75rem around the center of a small element, like a footnote reference, without moving the layout. It uses `::before`, or `::after` with `usesAfter`, for an element that shows content in `::before`, like the arrow of ``BackLink``.
	*/
	func minimumTapArea(usesAfter: Bool = false) -> Self {
		let area: (Self) -> Self = {
			$0
				.content("")
				.position(.absolute)
				.top(.percent(50))
				.leading(.percent(50))
				.frame(width: .length(.max(.percent(100), .rootEm(2.75))), height: .length(.max(.percent(100), .rootEm(2.75))))
				.offset(x: .percent(-50), y: .percent(-50))
		}

		return media(.coarsePointer) {
			let style = $0.position(.relative)
			return usesAfter ? style.after(area) : style.before(area)
		}
	}
}

// MARK: Links

extension Style {
	/**
	A link that looks like the text around it, without an underline, and has the primary text color under the pointer, like the links of the footer. The parent or the style sets its color, like a secondary color.
	*/
	func quietLink() -> Self {
		noUnderline().hoverColor(.primaryText)
	}

	/**
	The look of a link in running text, like in prose or a notice. The underline is in the accent of the page, like the color of the icon on an app page, at half strength, so a list with many links stays calm. In dark mode, a dark accent gets the lightness of the selection (``Color/darkModeHighlightAccent``), so the underline shows on the dark page. It gets the full accent while the pointer is over the link. Its distance from the text is in `em`, so a small link, like a byline, has its underline as close to the text as a link in the prose (4 px at 18 px).
	*/
	func textLink() -> Self {
		color(.primaryText)
			.fontWeight(.medium)
			.underline(thickness: .pixels(2))
			.underlineColor(.lightDark(Color.lightModeTintAccent.opacity(0.5), Color.darkModeHighlightAccent.opacity(0.55)))
			.underlineOffset(.em(0.22))
			.transition(.underlineColor, timing: .stateChange)
			.hoverOrFocusVisible {
				// In dark mode, the accent with the lightness floor of the underline at rest, so a dark accent does not make the underline darker under the pointer.
				$0.underlineColor(.lightDark(.accent(fallback: .primary(600), maximumLightness: 0.6), Color.darkModeHighlightAccent))
			}
	}

	/**
	Gives the links in a block of text the look of ``textLink()``, like the links in the introduction of a page.
	*/
	func textLinks() -> Self {
		nested("a") {
			$0.textLink()
		}
	}

	/**
	A button that looks like a link in the text (``textLink()``), in the link color, for a short choice in a message, like the corrected name in “Did you mean …?”.
	*/
	func linkButton() -> Self {
		textLink().color(.link)
	}

	/**
	A link to more of something, like all the posts below a post: semibold, in the link color, and underlined only under the pointer or with the focus of the keyboard.
	*/
	func moreLink() -> Self {
		fontWeight(.semibold)
			.color(.link)
			.noUnderline()
			.hoverOrFocusVisible {
				$0.underline()
			}
	}

	/**
	The arrow after a link (``trailingArrow(_:)``), which says where the link goes.
	*/
	enum TrailingArrow: String {
		case page = "→"
		case topOfPage = "↑"
		case otherSite = "↗"
	}

	/**
	The arrow after a link, like “All Posts →” or “Back to Top ↑”, only on the screen, so the name of the link is its text.
	*/
	func trailingArrow(_ arrow: TrailingArrow = .page) -> Self {
		after {
			$0.content("\u{00A0}\(arrow.rawValue)", alternativeText: "")
		}
	}

	/**
	A card that is not a link, like a stat card or a review: the padding of a card and its look without the light under the pointer (``cardSurface(isInteractive:)``).
	*/
	func plainCard() -> Self {
		padding(.cardPadding)
			.cardSurface(isInteractive: false)
	}

	/**
	A small card that is a link, with an icon next to a short name, like a card of the release notes on the feeds page or a shared shortcut (``ShortcutCard``).
	*/
	func compactCard() -> Self {
		// A compact card has the corners of a box, so they are parallel to the corners of the icon, which is close to the edge.
		cardSurface()
			.cornerRadius(.boxRadius)
			.hstack(alignment: .center, spacing: .rootEm(0.75))
			.padding(.rootEm(0.75))
	}

	/**
	The link of a row of a list, like a commit on the now page or an npm package: each row is one link, so its name does not need the underline of a link in text, which would make the list a stack of underlines. It has the weight of a title, and the color of links under the pointer.
	*/
	func rowLink() -> Self {
		noUnderline()
			.fontWeight(.semibold)
			.color(.primaryText)
			.hoverColor(.link)
	}

	/**
	The link of the name of a card, like the name of an app card (``AppCard``): it covers the card, so the whole card is the link, but its name is only its text. It has the color of the name, without an underline. The card is the positioned parent.
	*/
	func cardCoveringLink() -> Self {
		inherits(.color)
			.noUnderline()
			.after {
				$0
					.content("")
					.position(.absolute)
					.inset(.zero)
					.cornerRadius(.cardRadius)
			}
	}

	/**
	A card that is a link, like the newest app on the now page: its content in a row, without the look of a link in prose, as the whole card is the link, and its icons, like a chevron, in a quiet color.
	*/
	func linkCard() -> Self {
		hstack(alignment: .center, spacing: .rootEm(1.25))
			.padding(.cardPadding)
			.cardSurface()
			.fontWeight(.regular)
			.color(.primaryText)
			.children(Icon.selector) {
				$0
					.flexShrink(0)
					.color(.secondaryText)
					// The ink of the chevron is only the middle of its box, so the negative margin puts the end of the ink at the padding, like the start of the card on the other side. The same margin as the chevron of the FAQ rows.
					.margin(.trailing, Icon.chevronTrailingMargin)
			}
	}

	/**
	The pink underline of the link to the current page or section (`aria-current`). It fades in, like when the scroll spy moves to the next section.
	*/
	func currentPageUnderline() -> Self {
		underline(color: .transparent, thickness: .pixels(3))
			.underlineOffset(.pixels(7))
			.transition(.underlineColor, timing: .easeInOut(duration: .milliseconds(500)))
			.current {
				$0.underlineColor(.secondary(500))
			}
			// Forced colors replace the transparent color, so only the current link keeps an underline.
			.media(.forcedColors) {
				$0.nested("&:not([aria-current])") {
					$0.noUnderline()
				}
			}
	}
}

// MARK: Pills, chips, and buttons

extension Style {
	/**
	A link in a navigation bar as a pill, in the caption size, like the chips of the site: the card fill under the pointer, and a stronger fill for the current page or section (`aria-current`). The pill has its own size, so the links of the site navigation and of the navigation of an app, which replaces it, have the same size.

	- Parameter currentFill: The fill of the current link, like a tint of the accent of an app page.
	*/
	func navigationPill(currentFill: Color = .cardHover) -> Self {
		padding(vertical: Self.navigationPillPadding, horizontal: .rootEm(0.75))
			.cornerRadius(.capsule)
			.textStyle(.caption, weight: .medium)
			.hoverFill(.card, color: .primaryText)
			.currentFill(currentFill)
	}

	/**
	The space above and below the text of a pill of the navigation, and around the icon of a button next to it.
	*/
	private static let navigationPillPadding = LengthPercentage.rootEm(0.375)

	/**
	A quiet button or link with only an icon, like the contact link and the menu button of the header: the icon in the secondary color, which only shows a round fill under the pointer or with the focus of the keyboard. On touch screens, it gets a larger target without moving the layout.

	- Parameter hoverFill: The fill under the pointer, like the stronger ``Color/cardHover`` for a button on a card, where the card fill would not show.
	- Parameter isOutset: Whether the fill goes beyond the icon without taking space, so a row with a title and the button stays as high as the title, and the icon lines up with the edge of the text.
	*/
	func iconButton(hoverFill: Color = .card, isOutset: Bool = false) -> Self {
		let padding = Self.navigationPillPadding
		// A circle as high as the pills of the navigation next to the icon links of the header (``navigationPill(currentFill:)``): one line of their text and their padding, whatever the size of the icon.
		let height = BoxSize.length(LengthPercentage.lineHeight(1) + padding * 2)
		let base = isOutset ? self : textStyle(.caption).frame(minWidth: height, minHeight: height)
		let style = base
			.hstack(alignment: .center, justification: .center, isInline: true)
			.padding(padding)
			// A larger target for fingers, without moving the layout.
			.media(.coarsePointer) {
				$0
					.padding(padding * 2)
					.margin(.length(isOutset ? padding * -2 : padding * -1))
			}

		return (isOutset ? style.margin(.length(padding * -1)) : style)
			// Round, like the pills of the navigation next to the icon links of the header.
			.cornerRadius(.capsule)
			.color(.secondaryText)
			.hoverFill(hoverFill, color: .primaryText)
			// Like the current page in the navigation.
			.currentFill()
	}

	/**
	A round button with a “×” that closes or removes something, like the close button of a dialog, the button that hides “Related Help” on the feedback page, and the button that removes a file to attach, so they all look the same: the quiet fill of a chip, which is stronger under the pointer. Its icon is ``Icon/closeButtonIcon``. The parent places it.
	*/
	func closeButton() -> Self {
		hstack(alignment: .center, justification: .center)
			.flexShrink(0)
			.padding(.rootEm(0.375))
			.cornerRadius(.capsule)
			.color(.secondaryText)
			.background(.card)
			.hoverFill(.cardHover, color: .primaryText)
	}

	/**
	A small, quiet capsule, like a link in a row of links, such as the categories on the apps page and the sections of an app page, so the main button of a page stays the only strong color.

	- Parameter isInteractive: Whether it reacts to the pointer. Use `false` for a static label.
	- Parameter hasIcon: Whether it has an icon before its text, like the social links. The icon is in line with the text, and the chip has a little less padding at the sides, as the icon has some space of its own.
	*/
	func chip(isInteractive: Bool = true, hasIcon: Bool = false) -> Self {
		var style = padding(vertical: .rootEm(0.375), horizontal: .rootEm(hasIcon ? 0.75 : 0.875))
			.cornerRadius(.capsule)
			.textStyle(.caption, weight: .medium)
			.textWrap(.nowrap)
			.color(.bodyText)
			.background(.card)

		if hasIcon {
			style = style.hstack(alignment: .center, spacing: .rootEm(0.375), isInline: true)
				// As tall as a chip with text, also when the icon is alone and shorter than a line of text.
				.frame(minHeight: .length(LengthPercentage.lineHeight(1) + .rootEm(0.75)))
		}

		guard isInteractive else {
			return style
		}

		// Without the underline of links in prose.
		return style
			.noUnderline()
			.hoverFill(.cardHover, color: .primaryText)
	}

	/**
	A small, quiet capsule with a state, like the date the now page was updated. It is smaller and quieter than ``chip(isInteractive:hasIcon:)``, with secondary text and digits of the same width.
	*/
	func statusChip() -> Self {
		hstack(alignment: .center, isInline: true)
			.margin(.zero)
			.padding(vertical: .rootEm(0.25), horizontal: .rootEm(0.75))
			.cornerRadius(.capsule)
			.textStyle(.caption, weight: .medium)
			.monospacedDigit()
			.color(.secondaryText)
			.background(.card)
	}

	/**
	A green dot before the content of the element, like a status light, for something that is current, like the date the now page was updated. It does not move.
	*/
	func statusLight() -> Self {
		before {
			$0
				.content("")
				// A box, also outside of a stack.
				.display(.inlineBlock)
				.frame(size: .rootEm(0.5))
				.margin(.trailing, .rootEm(0.5))
				.cornerRadius(.circle)
				.background(.emerald(700), dark: .emerald(400))
		}
	}

	/**
	The title or the icon of a copy button, which fades out while the button shows that it copied, so the checkmark (``copiedCheckmark(when:)``) can grow in, in the same cell of a grid.
	*/
	func copyLabel(hiddenWhen copied: some ElementStateSet) -> Self {
		stackedInGrid()
			.transition(.opacity, timing: .stateChange)
			.when(ancestorHas: copied) {
				$0.opacity(0)
			}
	}

	/**
	The checkmark of a copy button, which grows in over its title or icon (``copyLabel(hiddenWhen:)``), while the button shows that it copied.
	*/
	func copiedCheckmark(when copied: some ElementStateSet) -> Self {
		stackedInGrid()
			.hstack(alignment: .center, justification: .center)
			.opacity(0)
			.scaleEffect(0.5)
			.transition(.opacity, .scaleEffect, timing: .pop)
			.when(ancestorHas: copied) {
				$0
					.opacity(1)
					.scaleEffect(1)
			}
	}
}
