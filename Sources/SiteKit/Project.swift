import Foundation
import Subprocess

/**
The source directory of a site: content, data, and the public assets that are copied as-is.
*/
public struct Project: Sendable {
	public let root: URL

	/**
	The path of the pages of each content directory, keyed by the canonical path of the directory relative to the root, like `/` for `content/apps`, so the files of a page bundle are published next to its page, like `/dato/icon.png` for `content/apps/dato/icon.png`. The files of the page bundles in the other content directories are published at their path relative to the content directory. Either way, they are only published when the site publishes their page (``contentDirectory``). The directories must not be inside each other, and their paths must not have empty, `.`, or `..` components, or NUL characters.
	*/
	public let pageRoutes: [ContentDirectory: RoutePath]

	public init(root: URL, pageRoutes: [ContentDirectory: RoutePath] = [:]) {
		let directories = pageRoutes.keys.map { $0.value.slashSeparatedComponents() }

		for (index, directory) in directories.enumerated() {
			precondition(!directories.dropFirst(index + 1).contains { directory.starts(with: $0) || $0.starts(with: directory) }, "Page route source directories must not be inside each other.")
		}

		self.root = root.standardizedFileURL
		self.pageRoutes = pageRoutes
	}

	/**
	Files that are published unchanged, like images and scripts.
	*/
	public var publicDirectory: URL {
		root.appending(path: "public")
	}

	/**
	The content files. A page is a Markdown file, or a directory with an `index.md` (a page bundle). The other files in that directory, like images, are published unchanged next to the page (``pageRoutes``), but only when the site publishes the page, so a draft does not publish its files.

	Limitation: Only the files directly next to the `index.md` are published, not the files in its subdirectories.
	*/
	public var contentDirectory: URL {
		root.appending(path: "content")
	}

	/**
	The file or directory behind a public URL path, like `/dato/icon.png`: in a page bundle in the content directory, or else in the public directory.
	*/
	public func publicFile(_ path: RoutePath) -> URL {
		let candidates = pageRoutes.compactMap { directory, route in
			path.relative(to: route).map { directory.fileURL(in: root).appending(path: $0) }
		}
		// The files of the content directories without a page route are at their path relative to the content directory.
		let unroutedFile = contentDirectory.appending(path: path.relativePath)
		let isUnrouted = !pageRoutes.keys.contains { unroutedFile.isInside($0.fileURL(in: root)) }

		let file = (candidates + (isUnrouted ? [unroutedFile] : [])).first {
			$0.pageBundleIndex.isFile
				|| $0.isPageBundleFile
		}

		return file ?? publicDirectory.appending(path: path.relativePath)
	}

	/**
	The file behind a public URL path, like `dato/icon.png`, or `nil` when there is none. Use it to check that a file that content names exists, like an icon or a script, so a call site cannot forget to test the result of ``publicFile(_:)``.
	*/
	public func existingPublicFile(_ path: RoutePath) -> URL? {
		let file = publicFile(path)
		return file.isFile ? file : nil
	}

	/**
	The path of a file of a page bundle in the site, like `/dato/icon.png` for `content/apps/dato/icon.png`. `nil` for any other file.
	*/
	public func publicPath(ofContentFile file: URL) -> RoutePath? {
		guard
			file.isPageBundleFile,
			file.isInside(contentDirectory)
		else {
			return nil
		}

		for (directory, route) in pageRoutes {
			let directoryURL = directory.fileURL(in: root)

			if file.isInside(directoryURL) {
				return RoutePath("\(route)/\(file.path(relativeTo: directoryURL))")
			}
		}

		return RoutePath("/" + file.path(relativeTo: contentDirectory))
	}

