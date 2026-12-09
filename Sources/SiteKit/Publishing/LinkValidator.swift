import Foundation
import Synchronization

/**
Finds problems with the internal links in the published HTML: links to missing files, links to the `.html` file of a page, like `/dato.html` for `/dato`, links to missing fragment targets, IDs that are used twice on a page, which makes fragment links ambiguous, and references to IDs that are not on the page, like `aria-labelledby` of a dialog.

It checks `href` and `src` attributes, the `og:image` and `og:url` meta tags, and the attributes that refer to elements by ID, like `aria-labelledby`, `for`, and `popovertarget`, in the published pages and redirects of the routes. Fragment links target document IDs and named anchors. Each template has its own IDs and ID references, checked before any script clones or rewrites it. The text of code blocks (`<pre>`) is not checked, as it is code, not markup. Public files are copied as they are, so their links are not checked.
*/
public struct LinkValidator: Sendable {
	public struct BrokenLink: Hashable, Sendable, CustomStringConvertible {
		public enum Problem: Hashable, Sendable {
			/**
			The link goes to no published file, or to the `.html` file of a page, like `/dato.html`, where the suggestion is the path of the page.
			*/
			case missingFile(String, suggestion: String? = nil)
			case missingFragment(String, suggestion: String? = nil)

			/**
			The page has more than one element with the ID. The link is the ID as a fragment, like `#faq`.
			*/
			case duplicateID(String)

			/**
			An attribute that refers to an element by ID, like `aria-labelledby`, refers to an ID that is not on the page. The link is the attribute, like `aria-labelledby="title"`.
			*/
			case missingReference(attribute: IDReferenceAttribute, id: String)
		}

		/**
		The page that contains the link.
		*/
		public let page: RoutePath
		/**
		The diagnostic text of the destination or ID reference.
		*/
		public var link: String {
			switch problem {
			case .missingFile(let link, _), .missingFragment(let link, _):
				link
			case .duplicateID(let id):
				"#\(id)"
			case .missingReference(let attribute, let id):
				"\(attribute.rawValue)=\"\(id)\""
			}
		}

		/**
		The authored destination, if the problem concerns a navigation or resource link.
		*/
		public var destination: String? {
			switch problem {
			case .missingFile(let link, _), .missingFragment(let link, _):
				link
			case .duplicateID, .missingReference:
				nil
			}
		}
		public let problem: Problem

		/**
		The closest published path to a missing file, like `/gifski` for `/apps/gifski`, or `/dato` for `/dato/`, or the closest ID of the page to a missing fragment, like `#refund` for `/apps/faq#refnd`, so the writer sees why the link is broken.
		*/
		public var suggestion: String? {
			switch problem {
			case .missingFile(_, let suggestion), .missingFragment(_, let suggestion):
				suggestion
			case .duplicateID, .missingReference:
				nil
			}
		}

		/**
		The page, the link, and the problem, like `/about: /apps#missing (missing fragment)`.
		*/
		public var description: String {
			"\(SourceLocation.page(page)): \(message)"
		}

		/**
		The link and the problem, like `/apps#missing (missing fragment)` or `/apps/faq#refnd (missing fragment, did you mean #refund?)`, without where the link is.
		*/
		public var message: String {
			let note = switch problem {
			case .missingFile:
				suggestion.map { " (did you mean \($0)?)" } ?? ""
			case .missingFragment:
				" (missing fragment\(suggestion.map { ", did you mean \($0)?" } ?? ""))"
			case .duplicateID:
				" (duplicate ID)"
			case .missingReference:
				" (missing ID)"
			}

			return "\(link)\(note)"
		}
	}

	public let site: SiteOrigin

	public init(site: SiteOrigin) {
		self.site = site
	}

