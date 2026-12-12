import Elementary
import Foundation
import SiteKit

/**
The app grid, with stats and links to the app categories.
*/
struct AppsPage: Page {
	let content: SiteContent

	var path: RoutePath {
		.apps
	}

	var sitemapEntry: SitemapEntry {
		(content.dailyFeaturedApps + otherApps).listSitemapEntry
	}

	/**
	For search results, the structured data, and the card of the page: the number of apps that a visitor can get, their platforms, and the best known apps, like “55 apps for Mac, iPhone & iPad, Apple Watch, and Apple Vision, like Gifski, Dato, Velja, and Plash, by Sindre Sorhus.”
	*/
	private var description: String {
		// The apps that a visitor can get, like the list of the page and its structured data, not the archived ones, which the stats count.
		"\(content.activeApps.count.formatted(counting: "app")) for \(AppCategory.platformList(in: content))\(content.activeApps.examples(featuring: content.featuredApps)), by \(Site.name)."
	}

	var metadata: PageMetadata {
		PageMetadata(
			title: "Apps",
			description: description,
			feeds: [SiteFeed.newApps.link],
			dataFile: Site.appsJSONPath
		)
	}

	var headerBackground: SiteHeader.Background {
		.transparentAtTop
	}

	/**
	The icons of the apps in the order of the page, and the description of the page.
	*/
	var socialImage: SocialImage {
		.card(
			OpenGraphCard(
				path: OpenGraphCard.path(ofPage: path),
				title: "Quality Crafted Apps",
				subtitle: description,
				artwork: .icons(of: content.dailyFeaturedApps + otherApps, project: content.project),
				description: "Quality Crafted Apps"
			)
		)
	}

