import Foundation

/**
Writes a site to the output directory: the public assets, every route, and the sitemap.

Afterwards, the output directory has exactly these files. Files that did not change are not written again, so a rebuild only touches what changed.
*/
public struct Publisher: Sendable {
	/**
	The site URL without a trailing slash, like `https://sindresorhus.com`.
	*/
	public let site: SiteOrigin
	public let project: Project
	public let output: URL

	public init(site: SiteOrigin, project: Project, output: URL) {
		self.site = site
		self.project = project
		self.output = output.standardizedFileURL
	}

	/**
	Publishes the routes and a sitemap of the pages that are in it. Returns what it published, for the checks of the site (``PublishedSite``).

	A page bundle's route must name its index file as its ``Route/Source/page(file:line:)`` source to publish its assets.

	Throws for conflicting output paths, if a file answers the URL of a page before the page's own file, if the output directory is unsafe, a checkout, or has files but is not a build of the site, or if a route fails to render.
	*/
	@discardableResult
	public func publish(_ routes: [Route]) async throws(PublishingError) -> PublishedSite {
		try await publish(routes, publicFiles: wrappingFileSystemErrors { try project.publicFiles() })
	}

	/**
	The public assets eligible for these routes, for build steps that read them before publication.
	*/
	public func publicFiles(for routes: [Route]) throws(PublishingError) -> [PublishedAsset] {
		let assets = try wrappingFileSystemErrors { try project.publicFiles() }
		return eligibleAssets(in: assets, for: routes)
	}

	/**
	Publishes routes with an asset inventory the build has already collected. A snapshot is written from its captured bytes.
	*/
	@discardableResult
	public func publish(_ routes: [Route], publicFiles assets: [PublishedAsset]) async throws(PublishingError) -> PublishedSite {
		let routes = routes + Sitemap(site: site, pages: routes).routes
		let publicFiles = eligibleAssets(in: assets, for: routes)
		try checkForCollisions(routes, publicFiles: publicFiles)
		try checkOutputLocation()

		let publicFilePaths = Set(publicFiles.map(\.outputFile))
		let publishedFiles = publicFilePaths.union(routes.map(\.outputFile))

		// The routes render in parallel, as many at a time as the cooperative thread pool runs. Files start first, as they are the slow ones, like the social cards.
		// Wait for every render before changing the files. A failed render leaves the previous build available in the preview.
		let routeFiles: [(PublishedFilePath, Data)]
		do {
			try Task.checkCancellation()
			let routesInRenderOrder = routes.filter(\.isFile) + routes.filter { !$0.isFile }
			// Named by their paths, so a crash or a hang in a debugger shows the page.
			routeFiles = try await routesInRenderOrder.concurrentMap(name: \.path.description) { route in
				try Task.checkCancellation()
				let data: Data
				do {
					data = try await route.output.render(site: site)
				} catch {
					try Task.checkCancellation()
					throw PublishingError.renderFailed(route.path, error)
				}

				try Task.checkCancellation()
				return (route.outputFile, data)
			}
			try Task.checkCancellation()
		} catch is CancellationError {
			throw .cancelled
		} catch let error as PublishingError {
			throw error
		} catch {
			throw .fileSystem(error)
		}

		// Check the destination just before changing it, as it can change while routes render.
		try checkOutputLocation()
		try wrappingFileSystemErrors { try output.createDirectory() }
		let previousContents = try wrappingFileSystemErrors { try output.checkedContentsRecursively() }
		let existingFiles = try filesOfPreviousBuild(in: previousContents, publishing: publishedFiles)
		let stagingDirectory = URL.temporaryDirectory.appending(path: "website-assets-\(UUID().uuidString)")
		defer {
			try? stagingDirectory.removeIfExists()
		}

		let stagedFiles = try wrappingFileSystemErrors {
			try stage(publicFiles, existingFiles: existingFiles, in: stagingDirectory)
		}

		// Cleanup must use a checked listing, and staging may have skipped files from the earlier listing.
		try checkOutputLocation()
		let contents = try wrappingFileSystemErrors { try output.checkedContentsRecursively() }
		guard try filesOfPreviousBuild(in: contents, publishing: publishedFiles) == existingFiles else {
			throw .outputChanged(output)
		}

		guard !Task.isCancelled else {
			throw .cancelled
		}

		try wrappingFileSystemErrors {
			// The old files are removed before installing the staged files, including names that only changed in case.
			try removeFiles(in: contents, except: publishedFiles)

			let fileManager = FileManager()
			for (file, destination) in stagedFiles {
				try destination.removeIfExists()
				try destination.deletingLastPathComponent().createDirectory()
				try fileManager.moveItem(at: file, to: destination)
			}

			for (path, data) in routeFiles {
				try write(data, to: path)
			}
		}

		return PublishedSite(routeFiles: Dictionary(uniqueKeysWithValues: routeFiles), publicFiles: publicFiles)
	}

