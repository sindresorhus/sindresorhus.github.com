import Foundation
import SiteKit
import TestSupport
import Testing
@testable import Website

struct ScriptPublicationStateTests {
	@Test(.temporaryDirectory, arguments: [false, true])
	func `production ignores a broken script in a draft page bundle`(sharesRoute: Bool) async throws {
		var files = [
			"content/apps/draft/index.md": App.testMarkdown(frontmatter: "isDraft: true"),
			"content/pages/published/index.md": "---\ntitle: 'Published'\n---\n\nPublished content.",
			"content/pages/published/extra.js": "export {};",
			"public/scripts/site.js": "export {};",
		]

		if sharesRoute {
			files["content/pages/draft.md"] = "---\ntitle: 'Released page'\n---\n\nReleased content."
		}

		let project = try Project.testSite(files: files)
		let draftScript = project.root.appending(path: "content/apps/draft/preview.js")
		let missingScript = project.root.appending(path: "missing.js")
		try FileManager().createSymbolicLink(at: draftScript, withDestinationURL: missingScript)
		let output = project.root.appending(path: "dist")

		let report = try await Site.build(project: project, output: output, externalData: .none, isPreview: false)

		#expect(report.routes.contains { $0.path == #path("/draft") } == sharesRoute)
		#expect(report.published.publicFiles.contains { $0.path == #path("/scripts/site.js") })
		#expect(report.published.publicFiles.contains { $0.path == #path("/published/extra.js") })
		#expect(!report.published.publicFiles.contains { $0.path == #path("/draft/preview.js") })
	}

	@Test(.temporaryDirectory)
	func `preview publishes assets of a draft page that it renders`() async throws {
		let script = "export {};"
		let project = try Project.testSite(files: [
			"content/apps/draft/index.md": App.testMarkdown(frontmatter: "isDraft: true"),
			"content/apps/draft/preview.js": script,
			"content/apps/draft/note.txt": "Draft note",
			"content/pages/reference.md": "---\ntitle: 'Reference'\n---\n\nSee the [draft script](/draft/preview.js) and its [note](/draft/note.txt).",
			"public/scripts/site.js": script,
		])
		let output = project.root.appending(path: "dist")
		let report = try await Site.build(project: project, output: output, externalData: .none, isPreview: true)

		#expect(report.routes.contains { $0.path == #path("/draft") })
		#expect(try String(contentsOf: output.appending(path: "draft/preview.js"), encoding: .utf8) == script)
		#expect(try String(contentsOf: output.appending(path: "draft/note.txt"), encoding: .utf8) == "Draft note")
		let destinations = report.brokenLinks.filter { $0.link.page == #path("/reference") }.compactMap(\.link.destination)
		#expect(Set(destinations).isSuperset(of: ["/draft/preview.js", "/draft/note.txt"]))
	}

	@Test(.temporaryDirectory, arguments: [false, true])
	func `public script bytes and paths come from the same read as their hashes`(renamesScript: Bool) async throws {
		let original = "\u{FEFF}// Main script.\nimport '/scripts/base.js';"
		let replacement = "import '/scripts/new-base.js';"
		let root = try URL.temporaryDirectory(files: [
			"public/scripts/main.js": original,
			"public/scripts/base.js": "export {};",
			"public/scripts/new-base.js": "export {};",
			"public/note.txt": "Old note",
		])
		let project = Project(root: root)
		let path = #path("/scripts/main.js")
		let renamed = #path("/scripts/renamed.js")
		let output = root.appending(path: "dist")
		let publisher = Publisher(site: Site.origin, project: project, output: output)
		let scripts = try Site.Scripts(project: project)
		let versioned = scripts.versioned(path).description
		#expect(versioned == "/scripts/main.js?v=\(String(Data(original.utf8).stableHash, radix: 16))")

		// Edits here simulate a save after the hash and import map were collected.
		let originalSource = project.publicFile(path)
		let currentPath: RoutePath

		if renamesScript {
			try originalSource.removeIfExists()
			currentPath = renamed
		} else {
			currentPath = path
		}

		try Data(replacement.utf8).write(to: project.publicFile(currentPath), options: .atomic)
		try Data("Current note".utf8).write(to: project.publicFile(#path("/note.txt")), options: .atomic)
		try Data("New note".utf8).write(to: project.publicFile(#path("/extra.txt")))
		let routes = [Route.page(.root) { #"<script src="\#(versioned)"></script>"# }]

		let published = try await publisher.publish(routes, publicFiles: scripts.publicFiles(replacingScriptsIn: project.publicFiles()))
		#expect(published.publicFiles.contains { $0.path == path && $0.source.path(relativeTo: project.root) == "public/scripts/main.js" })
		#expect(!published.publicFiles.contains { $0.path == renamed })
		#expect((try? Data(contentsOf: output.appending(path: "scripts/main.js"))) == Data(original.utf8))
		#expect(try String(contentsOf: output.appending(path: "note.txt"), encoding: .utf8) == "Current note")
		#expect(try String(contentsOf: output.appending(path: "extra.txt"), encoding: .utf8) == "New note")
		#expect(scripts.records[path]?.imports == [.init(path: #path("/scripts/base.js"), kind: .static)])
		#expect(published.routeFiles["index.html"] == Data(#"<script src="\#(versioned)"></script>"#.utf8))

		let nextBuild = try Site.Scripts(project: project)
		#expect(nextBuild.versioned(currentPath).description != versioned)
		#expect(nextBuild.records[currentPath]?.imports == [.init(path: #path("/scripts/new-base.js"), kind: .static)])

		var unchangedScript = output.appending(path: "scripts/base.js")
		let previousDate = Date(timeIntervalSince1970: 1_000)
		var values = URLResourceValues()
		values.contentModificationDate = previousDate
		try unchangedScript.setResourceValues(values)

		let nextURL = nextBuild.versioned(currentPath).description
		try await publisher.publish(
			[.page(.root) { #"<script src="\#(nextURL)"></script>"# }],
			publicFiles: nextBuild.publicFiles(replacingScriptsIn: project.publicFiles())
		)
		#expect(try Data(contentsOf: output.appending(path: currentPath.relativePath)) == Data(replacement.utf8))
		#expect(try output.appending(path: "scripts/base.js").resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate == previousDate)
		if renamesScript {
			#expect(!output.appending(path: "scripts/main.js").exists)
		}
	}
}
