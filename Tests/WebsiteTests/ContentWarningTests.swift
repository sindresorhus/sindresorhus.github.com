import CoreGraphics
import Foundation
import ImageIO
import SiteKit
import TestSupport
import Testing
import UniformTypeIdentifiers
@testable import Website

struct ContentWarningTests {
	@Test
	func `link warnings recognize mixed-case URL schemes and hostnames`() async throws {
		let app = try await App(body: """
		[Example](HTTP://Example.com/thing)

		[Download](HTTPS://WWW.DROPBOX.COM/scl/fi/example/thing.zip)

		[Direct download](HTTPS://WWW.DROPBOX.COM/scl/fi/example/direct.zip?dl=1)
		""")
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .insecureLink, .dropboxPreviewLink)
		#expect(warnings.count == 2)
		#expect(warnings.contains { $0.contains("HTTP://Example.com/thing") })
		#expect(warnings.contains { $0.contains("HTTPS://WWW.DROPBOX.COM/scl/fi/example/thing.zip") })
	}

	@Test
	func `link warnings read complete IPv6 URLs and exempt loopback addresses`() async throws {
		let app = try await App(body: """
		```sh
		curl 'http://[::1]:8000/preview'
		curl 'http://[0:0:0:0:0:0:0:1]/preview'
		```

		[Remote](http://[2001:db8::22]/file?utm_source=example)

		[Host only](http://[2001:db8::23])
		""")
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .insecureLink, .trackingParameter)
		#expect(warnings.count == 3)
		#expect(warnings.count { $0.contains("http://[2001:db8::22]/file?utm_source=example") } == 2)
		#expect(warnings.count { $0.contains("http://[2001:db8::23]") } == 1)
	}

	@Test
	func `scheduled day warnings recognize padded dates and leap dates within the range`() async throws {
		let project = Project.empty
		let file = try MarkdownFile(contents: """
		---
		title: 'Sale'
		---

		@Scheduled(from: 2024-02-09, until: 2028-02-29) {
		February 09 is in the schedule. February 29 is in a leap year.
		February 30 and April 31 are outside the schedule.
		}
		""", url: project.root.appending(path: "content/pages/sale.md"))
		let page = try MarkdownPage(file: file.decoded(), project: project, today: SiteContent.test().today)
		let warnings = await SiteContent.test(pages: [page]).warningTexts(of: .scheduledDayOutsideDates)
		#expect(warnings.count == 2)
		#expect(warnings.contains { $0.contains("February 30") })
		#expect(warnings.contains { $0.contains("April 31") })
	}

	@Test(.temporaryDirectory)
	func `a production check warns about drafts dated before published entries`() async throws {
		let project = try Project.testSite(files: [
			"content/apps/test.md": App.testMarkdown(),
			"content/apps/draft-app.md": App.testMarkdown(
				title: "Draft App",
				publicationDate: "2025-01-01",
				frontmatter: "isDraft: true"
			),
			"content/blog/test.md": "---\ntitle: 'Published Post'\npublicationDate: 2026-01-01\n---\n\nText.",
			"content/blog/draft-post.md": "---\nisDraft: true\ntitle: 'Draft Post'\npublicationDate: 2025-02-01\n---\n\nText.",
		])
		let content = try await SiteContent.load(from: project, externalData: .none)
		let warnings = await content.warningTexts(of: .oldDraftDate)

		#expect(warnings.count == 2)
		#expect(warnings.contains { $0.hasPrefix("content/apps/draft-app.md:4: The draft is dated 2025-01-01") })
		#expect(warnings.contains { $0.hasPrefix("content/blog/draft-post.md:4: The draft is dated 2025-02-01") })
		#expect(Site(content: content).draftRoutes.isEmpty)
	}

	@Test(arguments: [
		("- First\n\n<!-- A note -->\n\n- Second", 1),
		("1. First\n\n<!-- A note -->\n\n2. Second", 1),
		("- First\n\n<!-- A note -->\n\n<!-- Another note -->\n\n- Second", 1),
		("- First\n  <!-- A note -->\n- Second", 0),
		("1. First\n\n<!-- A note -->\n\n- Second", 0),
		("- First\n\n<!-- A note -->\n\n1. Second", 0),
		("- First\n\n<!-- A note -->\n\nA paragraph.\n\n- Second", 0),
	])
	func `comments between lists warn once only for the same kind of list`(body: String, expectedCount: Int) async throws {
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .commentSplitsList)

		#expect(warnings.count == expectedCount)
		#expect(warnings.allSatisfy { $0.contains("If they should be one list, use the same list marker") })
	}

	@Test(arguments: [
		("- **Time Travel**\\\n\tSlide to see the time later.", 1),
		("- Time Travel\n\t:: Slide to see the time later.", 0),
		("- **Time Travel:** Slide to see the time later.", 0),
		("- See **Time Travel**\\\n\tfor the time later.", 0),
		("**Time Travel**\\\nSlide to see the time later.", 0),
	])
	func `a list item with a bold name and a line break is a warning`(body: String, expectedCount: Int) async throws {
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .boldNameWithLineBreak)

		#expect(warnings.count == expectedCount)
	}

	@Test(arguments: [
		("The free [Test](/test) app.", true),
		("### The free [Test](/test) app", true),
		("Test is free.", true),
		("Test, a free app.", true),
		("The ad-free [Test](/test) app.", false),
		("Test is freedom.", false),
		("`free Test`", false),
		("```\nfree Test\n```", false),
		("<!-- free Test -->", false),
		("The free `example` [Test](/test) app.", false),
	])
	func `paid app warnings check price claims in visible guide text`(text: String, expectsWarning: Bool) async throws {
		let app = try await App(frontmatter: "gumroad: {id: 'test', price: 6}")
		let guide = try await Guide(markdown: Guide.testMarkdown(body: "\(Guide.testBody)\n\n\(text)"))
		let resolved = try #require(Guide.Resolved(guide: guide, apps: [app]))
		let content = SiteContent.test(apps: [app], guides: [resolved])

		#expect(await content.warningTexts(of: .freePaidApp).count == (expectsWarning ? 1 : 0))
	}

	@Test(arguments: [("The free Test app.", true), ("The ad-free Test app.", false)])
	func `paid app warnings check price claims in guide descriptions`(description: String, expectsWarning: Bool) async throws {
		let app = try await App(frontmatter: "gumroad: {id: 'test', price: 6}")
		let markdown = Guide.testMarkdown().replacing("description: 'Use Test.'", with: "description: '\(description)'")
		let guide = try await Guide(markdown: markdown)
		let resolved = try #require(Guide.Resolved(guide: guide, apps: [app]))
		let content = SiteContent.test(apps: [app], guides: [resolved])

		#expect(await content.warningTexts(of: .freePaidApp).count == (expectsWarning ? 1 : 0))
	}

	@Test
	func `finds spelling mistakes, vague links, links to the site, and facts that the App Store does not agree with`() async throws {
		let source = App.testMarkdown(platforms: [.macOS, .iOS], frontmatter: "appStoreID: 123\nminimumOSVersion: '26'", body: "The app has a shorcut. Read more [here](https://example.com) or `in` in the code. See [Velja](https://sindresorhus.com/velja#faq).\n\n*Requires macOS 15 or later*\n")
		let app = try await App(markdown: source)
		let info = try AppStoreInfo(json: #"{"trackId": 123, "price": 5, "currency": "USD", "kind": "mac-software", "minimumOsVersion": "27.0"}"#)
		let content = SiteContent.test(apps: [app], appData: SiteContent.AppData(appStoreInfo: [123: info]))

		let warnings = await content.warningTexts()

		#expect(warnings == [
			"content/apps/test.md: The App Store price is $5, but `isPaid` is false.",
			"content/apps/test.md: `platforms` has iOS, but the App Store version is a Mac app.",
			"content/apps/test.md:12: Mentions macOS 15, but the App Store version needs macOS 27.",
			"content/apps/test.md: The app has no `icon.png` next to it, so it shows a placeholder icon.",
			"content/apps/test.md: The app has no screenshots (`screenshot*.png/jpg`) or videos (`video*.mp4`) next to it, so its page shows none.",
			"content/apps/test.md:7: `minimumOSVersion` is not needed, as the page shows the version of the App Store instead, 27. Remove it.",
			"content/apps/test.md:10: The link text “here” does not say where the link goes.",
			"content/apps/test.md:10: Link to the site with a site path, like `/velja#faq`, so the build checks the link.",
			"content/apps/test.md:10: Unknown word: “shorcut”.",
		])
	}

	/**
	The spelling check reads the text of the parsed Markdown, so code, HTML, and comments are left out, also in `~~~` code blocks and HTML tags that span lines.
	*/
	@Test
	func `the spelling check reads only text`() async throws {
		let source = App.testMarkdown(body: "~~~\nsdfgh qwerty\n~~~\n\n<div\n  class=\"xyzzyq\">Text</div>\n\nThe app has a shorcut, see https://example.com/abcdefgh.\n")
		let app = try await App(markdown: source)
		let content = SiteContent.test(apps: [app])

		let warnings = await content.warningTexts(of: .unknownWord, .repeatedWord)

		#expect(warnings == ["content/apps/test.md:15: Unknown word: “shorcut”."])
	}

	@Test(.temporaryDirectory)
	func `shared answers are checked once at their source lines`() async throws {
		let project = Project.site(
			root: try URL.temporaryDirectory(
				files: [
					"content/shared-questions.md": "### Shared question {#shared}\n\nThe the app has a shorcut. Read [here](https://example.com).\n",
				]
			)
		)
		var apps = [App]()

		for slug in ["first", "second"] {
			apps.append(try await App(frontmatter: "sharedQuestions: ['shared']", body: "## Frequently Asked Questions {#faq}\n", slug: slug, project: project))
		}

		let content = SiteContent.test(apps: apps, sharedQuestions: try App.SharedQuestions.Library(project: project), project: project)
		let warnings = await content.warningTexts(of: .vagueLinkText, .repeatedWord, .unknownWord)

		#expect(warnings == [
			"content/shared-questions.md:3: The link text “here” does not say where the link goes.",
			"content/shared-questions.md:3: Repeated word: “The the”.",
			"content/shared-questions.md:3: Unknown word: “shorcut”.",
		])
	}

	/**
	The texts of a file are checked in one string, so each unknown word must still get the line of its own text, also after characters that are two UTF-16 code units, like an emoji.
	*/
	@Test
	func `an unknown word is reported at the line of its text`() async throws {
		let source = App.testMarkdown(body: "It is “fast” and *has a shorcut*.\n\n- One\n- Two mispeled\n\n🎉🎉🎉🎉🎉🎉 wrod\n\nA speling.\n")
		let app = try await App(markdown: source)
		let content = SiteContent.test(apps: [app])

		let warnings = await content.warningTexts(of: .unknownWord, .repeatedWord)

		#expect(warnings == [
			"content/apps/test.md:8: Unknown word: “shorcut”.",
			"content/apps/test.md:11: Unknown word: “mispeled”.",
			"content/apps/test.md:13: Unknown word: “wrod”.",
			"content/apps/test.md:15: Unknown word: “speling”.",
		])
	}

	@Test
	func `the requirement of an app that is not on the App Store comes from its appcast, or from the frontmatter`() async throws {
		func app(_ slug: String, _ frontmatter: String) async throws -> App {
			try await App(frontmatter: frontmatter, slug: slug)
		}

		let fetched = try await app("fetched", "releasesRepository: 'sindresorhus/fetched-meta'\nminimumOSVersion: '26'")
		let content = SiteContent.test(
			apps: [
				fetched,
				try await app("missing", ""),
				try await app("unloaded", "releasesRepository: 'sindresorhus/unloaded-meta'"),
				try await app("redirect", "redirectURL: 'https://github.com/sindresorhus/redirect'"),
				try await app("manual", "minimumOSVersion: '26'"),
				try await app("archived", "isArchived: true"),
			],
			appData: SiteContent.AppData(appcasts: [#URL("https://sindresorhus.com/fetched-meta/appcast.xml"): try Appcast(xml: Data(#"<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle"><channel><item><sparkle:minimumSystemVersion>26.4</sparkle:minimumSystemVersion></item></channel></rss>"#.utf8))])
		)

		#expect(content.listing(of: fetched).minimumOSVersion == OSVersion("26.4"))
		#expect(await content.warningTexts(of: .requirement) == [
			"content/apps/fetched.md:7: `minimumOSVersion` is not needed, as the page shows the version of the appcast instead, 26.4. Remove it.",
			"content/apps/missing.md: The page shows no requirement, as the app is not on the App Store and has no appcast. Add `minimumOSVersion`.",
		])
	}

	@Test
	func `a raw image with only one of its width and height is a warning`() async throws {
		let source = App.testMarkdown(body: "<img src=\"https://example.com/a.png\" alt=\"A\" width=\"230\">\n\n<img src=\"/b.png\" alt=\"B\" height=\"100\">\n\n<img src=\"https://example.com/c.png\" alt=\"C\">\n\n<img src=\"/d.png\" alt=\"D\">\n\n<img src=\"https://example.com/e.png\" alt=\"E\" width=\"230\" height=\"100\">\n")
		let content = SiteContent.test(apps: [try await App(markdown: source)])

		#expect(await content.warningTexts(of: .imageWithoutAspectRatio, .remoteImageWithoutSize) == [
			"content/apps/test.md:8: The image has `width` but no `height`, so it has no aspect ratio before it loads, and the page shifts. Add `height`.",
			"content/apps/test.md:10: The image has `height` but no `width`, so it has no aspect ratio before it loads, and the page shifts. Add `width`.",
			"content/apps/test.md:12: The remote image has no `width` and `height`, so the page shifts while it loads.",
		])
	}

	@Test
	func `a range of numbers with a hyphen is a warning, but not a date, a word, or code`() async throws {
		let source = App.testMarkdown(body: "Values 0-255 and (0-1). On 2026-11-22, the 20-20-20 rule, 0–9, and `1-2`.\n")
		let content = SiteContent.test(apps: [try await App(markdown: source)])

		#expect(await content.warningTexts(of: .hyphenRange) == [
			"content/apps/test.md:8: Write the range “0-255” with an en dash, like “0–255”, so the page keeps it on one line.",
			"content/apps/test.md:8: Write the range “0-1” with an en dash, like “0–1”, so the page keeps it on one line.",
		])
	}

	/**
	The warnings read the parsed Markdown, so code that shows a link is not a link, and a link text can span lines.
	*/
	@Test
	func `vague link texts and remote images in code are not warnings`() async throws {
		let source = App.testMarkdown(body: "Write `[here](/a)` and `![](https://example.com/a.png)`.\n\n~~~\n[here](/b)\n~~~\n\nOr [learn\nmore](/c).\n")
		let app = try await App(markdown: source)
		let content = SiteContent.test(apps: [app])

		let warnings = await content.warningTexts(of: .vagueLinkText, .absoluteSiteLink, .headingLinkWithoutID, .remoteImageWithoutSize, .imageWithoutAspectRatio)

		#expect(warnings == ["content/apps/test.md:14: The link text “learn more” does not say where the link goes."])
	}

	@Test
	func `finds vague link texts with trailing punctuation, but not link texts that say where the link goes`() async throws {
		let source = App.testMarkdown(body: "[Try this.](/a) [this shortcut](/b) [Download](/c) [Screenshot.](/d) [Learn more ›](/e) [More…](/f)\n\n[Download the older version](/g) [Learn more about Shortcuts](/h) [Try this shortcut](/i)\n")
		let app = try await App(markdown: source)
		let content = SiteContent.test(apps: [app])

		let warnings = await content.warningTexts(of: .vagueLinkText)

		#expect(warnings == ["Try this", "this shortcut", "Download", "Screenshot", "Learn more", "More"].map { "content/apps/test.md:8: The link text “\($0)” does not say where the link goes." })
	}

	/**
	`website check content/apps/dato` only checks the text of the files that it shows, as the checks of the text are the slowest.
	*/
	@Test
	func `the text checks can check only some files`() async throws {
		let first = try await App(body: "The app is is fast.", slug: "first")
		let second = try await App(body: "The app is is slow.", slug: "second")
		let content = SiteContent.test(apps: [first, second])

		#expect(await content.warningTexts(of: .repeatedWord, textFiles: [second.file.url]) == ["content/apps/second.md:8: Repeated word: “is is”."])
		#expect(await content.warningTexts(of: .repeatedWord, textFiles: [first.file.url.deletingLastPathComponent()]).count == 2)
	}

	@Test
	func `repeated words are warnings, also in other case, except a repeated “a”`() async throws {
		let source = App.testMarkdown(body: "The app is is fast. Press a a b.\n\nIt syncs the the settings.\n\nThe the app is a b b c.\n")
		let app = try await App(markdown: source)
		let content = SiteContent.test(apps: [app])

		let warnings = await content.warningTexts(of: .repeatedWord)

		#expect(warnings == [
			"content/apps/test.md:8: Repeated word: “is is”.",
			"content/apps/test.md:10: Repeated word: “the the”.",
			"content/apps/test.md:12: Repeated word: “The the”.",
			"content/apps/test.md:12: Repeated word: “b b”.",
		])
	}

	/**
	An Apple Watch app is listed with iPhone devices on the App Store, as it comes with an iPhone app.
	*/
	@Test
	func `a platform that the App Store lists but the frontmatter does not is a warning, except iOS for a watch app`() async throws {
		func warnings(platforms: [Platform], devices: String) async throws -> [String] {
			let app = try await App(platforms: platforms, frontmatter: "appStoreID: 123")
			let info = try JSONDecoder().decode(AppStoreInfo.self, from: Data(#"{"trackId": 123, "kind": "software", "supportedDevices": \#(devices)}"#.utf8))
			let content = SiteContent.test(apps: [app], appData: SiteContent.AppData(appStoreInfo: [123: info]))
			return await content.warningTexts(of: .appStoreMismatch)
		}

		#expect(try await warnings(platforms: [.watchOS], devices: #"["iPhone15-iPhone15", "Watch8-Watch8"]"#).isEmpty)
		#expect(try await warnings(platforms: [.macOS], devices: #"["iPhone15-iPhone15"]"#) == ["content/apps/test.md: The App Store version supports iOS, but `platforms` does not have it."])
	}

	/**
	The App Store gives the lowest visionOS version for an app that is only for Apple Vision.
	*/
	@Test
	func `the lowest OS version of an Apple Vision app is for visionOS`() async throws {
		let app = try await App(platforms: [.visionOS], frontmatter: "appStoreID: 123", body: "Requires visionOS 2 or later, like the widgets of iOS 18.\n")
		let info = try JSONDecoder().decode(AppStoreInfo.self, from: Data(#"{"trackId": 123, "kind": "software", "minimumOsVersion": "26.0", "supportedDevices": ["AppleVisionPro-AppleVisionPro"]}"#.utf8))
		let content = SiteContent.test(apps: [app], appData: SiteContent.AppData(appStoreInfo: [123: info]))

		let warnings = await content.warningTexts(of: .oldOSVersionMention)

		#expect(warnings == ["content/apps/test.md:9: Mentions visionOS 2, but the App Store version needs visionOS 26."])
	}

	@Test
	func `a question with the same answer in several apps is a warning, but not one with another answer`() async throws {
		func app(slug: String, answer: String) async throws -> App {
			try await App(body: "## Frequently Asked Questions {#faq}\n\n### Can it sync?\n<!-- @faq.keywords icloud -->\n\n\(answer)\n\n### Can you support iOS?\n\nNo, as \(slug) needs the Mac.\n", slug: slug)
		}

		let apps = [
			try await app(slug: "first", answer: "No."),
			try await app(slug: "second", answer: "No."),
			try await app(slug: "third", answer: "Yes."),
		]

		let content = SiteContent.test(apps: apps)
		let warnings = await content.warningTexts(of: .sharedAnswer)

		#expect(warnings == [
			"content/apps/first.md:10: The question “Can it sync?” has the same answer in `second`. Move it to `content/shared-questions.md`, so the answer is in one place.",
			"content/apps/second.md:10: The question “Can it sync?” has the same answer in `first`. Move it to `content/shared-questions.md`, so the answer is in one place.",
		])
	}

	/**
	A `<kbd>` with glyphs has one warning, which corrects the glyphs, and a `<kbd>` without plain text is a warning too. An array, not a set, so a second warning on the line shows.
	*/
	@Test
	func `each raw key has one warning, also with glyphs or without plain text`() async throws {
		let app = try await App(body: "Press <kbd>⌘⇧K</kbd> or <kbd>**K**</kbd>. Works on Mac <sup>macOS only</sup>.\n")
		let content = SiteContent.test(apps: [app])

		#expect(await content.warningTexts(of: .rawKeyboardShortcut, .modifierGlyph, .rawPlatformBadge) == [
			"content/apps/test.md:8: Write the keyboard shortcut “⌘⇧K” as `++Shift+Command+K++`, not with `<kbd>`.",
			"content/apps/test.md:8: Write the keyboard shortcut as `++…++`, like `++Command+K++`, not with `<kbd>`.",
			"content/apps/test.md:8: Write the platform “macOS only” as a platform badge, like `^[macOS only](platform: \"macOS\")`, not with `<sup>`.",
		])
	}

	/**
	A shortcut as plain text is shown as text, not as keys. A heading, a link text, a raw `<kbd>`, and a click with a modifier are left out.
	*/
	@Test
	func `keyboard shortcuts as plain text and raw links are warnings`() async throws {
		let app = try await App(body: "Press Command+N, or Option-Command-V, not ++Command+R++. Shift-click, Shift-JIS, <kbd>Command+C</kbd>, and [Command+K](/apps).\n\n## Use Command+Q\n\nSee <a href=\"/datto\">Datto</a>.\n")
		let content = SiteContent.test(apps: [app])

		#expect(await content.warningTexts(of: .plainTextShortcut, .rawLink) == [
			"content/apps/test.md:8: Write the keyboard shortcut “Command+N” as `++Command+N++`, so the page shows its keys.",
			"content/apps/test.md:8: Write the keyboard shortcut “Option-Command-V” as `++Option+Command+V++`, so the page shows its keys.",
			"content/apps/test.md:12: Write the link as a Markdown link, like `[Dato](/dato)`, not with `<a>`, so the build checks it.",
		])
	}

	@Test
	func `a question that one app has twice is not a shared answer`() async throws {
		let app = try await App(body: "## Frequently Asked Questions {#faq}\n\n### Can it sync?\n\nNo, it cannot sync at all.\n\n### Can it sync?\n\nNo, it cannot sync at all.\n")
		let content = SiteContent.test(apps: [app])

		#expect(await content.warningTexts(of: .sharedAnswer).isEmpty)
	}

	@Test
	func `raw keys and platforms, links to headings without their own ID, the feedback note, and the versions of downloads are checked`() async throws {
		// The name of the second download only has the macOS version, which is not a version of the app.
		let first = try await App(frontmatter: "feedbackNote: 'See [this](/apps).'\nolderVersions: [{version: '1.4.9', macOS: '14', url: 'https://example.com/App.1.14.9.zip'}, {version: '1.2.0', macOS: '10.13', url: 'https://example.com/App-for-macOS-10.13.zip'}]", body: "Press <kbd>Command+C</kbd>, or <kbd>Command+</kbd> to zoom, or <kbd>cmd+k</kbd>, not `⌘C`. Works on Mac <sup>(macOS-only)</sup>.\n\n### Can it sync?\n\nNo.\n", slug: "first")
		let second = try await App(body: "See [the sync answer](/first#can-it-sync).\n", slug: "second")
		let content = SiteContent.test(apps: [first, second])

		let warnings = Set(await content.warningTexts(of: .rawKeyboardShortcut, .modifierGlyph, .rawPlatformBadge, .headingLinkWithoutID, .vagueLinkText, .downloadVersion))

		#expect(warnings == [
			"content/apps/first.md:10: Write the keyboard shortcut “Command+C” as `++Command+C++`, not with `<kbd>`.",
			"content/apps/first.md:10: Write the keyboard shortcut “Command+” as `++Command+Plus++`, not with `<kbd>`.",
			"content/apps/first.md:10: Write the keyboard shortcut “cmd+k” as `++Command+K++`, not with `<kbd>`.",
			"content/apps/first.md:10: Write “⌘C” as `++Command+C++`, with the names of its keys, not with modifier glyphs.",
			"content/apps/first.md:10: Write the platform “(macOS-only)” as a platform badge, like `^[macOS only](platform: \"macOS\")`, not with `<sup>`.",
			"content/apps/first.md:6: The link text “this” does not say where the link goes.",
			"content/apps/first.md:7: The version 1.4.9 is not the version in the name of its download, App.1.14.9.zip.",
			"content/apps/second.md:8: The link goes to the heading “Can it sync?”, whose ID comes from its text, so changing the text breaks the link. Give the heading its ID: `{#can-it-sync}` (content/apps/first.md:12).",
		])
	}

	@Test
	func `a download with the name of another app is checked`() async throws {
		let dato = try await App(title: "Dato", slug: "dato")
		let velja = try await App(title: "Velja", frontmatter: "isPaid: true\nsetappID: 1\ntrial: {url: 'https://example.com/Dato-5.8.4-trial.zip'}", slug: "velja")
		let content = SiteContent.test(apps: [dato, velja])

		#expect(await content.warningTexts(of: .downloadOfOtherApp) == [
			"content/apps/velja.md:8: The download of `trial` is `Dato-5.8.4-trial.zip`, which has the name of Dato, not of Velja. Check its `url`.",
		])
	}

	/**
	The subtitle and the description are the text of search results and social cards, so their spelling is checked at the line of their key. The lines of the feedback note in a block string are the lines of the file.
	*/
	@Test
	func `the spelling of the frontmatter texts and the feedback note is checked at their lines`() async throws {
		let source = "---\ntitle: 'Test'\nsubtitle: 'A notificatons app'\ndescription: '''\n\tA calender in the menu bar.\n\t'''\npublicationDate: 2026-01-01\nplatforms: ['macOS']\nfeedbackNote:\n\t'''\n\tThe first paragraph.\n\n\tThe second has a shorcut.\n\t'''\n---\n\nText.\n"
		let app = try await App(markdown: source)
		let content = SiteContent.test(apps: [app])

		#expect(Set(await content.warningTexts(of: .unknownWord)) == [
			"content/apps/test.md:3: Unknown word: “notificatons”.",
			"content/apps/test.md:5: Unknown word: “calender”.",
			"content/apps/test.md:13: Unknown word: “shorcut”.",
		])
	}

	@Test
	func `nested frontmatter prose is checked at the line of each value`() async throws {
		let app = try await App(markdown: """
		---
		title: 'Test'
		subtitle: 'A test app'
		publicationDate: 2026-01-01
		platforms: ['macOS']
		isPaid: true
		privacyNote: 'The the text stays here.'
		trial: {
			url: 'https://example.com/Test.zip'
			limitations: 'The the inspector works four times'
		}
		announcement: {
			text: 'The the app is ready'
			link: {
				url: '/apps'
				text: 'Get the the app'
			}
		}
		---

		Text.
		""")
		let content = SiteContent.test(apps: [app])

		#expect(await content.warningTexts(of: .repeatedWord) == [
			"content/apps/test.md:7: Repeated word: “The the”.",
			"content/apps/test.md:10: Repeated word: “The the”.",
			"content/apps/test.md:13: Repeated word: “The the”.",
			"content/apps/test.md:16: Repeated word: “the the”.",
		])
	}

	/**
	The rules of the content that `ContentGuardTests` and `PageTests` check are warnings at their lines too, so `website check` shows them.
	*/
	@Test
	func `footnotes, raw scripts and styles, localized Apple links, and blocks in a paragraph are warnings at their lines`() async throws {
		let body = "Text with a footnote.[^1]\n\n[^1]: The note.\n\n<span style=\"color: red\">Red</span> and [the app](https://apps.apple.com/us/app/dato/id1234).\n\n<style>p {}</style>\n\n<div><style>@scope { p {} }</style></div>\n\nText <div>block</div> more.\n\n<script>alert(1)</script>\n\n<!-- <script> -->\n\n```xml\n<script></script>\n```\n"
		let app = try await App(body: body)
		let content = SiteContent.test(apps: [app])

		#expect(Set(await content.warningTexts(of: .footnote, .rawScriptOrStyle, .localizedAppleLink, .blockInParagraph)) == [
			"content/apps/test.md:8: Write the footnote `[^1]` as a note, like `^[text](note: \"The note.\")`, which needs no definition in another place.",
			"content/apps/test.md:12: The content has a `style` attribute. Move the look into a style of a component.",
			"content/apps/test.md:12: Link to Apple without the locale or storefront, like `https://apps.apple.com/app/…` or `https://support.apple.com/102426`, so Apple shows the page in the language of the visitor: https://apps.apple.com/us/app/dato/id1234",
			"content/apps/test.md:14: The content has a raw `<style>`. Move the look into a style of a component, or start it with `@scope` in a drawing that only this page has.",
			"content/apps/test.md:18: The `<div>` is inside a paragraph, which the HTML parser closes before it, so the page is not structured like the HTML. Put a blank line before and after it.",
			"content/apps/test.md:20: The content has a raw `<script>`. Move the script into a component.",
		])
	}

	@Test
	func `Markdown that shows as text, TODO notes, and line breaks as spacers are warnings at their lines`() async throws {
		let body = "See [Velja](/velja page) and [Dato][dato-link].\n\nThe **bold text.\n\nThe `code.\n\nText {#text}\n\n##Section\n\n`[x](y)`, ++Command+`++, and **bold** are fine.\n\n<!-- TODO: Check the price. -->\n\n<br>\n\nText<br>more.\n"
		let app = try await App(body: body)
		let content = SiteContent.test(apps: [app])
		let warnings = await content.warningTexts(of: .rawMarkdown, .todo, .lineBreakSpacer)

		#expect(Set(warnings) == [
			"content/apps/test.md:8: The text has `](`, as the link is not parsed, like a link with a space in its destination. Write a space in a destination as `%20`.",
			"content/apps/test.md:8: The text has `][`, as the reference link has no definition, like `[velja-link]: /velja`. Add it, or write the link with its destination.",
			"content/apps/test.md:10: The text has a `**` without its closing `**`, so the page shows the asterisks.",
			"content/apps/test.md:12: The text has a backtick without its closing backtick, so the page shows it.",
			"content/apps/test.md:14: The text ends with a heading ID, like `{#id}`, which only a heading can have, so the page shows it.",
			"content/apps/test.md:16: The text starts with `#`, but a heading needs a space after its `#`, like `## Section`.",
			"content/apps/test.md:20: The published page has the note “TODO: Check the price.”. Resolve it, or make the page a draft (`isDraft: true`) until it is resolved.",
			"content/apps/test.md:22: A line break (`<br>`) alone is a spacer, but the styles set the space between the blocks of the page. Remove it.",
		])
	}

	@Test
	func `an asterisk next to italic or bold text is a warning`() async throws {
		let body = "The **bold text*.\n\nThe *italic text**.\n\nThe **bold** and *italic* text, and an escaped \\* *note*.\n"
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .rawMarkdown)

		#expect(warnings == [
			"content/apps/test.md:8: The text has a `*` right next to italic or bold text, like from `**text*`, so the page shows the asterisk. Close the emphasis with the same number of asterisks that open it.",
			"content/apps/test.md:10: The text has a `*` right next to italic or bold text, like from `**text*`, so the page shows the asterisk. Close the emphasis with the same number of asterisks that open it.",
		])
	}

	@Test
	func `a menu path outside one pair of typographic quotes is a warning`() async throws {
		let body = "Choose “Remind Me” › “Tomorrow Morning”.\n\nOpen Settings › Events.\n\nOpen “Settings › Events”, click ‹ or › to see, and read [Settings › Events](https://example.com).\n"
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .unquotedMenuPath)

		#expect(warnings == [
			"content/apps/test.md:8: Write the menu path in one pair of typographic quotes, like “Settings › Events”, so the page keeps each item on one line.",
			"content/apps/test.md:10: Write the menu path in one pair of typographic quotes, like “Settings › Events”, so the page keeps each item on one line.",
		])
	}

	@Test
	func `a line that continues the paragraph above it is a warning`() async throws {
		let body = "First note.\nSecond note.\n\nA line break.\\\nThe next line.\n\n- An item\n  that continues.\n\n> [!NOTE]\n> The note.\n"
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .joinedLines)

		#expect(warnings == [
			"content/apps/test.md:9: The line continues the paragraph above it, so the page shows both lines as one paragraph. Add a blank line between them, or join them.",
		])
	}

	@Test(arguments: [
		("Control-click the file.", 1),
		("Option-right-click the icon, or Shift-clicking it.", 2),
		("++Control++-click the file.", 0),
		("A Command-line tool.", 0),
		("[Control-click](/apps) the file.", 0),
		("`Control-click` the file.", 0),
	])
	func `a click with a modifier as plain text is a warning`(body: String, expectedCount: Int) async throws {
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .plainTextModifierClick)

		#expect(warnings.count == expectedCount)
	}

	@Test
	func `a straight apostrophe, “e.g.”, three periods, and double quotes in double quotes are warnings, but not in typographic quotes or code`() async throws {
		let body = "A folder's submenu, “kim's” in a search, and `don't`.\n\nApps (e.g. Dato) and more...\n\nApps (like Dato) and more…\n\nChoose “Edit “Photos”…”, not “Edit ‘Photos’…”.\n"
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .straightApostrophe, .exampleAbbreviation, .threePeriods, .nestedDoubleQuotes)

		#expect(warnings == [
			"content/apps/test.md:8: Write the apostrophe of “folder's” as ’, like the other text of the site.",
			"content/apps/test.md:10: Write “like” or “for example” in place of “e.g.”, like the other text of the site.",
			"content/apps/test.md:10: Write “…” in place of three periods, like the other text of the site.",
			"content/apps/test.md:14: Write a quote inside a quote with single quotes, like “Edit ‘Photos’…”, so the reader sees where the inner quote ends.",
		])
	}

	@Test(arguments: [
		("**Notes:**\n\n- First", 1),
		("**Notes**\n\n- First", 0),
		("**Note:** Read this.", 0),
		("- **Copy:**\n\n  Copies the text.", 0),
	])
	func `a bold label that ends with a colon is a warning`(body: String, expectedCount: Int) async throws {
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .boldLabelColon)

		#expect(warnings.count == expectedCount)
	}

	@Test
	func `System Settings paths with two links, without a link to a known pane, or with an item with and without an ellipsis are warnings`() async throws {
		let privacy = "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension"
		let keyboard = "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"
		let body = "Open “[System Settings › Privacy & Security › Full Disk Access](\(privacy))”.\n\nOpen “[System Settings › Privacy & Security › Full Disk Access](\(privacy)?Privacy_AllFiles)”.\n\nOpen “System Settings › Focus” and “System Settings › Energy”.\n\nOpen “[System Settings › Keyboard › Keyboard Shortcuts…](\(keyboard))” and “[System Settings › Keyboard › Keyboard Shortcuts › Services](\(keyboard))”.\n\nOpen “System Settings › Privacy & Security › Full Disk Access”.\n"
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .systemSettingsLinkMismatch, .unlinkedSystemSettingsPath, .menuPathEllipsis)

		#expect(warnings == [
			"content/apps/test.md:8: “System Settings › Privacy & Security › Full Disk Access” links to `\(privacy)` here, but to `\(privacy)?Privacy_AllFiles` in content/apps/test.md:10. Use one link.",
			"content/apps/test.md:12: Link “System Settings › Focus” to `x-apple.systempreferences:com.apple.Focus-Settings.extension`, like the other System Settings paths, so it opens System Settings on a Mac.",
			"content/apps/test.md:16: Link “System Settings › Privacy & Security › Full Disk Access” to `\(privacy)?Privacy_AllFiles`, like the other System Settings paths, so it opens System Settings on a Mac.",
			"content/apps/test.md:14: Write “Keyboard Shortcuts…”, the name in System Settings, like the other places of the content.",
		])
	}

	@Test(arguments: [
		("The offer ends on 1 January 2020.", 1),
		("Arc stops working on January 1, 2020.", 1),
		("The offer ended on 1 January 2020. It starts again soon.", 0),
		("It was released on 1 January 2020.", 0),
		("Write “ends on 1 January 2020” in the field.", 0),
		("The offer ends on 1 January 9999.", 0),
	])
	func `a sentence about the future with a date that is over is a warning`(body: String, expectedCount: Int) async throws {
		let app = try await App(body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .pastDate)

		#expect(warnings.count == expectedCount)
	}

	@Test(arguments: [
		("- [Review](https://example.com/review#award)", 1),
		("Learn more in the [review](https://example.com/review).", 0),
		("- [Other review](https://example.com/other)", 0),
	])
	func `a link in a list that repeats a press quote of the page is a warning`(body: String, expectedCount: Int) async throws {
		let app = try await App(frontmatter: "pressQuotes: [{quote: 'Great', source: 'Example', url: 'https://example.com/review', year: 2026}]", body: body)
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .mentionRepeatsPressQuote)

		#expect(warnings.count == expectedCount)
	}

	/**
	Each text with the warnings that it gets on an app page.
	*/
	@Test(arguments: [
		("[**Why not AirDrop?**](#airdrop)", [.formattedLinkParagraph]),
		("*[Share your use case](/feedback)*", []),
		("- [**Tables are not preserved.**](#tables)", []),
		("| Key | Action |\n| --- | --- |\n| ++Option++ + Swipe left | Next year |", [.plainTextModifierClick]),
		("Press ++Option++-swipe, and C++ + Rust.", []),
		("Press ++Return++/++Esc++ to close it.", [.shortcutSlash]),
		("Press ++Return++ / ++Esc++ or ++Command+/++.", []),
		("Tap `Share`, choose **“Run”**, and run the `Get Sound` action.", [.formattedControlName, .formattedControlName, .formattedControlName]),
		("Tap “Share”, tap the `…` button, type `Paste and Match Style`, and click **only** once.", []),
		("- **Copy**: Copies the text.", [.colonAfterBold]),
		("- **Copy:** Copies the text.", []),
		("1. First\n\n```js\nrun();\n```\n\n2. Second", [.splitNumberedList]),
		("1. First\n\n\t```js\n\trun();\n\t```\n\n2. Second", []),
		("Finder can make an alias. [Apple’s instructions for aliases.](https://support.apple.com/102618)", [.sourceSentenceLink]),
		("Finder can make an alias ([Apple’s instructions](https://support.apple.com/102618)). <source:https://support.apple.com/102618>", []),
		("See [the languages](https://support.apple.com/kb/HT207122).", [.oldAppleSupportLink]),
		("It has more languages. <source:https://support.apple.com/HT207122>", [.oldAppleSupportLink]),
		("See [the languages](https://support.apple.com/118610).", []),
		("You may also like my [One Thing](/one-thing) app.", [.relatedAppTip]),
		("Also check out [One Thing](/one-thing).", []),
		("## Keyboard Shortcuts {#keyboard-shortcuts}", [.sectionHeadingSpelling]),
		("## Keyboard shortcuts {#keyboard-shortcuts}\n\n## Run Shortcuts {#run}", []),
		("Example use-cases, on the command-line, with an URL.", [.wrongWordForm, .wrongWordForm, .wrongWordForm]),
		("A use case of the command-line tool, with a URL.", []),
	] as [(String, [Warning.Kind])])
	func `the style of the text is checked`(body: String, expectedKinds: [Warning.Kind]) async throws {
		let app = try await App(body: body)
		let (warnings, _) = await SiteContent.test(apps: [app]).warnings(published: PublishedSite(routeTexts: [:]), routes: [])
		let styleKinds: Set<Warning.Kind> = [.formattedLinkParagraph, .plainTextModifierClick, .shortcutSlash, .formattedControlName, .colonAfterBold, .splitNumberedList, .sourceSentenceLink, .oldAppleSupportLink, .relatedAppTip, .sectionHeadingSpelling, .wrongWordForm]

		#expect(warnings.map(\.kind).filter(styleKinds.contains) == expectedKinds)
	}

	@Test
	func `an item out of order in a long sorted list is a warning, but not in a list with its own order`() async throws {
		let names = (1...24).map { "Action \($0)" }
		let unsortedNames = names.prefix(10) + ["Zoom"] + names.dropFirst(10)
		let sorted = try await App(body: unsortedNames.map { "- \($0) ^[macOS only](platform: \"macOS\")" }.joined(separator: "\n"), slug: "sorted")
		let ownOrder = try await App(body: names.reversed().map { "- \($0)" }.joined(separator: "\n"), slug: "own-order")

		#expect(await SiteContent.test(apps: [sorted, ownOrder]).warningTexts(of: .unsortedListItem) == [
			"content/apps/sorted.md:19: “Action 11” is after “Zoom” in a list that is in alphabetical order. Move one of them to its place.",
		])
	}

	@Test
	func `a list with two or more items of each kind, with and without a period, is a warning`() async throws {
		let mixed = try await App(body: "- One.\n- Two.\n- Three\n- Four", slug: "mixed")
		// The gray line below an item does not count, and neither does one sentence.
		let names = try await App(body: "- One.\n- Two\n\t:: A sentence.\n- Three\n\t:: A sentence.\n- Four", slug: "names")

		#expect(await SiteContent.test(apps: [mixed, names]).warningTexts(of: .mixedPeriodsInList) == [
			"content/apps/mixed.md:8: 2 of the 4 items end with a period. End all the items with a period, or none.",
		])
	}

	@Test
	func `a heading of a page that is not in title case is a warning`() async throws {
		let body = "## Price is a Support Tool\n\n## Use macOS with the “old way” {#old-way}\n\n## How does it work?\n\n#### Small heading"
		let page = try await MarkdownPage(markdown: "---\ntitle: 'Support'\n---\n\n\(body)\n", slug: "support")
		// The app pages write their headings in sentence case.
		let app = try await App(body: body)

		#expect(await SiteContent.test(apps: [app], pages: [page]).warningTexts(of: .headingNotInTitleCase) == [
			"content/pages/support.md:5: Write the heading “Price is a Support Tool” in title case, like the other headings of the pages and the posts: “is” starts with a small letter.",
		])
	}

	@Test(arguments: [("5.8.3", true), ("5.8.4", false), ("5.10.0", false)])
	func `a trial that is older than the app in its store is a warning`(trialVersion: String, expectsWarning: Bool) async throws {
		let app = try await App(frontmatter: "appStoreID: 123\nisPaid: true\ntrial: {url: 'https://example.com/Test-\(trialVersion)-trial-1793864419.zip'}")
		let info = try JSONDecoder().decode(AppStoreInfo.self, from: Data(#"{"trackId": 123, "kind": "mac-software", "version": "5.8.4"}"#.utf8))
		let content = SiteContent.test(apps: [app], appData: SiteContent.AppData(appStoreInfo: [123: info]))

		#expect(await content.warningTexts(of: .oldTrial) == (expectsWarning ? ["content/apps/test.md:8: The trial is version 5.8.3, but the app is version 5.8.4. Upload a new trial."] : []))

		// Without the data of the store, like when the request failed, nothing is checked.
		#expect(await SiteContent.test(apps: [app]).warningTexts(of: .oldTrial).isEmpty)
	}

	@Test
	func `a link to a text that its page does not have is a warning`() async {
		let published = PublishedSite(
			routeTexts: [
				"actions.html": "<title>Old Name</title><template>Old Name</template><ul><li>Join <b>Wi-Fi</b></li><li>Parse CSV</li><li>Flipping</li></ul>",
				"guide.html": #"<a href="/actions#:~:text=join%20Wi%2DFi">1</a><a href="/actions#:~:text=Parse%20CSV,-Parse%20JSON5">2</a><a href="/actions#:~:text=Old%20Name">3</a><a href="/actions#:~:text=Ping">4</a>"#,
			]
		)
		let routes: [Route] = [
			.page(#path("/actions")) { "" },
			.page(#path("/guide")) { "" },
		]

		#expect(await SiteContent.test().warnings(published: published, routes: routes).warnings.filter { $0.kind == .missingTextFragment } == [
			Warning(.missingTextFragment, at: .page(#path("/guide")), "The page `/actions` does not have the text “Old Name”, so the link to the text opens the top of the page. Write a text of the page, or link to an ID."),
			Warning(.missingTextFragment, at: .page(#path("/guide")), "The page `/actions` does not have the text “Ping”, so the link to the text opens the top of the page. Write a text of the page, or link to an ID."),
		])
	}

	@Test
	func `a published page without a page or redirect is a warning`() async throws {
		let content = SiteContent.test(apps: [])
		let routes = [Route.redirect(RoutePath("/kept"), to: RoutePath("/"))]

		let warnings = content.removedPageWarnings(publishedPaths: [RoutePath("/kept"), RoutePath("/removed")], routes: routes)

		#expect(warnings.map(\.location) == [.page(RoutePath("/removed"))])
	}

	@Test(.temporaryDirectory)
	func `the removed page check reports its own cached sitemap warning`() async throws {
		let sitemapURL = Sitemap.contentPath.absoluteURL(site: Site.origin)
		let unrelatedURL = #URL("https://example.com/another.xml")
		let removedPath = #path("/removed")
		let sitemap = "<urlset><url><loc>\(removedPath.absoluteURL(site: Site.origin))</loc></url></urlset>"
		let cache = try ResponseCache(responses: [sitemapURL.absoluteString: sitemap, unrelatedURL.absoluteString: sitemap])

		// Force stale fallback without contacting either host. The next read reuses the result and its warning.
		for url in [sitemapURL, unrelatedURL] {
			let request = URLRequest(url: url, cachePolicy: .returnCacheDataDontLoad)
			let paths = try await cache.decoded(from: request, maximumAge: .zero) { data in
				try Sitemap.pagePaths(inXML: String(decoding: data, as: UTF8.self))
			}
			#expect(paths == [removedPath])
		}

		let sitemapWarning = try #require(cache.warnings.first { $0.description.contains(sitemapURL.absoluteString) })
		#expect(cache.warnings.count == 2)

		let (warnings, _) = await SiteContent.test().warnings(
			published: PublishedSite(routeTexts: [:]),
			routes: [],
			textFiles: [],
			externalData: .fetch(cache)
		)
		#expect(warnings.filter { $0.kind == .removedPage }.map(\.location) == [.page(removedPath)])
		#expect(warnings.filter { $0.kind == .staleResponse } == [sitemapWarning])
	}

	/**
	The build only reads content files that end in `.md`. A file of a page bundle is published as a file, so it is not a mistake. A folder with files but no Markdown file has no page.
	*/
	@Test(.temporaryDirectory)
	func `a content file with another extension is a warning`() async throws {
		let root = try URL.temporaryDirectory(
			files: [
				"content/guides/test-guide.MD": "",
				"content/blog/draft-post.markdown": "",
				"content/guides/bundle/index.MD": "",
				"content/apps/dato/index.md": "",
				"content/apps/dato/notes.txt": "",
				"content/apps/dato/extra/readme.txt": "",
				"content/apps/new-app/icon.png": "",
				"content/apps/new-app/.DS_Store": "",
				"content/blog/.DS_Store": "",
				"content/pages/about.md": "",
				"content/pages/contact.txt": "",
			]
		)
		let content = SiteContent.test(project: Project.site(root: root))

		#expect(await content.warningTexts(of: .ignoredContentFile) == [
			"content/blog/draft-post.markdown: The build leaves out draft-post.markdown, as a content file ends in `.md`. Rename it to `draft-post.md`.",
			"content/guides/bundle/index.MD: The build leaves out index.MD, as a content file ends in `.md`. Rename it to `index.md`.",
			"content/guides/test-guide.MD: The build leaves out test-guide.MD, as a content file ends in `.md`. Rename it to `test-guide.md`.",
			"content/pages/contact.txt: The build leaves out contact.txt, as a content file ends in `.md`. Rename it to `contact.md`.",
		])

		#expect(await content.warningTexts(of: .folderWithoutPage) == [
			"content/apps/new-app: The folder `new-app` has files, but no `index.md`, so the site has no page for it. Add the page as `index.md`, or remove the folder.",
		])
	}

	/**
	The icon and the screenshots are checked by their files, and the price by the data of Gumroad.
	*/
	@Test(.temporaryDirectory)
	func `a heavy icon, screenshots of different sizes, and a price that Gumroad does not agree with are warnings`() async throws {
		let project = Project.site(root: try URL.temporaryDirectory(files: [:]))
		let directory = project.root.appending(path: "content/apps/test")
		try directory.createDirectory()
		// The page of a page bundle, so the images are its files.
		try Data().write(to: directory.appending(path: "index.md"))
		// Noise, so the PNG cannot be compressed, and it is more than 300 KB.
		try writePNG(to: directory.appending(path: "icon.png"), width: 320, height: 320, isNoise: true)
		try writePNG(to: directory.appending(path: "screenshot1.png"), width: 300, height: 200)
		try writePNG(to: directory.appending(path: "screenshot2.png"), width: 300, height: 220)

		let app = try await App(frontmatter: "isPaid: true\ngumroad: {id: 'test', price: 6}", project: project)
		let product = try GumroadProduct(json: #"{"price_cents": 499}"#)
		let content = SiteContent.test(apps: [app], appData: SiteContent.AppData(gumroadProducts: [try GumroadProductID(validating: "test"): product]), project: project)
		let warnings = await content.warningTexts(of: .heavyIcon, .screenshotSizes, .gumroadPrice)

		#expect(warnings.count == 3, "\(warnings)")
		#expect(warnings.contains { $0.hasPrefix("content/apps/test/icon.png: The icon is ") && $0.hasSuffix(" KB. Icons are usually less than 300 KB.") })
		#expect(warnings.contains("content/apps/test: The screenshots have different sizes: 300×200, 300×220."))
		#expect(warnings.contains("content/apps/test.md:7: The Gumroad price is $4.99, but `gumroad.price` is $6."))
	}

	/**
	The questions that the build adds, like the localization question, have their IDs in their source, so only the questions of the file are checked.
	*/
	@Test
	func `a question of the FAQ section without its own ID is checked`() async throws {
		let app = try await App(body: "## Frequently Asked Questions {#faq}\n\n### Can it sync?\n\nNo.\n\n### Is it free? {#free}\n\nYes.\n")
		// The general FAQ, whose questions the apps and the support emails link to the most.
		let generalFAQ = try await MarkdownPage(markdown: "---\ntitle: 'FAQ'\n---\n\n## Purchases {#purchases}\n\n### How can I get a refund?\n\nAsk.\n\n### Is there a trial? {#trial}\n\nYes.\n", slug: "apps/faq")
		let content = SiteContent.test(apps: [app], pages: [generalFAQ])

		let warnings = await content.warningTexts(of: .questionWithoutID)
		#expect(warnings == [
			"content/apps/test.md:10: The question “Can it sync?” has no ID of its own, so changing its text breaks the links to it, like in support emails. Give it its ID: `{#can-it-sync}`.",
			"content/pages/apps/faq.md:7: The question “How can I get a refund?” has no ID of its own, so changing its text breaks the links to it, like in support emails. Give it its ID: `{#how-can-i-get-a-refund}`.",
		])
	}

	/**
	The feedback page finds the app by its title or a name of `feedbackNames` in any case, or by its slug, so only another name is a mistake.
	*/
	@Test
	func `a feedback link with a product that is not an app of the feedback page is checked`() async throws {
		let dato = try await App(title: "Dato", frontmatter: "feedbackNames: ['Dato Calendar']", slug: "dato")
		let other = try await App(frontmatter: "feedbackNote: '[Tell me](/feedback?product=Datto).'", body: "[Send it](/feedback?product=Datto&referrer=Website-FAQ), [this](/feedback?product=dato), [the name](/feedback?product=dato%20calendar), and [that](/feedback?product=Dato%20App).\n", slug: "other")
		let content = SiteContent.test(apps: [dato, other])

		#expect(Set(await content.warningTexts(of: .unknownFeedbackProduct)) == [
			"content/apps/other.md:6: The feedback link has the product “Datto”, which is not an app of the feedback page, so the form opens without the app. Did you mean “Dato”?",
			"content/apps/other.md:9: The feedback link has the product “Datto”, which is not an app of the feedback page, so the form opens without the app. Did you mean “Dato”?",
			"content/apps/other.md:9: The feedback link has the product “Dato App”, which is not an app of the feedback page, so the form opens without the app.",
		])
	}

	@Test
	func `a feedback link with a parameter or a referrer that the feedback page does not know is checked`() async throws {
		let dato = try await App(title: "Dato", slug: "dato")
		let other = try await App(body: "[One](/feedback?product=Dato&refferer=Website-FAQ), [two](/feedback?product=Dato&referrer=Website-FAq), and [three](/feedback?product=Dato&referrer=Website-FAQ).\n", slug: "other")
		let content = SiteContent.test(apps: [dato, other])

		#expect(Set(await content.warningTexts(of: .unknownFeedbackParameter)) == [
			"content/apps/other.md:8: The feedback link has the parameter “refferer”, which the feedback page does not know. Did you mean “referrer”?",
			"content/apps/other.md:8: The feedback link has the referrer “Website-FAq”, which is not a referrer of the site. The referrers are “Website-FAQ” and “Website-Feedback”.",
		])
	}

	@Test
	func `promises, tracking parameters, http links, copied answer blocks, and trial requirements are checked`() async throws {
		// Two copied blocks in one answer still give one warning for it.
		let steps = "- Open the settings of the app, and go to the “Calls” tab.\n- Click the plus button.\n- Choose the service in the list, and enter the link of the meeting room that you use for your calls.\n\nThe service then shows up in the list of services of the app, and the app opens the link of the meeting room when you join a call from the menu bar.\n"
		let first = try await App(frontmatter: "pressQuotes: [{quote: 'Love it', source: 'Buyer', url: 'https://sindresorhus.gumroad.com/l/test'}]\ntrial: {url: 'https://example.com/Test.zip', macOS: '26'}\nisPaid: true", body: "See [the guide](https://example.com/guide?utm_source=chatgpt.com&ref=sponsor), not `https://example.com?fbclid=1`. The [old site](http://example.com).\n\n## Frequently Asked Questions {#faq}\n\n### Can you add iOS?\n\nI plan to do it at some point.\n\n### Can you add widgets?\n\nIt’s not something I plan to add in the future.\n\n### How do I add a call service?\n\n\(steps)", slug: "first")
		let second = try await App(frontmatter: "minimumOSVersion: '27'\ntrial: {url: 'https://example.com/Test.zip', macOS: '26'}\nisPaid: true", body: "## Frequently Asked Questions {#faq}\n\n### My call service is missing\n\nTell me which one.\n\n\(steps)", slug: "second")
		let third = try await App(frontmatter: "minimumOSVersion: '27'\ntrial: {url: 'https://example.com/Test.zip', macOS: '27'}\nisPaid: true", slug: "third")
		// A trial can need a newer version than the app, as the trial is of a version that is not on the App Store yet.
		let fourth = try await App(frontmatter: "minimumOSVersion: '27'\ntrial: {url: 'https://example.com/Test.zip', macOS: '28'}\nisPaid: true", slug: "fourth")
		let content = SiteContent.test(apps: [first, second, third, fourth])

		let warnings = await content.warningTexts(of: .copiedAnswerBlock, .promise, .trackingParameter, .insecureLink, .trialRequirement)

		#expect(warnings == [
			"content/apps/first.md:23: The answer of “How do I add a call service?” has a list or paragraph that is also in the FAQ of `second`. Move the question to `content/shared-questions.md`, or link to one answer, so the copies do not get out of sync.",
			"content/apps/second.md:13: The answer of “My call service is missing” has a list or paragraph that is also in the FAQ of `first`. Move the question to `content/shared-questions.md`, or link to one answer, so the copies do not get out of sync.",
			"content/apps/first.md:17: The answer of “Can you add iOS?” promises something: “I plan to”. Remove the promise when the plan changed, or answer what the app does now.",
			"content/apps/first.md:11: The link https://example.com/guide?utm_source=chatgpt.com&ref=sponsor has the tracking parameter `utm_source`. Remove it.",
			"content/apps/first.md:11: The link http://example.com uses `http://`. Use `https://` when the site supports it.",
			"content/apps/first.md:7: The trial needs macOS 26, but the page shows no requirement for the app. Add `minimumOSVersion`.",
			"content/apps/second.md:7: The trial says macOS 26, but the app needs macOS 27.",
			"content/apps/third.md:7: `trial.macOS` is not needed, as it is the version of the app, 27. Remove it.",
		])
	}

	@Test
	func `a long introduction is a warning, as the app page shows it under the name`() async throws {
		func warnings(introduction: String) async throws -> [String] {
			let app = try await App(body: "\(introduction)\n\nMore text.\n")
			let content = SiteContent.test(apps: [app])
			return await content.warningTexts(of: .longIntroduction)
		}

		#expect(try await warnings(introduction: String(repeating: "Word ", count: 33)) == ["content/apps/test.md:8: The introduction is 164 characters. The app page shows it under the name, so keep it at most 160 characters, which is two lines."])
		#expect(try await warnings(introduction: "Open each link in the right browser.").isEmpty)
	}

	@Test(arguments: [("Useful features:", true), ("Useful features.", false)])
	func `introductions ending with a colon warn at their first text line`(introduction: String, expectsWarning: Bool) async throws {
		let app = try await App(body: "<!-- A note -->\n\n\(introduction)\n\n- A feature.")
		let warnings = await SiteContent.test(apps: [app]).warningTexts(of: .introductionEndingWithColon)

		#expect(warnings == (expectsWarning ? ["content/apps/test.md:10: The introduction ends with a colon. The hero of the app page and search results show only the introduction, not the list after it, so end it with a full sentence."] : []))
	}

	/**
	The projects of the open source page are a list in `content/open-source.soml`, so a repo that was archived, renamed, or moved, or a wrong language, is only found by comparing with the repos of GitHub. Each warning is at the line of its project.
	*/
	@Test
	func `open source projects that GitHub does not agree with are warnings`() async throws {
		let got = try GitHubRepository(json: #"{"name": "got", "description": "HTTP", "full_name": "sindresorhus/got", "html_url": "https://github.com/sindresorhus/got", "created_at": "2020-01-01T00:00:00Z", "archived": true, "fork": false, "stargazers_count": 1, "language": "JavaScript"}"#)
		let content = SiteContent.test(
			gitHubAccount: GitHub.Account(
				repositoryCount: 1,
				followerCount: 1,
				starCount: 1,
				maintenance: GitHub.Maintenance(closedIssueCount: 1, mergedPullRequestCount: 1),
				appleReportCount: 1,
				repositories: [got]
			),
			project: .website
		)

		// The line of a project is the line of its `{`, which is above its name and its repository, so the test does not depend on the lines above the project in the real file.
		let lines = try String(contentsOf: Project.website.root.appending(path: "content/open-source.soml"), encoding: .utf8)
			.split(separator: "\n", omittingEmptySubsequences: false)
		func line(of repository: String) throws -> Int {
			try #require(lines.firstIndex { $0.contains("repository: '\(repository)'") }) - 1
		}

		let gotLine = try line(of: "sindresorhus/got")
		let kyLine = try line(of: "sindresorhus/ky")
		let warnings = await content.warningTexts(of: .openSourceProject)
		#expect(warnings.filter { $0.contains("(`sindresorhus/got`)") } == [
			"content/open-source.soml:\(gotLine): Got (`sindresorhus/got`) is archived on GitHub. Remove it from the page, or unarchive the repo.",
			"content/open-source.soml:\(gotLine): Got (`sindresorhus/got`) has the language `JavaScript` on GitHub, but `TypeScript` on the page. Fix its `language`.",
		])
		#expect(warnings.contains("content/open-source.soml:\(kyLine): Ky (`sindresorhus/ky`) is not a repo on GitHub. Maybe it was renamed or moved. Fix its `repository`."))

		// Without the repos, like when the request failed, nothing is checked.
		#expect(await SiteContent.test().warningTexts(of: .openSourceProject).isEmpty)
	}

	/**
	A social card only shows three lines of a text, so a text that it cuts off is a warning, at the key of the text, which the author can shorten.
	*/
	@Test
	func `a social card that cuts off its subtitle is a warning`() async throws {
		let longSubtitle = String(repeating: "A sentence that is much too long for the card. ", count: 6) + "The end"
		let app = try await App(markdown: "---\ntitle: 'Test'\nsubtitle: '\(longSubtitle)'\npublicationDate: 2026-01-01\nplatforms: ['macOS']\n---\n\nText.")
		let content = SiteContent.test(apps: [app])

		#expect(await content.warningTexts(of: .cutSocialCardText) == ["content/apps/test.md:3: The social card cuts off `subtitle` after three lines. Shorten it."])

		let shortApp = try await App(slug: "short")
		#expect(await SiteContent.test(apps: [shortApp]).warningTexts(of: .cutSocialCardText).isEmpty)
	}

	/**
	Only the pages of the routes are checked for skipped heading levels, by the kind of their route, so a page that shows a redirect in a code sample is still checked, and a redirect page is not. The HTML files in `public` are not files of the routes.
	*/
	@Test
	func `skipped heading levels are checked on the pages of the routes`() async throws {
		let skippedHeadings = "<h1>Title</h1><h3>Skipped</h3>"
		let published = PublishedSite(
			routeTexts: [
				"code.html": #"<pre>&lt;meta http-equiv="refresh"&gt;</pre>"# + skippedHeadings,
				"old.html": skippedHeadings,
			]
		)
		let content = SiteContent.test()
		let routes: [Route] = [
			.page(#path("/code")) { "" },
			.redirect(#path("/old"), to: #path("/code")),
		]

		#expect(await content.warnings(published: published, routes: routes).warnings.filter { $0.kind == .skippedHeadingLevel } == [Warning(.skippedHeadingLevel, at: .page(#path("/code")), "The level 3 heading “Skipped” follows a level 1 heading.")])
	}

	/**
	The description of an app page cannot use `##`, which starts a section of the page, so its first heading can be of any level. A skipped level after it, or on another page, is still a warning.
	*/
	@Test(.temporaryDirectory)
	func `the first heading of the description of an app page can skip levels`() async throws {
		let published = PublishedSite(
			routeTexts: [
				"test.html": "<h1>App</h1><h4>Description</h4><h3>More</h3><h2>Section</h2><h4>Skipped</h4>",
				"apps.html": "<h1>Apps</h1><h4>Skipped</h4>",
			]
		)
		let content = SiteContent.test(apps: [try await App(body: "## Section\n\n#### Skipped", slug: "test")])

		// At the line of the heading in the content file, when the content has it.
		#expect(Set(await content.warningTexts(of: .skippedHeadingLevel, published: published)) == [
			"/apps: The level 4 heading “Skipped” follows a level 1 heading.",
			"content/apps/test.md:10: The level 4 heading “Skipped” follows a level 2 heading.",
		])
	}

	/**
	The older versions of an app need older OS versions, so text about them is not a warning: a list of them to download and its requirement, and a line that links to them. Other lines are.
	*/
	@Test
	func `text about the older versions of an app may mention older OS versions`() async throws {
		let app = try await App(frontmatter: "appStoreID: 123", body: "- [Old](https://example.com/Old.zip)\n\n*Requires macOS 15 or later*\n\nThis is a macOS 14 bug, so it only affects the [older version](#older-versions). It started in macOS 12.\n\n*Requires macOS 13 or later*\n")
		let info = try JSONDecoder().decode(AppStoreInfo.self, from: Data(#"{"trackId": 123, "kind": "mac-software", "minimumOsVersion": "26.0"}"#.utf8))
		let content = SiteContent.test(apps: [app], appData: SiteContent.AppData(appStoreInfo: [123: info]))

		// A line is a paragraph, so only the sentence with the link is left out.
		#expect(await content.warningTexts(of: .oldOSVersionMention) == ["content/apps/test.md:13: Mentions macOS 12, but the App Store version needs macOS 26.", "content/apps/test.md:15: Mentions macOS 13, but the App Store version needs macOS 26."])
	}

	/**
	A question with the title of a question that the build adds replaces it, so several apps can replace it with the same answer.
	*/
	@Test
	func `an answer that replaces an added question is not a shared answer`() async throws {
		var apps = [App]()

		for slug in ["first", "second"] {
			apps.append(try await App(frontmatter: "isMenuBarApp: true", body: "## Frequently Asked Questions {#faq}\n\n### \(App.Section.menuBarQuestion.title)\n\nLaunch the app again.\n", slug: slug))
		}

		let content = SiteContent.test(apps: apps)

		#expect(await content.warningTexts(of: .sharedAnswer).isEmpty)
	}

	/**
	Search engines show pages with the same title or description as the same result, so each page with one is a warning at its content file.
	*/
	@Test(.temporaryDirectory)
	func `indexed pages with the same description are warnings at their files`() async throws {
		var apps = [App]()

		for slug in ["first", "second"] {
			apps.append(try await App(title: slug, slug: slug))
		}

		let published = PublishedSite(
			routeTexts: [
				"first.html": #"<title>First</title><meta name="description" content="Same &amp; more.">"#,
				"second.html": #"<title>Second</title><meta name="description" content="Same &amp; more.">"#,
			]
		)
		let content = SiteContent.test(apps: apps)

		#expect(await content.warningTexts(of: .duplicateTitle, .duplicateDescription, published: published) == [
			"content/apps/first.md: The page has the same description as `/second`: “Same & more.”. Give each page its own description.",
			"content/apps/second.md: The page has the same description as `/first`: “Same & more.”. Give each page its own description.",
		])
	}

	/**
	The publisher leaves out the files of a draft (`PublishingTests`), so the check only sees the files that it publishes.
	*/
	@Test(.temporaryDirectory)
	func `a published file that nothing uses is a warning`() async throws {
		let root = try URL.temporaryDirectory(
			files: [
				"public/used.txt": "",
				"public/unused.txt": "",
			]
		)
		let project = Project.site(root: root)
		let published = PublishedSite(routeTexts: ["index.html": #"<a href="/used.txt">Used</a>"#], publicFiles: try project.publicFiles())
		let content = SiteContent.test(project: project)

		#expect(await content.warningTexts(published: published) == ["public/unused.txt: No published page, stylesheet, or script uses the file."])
	}

	/**
	A check of a public file reports that nothing uses it, as the check leaves out the public files only for an edit of a content file (``ContentWarnings``).
	*/
	@Test(.temporaryDirectory)
	func `a check of a public file reports that nothing uses it`() async throws {
		let root = try URL.temporaryDirectory(files: ["public/unused.txt": ""])
		let project = Project.site(root: root)
		let published = PublishedSite(routeTexts: ["index.html": ""], publicFiles: try project.publicFiles())
		let content = SiteContent.test(project: project)

		#expect(await content.warningTexts(of: .unusedPublicFile, published: published, textFiles: [root.appending(path: "public/unused.txt")]) == ["public/unused.txt: No published page, stylesheet, or script uses the file."])
	}

	@Test(.temporaryDirectory, arguments: ["content/apps/test", "content/apps/test/unused.txt"])
	func `filtered checks report unused page bundle assets`(selectedPath: String) async throws {
		let root = try URL.temporaryDirectory(files: [
			"public/used.txt": "",
			"content/apps/test/index.md": "",
			"content/apps/test/unused.txt": "",
			"content/apps/test/used.txt": "",
		])
		let project = Project.site(root: root)
		// References can come from any page, also one outside the selected folder.
		let published = PublishedSite(routeTexts: ["other.html": #"<a href="/test/used.txt">Bundle</a><a href="/used.txt">Public</a>"#], publicFiles: try project.publicFiles())
		let content = SiteContent.test(project: project)
		let expected = ["content/apps/test/unused.txt: No published page, stylesheet, or script uses the file."]
		#expect(await content.warningTexts(of: .unusedPublicFile, published: published) == expected)
		#expect(await content.warningTexts(of: .unusedPublicFile, published: published, textFiles: [root.appending(path: selectedPath)]) == expected)
		// Editing only the Markdown still avoids checking assets.
		#expect(await content.warningTexts(of: .unusedPublicFile, published: published, textFiles: [root.appending(path: "content/apps/test/index.md")]).isEmpty)
	}

	/**
	A screenshot needs about two pixels for each CSS pixel at its largest size, which is at most 640 pixels high and as wide as the carousel.
	*/
	@Test(arguments: [
		(PixelSize(width: 1440, height: 900), false),
		(PixelSize(width: 2000, height: 1125), true),
		(PixelSize(width: 2880, height: 1800), true),
		(PixelSize(width: 1066, height: 1102), false),
	])
	func `a screenshot is sharp on Retina screens when it has two pixels for each shown pixel`(size: PixelSize?, isSharp: Bool) throws {
		let size = try #require(size)
		let screenshot = ScreenshotAsset(
			path: #path("/app/screenshot1.jpg"),
			number: 1,
			size: size,
			jpegXL: nil
		)
		#expect(screenshot.isSharpOnRetina == isSharp)
	}

	/**
	`website check content/apps/dato` shows only the warnings of the files that are being edited, so `--strict` passes for them.
	*/
	@Test
	func `a warning is at a file when it is at the file, at its page, or at a directory with the file, or the file is in its directory`() async throws {
		let app = try await App(slug: "dato")
		let content = SiteContent.test(apps: [app])
		let appFile = app.file.url
		let appsDirectory = appFile.deletingLastPathComponent()
		let otherFile = appsDirectory.appending(path: "other.md")

		let pageWarning = Warning(.skippedHeadingLevel, at: .page(app.path), "A warning of the page.")
		#expect(content.warning(pageWarning, isAtAnyOf: [appFile]))
		#expect(content.warning(pageWarning, isAtAnyOf: [otherFile, appsDirectory]))
		#expect(!content.warning(pageWarning, isAtAnyOf: [otherFile]))

		// A warning at a directory, like the screenshots of an app, is at the files in it.
		let directoryWarning = Warning(.blurryScreenshot, at: .file(appsDirectory), "A warning of the directory.")
		#expect(content.warning(directoryWarning, isAtAnyOf: [appFile]))

		// A page without a content file and a warning without a location are at no file.
		#expect(!content.warning(Warning(.skippedHeadingLevel, at: .page(.apps), "A warning of a page without a file."), isAtAnyOf: [appsDirectory]))
		#expect(!content.warning(Warning(.skippedHeadingLevel, at: nil, "A warning without a location."), isAtAnyOf: [appsDirectory]))
	}
}

/**
Writes a PNG of the size, black, or noise, which does not compress, for a file of a known size.
*/
private func writePNG(to file: URL, width: Int, height: Int, isNoise: Bool = false) throws {
	let context = try #require(CGContext(
		data: nil,
		width: width,
		height: height,
		bitsPerComponent: 8,
		bytesPerRow: 0,
		space: CGColorSpaceCreateDeviceRGB(),
		bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
	))

	if
		isNoise,
		let data = context.data
	{
		let bytes = data.bindMemory(to: UInt8.self, capacity: context.bytesPerRow * height)

		for index in 0..<(context.bytesPerRow * height) {
			// Opaque, so the premultiplied colors are kept.
			bytes[index] = index % 4 == 3 ? 255 : UInt8.random(in: 0...255)
		}
	}

	let destination = try #require(CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil))
	CGImageDestinationAddImage(destination, try #require(context.makeImage()), nil)
	try #require(CGImageDestinationFinalize(destination))
}
