import Foundation
import SiteKit

/**
A post on Bluesky, with the links in its text, for the now page. Sindre posts the same text to X, Mastodon, and Bluesky, and only Bluesky has a free API.
*/
struct BlueskyPost {
	/**
	A part of the text, with its link, like a shortened URL with the whole URL.
	*/
	struct Segment: Hashable {
		let text: String
		let link: URL?
	}

	/**
	The page of the post on Bluesky.
	*/
	let url: URL

	let date: Date
	let segments: [Segment]

	static let handle = "sindresorhus.com"

	/**
	The profile of the account, like `https://bsky.app/profile/sindresorhus.com`. The page of a post is below it.
	*/
	static let profileURL = #URL("https://bsky.app/profile").appending(path: handle)

	/**
	The five newest posts and reposts of the account, without replies.
	*/
	static let feedURL = #URL("https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed").appending(formQueryItems: [URLQueryItem(name: "actor", value: handle), URLQueryItem(name: "limit", value: "5"), URLQueryItem(name: "filter", value: "posts_no_replies")])

	/**
	The newest post with text, without replies and reposts, from the five newest posts and reposts. `nil` when none of them has text, like posts with only an image.
	*/
	static func latest(cache: ResponseCache) async throws -> Self? {
		try await cache.decoded(AuthorFeed.self, from: feedURL).posts.first
	}
}

/**
The posts of an account, newest first. Reposts are in the feed with a `reason`. The pinned post is not, as the request does not ask for it (`includePins`).
*/
private struct AuthorFeed: Decodable {
	private struct Item: Decodable {
		/**
		Any reason, like a repost, as only its presence matters.
		*/
		struct Reason: Decodable {}

		let post: Post
		let reason: Reason?
	}

	private struct Post: Decodable {
		struct Record: Decodable {
			let text: String
			let createdAt: String
			let facets: [Facet]?
		}

		let uri: String
		let record: Record
	}

	/**
	A link in the text, by the byte range of its UTF-8 text.
	*/
	private struct Facet: Decodable {
		struct Index: Decodable {
			let byteStart: Int
			let byteEnd: Int
		}

		/**
		The supported feature variants, with unknown or incomplete variants ignored.
		*/
		enum Feature: Decodable {
			case link(URL)
			case mention(String)
			case tag(String)
			case ignored

			enum CodingKeys: String, CodingKey {
				case type = "$type"
				case uri
				case did
				case tag
			}

			init(from decoder: any Decoder) throws {
				let container = try decoder.container(keyedBy: CodingKeys.self)
				let type = try container.decode(String.self, forKey: .type)
				// Read every known field, so a field with the wrong type still fails decoding, also on an unknown variant.
				let uri = try container.decodeIfPresent(String.self, forKey: .uri)
				let did = try container.decodeIfPresent(String.self, forKey: .did)
				let tag = try container.decodeIfPresent(String.self, forKey: .tag)

				switch type {
				case "app.bsky.richtext.facet#link":
					guard
						let uri,
						let url = URL(string: uri),
						["http", "https"].contains(url.scheme?.lowercased()),
						url.host()?.isEmpty == false
					else {
						self = .ignored
						return
					}

					self = .link(url)
				case "app.bsky.richtext.facet#mention":
					self = did.map(Self.mention) ?? .ignored
				case "app.bsky.richtext.facet#tag":
					self = tag.map(Self.tag) ?? .ignored
				default:
					self = .ignored
				}
			}

			/**
			Where the feature links to: a URL, the profile of a mention, or the posts of a hashtag.
			*/
			var link: URL? {
				switch self {
				case .link(let url):
					url
				case .mention(let did):
					URL(string: "https://bsky.app/profile/\(did)")
				case .tag(let tag):
					#URL("https://bsky.app/hashtag/").appending(path: tag)
				case .ignored:
					nil
				}
			}
		}

		let index: Index
		let features: [Feature]
	}

	private let items: [Item]

	enum CodingKeys: String, CodingKey {
		case items = "feed"
	}

	/**
	The posts with text, newest first, without reposts. Posts with a date that cannot be read are left out.
	*/
	var posts: [BlueskyPost] {
		items.compactMap { item in
			// The date is read with or without fractional seconds, which Bluesky dates have.
			guard
				item.reason == nil,
				!item.post.record.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
				let date = try? Date(item.post.record.createdAt, strategy: .iso8601),
				let key = item.post.uri.split(separator: "/").last
			else {
				return nil
			}

			let url = BlueskyPost.profileURL.appending(path: "post").appending(path: String(key))

			return BlueskyPost(url: url, date: date, segments: Self.segments(of: item.post.record.text, facets: item.post.record.facets ?? []))
		}
	}

	/**
	The text split into the parts with and without links. Facets that overlap an earlier one, are outside the text, or split a UTF-8 character are ignored.
	*/
	private static func segments(of text: String, facets: [Facet]) -> [BlueskyPost.Segment] {
		let bytes = Array(text.utf8)
		var segments = [BlueskyPost.Segment]()
		var position = 0

		func slice(_ range: Range<Int>) -> String {
			String(decoding: bytes[range], as: UTF8.self)
		}

		for facet in facets.sorted(using: KeyPathComparator(\.index.byteStart)) {
			guard
				facet.index.byteStart >= position,
				facet.index.byteStart < facet.index.byteEnd,
				facet.index.byteEnd <= bytes.count,
				let link = facet.features.lazy.compactMap(\.link).first,
				let facetText = String(bytes: bytes[facet.index.byteStart..<facet.index.byteEnd], encoding: .utf8)
			else {
				continue
			}

			if facet.index.byteStart > position {
				segments.append(.init(text: slice(position..<facet.index.byteStart), link: nil))
			}

			segments.append(.init(text: linkText(facetText, link: link), link: link))
			position = facet.index.byteEnd
		}

		if position < bytes.count {
			segments.append(.init(text: slice(position..<bytes.count), link: nil))
		}

		return segments
	}

	/**
	The text of a link, with its full URL without the scheme when Bluesky shortened it, like “sindresorhus.com/supercharge#auto-quit-apps” for “sindresorhus.com/supercharge#...”.
	*/
	private static func linkText(_ text: String, link: URL) -> String {
		guard
			let ellipsis = ["...", "…"].first(where: text.hasSuffix),
			let host = link.host()
		else {
			return text
		}

		// Bluesky shortens the encoded path, query, and fragment after the host, omitting the root slash.
		let path = link.path(percentEncoded: true)
		let defaultPort = link.scheme?.lowercased() == "https" ? 443 : 80
		let port = link.port.flatMap { $0 == defaultPort ? nil : ":\($0)" } ?? ""
		let query = link.query(percentEncoded: true).map { "?\($0)" } ?? ""
		let fragment = link.fragment(percentEncoded: true).map { "#\($0)" } ?? ""
		let fullText = host.lowercased() + port + (path == "/" ? "" : path) + query + fragment
		return fullText.hasPrefix(text.dropLast(ellipsis.count)) ? fullText : text
	}
}
