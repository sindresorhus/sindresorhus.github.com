import Foundation
import SiteKit

struct GitHubRepository: Decodable {
	let name: String
	let description: String?
	@Validated<GitHub.PageURL, URL> private(set) var url: URL
	let createdAt: Date
	let isArchived: Bool
	let isFork: Bool
	let stars: Int

	// The immutable programs are compiled once for all repository descriptions.
	nonisolated(unsafe) private static let bracketedNote = /\[+[^\]]*\]+/
	nonisolated(unsafe) private static let emojiCode = /(^|\W)(?::[a-z0-9_+-]+:)+(?!\w)/
	nonisolated(unsafe) private static let whitespace = /\s+/

	/**
	The main language of the code, like `TypeScript`. `nil` for a repo without code, like a list of links.
	*/
	let language: String?

	/**
	The owner and the name, like `sindresorhus/ky`.
	*/
	let nameWithOwner: GitHubRepositoryName

	/**
	The name to show, with the owner only when it is not the account, like `ky` or `chalk/chalk` (``GitHubRepositoryName/displayName``).
	*/
	var displayName: String {
		nameWithOwner.displayName
	}

	/**
	The description as plain text: without the notes in brackets, like “[Submissions are paused]”, without emoji, including GitHub emoji codes, like `:zap:`, and without the backticks of code, which GitHub shows as code.
	*/
	var summary: String? {
		guard let description else {
			return nil
		}

		let summary = String(description.filter { !$0.isEmoji })
			// One or more brackets, so a note in double brackets, like `[[Slow to reply]]`, is removed whole.
			.replacing(Self.bracketedNote, with: "")
			// A whole word, so the `:30:` in `12:30:45` stays.
			// TODO: Use a lookbehind, `(?<!\w)`, instead of capturing the character before the code, when Swift Regex supports lookbehinds.
			// Codes next to each other, like `:unicorn::sparkles:`, are one match, as the character before the second code is the colon of the first.
			.replacing(Self.emojiCode) { $0.output.1 }
			.replacing("`", with: "")
			.replacing(Self.whitespace, with: " ")
			.trimmingCharacters(in: .whitespaces)

		return summary.nilIfEmpty
	}

	enum CodingKeys: String, CodingKey {
		case name
		case nameWithOwner = "full_name"
		case description
		case url = "html_url"
		case createdAt = "created_at"
		case isArchived = "archived"
		case isFork = "fork"
		case stars = "stargazers_count"
		case language
	}
}

/**
A GitHub repo from a string literal, which is checked when the code compiles, so a repo without its owner, like `ky`, is a compile error.

```swift
let ky = #repository("sindresorhus/ky")
```
*/
@freestanding(expression)
macro repository(_ nameWithOwner: StaticString) -> GitHubRepositoryName = #externalMacro(module: "SiteKitMacros", type: "GitHubRepositoryMacro")

