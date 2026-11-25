import Foundation
import SiteKit

struct GitHubRelease {
	let tag: Tag
	let publishedAt: Date

	/**
	The release notes rendered as HTML, once when the releases load. Empty when there are no notes.
	*/
	let notes: HTMLFragment

	/**
	The version without the `v` prefix, like `1.2.0`.
	*/
	var version: String {
		tag.version
	}

	/**
	A GitHub release tag as sent by the API, with the version that the site displays and uses to identify reissued releases.
	*/
	struct Tag: RawRepresentable, Decodable, Equatable, ExpressibleByStringLiteral {
		let rawValue: String

		init(rawValue: String) {
			self.rawValue = rawValue
		}

		init(stringLiteral value: String) {
			self.init(rawValue: value)
		}

		/**
		The display version, with one leading lowercase `v` removed.
		*/
		var version: String {
			String(rawValue.trimmingPrefix("v"))
		}
	}

	/**
	A release of the API, before its notes are rendered, from the list of releases of a repo or from a release event. A missing publication date means it is not published, like a draft.
	*/
	struct Response: Decodable {
		let tag: Tag
		@Validated<GitHub.PageURL, URL> private(set) var url: URL
		let publishedAt: Date?
		let body: String?
		let isDraft: Bool
		let isPrerelease: Bool

		/**
		The publication date of a published release that is not a prerelease, else `nil`, so the site shows only such releases.
		*/
		var publishedDate: Date? {
			isDraft || isPrerelease ? nil : publishedAt
		}

		enum CodingKeys: String, CodingKey {
			case tag = "tag_name"
			case url = "html_url"
			case publishedAt = "published_at"
			case body
			case isDraft = "draft"
			case isPrerelease = "prerelease"
		}
	}
}
