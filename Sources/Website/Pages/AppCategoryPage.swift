import Elementary
import Foundation
import SiteKit

/**
The apps of a category, like the free apps, as cards like on the apps page.
*/
struct AppCategoryPage: Page {
	let category: AppCategory
	let content: SiteContent

	var path: RoutePath {
		category.path
	}

	var sitemapEntry: SitemapEntry {
		category.apps(in: content).listSitemapEntry
	}

	private var description: MarkdownDocument {
		MarkdownDocument(parsing: category.description, options: .site)
	}

	/**
	The description of the page says how many apps it has and names the best known ones, as the text at the top of the page is short, like “I love making menu bar apps.”
	*/
	var metadata: PageMetadata {
		PageMetadata(
			title: category.title,
			description: category.searchDescription(apps: category.apps(in: content), featuredApps: content.featuredApps),
			feeds: [SiteFeed.newApps.link]
		)
	}

	var socialImage: SocialImage {
		.card(OpenGraphCard(category: category, apps: category.apps(in: content), featuredApps: content.featuredApps, project: content.project))
	}

	/**
	The short name on the chips, like “Dev Tools”, as the title of some categories does not have it, like “Apps for Developers”. The page of the paid apps says how buying works, so it also answers a search like “subscription”.
	*/
	var searchKeywords: [String] {
		[category.name] + (category == .paid ? ["one-time purchase", "subscription", "lifetime"] : [])
	}

	var body: some HTML {
		section {
			// The featured apps first, in the order of the apps page today, like the description of the page, which names them first.
			let apps = category.apps(in: content).startingWith(content.dailyFeaturedApps)

			// A visitor from a search result can get to the other apps without the menu of the header.
			BackLinkRow(.allApps)

			// The icons of the first apps, so the page starts with the family of apps. Screen readers skip them, as the cards below have the same apps.
			if !apps.isEmpty {
				let iconApps = apps.prefix(7)

				div {
					for (index, app) in iconApps.enumerated() {
						AppIcon(decorative: app, size: 64, isAboveFold: true)
							.style(Styles.icon)
							.style(IconArc(index: index, count: iconApps.count).apply)
					}
				}
				.accessibilityHidden()
				.style(Styles.icons)
				.style {
					$0.before {
						$0.backgroundImage(Self.glow(of: iconApps))
					}
				}
			}

			PageHeader(title: category.title) {
				description.inlineContent
			}

			let appGroups = groups(of: apps)

			if apps.isEmpty {
				p {
					"No apps found."
				}
			} else if appGroups.count > 1 {
				// The names of the apps are level 3 headings, below the title of their group.
				for (index, group) in appGroups.enumerated() {
					Section(group.title(in: category), id: ElementID(group.category?.rawValue ?? "more"), link: group.category?.path) {
						AppGrid(
							apps: group.apps,
							buildDate: content.buildDate,
							isAtTop: index == 0,
							category: category
						)
					}
					.style(Styles.group)
				}
			} else {
				// Right below the title of the page, so the names of the apps are level 2 headings.
				AppGrid(
					apps: apps,
					buildDate: content.buildDate,
					isAtTop: true,
					headingLevel: .h2,
					category: category
				)
			}

			let appReviews = reviews(of: apps)

			if !appReviews.isEmpty {
				section {
					h2 {
						"What Users Say"
					}
					.style(SectionStyles.label)

					div {
						for entry in appReviews {
							QuoteFigure(kind: .review(entry.review), app: entry.app)
						}
					}
					.style(Styles.reviews)

					p {
						a(.href(.reviews)) {
							"More on the Wall of Love"
						}
						.style {
							$0
								.moreLink()
								.trailingArrow()
						}
					}
					.style {
						$0
							.margin(.top, .rootEm(1.5))
							.textAlign(.center)
					}
				}
				.style {
					$0.margin(.top, .rootEm(5))
				}
			}

			if let footer = category.footer {
				div {
					switch category {
					case .free:
						reviewInvitation(apps: apps)
					case .paid:
						purchaseFactCards
					default:
						EmptyHTML()
					}

					p {
						MarkdownDocument(parsing: footer, options: .site).inlineContent
					}
					.style {
						$0
							.secondaryText()
							.textLinks()
							.textWrap(.balance)
					}
				}
				.style(Styles.footer)
			}
		}
		.style(Styles.root)
	}