	/**
	The files that are published unchanged, as their path in the site and their source: the files in the public directory, and the files of the page bundles in the content directory. `.DS_Store` files are left out. A broken symbolic link is included so the publisher can report an error before writing the site.
	*/
	public func publicFiles() throws -> [PublishedAsset] {
		let bundleFiles: [PublishedAsset] = if contentDirectory.isDirectory {
			try contentDirectory.assetFilesRecursively().compactMap { file in
				guard let path = publicPath(ofContentFile: file) else {
					return nil
				}

				let owner = Route.BundleOwner(page: path.parent, index: file.deletingLastPathComponent().pageBundleIndex)
				return PublishedAsset(path: path, source: file, bundleOwner: owner)
			}
		} else {
			[]
		}

		return (try publicDirectory.assetFilesRecursively().map { PublishedAsset(path: RoutePath("/" + $0.path(relativeTo: publicDirectory)), source: $0) } + bundleFiles)
			.filter { $0.source.lastPathComponent != ".DS_Store" }
	}

	/**
	The script files of the elements (``ElementScript``): every `.js` file in a `Scripts` folder in the `Sources` directory, with the path that the build publishes it at, like `/scripts/elements/Clock.js` for `Sources/Website/Scripts/Clock.js`. Empty without a `Sources` directory.

	The file name is the path, so two scripts with the same name would be published to the same file, which the publisher refuses.
	*/
	public func elementScripts() -> [PublishedAsset] {
		root.appending(path: "Sources").contentsRecursively(includesHiddenFiles: false)
			.filter {
				$0.pathExtension == "js"
					&& $0.deletingLastPathComponent().lastPathComponent == "Scripts"
			}
			.sorted(using: KeyPathComparator(\.path, comparator: String.StandardComparator.lexical))
			.map { PublishedAsset(path: ElementScript.publishedPath(of: $0), source: $0) }
	}

	/**
	The date of the last commit that changed each Markdown file, or each file that matches the pathspecs, like the path of a video, keyed by the standardized file URL, like the URLs of loaded Markdown files. Load it once for all content types, as it runs `git log`.

	Moving a file without changing it does not count as a change, so the dates survive a reorganization. The commits in ``ignoredCommitsFile``, like a change of the syntax of all the files, do not count either, as search engines trust the dates only when they are the last real change of a page. Empty when the project is not a git repository or git is missing. A shallow clone only knows the dates of its commits.

	- Parameter pathspecs: The git pathspecs of the files, like `*.md`. Give a path of a file as `:(literal)<path>`, so a glob character in its name, like `[`, is not a pattern.
	*/
	public func lastCommitDates(matching pathspecs: [String] = ["*.md"]) async -> [URL: Date] {
		await commitDates(matching: pathspecs, selecting: .lastChange)
	}

	/**
	The date of the commit that added each file, keyed by its standardized file URL. A rename keeps this date when both paths match the pathspecs, like a video that moves between directories. An edit after the addition does not affect the date. The commits in ``ignoredCommitsFile`` still count as additions. A shallow clone only knows the dates of its commits.
	*/
	public func firstCommitDates(matching pathspecs: [String]) async -> [URL: Date] {
		await commitDates(matching: pathspecs, selecting: .addition)
	}

	private enum CommitDateSelection {
		case lastChange
		case addition
	}