	/**
	The problems in the published routes, sorted by page and link. The pages are checked in parallel.

	- Parameter published: What ``Publisher/publish(_:)`` published. Links must spell the file exactly, including case and Unicode normalization.
	- Parameter additionalLinks: More links of pages, by the path of the page, which are checked like the navigation links in its HTML, like the links of content that the page does not show today. A link that the HTML has too is reported once.
	*/
	public func brokenLinks(in routes: [Route], published: PublishedSite, additionalLinks: [RoutePath: [String]] = [:]) async -> [BrokenLink] {
		let files = published.files

		// The IDs of every page, to check fragments in links to other pages. A page that did not change since the previous check of the process, like in a rebuild of `website serve`, which changes a few pages, is not read again.
		let pages = await linkedPages(in: routes, published: published)

		Self.previousPages.withLock { previousPages in
			previousPages = Dictionary(pages.map { ($0.html, $0.markup) }, uniquingKeysWith: { first, _ in first })
		}

		let fragmentTargetsByFile = Dictionary(uniqueKeysWithValues: pages.map { ($0.outputFile, $0.markup.fragmentTargets) })
		let pagePathsByFile = Dictionary(uniqueKeysWithValues: routes.compactMap { route -> (PublishedFilePath, RoutePath)? in
			switch route.output {
			case .page, .redirect:
				(route.outputFile, route.path)
			case .file:
				nil
			}
		})
		// Sorted, so a suggestion is the same on each build, as the files are a set.
		let sitePaths = files.map(\.sitePath).sorted()
		let fileSuggestions = Mutex<[String: String?]>([:])

		// A missing shared asset can appear on every page. Reuse its suggestion for this check.
		@Sendable func suggestFile(for path: String) -> String? {
			if let cached = fileSuggestions.withLock({ $0[path] }) {
				return cached
			}

			let suggestion = path.closestSitePath(in: sitePaths)
			fileSuggestions.withLock { $0[path] = .some(suggestion) }
			return suggestion
		}

		let brokenLinks = await pages.concurrentMap { page in
			brokenLinks(
				in: page.markup,
				on: page.path,
				additionalLinks: additionalLinks[page.path] ?? [],
				fragmentTargetsByFile: fragmentTargetsByFile,
				pagePathsByFile: pagePathsByFile,
				files: files,
				suggestFile: suggestFile
			)
		}.flatMap { $0 }

		return Set(brokenLinks).sorted(using: [KeyPathComparator(\.page.description, comparator: String.StandardComparator.lexical), KeyPathComparator(\.link, comparator: String.StandardComparator.lexical)])
	}

	/**
	The pages of the sitemap that no other page links to, sorted, like a page whose last link was removed, so a visitor never finds it, and a search engine only from the sitemap. A link of a page to itself, like its canonical URL, does not count, and neither does a link to a redirect to the page.

	- Parameter published: What ``Publisher/publish(_:)`` published.
	*/
	public func unlinkedPages(in routes: [Route], published: PublishedSite) async -> [RoutePath] {
		let files = published.files
		let sitemapPages = routes.filter { $0.sitemapEntry != nil }
		let pagePathsByFile = Dictionary(sitemapPages.map { ($0.outputFile, $0.path) }, uniquingKeysWith: { first, _ in first })

		let pages = await linkedPages(in: routes.filter { route in
			if case .redirect = route.output {
				return false
			}
			return true
		}, published: published)

		let linkedPaths = await pages.concurrentMap { page -> Set<RoutePath> in
			let base = page.path.absoluteURL(site: site)
			var paths = Set<RoutePath>()

			for (link, kind) in page.markup.links {
				guard
					kind == .hyperlink,
					let resolved = internalURL(for: link, relativeTo: base),
					let target = resolved.path(percentEncoded: true).servedFileCandidates.first(where: files.containsExactSpelling),
					let path = pagePathsByFile[target],
					resolved.path(percentEncoded: false) != "/\(target.description)",
					path != page.path
				else {
					continue
				}

				paths.insert(path)
			}

			return paths
		}
		.reduce(into: Set<RoutePath>()) { $0.formUnion($1) }

		return sitemapPages
			.map(\.path)
			.filter { !linkedPaths.contains($0) }
			.sorted(using: KeyPathComparator(\.description, comparator: String.StandardComparator.lexical))
	}

	/**
	The parsed markup of the previous check of the process, by its HTML, so a rebuild of `website serve` only reads the pages that changed. Only the pages of the previous check are kept, so the memory does not grow with each rebuild.
	*/
	private static let previousPages = Mutex<[Data: PageMarkup]>([:])

	private static let urlBoundaryWhitespace = CharacterSet(charactersIn: "\u{0}"..."\u{20}")
	nonisolated(unsafe) private static let urlLineWhitespace = /[\t\r\n]/.matchingSemantics(.unicodeScalar)

	/**
	The published file and its current route. Pages with the same HTML share parsed IDs and links.
	*/
	private typealias PublishedPage = (path: RoutePath, outputFile: PublishedFilePath, html: Data, markup: PageMarkup)

	/**
	Reads the published HTML routes, reusing parsed links and IDs from the previous check when the bytes match.
	*/
	private func linkedPages(in routes: [Route], published: PublishedSite) async -> [PublishedPage] {
		let previousPages = Self.previousPages.withLock { $0 }
		return await routes.filter { $0.outputFile.description.hasSuffix(".html") }.concurrentMap { route -> PublishedPage? in
			guard let html = published.routeFiles[route.outputFile] else {
				return nil
			}

			return (route.path, route.outputFile, html, previousPages[html] ?? PageMarkup(html: html))
		}.compactMap { $0 }
	}

