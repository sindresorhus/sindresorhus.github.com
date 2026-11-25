import Foundation
import RSS
import SiteKit

extension FeedLink {
	/**
	Publishes a feed whose title, route, and self-link share one identity, with a separate channel website URL.

	The feeds are in English, and were last built when the newest item was published, so two builds of the same content give the same file.
	*/
	func route(
		website: URL,
		description: String,
		image: URL,
		items: @escaping @Sendable () -> [Item]
	) -> Route {
		.text(path) {
			let items = items()
			return try Feed(
				title: title,
				link: website,
				description: description,
				language: "en",
				lastBuildDate: items.compactMap(\.publicationDate).max(),
				selfLink: path.absoluteURL,
				image: image,
				items: items
			)
			.xmlString()
		}
	}
}

extension App.ReleaseNotes {
	/**
	The releases of an app, except `v1.0.0`, the launch, with the release notes as HTML. The app icon is the image of the channel, not an enclosure of each release, as feed readers show an enclosure as an attachment of the item, like the file of a podcast episode.
	*/
	func feedRoute(for app: App, releases: [GitHubRelease]) -> Route {
		// The channel links to the release notes page, which feed readers show as the website of the feed. Readers follow the self link, not this one.
		feed.route(
			website: path.absoluteURL,
			description: "Latest releases of \(app.title)",
			image: app.iconURL
		) {
			releases.filter { $0.tag != "v1.0.0" }.map { release in
				Item(
					// With the app, as a reader can show the item without its feed, like in a list of the items of all feeds.
					title: "\(app.title) \(release.version)",
					link: destination(of: release).absoluteURL(on: path),
					// As written, like on the page, as the notes come from the app's own repository. Feed readers sanitize the HTML of feeds themselves.
					content: release.notes.rawValue,
					publicationDate: .instant(release.publishedAt)
				)
			}
		}
	}
}