	/**
	Reads the dates of matching files in one log, keeping their paths up to date across renames.
	*/
	private func commitDates(matching pathspecs: [String], selecting selection: CommitDateSelection) async -> [URL: Date] {
		enum EarlierPath {
			case current(String)
			case retired
		}

		let ignoredCommits = selection == .lastChange ? self.ignoredCommits : []

		var dates = [String: Date]()
		var date: Date?

		// A path at this point in history either leads to a current file or belongs to an older, unrelated file.
		var earlierPaths = [String: EarlierPath]()

		// Without `core.quotePath=false`, git quotes paths with non-ASCII characters, so they would not match the files.
		guard let output = try? await runGit(["-c", "core.quotePath=false", "log", "--find-renames", "--name-status", "--format=%x00%H %cI", "--relative", "--"] + pathspecs) else {
			return [:]
		}

		// Commits are newest first, so the first change is the latest, and the first addition is when this file started to exist.
		for line in output.split(separator: "\n") {
			if line.hasPrefix("\0") {
				let parts = line.dropFirst().split(separator: " ")
				let isIgnored = parts.first.map { hash in ignoredCommits.contains { hash.hasPrefix($0) } } ?? false
				// An ignored commit has no date, so it changes no date, but its renames still count.
				date = isIgnored ? nil : parts.last.flatMap { try? Date(String($0), strategy: .iso8601) }
				continue
			}

			let fields = line.split(separator: "\t")

			guard
				let status = fields.first,
				let path = fields.last.map(String.init)
			else {
				continue
			}

			let lineage = earlierPaths[path] ?? .current(path)

			if
				status.hasPrefix("R"),
				fields.count == 3
			{
				earlierPaths[String(fields[1])] = lineage
				earlierPaths[path] = .retired
			} else if status == "A" || status == "D" {
				earlierPaths[path] = .retired
			}

			let matchesSelection = switch selection {
			case .lastChange:
				// `R100` is a rename without changes.
				status != "R100" && status != "D"
			case .addition:
				status == "A"
			}

			if
				let date,
				matchesSelection,
				case .current(let currentName) = lineage,
				dates[currentName] == nil
			{
				dates[currentName] = date
			}
		}

		return Dictionary(uniqueKeysWithValues: dates.map { (root.appending(path: $0.key).standardizedFileURL, $0.value) })
	}

	/**
	The files that git lists as changed or new, like for `website check --changed`: each file of a new directory, and both paths of a renamed file. Throws when the project is not a git repository or git is missing. Limitation: the paths are relative to the root of the repository, so the project root must be the root of the repository, like for the site.
	*/
	public func changedFiles() async throws -> [URL] {
		// `-z` separates the paths with NUL characters and does not quote them, and `-uall` lists each file of a new directory, not only the directory.
		guard let output = try? await runGit(["status", "--porcelain", "-z", "-uall"]) else {
			throw ContentError(reason: "Could not list the changed files with git.")
		}

		// Each entry is the status, a space, and the path, like `M  content/apps/dato/index.md`. A rename or copy is followed by its old path, without a status.
		var paths = [String]()
		var entries = output.split(separator: "\0").map(String.init).makeIterator()

		while let entry = entries.next() {
			paths.append(String(entry.dropFirst(3)))

			// The index or the worktree column can have the rename, like ` R` for a file that was moved without git, and whose new path was added with `--intent-to-add`.
			let status = entry.prefix(2)

			if
				status.contains("R") || status.contains("C"),
				let oldPath = entries.next()
			{
				paths.append(oldPath)
			}
		}

		return paths.map { root.appending(path: $0) }
	}

	/**
	Runs git in the project root with the arguments, like `["status"]`, and returns its output, or `nil` when git fails, like outside a repository. The errors of git are left out. Throws when git cannot start, like when it is missing, or when the output is more than 64 MB.
	*/
	private func runGit(_ arguments: [String]) async throws -> String? {
		let result = try await run(
			.name("git"),
			arguments: Arguments(["-C", root.path(percentEncoded: false)] + arguments),
			output: .string(limit: 64_000_000)
		)

		return result.terminationStatus.isSuccess ? result.standardOutput : nil
	}
}

/**
A file published unchanged at a site path, retaining its source alongside its destination.
*/
public struct PublishedAsset: Sendable {
	public let path: RoutePath
	public let source: URL

	/**
	The page bundle that owns this file, like `content/apps/dato/index.md` for `/dato/icon.png`. A bundle file is published only with its page.
	*/
	public let bundleOwner: Route.BundleOwner?

	/**
	The bytes already read for this build, for an asset whose metadata comes from that same read.
	*/
	public let snapshot: Data?

	/**
	A source file and the site path at which it is published.
	*/
	init(path: RoutePath, source: URL) {
		self.init(path: path, source: source, bundleOwner: nil)
	}

	fileprivate init(
		path: RoutePath,
		source: URL,
		bundleOwner: Route.BundleOwner?,
		snapshot: Data? = nil
	) {
		self.path = path
		self.source = source
		self.bundleOwner = bundleOwner
		self.snapshot = snapshot
	}