	var body: some HTML {
		div {
			section {
				// The main page of the apps keeps its own centered title, unlike the other pages (``PageHeader``).
				header {
					// `apps-glass.js` draws liquid glass on it in the colors of the featured apps. Without WebGL, with reduced motion, and until it draws, the colors are a still gradient.
					canvas(.id(IDs.glass)) {}
						// The colors are data of the build, like the accent of an app card, so they are custom properties in a style of the element.
						.style(settingGlassColors(on:))
						.accessibilityHidden()
						.style(Styles.glass)

					// On phones, “Apps” is larger on its own line, below “Quality Crafted”.
					h1(.id(IDs.title)) {
						span {
							"Quality Crafted"
						}
						.style(Styles.titleText)

						// A space for copied text and screen readers. The flex layout does not show it.
						" "

						span {
							"Apps"
						}
						.style(Styles.titleText, Styles.titleApps)
					}
					.style(Styles.title)

					// The stats are on the glass, so they are stronger than secondary text, with a contrast of at least 5:1 on its brightest color.
					StatList(stats: stats, isCentered: true)
						.style {
							$0.color(.gray(700), dark: .gray(200))
						}

					// The categories as chips below the stats, so visitors find the kind of app they want without opening the menu. The menu is the last chip, so the heading is only the title. The menu leaves out the categories of the chips.
					ChipNavigation(label: "App categories", links: AppCategory.chips.map(\.link), lastChip: .menu(OverflowMenu(label: "More app pages", groups: Self.linkGroups(categories: AppCategory.menuCategories), variant: .chip)))
						.style {
							$0.margin(.top, .rootEm(2))
						}
				}
				.style(Styles.hero)

				// `apps.js` shows it with the number of apps that it shows when the URL has an `exclude` parameter, like from the “More apps” menu of an app.
				p(.id(IDs.filterNotice), .hidden) {
					span(.id(IDs.filterCount)) {}
					" "
					a(.href(.apps)) {
						"Show All \(content.activeApps.count.formatted(.siteNumber))"
					}
				}
				.style(Styles.filterNotice)

				if !content.dailyFeaturedApps.isEmpty {
					section {
						h2 {
							"Featured"
						}
						.style(SectionStyles.title)

						AppGrid(apps: content.dailyFeaturedApps, buildDate: content.buildDate, isAtTop: true)
					}
					.hiddenFromSearchSnippets()
					.style(Styles.grid)
				}

				appSetsSection

				section {
					if !content.dailyFeaturedApps.isEmpty {
						h2 {
							"More Apps"
						}
						.style(SectionStyles.title)
					}

					AppGrid(apps: otherApps, buildDate: content.buildDate, isAtTop: content.dailyFeaturedApps.isEmpty)
				}
				.hiddenFromSearchSnippets()
				.style(Styles.grid)

				linkGroupsSection
			}
			.style(Styles.container)
		}

		JSONScript(
			schema: Schema.ItemList(
				name: "Sindre Sorhus Apps",
				description: description,
				url: path.absoluteURL,
				itemURLs: content.activeAppsWithPages.map(\.path.absoluteURL)
			)
		)

		ModuleScript(#path("/scripts/apps.js"))
		// A page script, not imported by `apps.js`, so it gets the content hash in its URL, and a browser does not keep an old copy after a deploy.
		ModuleScript(#path("/scripts/apps-glass.js"))
	}

	/**
	Sets of apps that work well together for a task (``AppSet``), each a card with the icons of its apps in the fan of the category pages (``IconArc``), its name, a short line, and links to its apps, so a visitor finds a way into the many apps by a task, not only by the platform or the price.
	*/
	@HTMLBuilder
	private var appSetsSection: some HTML {
		let sets = AppSet.available(in: content)

		if !sets.isEmpty {
			section {
				h2 {
					AppSet.sectionTitle
				}
				.style(SectionStyles.title)

				// Keep the list semantics in Safari, as the styles remove its bullets.
				ul(.role(.list)) {
					for (set, apps) in sets {
						li {
							// Screen readers skip the icons, as the links below name the apps.
							div {
								for (index, app) in apps.enumerated() {
									AppIcon(decorative: app, size: 64)
										.style(Styles.setIcon)
										.style(IconArc(index: index, count: apps.count).apply)
								}
							}
							.accessibilityHidden()
							.style {
								$0
									.display(.flex)
									.margin(.bottom, .rootEm(0.75))
							}

							h3 {
								set.title
							}
							.style(Styles.setTitle)

							p {
								set.summary
							}
							.style {
								$0.secondaryText()
							}

							// The apps of the set, as the card has three links, so it is not one link.
							p {
								for (index, app) in apps.enumerated() {
									if index > 0 {
										// A no-break space before the dot, so a line can end with the dot, but not start with it.
										"\u{00A0}· "
									}

									a(.href(app.url)) {
										app.title
									}
								}
							}
							.style(Styles.setApps)
						}
						.style(Styles.set)
					}
				}
				.style(Styles.sets)
			}
			.hiddenFromSearchSnippets()
			.style(Styles.grid)
			.style {
				// Sets can include apps that the visitor excluded from the grid.
				$0.directlyInside("section:has(> \(Styles.filterNotice.selector):not([hidden]))") {
					$0.hidden()
				}
			}
		}
	}

	/**
	The links to the other app pages, side by side from small tablets, like the cards above them, lined up with the cards. Their titles are quiet, like those of the cards, as they are extra content at the end of the page.
	*/
	private var linkGroupsSection: some HTML<HTMLTag.section> {
		section {
			for group in Self.linkGroups(categories: AppCategory.browsable) {
				Prose {
					h2 {
						group.title
					}
					.style(SectionStyles.label)
					// Without the letter spacing and the word spacing of headings in prose, like the labels of the cards.
					.style {
						$0
							.textAlign(.leading)
							.letterSpacing(.zero)
							.wordSpacing(.zero)
					}

					// Keep the list semantics in Safari, as the styles remove its bullets.
					ul(.role(.list)) {
						for link in group.links {
							LinkRow(link: link)
						}
					}
					.style {
						$0.linkRowList()
					}
				}
				// The section already has the space at the sides of the page.
				.style {
					$0.padding(.horizontal, .zero)
				}
			}
		}
		.hiddenFromSearchSnippets()
		.style(Styles.extra)
	}

	/**
	The app categories and more pages about the apps, in the menu next to the title and at the end of the page.

	- Parameter categories: The categories of the “Categories” and “Platforms & Price” groups, as the menu leaves out the categories of the chips.
	*/
	private static func linkGroups(categories: [AppCategory]) -> [LinkGroup] {
		let platformsAndPrices = categories.filter(\.isPlatformOrPrice)

		// What the apps do first, so a visitor who wants a kind of app does not read past the platforms and the prices.
		return [
			LinkGroup(
				title: "Categories",
				links: categories.filter { !$0.isPlatformOrPrice }.map(\.link) + [
					LabeledLink("Open Source", destination: .path(.openSource, fragment: OpenSourceProject.Group.apps.id), description: "Apps with the source code available"),
				]
			),
			// The platforms before the prices, like the title of the group.
			LinkGroup(
				title: "Platforms & Price",
				links: (platformsAndPrices.filter { $0.platform != nil } + platformsAndPrices.filter { $0.platform == nil }).map(\.link)
			),
			LinkGroup(
				title: "More",
				links: [
					.faq,
					.guides,
					.feedback,
					.tinyApps,
					LabeledLink("Random App", destination: .path(.randomApp), description: "One of my apps, picked at random"),
					.appTimeline,
					.wallOfLove,
					.olderVersions,
					LabeledLink("RSS Feed for New Apps", destination: .path(.feeds), description: "Get notified about new apps I publish"),
					.discounts,
					// Intentionally left out for now.
					// LabeledLink("Affiliates", destination: .path(.affiliates), description: "Earn money by promoting my apps"),
					.termsOfUse,
					LabeledLink(AppCategory.archived.title, destination: .path(AppCategory.archived.path), description: AppCategory.archived.summary),
				]
			),
		]
	}

	/**
	The apps below the featured apps, newest first.
	*/
	private var otherApps: [App] {
		let featuredSlugs = Set(content.dailyFeaturedApps.map(\.slug))
		return content.activeApps.filter { !featuredSlugs.contains($0.slug) }
	}

	/**
	Sets the colors of the glass behind the title, as custom properties: the accent colors of the featured apps, between the violet and the pink of the brand gradient, so the glass matches “Apps”. A missing accent color is the blue of the brand.
	*/
	private func settingGlassColors(on style: Style) -> Style {
		let accentColors = content.dailyFeaturedApps.compactMap(\.tint)

		func accentColor(_ index: Int) -> Color {
			accentColors.indices.contains(index) ? accentColors[index] : .primary(500)
		}

		var style = style

		for (variable, color) in zip(Self.glassColors, [accentColor(0), .violet(500), accentColor(1), .secondary(500), accentColor(2)]) {
			style = style.setting(variable, to: color)
		}

		return style
	}

	private var stats: [String] {
		[
			// The apps of the grid below, like the description of the page, `apps.md`, and `llms.txt`, so the page has one number of apps. The about page and the App Timeline count all the apps that were made, also the archived ones.
			content.activeApps.count.formatted(counting: "app"),
			content.yearsOfCraft.map { "\($0.formatted(counting: "year")) of craft" },
			content.settings.appUserCount.approximateCount(counting: "user"),
			"\(content.settings.supportEmailCount.approximateCount) support emails answered",
		]
		.compactMap(\.self)
	}
}

extension AppsPage {
	/**
	The colors of the glass behind the title, from left to right. `apps-glass.js` reads them.
	*/
	fileprivate static let glassColors = (1...5).map { StyleVariable<Color>("glass-color-\($0)") }

	/**
	How strong the light on the title is. It is registered, so it fades in and out.
	*/
	fileprivate static let titleLight = RegisteredProperty<Percentage>("title-light", initialValue: .percent(0))

	/**
	Where the pointer is on a part of the title, for the light. `apps.js` sets them.
	*/
	fileprivate static let lightX = StyleVariable<LengthPercentage>("light-x")
	fileprivate static let lightY = StyleVariable<LengthPercentage>("light-y")

	/**
	The IDs that the scripts of the page find elements by.
	*/
	enum IDs: String, ScriptIDSet {
		case filterCount = "apps-filter-count"
		case filterNotice = "apps-filter-notice"
		case glass = "apps-glass"
		case title = "apps-title"
	}

	enum States: String, ElementStateSet {
		case drawing
	}

	enum Styles: String, StyleSet {
		case container
		case hero
		case glass
		case title
		case titleText
		case titleApps
		case grid
		case sets
		case set
		case setIcon
		case setTitle
		case setApps
		case extra
		case filterNotice

		var style: Style {
			switch self {
			case .container:
				Style()
					.padding(.vertical, Self.topPadding)
					.from(.laptop) {
						$0.padding(.vertical, Self.laptopTopPadding)
					}
			case .hero:
				// A stacking context, so the glass is behind the title, but not behind the page. A container, so the size of the title on phones follows the width of its content (`cqi`), which `vw` would not, as it includes a classic scroll bar.
				Style()
					.position(.relative)
					.zIndex(0)
					.containerType(.inlineSize)
					.margin(.bottom, .rootEm(1.25))
					.padding(.horizontal, .pageGutter)
					.textAlign(.center)
					.from(.tablet) {
						$0.margin(.bottom, .rootEm(4))
					}
			case .glass:
				// It starts at the top of the page, behind the site header and the space above the title, and ends above the app grid. The glass and the still gradient fade out before its sides and its bottom.
				Style()
					.position(.absolute)
					.top(.length(-Self.topPadding - SiteHeader.height))
					.leading(.zero)
					.trailing(.zero)
					.zIndex(-1)
					.frame(width: .percent(100), height: .length(.percent(100) + Self.topPadding + SiteHeader.height), maxWidth: .rootEm(110))
					.margin(.horizontal, .auto)
					.allowsHitTesting(false)
					.backgroundImage(
						Self.glassField(0, x: 24, y: 54),
						Self.glassField(1, x: 37, y: 46),
						Self.glassField(2, x: 50, y: 52),
						Self.glassField(3, x: 63, y: 48),
						Self.glassField(4, x: 76, y: 54)
					)
					.when(States.drawing) {
						$0.backgroundImage(.none)
					}
					.from(.laptop) {
						$0
							.top(.length(-Self.laptopTopPadding - SiteHeader.height))
							.frame(height: .length(.percent(100) + Self.laptopTopPadding + SiteHeader.height))
					}
			case .title:
				// The expanded width of SF Pro on Apple platforms, like the name on the home page. On phones, the size makes “Quality Crafted” fill the line. With the zoom of the browser, the line gets narrower in CSS pixels, so the minimum, half the maximum, keeps the title at least as large at 200% zoom as without zoom. Then it is wider than the line, so it wraps (``titleText``).
				Style()
					.vstack(alignment: .center, spacing: .em(0.12))
					.margin(.bottom, .rootEm(1.5))
					.expandedFont()
					.font(size: .clamp(.rootEm(1.25), .containerInlineSize(100) * (1 / 7.8), .rootEm(2.5)))
					.lineHeight(1)
					.bold()
					.letterSpacing(.em(-0.05))
					// The title is a decoration, so a click or a drag on it does not select it.
					.textSelection(.disabled)
					// A soft shadow of a few faint layers, each with a larger offset and blur than the one before, so it fades smoothly. It is a filter, not a text shadow, as a text shadow draws over the background that colors the letters of the lit title.
					.filter(
						.dropShadow(Shadow(y: .pixels(1), blur: .pixels(1), color: .lightDark(.black.opacity(0.07), .black.opacity(0.3)))),
						.dropShadow(Shadow(y: .pixels(2), blur: .pixels(3), color: .lightDark(.black.opacity(0.07), .black.opacity(0.3)))),
						.dropShadow(Shadow(y: .pixels(5), blur: .pixels(10), color: .lightDark(.black.opacity(0.07), .black.opacity(0.3))))
					)
					.setting(AppsPage.titleLight, to: .percent(0))
					.transition(TransitionProperty(AppsPage.titleLight), timing: .default(duration: .milliseconds(500)))
					.media(Self.litTitle) {
						$0.hover {
							$0.setting(AppsPage.titleLight, to: .percent(35))
						}
					}
					.media(Self.litTitle && .dark) {
						$0.hover {
							$0.setting(AppsPage.titleLight, to: .percent(60))
						}
					}
					.from(.smallTablet) {
						$0
							.flexDirection(.row)
							.justifyContent(.center)
							.gap(.em(0.22))
							.fluidFontSize(
								fromRem: 3.25,
								toRem: 4.5,
								between: .smallTablet,
								and: .laptop
							)
					}
			case .titleText:
				// One plain color, so the color comes from the glass behind it. It is one line at every width, as its size follows the width, but it wraps when the letters are wider, like with the larger letter spacing that some readers set.
				Style()
					.textWrap(.balance)
					.color(.primaryText)
					.media(Self.litTitle) {
						$0
							.color(.transparent)
							// The letters are the text color, as a background layer below the light. The light is tinted, like light through the glass, as a white light would not show on the white letters of dark mode.
							.backgroundImage(Self.light(.lightDark(.primary(500).mix(with: .secondary(500), amount: .percent(30)), .primary(300).mix(with: .secondary(400), amount: .percent(40)))), .linearGradient(.toRight, .primaryText, .primaryText))
							.backgroundClip(.text)
							// The background only fills the box, and with the tight lines and letters, the descenders and the last letter of some fonts, like Segoe UI on Windows, reach out of it and would be cut off. The padding makes the box larger, and the negative margin keeps the layout.
							.padding(vertical: .em(0.2), horizontal: .em(0.1))
							.margin(vertical: .length(-.em(0.2)), horizontal: .length(-.em(0.1)))
					}
			case .titleApps:
				Style()
					.font(size: .em(2.1))
					.letterSpacing(.em(-0.05))
					.from(.smallTablet) {
						$0.font(size: .em(1))
					}
			case .grid:
				// The cards line up with the content of the header and the footer, like on the other pages with app cards.
				Style()
					.contentColumn(.page)
					.margin(top: .rootEm(2.5), horizontal: .auto, bottom: .rootEm(3))
			case .sets:
				// One card in a row on phones, where two cards are too narrow for the fan of three icons, two from small tablets, and four from laptops. Not `plainList()`, as its rule for the items would win over the card style of each item.
				Style()
					.margin(.zero)
					.padding(.zero)
					.listStyle(.none)
					.grid(columns: 1)
					.gap(.cardSpacing)
					.from(.smallTablet) {
						$0.gridColumns(2)
					}
					.from(.laptop) {
						$0.gridColumns(4)
					}
			case .set:
				Style()
					.plainCard()
					.vstack(spacing: .rootEm(0.25))
					.frame(minWidth: .zero)
			case .setIcon:
				// Slightly overlapped, like the icons at the top of a category page, and smaller on phones. In pixels, so they do not grow with larger text.
				Style()
					.frame(size: .pixels(40))
					.margin(.leading, .pixels(-6))
					.firstChild {
						$0.margin(.leading, .zero)
					}
					.from(.smallTablet) {
						$0.frame(size: .pixels(52))
					}
			case .setTitle:
				Style()
					.textStyle(.headline)
					.color(.primaryText)
			case .setApps:
				// The links are the last line of the card, like the links of a card of the about page.
				Style()
					.margin(.top, .auto)
					.padding(.top, .rootEm(0.5))
					.secondaryText()
					.textLinks()
					// A name of an app is one unit, below its one icon, so a line breaks only between two names.
					.descendants("a") {
						$0.textWrap(.nowrap)
					}
			case .extra:
				Style()
					.contentColumn(.page)
					// The padding of the container is the space below.
					.margin(top: .rootEm(7.5), horizontal: .auto, bottom: .zero)
					.grid(columns: 1)
					// The space between the columns of the cards (``LengthPercentage/cardSpacing``), so the second list starts at the second column of cards.
					.gap(row: .rootEm(2.5), column: .cardSpacing)
					// “More” is in the second column, next to the two groups of categories, from the width where the cards have two columns.
					.from(.smallTablet) {
						$0
							.gridColumns(2)
							.children(":last-child") {
								$0
									.gridColumnSpan(1, from: 2)
									.gridRowSpan(2, from: 1)
							}
					}
			case .filterNotice:
				Style()
					.margin(.bottom, .rootEm(1))
					.padding(.horizontal, .pageGutter)
					.secondaryText()
					.textAlign(.center)
					.textLinks()
			}
		}

		/**
		The space above the title, which the glass extends into. The container has the same space below the content.
		*/
		private static let topPadding = LengthPercentage.rootEm(4)
		private static let laptopTopPadding = LengthPercentage.rootEm(5)

		/**
		Devices where a light follows the pointer over the title: a mouse or a trackpad, for visitors who allow motion.
		*/
		private static let litTitle = MediaCondition.hover && .finePointer && .allowsMotion

		/**
		A soft light at the pointer, like light on glass, as the top background layer of the letters. It is as strong as ``AppsPage/titleLight``.
		*/
		private static func light(_ color: Color) -> CSSImage {
			.radialGradient(.circle(radius: .em(2.5), at: .init(x: AppsPage.lightX.value(default: .percent(50)), y: AppsPage.lightY.value(default: .percent(50)))), Color.transparent.mix(with: color, amount: AppsPage.titleLight.value), .transparent)
		}

		/**
		A soft field in one of the colors of the glass, for the still gradient.
		*/
		private static func glassField(_ index: Int, x: Double, y: Double) -> CSSImage {
			let color = AppsPage.glassColors[index].value(default: .primary(500))
			return .radialGradient(.ellipse(radiusX: .percent(24), radiusY: .percent(46), at: .init(x: .percent(x), y: .percent(y))), .lightDark(color.opacity(0.28), color.opacity(0.4)), .transparent)
		}
	}
}

extension SiteContent {
	/**
	The featured apps (``featuredApps``), which the apps page shows first, in an order that changes every day, so each of them is sometimes first.
	*/
	var dailyFeaturedApps: [App] {
		var generator = SeededRandomNumberGenerator.daily("featured-apps", on: buildDate)
		return featuredApps.shuffled(using: &generator)
	}
}