	/**
	Selects the files that belong to a route in this build, along with standalone public assets.
	*/
	private func eligibleAssets(in assets: [PublishedAsset], for routes: [Route]) -> [PublishedAsset] {
		// A bundle stays with its own page, even when another route uses the same path.
		let owners = Set(routes.compactMap(\.bundleOwner))
		return assets.filter { asset in
			asset.bundleOwner.map(owners.contains) ?? true
		}
	}

	/**
	Runs a file operation, and wraps its error.
	*/
	private func wrappingFileSystemErrors<Value>(_ operation: () throws -> Value) throws(PublishingError) -> Value {
		do {
			return try operation()
		} catch {
			throw .fileSystem(error)
		}
	}

	/**
	Writes the rendered file of the route when it changed.
	*/
	private func write(_ data: Data, to path: PublishedFilePath) throws {
		let file = path.fileURL(in: output)

		guard (try? Data(contentsOf: file)) != data else {
			return
		}

		// Atomic, so the preview server never serves a half-written page during a rebuild.
		try file.deletingLastPathComponent().createDirectory()
		try data.write(to: file, options: .atomic)
	}

	/**
	Stages missing or changed public assets before removing anything from the previous build. Assets without snapshots are copied with their modification dates, without APFS clones, so the watcher of `website serve` does not see them as edits of the source (``Foundation/URL/copy(to:)``).
	*/
	private func stage(_ publicFiles: [PublishedAsset], existingFiles: Set<PublishedFilePath>, in directory: URL) throws -> [(file: URL, destination: URL)] {
		var stagedFiles = [(file: URL, destination: URL)]()

		for asset in publicFiles {
			let destination = asset.outputFile.fileURL(in: output)
			let isExistingFile = existingFiles.contains(asset.outputFile)
			let writeStagedFile: (URL) throws -> Void

			if let snapshot = asset.snapshot {
				guard !isExistingFile || (try? Data(contentsOf: destination)) != snapshot else {
					continue
				}

				writeStagedFile = { try snapshot.write(to: $0) }
			} else {
				// The target of a symbolic link, as a copy of the link itself, like `../shared/font.woff2`, would not resolve from the output directory.
				let source = asset.source.resolvingSymlinksInPath()

				guard source.isFile else {
					throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: source.path(percentEncoded: false)])
				}

				// A case-insensitive lookup also finds files that cleanup will remove because their names changed.
				guard !isExistingFile || FileStamp(source) != FileStamp(destination) else {
					continue
				}

				writeStagedFile = { try source.copy(to: $0) }
			}

			if stagedFiles.isEmpty {
				try directory.createDirectory()
			}