	/**
	A part of the apps of the page under a heading, like the clock and calendar apps of the menu bar apps (``groups(of:)``).
	*/
	private struct AppGroup {
		/**
		The hand-picked category of the apps, or `nil` for the other apps of the page.
		*/
		let category: AppCategory?

		let apps: [App]

		/**
		The title of the category, like “Clock & Calendar Apps”, or “More Menu Bar Apps” for the other apps.
		*/
		func title(in pageCategory: AppCategory) -> String {
			category?.title ?? "More \(pageCategory.title)"
		}
	}

	/**
	The apps of the menu bar page in groups by their hand-picked category (``HandPickedCategory``), like the clock and calendar apps, so similar apps are next to each other, and the other apps in “More Menu Bar Apps” at the end. A category needs 3 or more of the apps to be a group, and an app with two categories is in the group of the first, in the order of the cases. Only the menu bar page has groups, as it has the most apps of many kinds. One group, the apps as they are, on the other pages.
	*/
	private func groups(of apps: [App]) -> [AppGroup] {
		guard category == .menuBar else {
			return [AppGroup(category: nil, apps: apps)]
		}

		var otherApps = apps
		var groups = [AppGroup]()

		for handPickedCategory in HandPickedCategory.allCases {
			let groupApps = otherApps.filter { $0.categories.contains(handPickedCategory) }

			guard groupApps.count >= 3 else {
				continue
			}

			groups.append(AppGroup(category: handPickedCategory.category, apps: groupApps))
			otherApps.removeAll { $0.categories.contains(handPickedCategory) }
		}

		if !otherApps.isEmpty {
			groups.append(AppGroup(category: nil, apps: otherApps))
		}

		return groups
	}

	/**
	Three short reviews of the apps of a hand-picked category, like the notes apps, each of another app, so the page does not end at the last card, and a visitor from a search sees what users say. A review has a title and 90 to 230 characters of text, so the three cards have about the same height. The order changes every day, like the featured apps. None when fewer than 3 apps have such a review, or on the pages of the other categories.
	*/
	private func reviews(of apps: [App]) -> [SiteContent.AppReview] {
		guard HandPickedCategory.allCases.contains(where: { $0.category == category }) else {
			return []
		}

		let slugs = Set(apps.map(\.slug))
		var generator = SeededRandomNumberGenerator.daily("category-reviews-\(category.rawValue)", on: content.buildDate)
		let reviews = content.activeAppReviews
			.shuffled(using: &generator)
			.filter {
				slugs.contains($0.app.slug)
					&& $0.review.title != nil
					&& (90...230).contains($0.review.text.count)
			}
			.uniqued(by: \.app.slug)
			.prefix(3)

		return reviews.count == 3 ? Array(reviews) : []
	}

	/**
	The text of the invitation to review a free app, for the page and its Markdown copy.
	*/
	static let reviewInvitationQuestion = "Like one of the apps?"
	static let reviewInvitationText = "A rating or a review on the App Store helps other people find it."

	/**
	The good news about buying the paid apps, with links to the details, for the cards of the page and its Markdown copy.
	*/
	static let purchaseFacts = [
		LabeledLink("Pay once", destination: .path(.faq, fragment: "purchases"), description: "A one-time purchase, without a subscription."),
		LabeledLink("Share with family", destination: .path(.faq, fragment: "family-sharing"), description: "Apps from the App Store work with Family Sharing."),
		LabeledLink("Try it first", destination: .path(.faq, fragment: "free-trial"), description: "Some of the apps have a free trial."),
		LabeledLink("On an older Mac?", destination: .path(.olderVersions), description: "Older versions of the apps are free."),
	]

