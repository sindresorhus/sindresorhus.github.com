import Foundation
import RSS
import SiteKit

/**
The site-wide feeds, which every page links to, and the feeds page lists.
*/
enum SiteFeed: CaseIterable {
	case blog
	case newApps
	case newGuides
	case newRepositories

	var path: RoutePath {
		switch self {
		case .blog:
			#path("/rss.xml")
		case .newApps:
			#path("/rss-apps.xml")
		case .newGuides:
			#path("/rss-guides.xml")
		case .newRepositories:
			#path("/rss-repos.xml")
		}
	}

	/**
	The name on the feeds page, like “Blog”.
	*/
	var shortTitle: String {
		switch self {
		case .blog:
			"Blog"
		case .newApps:
			"New Apps"
		case .newGuides:
			"New Guides"
		case .newRepositories:
			"New Repos"
		}
	}

	/**
	The title of the feed, for feed readers, like “Sindre Sorhus — Blog”.
	*/
	var title: String {
		"\(Site.name) — \(shortTitle)"
	}

	var subtitle: String {
		switch self {
		case .blog:
			"New writing and app launches"
		case .newApps:
			"New app launches"
		case .newGuides:
			"Short how-tos for the Mac and iPhone"
		case .newRepositories:
			"New open-source projects"
		}
	}

	var icon: Icon {
		switch self {
		case .blog:
			.rss
		case .newApps:
			.apps
		case .newGuides:
			.book
		case .newRepositories:
			.github
		}
	}

	var link: FeedLink {
		FeedLink(title: title, path: path)
	}

	/**
	The description of the channel, for feed readers.
	*/
	private var channelDescription: String {
		switch self {
		case .blog:
			"Posts and app launches by \(Site.name)"
		case .newApps:
			"New apps by \(Site.name)"
		case .newGuides:
			"How-to guides for the Mac and iPhone by \(Site.name)"
		case .newRepositories:
			"Recently created GitHub repos by \(Site.name)"
		}
	}

	/**
	The page that the feed is about, which feed readers show as the website of the feed, like the apps page for the new apps. The blog feed has the home page, as most of its items are app launches, which the blog page does not list.
	*/
	var website: URL {
		switch self {
		case .blog:
			Site.url
		case .newApps:
			RoutePath.apps.absoluteURL
		case .newGuides:
			RoutePath.guides.absoluteURL
		case .newRepositories:
			RoutePath.openSource.absoluteURL
		}
	}

	func route(content: SiteContent) -> Route {
		link.route(
			website: website,
			description: channelDescription,
			image: Site.feedImage
		) {
			items(content: content).sorted(using: KeyPathComparator(\.publicationDate, order: .reverse))
		}
	}

	private func items(content: SiteContent) -> [Item] {
		switch self {
		case .blog:
			// New blog posts and new apps.
			let posts = content.listedPosts.map { post in
				Item(
					title: post.title,
					link: post.absoluteURL,
					description: post.description,
					guid: post.isRedirect ? GUID.original(post.slug) : nil,
					publicationDate: .date(post.publicationDate),
					// The same values as the `article:tag` of the page.
					categories: post.tags.map(\.rawValue)
				)
			}

			let apps = content.activeApps.map { app in
				Item(
					title: "New App: \(app.title)",
					link: app.absoluteURL,
					description: app.subtitle,
					guid: app.isRedirect ? GUID.original(app.slug) : app.launchGUID,
					publicationDate: .date(app.publicationDate)
				)
			}

			return posts + apps
		case .newApps:
			// The new apps, each with its icon.
			return content.activeApps.map { app in
				Item(
					title: app.title,
					link: app.absoluteURL,
					description: app.subtitle,
					guid: app.launchGUID,
					publicationDate: .date(app.publicationDate),
					enclosure: app.iconEnclosure
				)
			}
		case .newGuides:
			// The guides are not posts, so the blog feed leaves them out, and they have this feed. Only the 50 newest, so a new subscriber does not get all the guides as unread items.
			let newestGuides = content.guides
				.sorted(using: KeyPathComparator(\.guide.frontmatter.publicationDate, order: .reverse))
				.prefix(50)

			return newestGuides.map { resolved in
				let guide = resolved.guide
				return Item(
					title: guide.title,
					link: guide.absoluteURL,
					description: guide.description,
					publicationDate: .date(guide.frontmatter.publicationDate),
					// The topic, like on the list of guides, and the apps, so a feed reader can filter the guides by them.
					categories: [guide.frontmatter.topic.title] + resolved.apps.map(\.title)
				)
			}
		case .newRepositories:
			// The newest 20 of all the owners.
			return content.recentRepositories.prefix(20).map { repository in
				// The summary, like on the now page, without emoji codes and notes.
				Item(
					title: repository.displayName,
					link: repository.url,
					description: repository.summary ?? "",
					publicationDate: .instant(repository.createdAt)
				)
			}
		}
	}
}

extension GUID {
	/**
	For redirect posts and apps: identifies the item by a URL under `/blog`, like the old site did for both, so the item does not clash with the page it redirects to. Feed readers know the items by these GUIDs, so they stay.
	*/
	fileprivate static func original(_ slug: ContentSlug) -> Self {
		.identifier(BlogPost.path(slug: slug).absoluteURL.absoluteString)
	}
}

extension App {
	/**
	The GUID of the item of the app in the feeds, instead of its link. Super Menu was in the feeds by mistake in October 2026, before its launch, so the readers that fetched it then know its link. Its own GUID makes its launch a new item for them. It must never change, or readers show the app again.
	*/
	fileprivate var launchGUID: GUID? {
		guard slug == "super-menu" else {
			return nil
		}

		return .identifier("\(absoluteURL.absoluteString)#launch")
	}
}