			let file = directory.appending(path: String(stagedFiles.count))
			try writeStagedFile(file)
			stagedFiles.append((file, destination))
		}

		return stagedFiles
	}

	/**
	Removes the files from earlier builds that are no longer published, and the directories that become empty.
	*/
	private func removeFiles(in contents: [URL], except publishedFiles: Set<PublishedFilePath>) throws {
		// Everything that is not a directory, also broken symbolic links, which are not files.
		// Output symlinks are replaced, so neither writes nor cleanup follow them outside the site.
		for file in contents where file.isSymbolicLink || (!file.isDirectory && !publishedFiles.contains(PublishedFilePath(file.path(relativeTo: output)))) {
			try file.removeIfExists()
		}

		let directories = contents
			.filter { !$0.isSymbolicLink && $0.isDirectory }
			.sorted(using: KeyPathComparator(\.path.count, order: .reverse))

		for directory in directories where directory.isEmptyDirectory {
			try directory.removeIfExists()
		}
	}

	/**
	The output directory is published into and files are removed from it, so it must not contain the project, be inside the public or content directory, or be a checkout.
	*/
	private func checkOutputLocation() throws(PublishingError) {
		// With symlinks resolved, so a link to the project is the project, and in lowercase, as the default disk of macOS ignores case, so the project in other case is the same directory.
		func components(_ url: URL) -> [String] {
			url.resolvingSymlinksInPath().pathComponents.map { $0.lowercased() }
		}

		let outputComponents = components(output)

		guard
			!components(project.root).starts(with: outputComponents),
			!outputComponents.starts(with: components(project.publicDirectory)),
			!outputComponents.starts(with: components(project.contentDirectory))
		else {
			throw PublishingError.unsafeOutput(output)
		}

		// The files of the checkout that did not change are removed, so the history and the other branches would be lost.
		guard !output.appending(path: ".git").exists else {
			throw PublishingError.repositoryOutput(output)
		}
	}

	/**
	The regular files of an existing build, by their paths as written on disk. A directory with files must contain a file that the site publishes, like `robots.txt`, as all other files are removed. A wrong `--output`, like `Sources` or the desktop, would otherwise lose all its files. An empty directory passes, and so does the directory of a build that failed after it copied the public files. Finder metadata (`.DS_Store`) does not count, but other hidden files, like `.env`, do.
	*/
	private func filesOfPreviousBuild(in contents: [URL], publishing publishedFiles: Set<PublishedFilePath>) throws(PublishingError) -> Set<PublishedFilePath> {
		let files = contents
			.filter { $0.isSymbolicLink || !$0.isDirectory }
			.filter { $0.lastPathComponent != ".DS_Store" }
			.map { (path: PublishedFilePath($0.path(relativeTo: output)), isSymbolicLink: $0.isSymbolicLink) }

		guard
			files.isEmpty
				|| files.contains(where: { publishedFiles.contains($0.path) })
		else {
			throw PublishingError.notSiteOutput(output)
		}

		return Set(files.lazy.filter { !$0.isSymbolicLink }.map(\.path))
	}

	/**
	Different paths can write the same file, like `/a` and `/a.html`, so collisions are checked on the output files. Case is ignored, as the files of `/About` and `/about` are the same file on a case-insensitive disk, and a name in another Unicode normalization is the same file on APFS. A file in the public directory and a file of a page bundle can also have the same path.

	A static host tries the file at the path itself before `<path>.html`, so a public file there answers the URL of a page.
	*/
	private func checkForCollisions(_ routes: [Route], publicFiles: [PublishedAsset]) throws(PublishingError) {
		func key(_ path: String) -> String {
			path.precomposedStringWithCanonicalMapping.lowercased()
		}

		// The files by their key, so the message of a collision has the path as it is written, and where each file comes from.
		var filesByKey = [String: (file: PublishedFilePath, source: Route.Source)]()

		func add(_ file: PublishedFilePath, source: Route.Source) throws(PublishingError) {
			if let other = filesByKey.updateValue((file, source), forKey: key(file.description)) {
				throw PublishingError.collision(file: file, firstSource: other.source, secondSource: source, root: project.root)
			}
		}

		for asset in publicFiles {
			try add(asset.outputFile, source: .file(asset.source))
		}

		func source(of route: Route) -> Route.Source {
			route.source ?? .route(route.path)
		}

		for route in routes {
			try add(route.outputFile, source: source(of: route))
		}

		// A file cannot also be a directory for another output file.
		var directoriesByKey = [String: (name: String, source: Route.Source)]()
		for entry in filesByKey.values {
			// A combining mark at the start of a filename can be part of the slash's Swift Character.
			var parent = entry.file.description.utf8[...]

			while let separator = parent.lastIndex(of: UInt8(ascii: "/")) {
				parent = parent[..<separator]
				let name = String(decoding: parent, as: UTF8.self)
				let directoryKey = key(name)

				if let ancestor = filesByKey[directoryKey] {
					throw PublishingError.fileDirectoryConflict(
						file: ancestor.file,
						fileSource: ancestor.source,
						descendant: entry.file,
						descendantSource: entry.source,
						root: project.root
					)
				}

				// The disk can merge two spellings into one directory, but the URLs preserve both spellings.
				let other = directoriesByKey[directoryKey, default: (name, entry.source)]
				guard name.utf8.elementsEqual(other.name.utf8) else {
					throw PublishingError.directorySpellingConflict(
						directory: name,
						source: entry.source,
						otherDirectory: other.name,
						otherSource: other.source,
						root: project.root
					)
				}

				directoriesByKey[directoryKey] = other
			}
		}

		for route in routes {
			let exactFile = key(route.path.relativePath)

			// A page is written to `<path>.html`, which the host serves after the file at the path. A file route is written at its path, which the loop above already checks.
			guard
				exactFile != key(route.outputFile.description),
				let other = filesByKey[exactFile]
			else {
				continue
			}

			throw PublishingError.shadowed(route.path, source: source(of: route), file: other.file, fileSource: other.source, root: project.root)
		}
	}
}