	/**
	The invitation of the wall of love to rate or review an app on the App Store (``ReviewsPage``), with a menu of the apps of the page, at the end of the free apps, as a review is how a visitor can thank for a free app.
	*/
	private func reviewInvitation(apps: [App]) -> some HTML<HTMLTag.div> {
		div {
			p {
				strong {
					Self.reviewInvitationQuestion
				}

				" \(Self.reviewInvitationText)"
			}

			OverflowMenu(label: "Rate or review an app on the App Store", links: apps.reviewLinks, variant: .picker(title: "Rate or Review…"))
		}
		.style {
			$0
				.vstack(alignment: .center, spacing: .rootEm(0.75))
				.margin(.bottom, .rootEm(2))
				.secondaryText()
		}
	}

	/**
	The facts about buying the paid apps (``purchaseFacts``), as cards that link to the details, at the end of the paid apps, so it is not one gray paragraph.
	*/
	private var purchaseFactCards: some HTML<HTMLTag.ul> {
		// Keep the list semantics in Safari, as the styles remove its bullets.
		ul(.role(.list)) {
			for fact in Self.purchaseFacts {
				li {
					span {
						a(.href(fact.destination)) {
							fact.title
						}
					}
					.style(LinkCard.title)
					.style(Styles.purchaseFactTitle)

					if let description = fact.description {
						span {
							description
						}
						.style {
							$0.secondaryText()
						}
					}
				}
				.style(Styles.purchaseFact)
			}
		}
		.style(Styles.purchaseFacts)
	}

	/**
	A soft, still glow below each icon of the row in the color of its icon (``App/glowColor``), like the glow below the icon of an app page, so the page starts with the colors of its apps. The color is also found for a white icon with a colored glyph and for a colorful icon, so most icons of a row have a glow. An icon without color has none. In dark mode, a dark accent is lighter, like the glow of the app page, so it still shows.
	*/
	private static func glow(of apps: some Collection<App>) -> [CSSImage] {
		// Each icon covers 12px of the 64px of the icon before it (``Styles/icon``).
		let step = 52.0 / 64

		return apps.enumerated().compactMap { index, app in
			app.glowColor.map { tint -> CSSImage in
				// The middle of the icon, as a part of the row, in the layer, which is 50px wider than the row at each side (``Styles/icons``).
				let middle = (0.5 + Double(index) * step) / (1 + Double(apps.count - 1) * step)
				let x = LengthPercentage.pixels(50) + (.percent(100) - .pixels(100)) * middle

				return .radialGradient(
					.ellipse(radiusX: .pixels(75), radiusY: .pixels(65), at: CSSPosition(x: x, y: .percent(60))),
					.lightDark(tint.opacity(0.3), tint.withMinimumLightness(0.6).opacity(0.3)),
					.transparent
				)
			}
		}
	}

	enum Styles: String, StyleSet {
		case root
		case icons
		case icon
		case group
		case reviews
		case footer
		case purchaseFacts
		case purchaseFact
		case purchaseFactTitle

