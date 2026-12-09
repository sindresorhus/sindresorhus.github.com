import Elementary
import SiteKit

/**
A “← Back to App” link above a page about an app, or a link up to the page above, like “← All Apps” above a category of apps.
*/
struct BackLink: HTML {
	/**
	To the apps page, from a page below it, like a category of apps or the App Timeline.
	*/
	static var allApps: Self {
		Self(title: "All Apps", path: .apps)
	}

	let title: String
	let path: RoutePath

	init(title: String, path: RoutePath) {
		self.title = title
		self.path = path
	}

	init(app: App) {
		self.init(title: "Back to \(app.title)", path: app.path)
	}

	var body: some HTML {
		a(.href(path)) {
			title
		}
		// The arrow is only on the screen, so the name of the link is its text. A long app name can wrap when it is wider than the row, like with enlarged text. The link is alone in its row, so its tap area, which is on `::after` as the arrow is on `::before`, takes no taps from another link.
		.style {
			$0
				.secondaryText()
				.fontWeight(.medium)
				.quietLink()
				.before {
					$0.content("←\u{00A0}", alternativeText: "")
				}
				.minimumTapArea(usesAfter: true)
		}
	}
}

/**
The row at the top of a page with its ``BackLink``, and the space between the row and the title, so the link and the title are at the same place on every page that has it.

```swift
BackLinkRow(.allApps)
```
*/
struct BackLinkRow<Accessory: HTML>: HTML {
	private let link: BackLink
	private let accessory: Accessory

	/**
	- Parameter accessory: Shown at the other end of the row, like an RSS feed link.
	*/
	init(_ link: BackLink, @ContentBuilder accessory: () -> Accessory) {
		self.link = link
		self.accessory = accessory()
	}

	var body: some HTML<HTMLTag.div> {
		div {
			link
			accessory
		}
		// One line high, so an accessory, like the larger RSS feed button, does not move the back link down, and the back link is at the same place on all the pages of an app.
		// On phones, the accessory goes below the back link when the two do not fit on one line, like a long app name and the date of a guide. The back link can wrap when it is wider than the row, like with enlarged text. The row is then taller, and also a little taller with the RSS feed button.
		.style {
			$0
				.hstack(alignment: .center, justification: .spaceBetween)
				.frame(height: .lineHeight(1))
				.margin(.bottom, .rootEm(1.5))
				// The only space below the row, also on a page with space between its parts (``Style/pageColumn(_:)``), so the title is at the same place on every page.
				.nested("& + *") {
					$0.margin(.top, .zero)
				}
				.below(.smallTablet) {
					$0
						.flexWrap()
						.gap(row: .rootEm(0.125), column: .rootEm(1))
						.frame(height: .auto, minHeight: .lineHeight(1))
				}
		}
	}
}

extension BackLinkRow<EmptyHTML> {
	init(_ link: BackLink) {
		self.init(link) {
			EmptyHTML()
		}
	}
}
