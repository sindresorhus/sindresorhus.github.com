import Elementary
import Foundation
import SiteKit

/**
Redirects to a random app or guide with JavaScript, so a visitor can discover an app or a useful trick by chance.
*/
struct RandomPage: Page {
	let kind: Kind
	let content: SiteContent

	var path: RoutePath {
		kind.path
	}

	var metadata: PageMetadata {
		PageMetadata(title: kind.title, isIndexed: false)
	}

	/**
	A classic script in the head redirects before the page shows. When there is another choice, it skips the app or guide the visitor comes from, including a subpage of an app. With no choices, it opens the list. If the browser does not send the referrer, any choice may be selected.
	*/
	var head: some HTML {
		JSONScript(
			id: Self.redirectDataID,
			RedirectOptions(destinations: kind.destinations(in: content), fallback: kind.list.destination)
		)

		script {
			HTMLRaw(#"""
			{
				const {destinations, fallback} = JSON.parse(document.querySelector('#\#(Self.redirectDataID)').textContent);
				const referrer = URL.parse(document.referrer);
				let candidates = destinations;

				if (destinations.length > 1 && referrer?.origin === location.origin) {
					candidates = destinations.filter(destination => {
						const {pathname} = new URL(destination, location.href);
						return referrer.pathname !== pathname && !referrer.pathname.startsWith(pathname + '/');
					});
				}

				location.replace(candidates[Math.floor(Math.random() * candidates.length)] ?? fallback);
			}
			"""#)
		}
	}

	var body: some HTML {
		ProsePage(title: .plain(kind.title)) {
			p {
				"JavaScript is required to show a \(kind.title.lowercased()). You can always browse the "
				Link(kind.list)
				" manually."
			}
		}
		.style(Styles.scriptingDisabledOnly)
	}

	/**
	The ID of the data that the redirect reads.
	*/
	private static let redirectDataID = ElementID("random-destinations")

	/**
	The destinations from their content paths, and the list to open when there are none.
	*/
	private struct RedirectOptions: Encodable {
		let destinations: [LinkDestination]
		let fallback: LinkDestination
	}

	/**
	Which collection to pick from, with the route, title, and fallback link for it.
	*/
	enum Kind {
		case app
		case guide

		var path: RoutePath {
			switch self {
			case .app:
				.randomApp
			case .guide:
				.randomGuide
			}
		}

		var title: String {
			switch self {
			case .app:
				"Random App"
			case .guide:
				"Random Guide"
			}
		}

		var list: LabeledLink {
			switch self {
			case .app:
				LabeledLink("app list", path: .apps)
			case .guide:
				LabeledLink("list of guides", path: .guides)
			}
		}

		/**
		The published choices. The fragment on an app page shows its “Another Random App” button.
		*/
		func destinations(in content: SiteContent) -> [LinkDestination] {
			switch self {
			case .app:
				content.activeAppsWithPages.map { .path($0.path, fragment: AppHero.anotherRandomAppID) }
			case .guide:
				content.guides.map { .path($0.guide.path) }
			}
		}
	}

	enum Styles: String, StyleSet {
		/**
		Only shown when JavaScript is turned off. With scripting, the page redirects before it shows.
		*/
		case scriptingDisabledOnly

		var style: Style {
			Style().shownOnlyWithoutScripting()
		}
	}
}