	/**
	The destination file relative to the output directory.
	*/
	public var outputFile: PublishedFilePath {
		PublishedFilePath(path.relativePath)
	}

	/**
	Retains the asset's destination and owner with the bytes read from it.
	*/
	public func capturing(_ bytes: Data) -> Self {
		Self(
			path: path,
			source: source,
			bundleOwner: bundleOwner,
			snapshot: bytes
		)
	}
}

extension Project {
	/**
	The file with the commits that do not count as changes of the pages (``lastCommitDates(matching:)``), one hash or the start of one per line, like `fb119204`, with `#` comments. For a commit that changes many files without changing what they say to readers, like a change of the syntax of the frontmatter.
	*/
	public var ignoredCommitsFile: URL {
		root.appending(path: ".lastmod-ignore-revs")
	}

	/**
	The hashes in ``ignoredCommitsFile``, or none without the file.
	*/
	private var ignoredCommits: [String] {
		let text = (try? String(contentsOf: ignoredCommitsFile, encoding: .utf8)) ?? ""

		return text.split(whereSeparator: \.isNewline)
			.map { line in line.prefix { $0 != "#" }.trimmingCharacters(in: .whitespaces) }
			.filter { !$0.isEmpty }
	}
}

extension URL {
	/**
	Whether the URL is a Markdown content file, like `content/apps/faq.md`, by its extension.
	*/
	public var isMarkdownFile: Bool {
		pathExtension == "md"
	}

	/**
	The Markdown file of the page bundle that is this directory, like `content/apps/dato/index.md` for `content/apps/dato`.
	*/
	public var pageBundleIndex: URL {
		appending(path: "index.md")
	}

	/**
	Whether the URL is the Markdown file of a page bundle (``pageBundleIndex``), like `content/apps/dato/index.md`. The name is compared exactly, so `Index.md` is not, also on a disk that ignores case.
	*/
	public var isPageBundleIndex: Bool {
		lastPathComponent == "index.md"
	}

	/**
	Whether the URL is a file next to the `index.md` of a page bundle, like `content/apps/dato/icon.png`. Markdown files are content, so they are not.
	*/
	fileprivate var isPageBundleFile: Bool {
		!isMarkdownFile
			&& isAssetFile
			&& deletingLastPathComponent().pageBundleIndex.isFile
	}

	/**
	Files and broken symbolic links below this directory, in lexical path order.
	*/
	fileprivate func assetFilesRecursively() throws -> [URL] {
		try checkedContentsRecursively()
			.filter(\.isAssetFile)
			.sorted(using: KeyPathComparator(\.path, comparator: String.StandardComparator.lexical))
	}

	/**
	A file or a broken symbolic link that the publisher will diagnose if its page is published.
	*/
	fileprivate var isAssetFile: Bool {
		isFile || (isSymbolicLink && !exists)
	}
}

extension Project {
	/**
	A canonical content directory relative to the project root, distinct from a published path or an absolute filesystem URL.
	*/
	public struct ContentDirectory: Hashable, Sendable, CustomStringConvertible, ExpressibleByStringLiteral {
		public let value: String

		/**
		Checks a code-owned content directory. Use `init(validating:)` for external input.
		*/
		public init(_ value: String) {
			do {
				try self.init(validating: value)
			} catch {
				preconditionFailure(error.reason)
			}
		}

		/**
		Checks a literal content directory.
		*/
		public init(stringLiteral value: String) {
			self.init(value)
		}

		/**
		Validates a nonempty relative directory without empty, `.` or `..` components.
		*/
		public init(validating value: String) throws(ContentError) {
			let components = value.slashSeparatedComponents(omittingEmptySubsequences: false)

			guard
				!value.contains("\0"),
				components.allSatisfy({ !$0.isEmpty && $0 != "." && $0 != ".." })
			else {
				throw ContentError(reason: "A content directory must be a canonical relative path, got “\(value)”.")
			}

			self.value = value
		}

		public var description: String {
			value
		}

		/**
		Resolves this directory against its project root.
		*/
		public func fileURL(in root: URL) -> URL {
			root.appending(path: value)
		}
	}
}