/**
The owner and the name of a GitHub repo, like `sindresorhus/ky`. GitHub ignores their case, so equality does too, as the link of an npm package can have capitals, like `SindreSorhus/ky`.
*/
struct GitHubRepositoryName: ValidatedValue, Hashable, CustomStringConvertible {
	/**
	The owner and the name in the link of an npm package, also in the short form of npm for a GitHub repo, like `addyosmani/critical` or `github:addyosmani/critical`, and the `.git` extension after the name. Not literals in ``init(npmRepositoryLink:)``, as Swift parses a regex literal each time the code runs, and it runs for each package.
	*/
	nonisolated(unsafe) private static let npmRepositoryPath = /\/([^\/]+)\/([^\/]+)/
	// npm accepts Git's SSH syntax, where the colon starts the path instead of a port.
	nonisolated(unsafe) private static let npmSSHRepository = /^(?:(?:git\+)?ssh:\/\/)?(?:[^\/@:?#]+@)?github\.com:([^\/:#?]+)\/([^\/#?]+)/.ignoresCase()
	nonisolated(unsafe) private static let npmShortRepositoryPattern = /(?:github:)?([^\/:#?]+)\/([^\/#?:]+)(?:#.*)?/.matchingSemantics(.unicodeScalar)
	nonisolated(unsafe) private static let gitExtension = /\.git$/

	let owner: String
	let name: String

	/**
	Creates a code-owned repository name. Each component must be nonempty and contain no slash, matching the structural contract of `init(nameWithOwner:)`. Use a failable or validating initializer for external input.
	*/
	init(owner: String, name: String) {
		precondition(!owner.isEmpty && !owner.contains("/"), "A GitHub repo owner must be one nonempty path component.")
		precondition(!name.isEmpty && !name.contains("/"), "A GitHub repo name must be one nonempty path component.")
		self.owner = owner
		self.name = name
	}

	/**
	The repo of the owner and the name with a slash, like `sindresorhus/ky`. `nil` without exactly one slash between them.
	*/
	init?(nameWithOwner: String) {
		let parts = nameWithOwner.split(separator: "/", omittingEmptySubsequences: false)

		guard
			parts.count == 2,
			!parts[0].isEmpty,
			!parts[1].isEmpty
		else {
			return nil
		}

		self.init(owner: String(parts[0]), name: String(parts[1]))
	}

	/**
	From a string like `sindresorhus/ky`, like the `nameWithOwner` of the GraphQL API. Preserves its spelling and the diagnostic at its coding path.
	*/
	init(validating value: String) throws(ContentError) {
		guard let repository = Self(nameWithOwner: value) else {
			throw ContentError(reason: "A GitHub repo is an owner and a name, like `sindresorhus/ky`, got `\(value)`.")
		}

		self = repository
	}

	/**
	The repo in the link of an npm package, which can be written in several ways, like `git+https://github.com/owner/name.git` or `owner/name`. `nil` for a link that is not to a GitHub repo.
	*/
	init?(npmRepositoryLink link: String) {
		let urlLink = link.lowercased().hasPrefix("github.com/") ? "https://\(link)" : link
		let match = if
			let url = URL(string: urlLink),
			let scheme = url.scheme?.lowercased(),
			["http", "https", "git", "git+http", "git+https", "ssh", "git+ssh"].contains(scheme),
			url.host()?.lowercased() == "github.com"
		{
			url.path().prefixMatch(of: Self.npmRepositoryPath)
		} else {
			link.firstMatch(of: Self.npmSSHRepository) ?? link.wholeMatch(of: Self.npmShortRepositoryPattern)
		}

		guard
			let match,
			let owner = match.1.removingPercentEncoding,
			let unescapedName = match.2.removingPercentEncoding,
			!owner.contains("/"),
			!unescapedName.contains("/")
		else {
			return nil
		}

		let name = unescapedName.replacing(Self.gitExtension, with: "")
		guard !name.isEmpty else {
			return nil
		}

		self.init(owner: owner, name: name)
	}

	var description: String {
		"\(owner)/\(name)"
	}

	/**
	The page of the repo on GitHub, like `https://github.com/sindresorhus/ky`.
	*/
	var url: URL {
		#URL("https://github.com").appending(path: description)
	}

	/**
	The name to show, with the owner only when it is not `sindresorhus`, like `ky` for `sindresorhus/ky`, or `chalk/chalk`.
	*/
	var displayName: String {
		isOfAccount ? name : description
	}

	/**
	Whether the repo is of my account (``GitHub/account``), like `sindresorhus/ky`, not of an organization, like `chalk/chalk`.
	*/
	var isOfAccount: Bool {
		owner.lowercased() == GitHub.account
	}

	/**
	Whether the repo is of one of the ``GitHub/owners``, like `chalk/chalk`.
	*/
	var isOwners: Bool {
		GitHub.owners.contains(owner.lowercased())
	}

	/**
	Whether both repositories belong to the same account or organization, ignoring case as GitHub does.
	*/
	func hasSameOwner(as other: Self) -> Bool {
		owner.lowercased() == other.owner.lowercased()
	}

	static func == (lhs: Self, rhs: Self) -> Bool {
		lhs.hasSameOwner(as: rhs) && lhs.name.lowercased() == rhs.name.lowercased()
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(owner.lowercased())
		hasher.combine(name.lowercased())
	}
}

extension Character {
	/**
	Whether the character shows as an emoji, like “🚀” or “❤️”. Digits and text symbols like “#” and “©” are emoji only with the emoji variation selector.
	*/
	fileprivate var isEmoji: Bool {
		guard let first = unicodeScalars.first else {
			return false
		}

		// Symbols from the Miscellaneous Symbols block (U+2600) on, like ✏ and 🖍, show as emoji without the variation selector too. Before it are text symbols that Unicode also counts as emoji, like digits, “#”, “©”, and “™”.
		return first.properties.isEmojiPresentation || (first.properties.isEmoji && (first.value >= 0x2600 || unicodeScalars.contains("\u{FE0F}")))
	}
}
