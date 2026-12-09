import Foundation
import SiteKit

/**
A person, for the footer links and structured data.
*/
struct Person {
	struct SocialLink {
		let name: String
		let url: URL
		let icon: Icon

		/**
		Whether the profile identifies the person in structured data.
		*/
		var isIdentity = true
	}

	let name: String
	let givenName: String
	let familyName: String

	/**
	The name of the person on the web, like on GitHub.
	*/
	let username: String

	let twitterHandle: String
	let fediverseHandle: FediverseHandle
	let email: String

	/**
	A public path, like `/assets/sindre-sorhus.jpg`.
	*/
	let photoPath: RoutePath

	/**
	A smaller copy of the photo, for where it shows small, like on the home page. It is 320 pixels wide, so it is sharp up to 160 CSS pixels on a screen with two pixels for each CSS pixel.
	*/
	let smallPhotoPath: RoutePath

	/**
	The GitHub profile, which is also in the social links, like for the links to the code.
	*/
	let gitHubURL: URL

	let socialLinks: [SocialLink]

	/**
	The item of the person on Wikidata, which search engines know.
	*/
	let wikidataURL: URL

	/**
	The page of the person as a developer on the App Store, with all the apps.
	*/
	let appStoreDeveloperURL: URL

	/**
	The profile on npm, with all the packages.
	*/
	let npmURL: URL

	static let sindreSorhus: Self = {
		let gitHubURL = #URL("https://github.com/sindresorhus")
		let fediverseHandle = FediverseHandle(user: "sindresorhus", server: #URL("https://mastodon.social"))

		return Self(
			name: "Sindre Sorhus",
			givenName: "Sindre",
			familyName: "Sorhus",
			username: "sindresorhus",
			twitterHandle: "@sindresorhus",
			fediverseHandle: fediverseHandle,
			email: "sindresorhus@gmail.com",
			photoPath: #path("/assets/sindre-sorhus.jpg"),
			smallPhotoPath: #path("/assets/sindre-sorhus-small.jpg"),
			gitHubURL: gitHubURL,
			socialLinks: [
				SocialLink(name: "X (Twitter)", url: #URL("https://x.com/sindresorhus"), icon: .x),
				SocialLink(name: "Mastodon", url: fediverseHandle.profileURL, icon: .mastodon),
				SocialLink(name: "Bluesky", url: BlueskyPost.profileURL, icon: .bluesky),
				SocialLink(
					name: "Instagram",
					url: #URL("https://instagram.com/sindresorhus"),
					icon: .instagram,
					isIdentity: false
				),
				SocialLink(
					name: "Unsplash",
					url: #URL("https://unsplash.com/@sindresorhus"),
					icon: .unsplash,
					isIdentity: false
				),
				SocialLink(name: "GitHub", url: gitHubURL, icon: .github),
			],
			wikidataURL: #URL("https://www.wikidata.org/wiki/Q103411228"),
			appStoreDeveloperURL: #URL("https://apps.apple.com/developer/id328077650"),
			npmURL: #URL("https://www.npmjs.com/~sindresorhus")
		)
	}()

	/**
	The profiles that identify the person in structured data, with GitHub first, and then the item on Wikidata, the developer page on the App Store, and the profile on npm.
	*/
	var sameAs: [URL] {
		let profiles = socialLinks.filter(\.isIdentity)
		return (profiles.filter { $0.icon == .github } + profiles.filter { $0.icon != .github }).map(\.url) + [wikidataURL, appStoreDeveloperURL, npmURL]
	}
}

/**
An account on a server of the fediverse, like `@sindresorhus@mastodon.social` on Mastodon.
*/
struct FediverseHandle: CustomStringConvertible {
	let user: String

	/**
	The server of the account, like `https://mastodon.social`.
	*/
	let server: URL

	/**
	Like `@sindresorhus@mastodon.social`.
	*/
	var description: String {
		"@\(account)"
	}

	/**
	The handle without the first `@`, like `sindresorhus@mastodon.social`, for a WebFinger `acct:` URI.
	*/
	var account: String {
		"\(user)@\(server.host() ?? "")"
	}

	/**
	The profile page, like `https://mastodon.social/@sindresorhus`.
	*/
	var profileURL: URL {
		server.appending(path: "@\(user)")
	}

	/**
	The ActivityPub actor of the account, like `https://mastodon.social/users/sindresorhus`. The path is the one of Mastodon, so it is only right for a server that runs Mastodon.
	*/
	var actorURL: URL {
		server.appending(path: "users").appending(path: user)
	}
}