extension Route {
	fileprivate var isFile: Bool {
		guard case .file = output else {
			return false
		}

		return true
	}
}

/**
The size and modification date of a file, which tell whether a copy is out of date, or whether what was read from the file, like the size of an image, is still right.
*/
public struct FileStamp: Hashable, Sendable {
	let size: Int?
	let modificationDate: Date?

	/**
	From resource values that the caller already read, so a scan of many files reads them once.
	*/
	init(_ values: URLResourceValues?) {
		self.size = values?.fileSize
		self.modificationDate = values?.contentModificationDate
	}

	/**
	The current size and modification date, also when the URL already read them, as a URL keeps the values that it read.
	*/
	public init(_ file: URL) {
		var file = file
		file.removeCachedResourceValue(forKey: .fileSizeKey)
		file.removeCachedResourceValue(forKey: .contentModificationDateKey)
		self.init(try? file.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey]))
	}
}

/**
What ``Publisher/publish(_:)`` published, so the checks of the site, like the links, check what the build wrote, without reading the output directory again.
*/
public struct PublishedSite: Sendable {
	/**
	Every published file, relative to the output directory, like `apps/dato.html`: the files of the routes, and the public files.
	*/
	public let files: Set<PublishedFilePath>

	/**
	The content of the file of each route, by the file, like `apps/dato.html`. The public files are not in it, as they are copied as they are, so a check reads them from the project.
	*/
	public let routeFiles: [PublishedFilePath: Data]

	/**
	The published public files, and the files of page bundles, with their sources, like `robots.txt` from `public/robots.txt`. The files of a draft are not in it, as they are only published with its page. A check uses this list, not a new walk of the project, so it checks the files that the build published.
	*/
	public let publicFiles: [PublishedAsset]

	public init(routeFiles: [PublishedFilePath: Data], publicFiles: [PublishedAsset]) {
		self.files = Set(publicFiles.map(\.outputFile)).union(routeFiles.keys)
		self.routeFiles = routeFiles
		self.publicFiles = publicFiles
	}