	/**
	Resolves a link on this site that the web server can serve.
	*/
	private func internalURL(for link: String, relativeTo base: URL) -> URL? {
		// Match browser URL parsing while keeping the authored spelling in diagnostics.
		let destination = link.trimmingCharacters(in: Self.urlBoundaryWhitespace).replacing(Self.urlLineWhitespace, with: "")
		guard
			!destination.hasPrefix("//"),
			let url = URL(string: destination, relativeTo: base)?.absoluteURL,
			// The default HTTP and HTTPS ports serve the same site, including HTTP links that redirect to HTTPS.
			site.matchesWebHostAndPort(of: url)
		else {
			return nil
		}

		return url
	}

	private func brokenLinks(
		in markup: PageMarkup,
		on path: RoutePath,
		additionalLinks: [String],
		fragmentTargetsByFile: [PublishedFilePath: [Data: String]],
		pagePathsByFile: [PublishedFilePath: RoutePath],
		files: Set<PublishedFilePath>,
		suggestFile: (String) -> String?
	) -> [BrokenLink] {
		let base = path.absoluteURL(site: site)
		var brokenLinks = markup.idProblems.map { BrokenLink(page: path, problem: $0) }

		// Not part of the page that was read, as that is kept by its HTML for the next check.
		let links = markup.links + additionalLinks.map { (link: $0, kind: PageMarkup.LinkKind.hyperlink) }

		for (link, kind) in links {
			guard let resolved = internalURL(for: link, relativeTo: base) else {
				continue
			}

			guard let target = resolved.path(percentEncoded: true).servedFileCandidates.first(where: files.containsExactSpelling) else {
				let suggestion = suggestFile(resolved.path())
				brokenLinks.append(BrokenLink(page: path, problem: .missingFile(link, suggestion: suggestion)))
				continue
			}

			// A page is at its path without `.html`, like `/dato` for `dato.html`. The host also serves the name of the file, but that is a second URL of the page, which is not its canonical URL and has no link preview. An HTML file route or public HTML file is at the name of its file.
			if
				kind != .resource,
				let pagePath = pagePathsByFile[target],
				resolved.path(percentEncoded: false) == "/\(target.description)"
			{
				brokenLinks.append(BrokenLink(page: path, problem: .missingFile(link, suggestion: pagePath.description)))
				continue
			}

			guard
				kind != .resource,
				// Strip the text directive before checking the raw spelling, then try the decoded spelling as browsers do.
				let rawFragment = resolved.fragment?.split(separator: LinkDestination.fragmentDirectiveDelimiter, maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init),
				!rawFragment.isEmpty,
				let targets = fragmentTargetsByFile[target],
				targets[Data(rawFragment.utf8)] == nil,
				let fragment = rawFragment.removingPercentEncoding,
				// The browser scrolls to the top for `#top` when no element has that target.
				fragment.lowercased() != "top",
				targets[Data(fragment.utf8)] == nil
			else {
				continue
			}

			// Sort the original spellings so a suggestion is the same on each build.
			let suggestion = fragment.closest(in: targets.values.sorted()).map { "#\($0)" }
			brokenLinks.append(BrokenLink(page: path, problem: .missingFragment(link, suggestion: suggestion)))
		}

		return brokenLinks
	}
}

/**
What the check reads from the HTML of a page, with the escapes of the values decoded.
*/
private struct PageMarkup: Sendable {
	/**
	The fragment targets of the document itself, by their original UTF-8 bytes. Browsers match literal names, while Swift strings equate canonically equivalent spellings.
	*/
	let fragmentTargets: [Data: String]
	let idProblems: [LinkValidator.BrokenLink.Problem]

	/**
	The `href` and `src` attributes, and the `content` of the `og:image` and `og:url` meta tags. A source, like of an image, has no fragment to check.
	*/
	let links: [(link: String, kind: LinkKind)]

	/**
	A link a visitor can follow, document metadata, or a resource whose fragment is not checked.
	*/
	enum LinkKind: Sendable {
		case hyperlink
		case metadata
		case resource
	}

	private struct IDScope {
		var ids = [Data: String]()
		var duplicateIDs = [String]()

		/**
		The attributes that refer to elements in this scope by ID, like `aria-labelledby`, and their IDs. Some take a list of IDs, separated by spaces.
		*/
		var references = [(attribute: IDReferenceAttribute, id: String)]()

		mutating func insert(_ id: String) {
			if ids.updateValue(id, forKey: Data(id.utf8)) != nil {
				duplicateIDs.append(id)
			}
		}

		var problems: [LinkValidator.BrokenLink.Problem] {
			duplicateIDs.map { .duplicateID($0) } + references.compactMap { reference in
				ids[Data(reference.id.utf8)] == nil ? .missingReference(attribute: reference.attribute, id: reference.id) : nil
			}
		}
	}