		var style: Style {
			switch self {
			case .root:
				Style()
					.pageColumn(.page)
			case .icons:
				// The space below has room for the lower icons at the ends of the arc, which are up to 15px lower (``icon``).
				// The glow of the accents (``AppCategoryPage/glow(of:)``) is one layer behind the whole row, not one on each icon, as each icon has its own turn and order, so the glow of an icon would cover its neighbors. The row is as wide as its icons, and its own stacking context, so the layer is behind the icons and in front of the page.
				Style()
					.display(.flex)
					.alignItems(.start)
					.frame(width: .fitContent)
					.margin(.bottom, .length(.rootEm(1.5) + .pixels(15)))
					.position(.relative)
					.zIndex(0)
					.before {
						$0
							.content("")
							.position(.absolute)
							.top(.pixels(-40))
							.leading(.pixels(-50))
							.trailing(.pixels(-50))
							.frame(height: .pixels(150))
							.zIndex(-1)
							.filter(.blur(radius: .pixels(14)))
							.allowsHitTesting(false)
					}
			case .icon:
				// Slightly overlapped, and smaller on narrow screens, so all seven fit, also with large text. Each icon is on a slight arc (``IconArc``).
				Style()
					.frame(size: .length(.min(.pixels(64), .viewportWidth(13))))
					.margin(.leading, .length(.max(.pixels(-12), .viewportWidth(-2.5))))
					.firstChild {
						$0.margin(.leading, .zero)
					}
			case .group:
				// The space between the groups of the menu bar apps, like between the topics of the guides.
				Style()
					.directlyAfter(Self.group.selector) {
						$0.margin(.top, .rootEm(4))
					}
			case .reviews:
				// The cards of the wall of love, in a row from tablets, where each card is as tall as the row, so the row ends in one line.
				Style()
					.grid(columns: 1)
					.gap(.cardSpacing)
					.from(.tablet) {
						$0.gridColumns(3)
					}
			case .footer:
				// A quiet, centered end, smaller than the cards. Its paragraphs are balanced (``AppCategoryPage/body``), as they are short and centered, so the last word is not alone on a line.
				Style()
					.margin(.top, .rootEm(4))
					.textAlign(.center)
			case .purchaseFacts:
				// Two cards in a row, also on phones, as their texts are short, and four from laptops. Not `plainList()`, as its rule for the items would win over the card style of each item.
				Style()
					.margin(.zero)
					.padding(.zero)
					.listStyle(.none)
					.grid(columns: 2)
					.gap(.cardSpacing)
					.margin(.bottom, .rootEm(2.5))
					.textAlign(.leading)
					.from(.laptop) {
						$0.gridColumns(4)
					}
			case .purchaseFact:
				// The whole card is the link of its title (``LinkCard``).
				Style()
					.vstack(spacing: .rootEm(0.25))
					.padding(.cardPadding)
					.combined(with: LinkCard.card)
			case .purchaseFactTitle:
				Style()
					.textStyle(.body, weight: .semibold)
					.color(.primaryText)
			}
		}
	}
}

/**
The place of an app icon on the slight arc of a row of icons, like a fanned hand of cards: each icon is turned, lowered, and made a little smaller by its distance from the middle of the row, and the icons nearer the middle are in front. The top of a category page (``AppCategoryPage``) and its social card (``OpenGraphCard``) have it.
*/
struct IconArc {
	/**
	How far the icon is from the middle of the row, in icons, like -3 for the first of seven, and 0.5 for the fourth of six.
	*/
	let distance: Double

	init(index: Int, count: Int) {
		self.distance = Double(index) - Double(count - 1) / 2
	}

	/**
	Positions an icon in the arc using the same geometry as the social card.
	*/
	func apply(to style: Style) -> Style {
		style
			.rotationEffect(.degrees(turnInDegrees))
			.offset(y: .percent(drop * 100))
			.scaleEffect(CSSNumber(scale))
			.zIndex(zIndex)
	}

	/**
	The turn, clockwise for the icons after the middle.
	*/
	var turnInDegrees: Double {
		distance * 3.5
	}

	/**
	How much lower the icon is than the middle, as a part of its size, so the row follows a curve.
	*/
	var drop: Double {
		0.025 * distance * distance
	}

	var scale: Double {
		1 - abs(distance) * 0.03
	}

	/**
	The order of the icons in front of each other, highest in the middle.
	*/
	var zIndex: Int {
		10 - Int((abs(distance) * 2).rounded())
	}
}