	/**
	The text of the file of the route, like the HTML of a page, or `nil` when it was not published.
	*/
	public func text(of route: Route) -> String? {
		routeFiles[route.outputFile].map { String(decoding: $0, as: UTF8.self) }
	}
}

public enum PublishingError: Error, CustomStringConvertible, LocalizedError {
	/**
	Two sources write the same file, like a redirect and a page, by where they come from (``Route/source``).
	*/
	case collision(file: PublishedFilePath, firstSource: Route.Source, secondSource: Route.Source, root: URL)

	/**
	One source writes a file at a path another source needs as a directory.
	*/
	case fileDirectoryConflict(file: PublishedFilePath, fileSource: Route.Source, descendant: PublishedFilePath, descendantSource: Route.Source, root: URL)

	/**
	Two sources use different spellings of a directory that the disk treats as one directory.
	*/
	case directorySpellingConflict(directory: String, source: Route.Source, otherDirectory: String, otherSource: Route.Source, root: URL)

	/**
	The host serves a file at the path of a route, like `dato.html` for a redirect from `/dato.html`, instead of the route, by where the route and the file come from (``Route/source``).
	*/
	case shadowed(RoutePath, source: Route.Source, file: PublishedFilePath, fileSource: Route.Source, root: URL)
	case renderFailed(RoutePath, any Error)
	case cancelled
	case unsafeOutput(URL)
	case repositoryOutput(URL)
	case outputChanged(URL)

	/**
	The output directory has files, but none that the site publishes, like `Sources` (``Publisher``).
	*/
	case notSiteOutput(URL)

	/**
	Reading or writing a file failed, like when the public directory is missing.
	*/
	case fileSystem(any Error)

	public var errorDescription: String? {
		description
	}

	public var description: String {
		switch self {
		case .collision(let file, let firstSource, let secondSource, let root):
			"Two sources write \(file): \([firstSource, secondSource].map { $0.description(relativeTo: root) }.formattedList(.and)). Change one of them."
		case .fileDirectoryConflict(let file, let fileSource, let descendant, let descendantSource, let root):
			"Cannot write \(file) from \(fileSource.description(relativeTo: root)) as a file, because \(descendant) from \(descendantSource.description(relativeTo: root)) needs it as a directory. Change one of them."
		case .directorySpellingConflict(let directory, let source, let otherDirectory, let otherSource, let root):
			"Cannot use both \(directory) for \(source.description(relativeTo: root)) and \(otherDirectory) for \(otherSource.description(relativeTo: root)) as directories. Use the same spelling for both."
		case .shadowed(let path, let source, let file, let fileSource, let root):
			"The URL \(path) of \(source.description(relativeTo: root)) is also served from \(file), \(fileSource.description(relativeTo: root)), so the host may serve that file instead. Change one of them."
		case .renderFailed(let path, let error):
			"Could not render \(path): \(error)"
		case .cancelled:
			"Publishing was cancelled."
		case .fileSystem(let error):
			// The localized description of a file error names the file, like `The folder “public” doesn’t exist.`, without the details of the error.
			"Could not read or write a file: \(error.localizedDescription)"
		case .unsafeOutput(let output):
			"Refusing to publish to \(output.path(percentEncoded: false)), because it would delete the project or write into the public or content directory."
		case .repositoryOutput(let output):
			"Refusing to publish to \(output.path(percentEncoded: false)), because it is a git checkout, and the files that are not part of the site would be removed."
		case .outputChanged(let output):
			"The files in \(output.path(percentEncoded: false)) changed while public assets were prepared. Run the build again."
		case .notSiteOutput(let output):
			"Refusing to publish to \(output.path(percentEncoded: false)), because it has files and is not a build of the site. The build deletes each file that the site does not publish. Use an empty folder."
		}
	}
}