	init(html: Data) {
		let fragment = HTMLFragment(rawValue: String(decoding: html, as: UTF8.self))
		var scopes = [String.Index?: IDScope]()
		var namedAnchors = [Data: String]()
		var links = [(link: String, kind: LinkKind)]()

		for tag in fragment.startTags {
			let attributes = tag.attributes

			for attribute in attributes where !attribute.rawValue.isEmpty {
				switch attribute.name {
				case "id":
					scopes[tag.enclosingTemplate, default: IDScope()].insert(attribute.value)
				case "name" where tag.name == "a" && tag.enclosingTemplate == nil:
					let name = attribute.value
					namedAnchors[Data(name.utf8)] = name
				case "href":
					links.append((attribute.value, kind: tag.name == "a" || tag.name == "area" ? .hyperlink : .metadata))
				case "src":
					links.append((attribute.value, kind: .resource))
				case "poster" where tag.name == "video":
					links.append((attribute.value, kind: .resource))
				case "srcset" where tag.name == "img" || tag.name == "source":
					links.append(contentsOf: attribute.value.imageSourceSetURLs.map { ($0, kind: .resource) })
				default:
					if let reference = IDReferenceAttribute(rawValue: attribute.name) {
						scopes[tag.enclosingTemplate, default: IDScope()].references.append(contentsOf: reference.ids(in: attribute.value, on: tag.name).map { (reference, $0) })
					}
				}
			}

			// Like `<meta property="og:image" content="…">`, with the attributes in either order.
			guard
				tag.name == "meta",
				let property = attributes.first(where: { $0.name == "property" })?.value,
				property == "og:image" || property == "og:url",
				let content = attributes.first(where: { $0.name == "content" })?.value,
				!content.isEmpty
			else {
				continue
			}

			links.append((content, kind: .metadata))
		}

		self.fragmentTargets = (scopes[nil]?.ids ?? [:]).merging(namedAnchors) { id, _ in id }
		self.idProblems = scopes.values.flatMap(\.problems)
		self.links = links
	}
}

private extension Set<PublishedFilePath> {
	/**
	Checks the file as a URL spells it. Swift string equality also accepts canonically equivalent spellings.
	*/
	func containsExactSpelling(_ path: PublishedFilePath) -> Bool {
		firstIndex(of: path).map { self[$0].description.utf8.elementsEqual(path.description.utf8) } ?? false
	}
}

extension PublishedFilePath {
	/**
	The path of the file on the site, like `/dato` for `dato.html`, `/apps` for `apps/index.html`, and `/dato/icon.png` for `dato/icon.png`, the reverse of ``Swift/String/servedFileCandidates``.
	*/
	fileprivate var sitePath: String {
		var path = description

		if path.hasSuffix(".html") {
			path = String(path.dropLast(".html".count))
		}

		if path == "index" {
			return "/"
		}

		if path.hasSuffix("/index") {
			path = String(path.dropLast("/index".count))
		}

		return "/\(path)"
	}
}

extension String {
	/**
	The URLs of a responsive image list. HTML reads a URL up to ASCII whitespace, so a comma inside the token is part of the URL. A trailing comma ends a candidate without a descriptor. The descriptor forms the site emits have no internal commas.
	*/
	fileprivate var imageSourceSetURLs: [String] {
		var remaining = unicodeScalars[...]
		var urls = [String]()

		while true {
			remaining = remaining.drop { $0.isHTMLWhitespace || $0 == "," }
			guard !remaining.isEmpty else {
				return urls
			}

			let token = remaining.prefix { !$0.isHTMLWhitespace }
			remaining = remaining[token.endIndex...]
			let trailingCommas = token.reversed().prefix { $0 == "," }.count
			urls.append(String(String.UnicodeScalarView(token.dropLast(trailingCommas))))

			if trailingCommas == 0 {
				remaining = remaining.drop { $0 != "," }
			}
		}
	}

	/**
	The site path that the path most likely meant, like `/gifski` for `/apps/gifski`, `/dato` for `/dato/`, or `/apps/faq` for `/apps/FAQ`: the one path with the same last component, like the page of an app, which is not at `/apps/<slug>`, or else the closest path (``closest(in:)``), like for a file name that many directories have (`icon.png`), or else the first path with the same last component.
	*/
	fileprivate func closestSitePath(in paths: [String]) -> String? {
		guard let lastComponent = split(separator: "/").last else {
			return closest(in: paths)
		}

		let sameLastComponent = paths.filter { $0.split(separator: "/").last == lastComponent }

		guard sameLastComponent.count != 1 else {
			return sameLastComponent.first
		}

		return closest(in: paths) ?? sameLastComponent.first
	}
}
