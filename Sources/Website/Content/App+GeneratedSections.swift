import Elementary
import Foundation
import Markdown
import SiteKit

extension App {
	/**
	The headings of an app page that the build adds or finds by their IDs, like the FAQ section, which the links, the feedback page, and the added questions find. A heading that the build adds has the ID of its case, so every lookup is by the ID, not by the title.
	*/
	enum Section: String {
		/**
		The FAQ section, which the page, the links, and the feedback page find by its ID. A level 2 heading with its title must have its ID.
		*/
		case faq

		/**
		The “Trial” section that the build adds for `trial`, which the download buttons link to.
		*/
		case trial

		/**
		The “Older Versions” section that the build adds for `olderVersions`.
		*/
		case olderVersions = "older-versions"

		/**
		The “Non-App Store Version” section that the build adds for `nonAppStoreVersion`, which is in the “…” menu instead of the links of the app.
		*/
		case nonAppStoreVersion = "non-app-store-version"

		/**
		The feedback question that every FAQ section gets. A question with its title in the file gets the answer instead.
		*/
		case feedbackQuestion = "feedback"

		/**
		The menu bar question that the build adds to menu bar apps. Its ID is also the ID of the general question that its answer links to (``LinkDestination/menuBarQuestion``). Its answer only links to the general question, so the feedback page suggests the general question instead.
		*/
		case menuBarQuestion = "app-not-showing-in-menu-bar"

		/**
		The question that the build adds for free apps on the App Store that are not archived.
		*/
		case freeQuestion = "why-is-this-free-without-ads"

		/**
		The localization question that the build adds unless the app has its own answer.
		*/
		case localizationQuestion = "can-you-localize-the-app-into-my-language"

		/**
		The group of the guides about the app at the end of the page (``AppFooterLinks``), which the “…” menu links to.
		*/
		case guides

		/**
		The “Tips” section that an app file writes, whose tips with a custom ID the feedback page suggests (``App/tipHeadings``).
		*/
		case tips

		var id: ElementID {
			ElementID(rawValue)
		}

		var title: String {
			switch self {
			case .faq:
				"Frequently Asked Questions"
			case .trial:
				"Trial"
			case .olderVersions:
				"Older Versions"
			case .nonAppStoreVersion:
				"Non-App Store Version"
			case .feedbackQuestion:
				"I have a feature request, bug report, or some feedback"
			case .menuBarQuestion:
				"The app does not show up in the menu bar"
			case .freeQuestion:
				"Why is this free without ads?"
			case .localizationQuestion:
				"Can you localize the app into my language?"
			case .guides:
				"Guides"
			case .tips:
				"Tips"
			}
		}

		/**
		The level of the heading: 2 for a section, and 3 for a question of the FAQ section.
		*/
		var level: HeadingLevel {
			switch self {
			case .faq, .trial, .olderVersions, .nonAppStoreVersion, .guides, .tips:
				.h2
			case .feedbackQuestion, .menuBarQuestion, .freeQuestion, .localizationQuestion:
				.h3
			}
		}

		/**
		The heading as the build adds it, with the ID.
		*/
		var heading: Markdown.Heading {
			Markdown.Heading(level: level, title, id: id)
		}

		/**
		The heading as it is written in a file, like `## Frequently Asked Questions {#faq}`, for a message that says how to write it.
		*/
		var markdown: String {
			"\(String(repeating: "#", count: level.rawValue)) \(title) {#\(id)}"
		}

		/**
		Whether a heading with the level and the ID is the heading of the section, like `## Frequently Asked Questions {#faq}`. The ID is the custom ID of a parsed heading, or the ID of a rendered heading.
		*/
		func isHeading(level: HeadingLevel, id: ElementID?) -> Bool {
			level == self.level && id == self.id
		}
	}
}

extension LinkDestination {
	/**
	A section of the app page that the link is on, like the trial section.
	*/
	static func section(_ section: App.Section) -> Self {
		.fragment(section.id)
	}
}

extension App.Frontmatter {
	/**
	The Markdown of the app page with what the build adds from the facts of the app: the “Trial” section, the common questions that apply to it (``CommonQuestion``), the shared questions that it picks, the “Non-App Store Version” and “Older Versions” sections, and, unless the app is archived, the feedback question in the FAQ section. The components, like the download cards and the list of the older versions, become plain Markdown by default; the app renderer supplies their HTML presentation.

	- Parameter faqIntroduction: Blocks directly below the heading of the FAQ section, before any text of the file there, like the links to ask an assistant that only the page shows (``AssistantLinks``).
	*/
	func addingGeneratedSections(
		to document: Document,
		sharedQuestions: App.SharedQuestions,
		faqIntroduction: [any BlockMarkup] = [],
		renderComponent: (any GeneratedComponent) -> [any BlockMarkup] = { $0.plainBlocks }
	) -> Document {
		var blocks = Array(document.blockChildren)

		// Before the first level-2 heading of the file, so the trial is above the level-2 sections that the file writes, and the sections that the build adds come after it. An archived app has no trial.
		if let trialCard {
			let firstSectionIndex = blocks.firstIndex { ($0 as? Markdown.Heading)?.headingLevel == .h2 } ?? blocks.endIndex
			blocks.insert(contentsOf: [App.Section.trial.heading] + renderComponent(trialCard), at: firstSectionIndex)
		}

		blocks.addCommonQuestions(CommonQuestion.questions(for: self, sharedQuestions: sharedQuestions))

		// An archived app gets no support, and the feedback page does not list it.
		if !isArchived {
			blocks.addFeedbackQuestion(appTitle: title)
		}

		// The newest download first, so the downloads go from the newest version to the oldest, like the release notes.
		if let nonAppStoreCard {
			blocks += [App.Section.nonAppStoreVersion.heading] + renderComponent(nonAppStoreCard)
		}

		if !olderVersions.isEmpty {
			blocks += olderVersions.markdownSection(isPaid: isPaid, renderComponent: renderComponent)
		}

		// Last, so the questions are added at the same places as without it.
		if let faqHeadingIndex = blocks.firstIndex(of: .faq) {
			blocks.insert(contentsOf: faqIntroduction, at: faqHeadingIndex + 1)
		}

		return Document(blocks)
	}
}

extension App.Frontmatter {
	/**
	The trial card from the metadata and standard text of the app. An archived app has no trial.
	*/
	var trialCard: AppDownloadCard? {
		guard
			!isArchived,
			let trial
		else {
			return nil
		}

		return AppDownloadCard(
			appTitle: title,
			text: trialText(of: trial),
			buttonTitle: trial.buttonTitle,
			url: trial.delivery.url,
			requirement: trial.requirement,
			setappURL: setappURL,
			isMenuBarApp: isMenuBarApp,
			notes: trial.notes
		)
	}

	/**
	The card of the version outside the App Store (``App/NonAppStoreVersion``). It says “macOS version” for an app on several platforms, as the version is only for the Mac.
	*/
	var nonAppStoreCard: AppDownloadCard? {
		guard let version = nonAppStoreVersion else {
			return nil
		}

		// Not on Setapp, as the version is for people who cannot use an app store.
		return AppDownloadCard(
			appTitle: title,
			text: [Paragraph(Markdown.Text("A special \(platforms.count > 1 ? "macOS " : "")version for people who cannot use the App Store. It does not update automatically. I will update it here once a year."))],
			buttonTitle: "Download \(version.version)",
			url: version.url,
			requirement: .macOS(OSVersion(major: version.macOS)),
			isMenuBarApp: isMenuBarApp
		)
	}

	/**
	The text of the trial of the app, so every app promises the same trial in the same words. A trial on TestFlight is the full app for 14 days. Another trial is only for the Mac, so an app on several platforms says “the macOS app”. Its data carries over to the purchase, which is a link to the App Store, or to Gumroad for an app that is not on the App Store. It lists all its limits, also the features that it limits (``App/Trial/limitations``), so a visitor sees in one look what the trial leaves out.
	*/
	private func trialText(of trial: App.Trial) -> [any BlockMarkup] {
		switch trial.delivery {
		case .testFlight:
			// The title of the trial dialog says that the visitor can try the app free, so the text starts with what the trial gives.
			var text = "The TestFlight version is the full app for 14 days, without limits. Nothing is charged."

			// A trial before the app is on the App Store has nothing to buy yet.
			if appStoreID != nil {
				text += " To keep using \(title) after the trial, buy it on the App Store."
			}

			// The notes about TestFlight are below the button (``App/Trial/notes``).
			return [Paragraph(Markdown.Text(text))]
		case .download:
			let subject = platforms.count > 1 ? "The trial of the macOS app" : "The trial"

			// The place to buy the app is a link, for a visitor who comes back to the card to buy it.
			let purchase: [any InlineMarkup] = if let appStoreID {
				[Markdown.Text("buy it on the "), Markdown.Link(destination: .url(appStoreID.url(placement: .trial)), text: "App Store")]
			} else if let gumroad {
				[Markdown.Link(destination: .url(gumroad.checkoutURL), text: "buy it")]
			} else {
				[Markdown.Text("buy it")]
			}

			let carryOver: [any InlineMarkup] = [Markdown.Text("All data and settings carry over if you ")] + purchase + [Markdown.Text(". Move the trial to the Trash before you install the app you bought.")]

			let limits = ["A reminder to buy the app every 12 hours", "No automatic updates", trial.limitations].compactMap(\.self)

			return [
				Paragraph(Markdown.Text("\(subject) has these limits:")),
				UnorderedList(limits.map { ListItem(Paragraph(Markdown.Text($0))) }),
				Paragraph(carryOver),
			]
		}
	}
}

/**
A question that many apps have, like “Can you localize the app into my language?”, or a shared question that an app picks (``App/SharedQuestions``). The build adds it to the FAQ section of each app that it applies to, so the app files do not repeat it. A file that has a question with the same text in its FAQ section keeps its own answer, like one with more details about the app.
*/
private struct CommonQuestion {
	let title: String

	/**
	The question and its answer, as a level 3 heading and the blocks below it, like the questions in the files.
	*/
	let blocks: [any BlockMarkup]

	/**
	Whether the question goes before the questions of the file instead of after them, as visitors with a problem look for it. The feedback question still goes first.
	*/
	var isFirst = false

	/**
	The questions that apply to the app: the menu bar question for menu bar apps, the free question for free apps on the App Store that are not archived, the shared questions that the app picks, and the localization question for all apps.
	*/
	static func questions(for frontmatter: App.Frontmatter, sharedQuestions: App.SharedQuestions) -> [Self] {
		var questions = [Self]()

		if frontmatter.isMenuBarApp {
			questions.append(
				Self(
					section: .menuBarQuestion,
					answer: Paragraph(Markdown.Link(destination: .menuBarQuestion, text: "How to make the app show up in the menu bar")),
					isFirst: true
				)
			)
		}

		// The answer asks for a review on the App Store, so archived apps and apps that are not there do not get it.
		if
			!frontmatter.isPaid,
			!frontmatter.isArchived,
			frontmatter.appStoreID != nil
		{
			questions.append(
				Self(
					section: .freeQuestion,
					answer: Paragraph(Markdown.Text("I just enjoy making apps. Consider leaving a nice review on the App Store."))
				)
			)
		}

		questions += sharedQuestions.questions

		questions.append(
			Self(
				section: .localizationQuestion,
				answer: Paragraph(Markdown.Text("I don’t plan to localize the app."))
			)
		)

		return questions
	}
}

extension App {
	/**
	The titles of the questions that the build adds to the FAQ section of the app (``CommonQuestion``). A question in the file with one of these titles replaces the added question, like a menu bar question with a sentence about a setting of the app.
	*/
	var commonQuestionTitles: Set<String> {
		frontmatter.commonQuestionTitles(sharedQuestions: sharedQuestions)
	}
}

extension App.Frontmatter {
	/**
	The titles of the questions that the build adds to the FAQ section of the app (``App/commonQuestionTitles``), before the app is loaded.
	*/
	func commonQuestionTitles(sharedQuestions: App.SharedQuestions) -> Set<String> {
		Set(CommonQuestion.questions(for: self, sharedQuestions: sharedQuestions).map(\.title))
	}
}

extension CommonQuestion {
	/**
	A question with a one-paragraph answer.
	*/
	init(title: String, answer: Paragraph) {
		self.init(title: title, blocks: [Markdown.Heading(level: .h3, Markdown.Text(title)), answer])
	}

	/**
	A question that code finds by its ID, with a one-paragraph answer.
	*/
	init(section: App.Section, answer: Paragraph, isFirst: Bool = false) {
		self.init(title: section.title, blocks: [section.heading, answer], isFirst: isFirst)
	}
}

extension App {
	/**
	The questions that an app picks (`sharedQuestions`) from the questions that some apps share, like how to turn off the suggested filenames when saving, in `content/shared-questions.md`. Each question is a level 3 heading, followed by its answer, like in the FAQ of an app, and the answer is Markdown. An app adds a question to its FAQ section with the ID of its heading in `sharedQuestions`, so each heading has a short ID, like `{#suggested-filenames}`. Text before the first question is not shown, so it can explain the file.

	The answers are shown on the app pages, so their links are site paths, like `/apps/faq#refund`, or URLs, not relative links. The site reads the file once (``Library``), so a mistake in it is reported once, at its line.

	The picked questions go after the questions of the app, but a question with `<!-- @faq.first -->` (``First``) goes before them, like a question about a problem, as visitors with a problem look for it.

	An answer cannot have headings, also not in a block directive, like `@Details`, as the questions are found by their headings, so a heading in an answer is an error.

	Limitation: An answer cannot have inline notes, as their IDs come from their lines, which the added answers do not have, or footnotes, as the parser moves their definitions to the end of the file, which is the last answer.
	*/
	struct SharedQuestions {
		/**
		The path of the file, relative to the root of the project.
		*/
		static let path = "content/shared-questions.md"

		/**
		The question goes before the questions of the app instead of after them, like `<!-- @faq.first -->` below a question about a problem. Only the shared questions have it, as a question of the app goes where it is written.
		*/
		enum First: HeadingDirective {
			static let name: HeadingDirectiveName = "faq.first"
			typealias Value = HeadingDirectiveFlag
		}

		/**
		The picked questions, in the order of `sharedQuestions`. The file is the source of their Markdown, so they have no lines in the app page.
		*/
		fileprivate let questions: [CommonQuestion]

		/**
		The questions that the app picks from the questions of the file. An ID that is not the ID of a question is an error at the `sharedQuestions` key. The frontmatter rejects an ID that is picked twice (``App/Frontmatter/validate(into:)``).
		*/
		init(pickedBy file: DecodedMarkdownFile<Frontmatter>, from library: Library) throws {
			self.questions = try file.frontmatter.sharedQuestions.enumerated().map { index, id in
				guard let question = library.questionsByID[id] else {
					let suggestion = id.rawValue.closest(in: library.questionsByID.keys.map(\.rawValue)).map { " Did you mean `\($0)`?" } ?? ""
					throw file.error(at: .sharedQuestions, index: index, "`sharedQuestions` has `\(id)`, which is not the ID of a question in `\(Self.path)`.\(suggestion)")
				}

				return question
			}
		}

		/**
		All the questions of the file, which the site loads once for all the apps, so a mistake in the file is reported once, at its line.
		*/
		struct Library: Sendable {
			/**
			The questions by the IDs of their headings.
			*/
			fileprivate let questionsByID: [ElementID: CommonQuestion]

			/**
			The headings of the questions, in the order of the file, like for the checks of `website check`.
			*/
			let questionHeadings: [SiteKit.Heading]

			/**
			The file, like for the checks of `website check`. `nil` when the project has no file.
			*/
			let file: MarkdownFile?

			/**
			Reads the file and throws all its mistakes, with their lines. A project without the file has no shared questions.
			*/
			init(project: Project) throws(ContentErrors) {
				let url = project.root.appending(path: App.SharedQuestions.path)

				guard url.isFile else {
					self = .empty
					return
				}

				do {
					let file = try MarkdownFile(url: url)
					(self.questionsByID, self.questionHeadings) = try App.SharedQuestions.questions(file: file, project: project)
					self.file = file
				} catch {
					throw ContentErrors(converting: error, file: url)
				}
			}

			private init(questionsByID: [ElementID: CommonQuestion], questionHeadings: [SiteKit.Heading], file: MarkdownFile?) {
				self.questionsByID = questionsByID
				self.questionHeadings = questionHeadings
				self.file = file
			}

			/**
			No questions, for an app that picks none, so it does not read the file.
			*/
			static let empty = Self(questionsByID: [:], questionHeadings: [], file: nil)
		}

		/**
		All the questions of the file, by the IDs of their headings, and their headings, in the order of the file.
		*/
		private static func questions(file: MarkdownFile, project: Project) throws -> (byID: [ElementID: CommonQuestion], headings: [SiteKit.Heading]) {
			var options = MarkdownDocument.Options.content(file, project: project)
			options.headingDirectives = FAQDirectives.all + [First.self, AnswerOf.self]
			let parsed = file.parsedMarkdown(options: options)
			let document = parsed.document
			let headings = try parsed.rendered().headings
			let sectionsByLine = sections(of: document, in: file)

			// The general FAQ is only read when a question takes its answer from there.
			let generalAnswers = try headings.contains { $0.contains(AnswerOf.self) } ? AnswerOf.generalAnswers(project: project) : [:]

			var questionsByID = [ElementID: CommonQuestion]()
			var questionHeadings = [SiteKit.Heading]()
			var titles = Set<String>()

			// The answers are shown on the app pages, so a relative link, like `faq.md`, would go somewhere else on each page.
			var errors = (document.descendants(of: Markdown.Link.self).map { (destination: $0.destination, markup: $0 as any Markup) } + document.descendants(of: Markdown.Image.self).map { (destination: $0.source, markup: $0) })
				.filter { link in
					link.destination.map { !$0.isEmpty && !$0.hasPrefix("/") && !$0.hasPrefix("#") && !$0.contains(":") } ?? false
				}
				.map { link in
					file.error(line: file.line(of: link.markup), "The link `\(link.destination ?? "")` is relative, but the answer is shown on the app pages. Use a site path, like `/apps/faq#refund`.")
				}

			for heading in headings {
				guard heading.level == .h3 else {
					errors.append(file.error(line: heading.line, heading.level > .h3 ? "An answer cannot have headings: `\(heading.text)`." : "The questions are level 3 headings: `### \(heading.text)`."))
					continue
				}

				// A heading in a block directive is not the heading of a question, so it would silently give the questions after it the wrong answers.
				guard
					let line = heading.line,
					let blocks = sectionsByLine[line]
				else {
					errors.append(file.error(line: heading.line, "An answer cannot have headings, also not in a block directive."))
					continue
				}

				// An app picks a question by its ID, so without its own, the question can only be picked by an ID that changes with its text.
				guard heading.hasCustomID else {
					errors.append(file.error(line: heading.line, "The question “\(heading.text)” has no ID of its own, so no app can pick it. Give it a short ID, like `{#\(heading.id)}`."))
					continue
				}

				// An app that picks both would show the question twice, and the feedback page would suggest it twice.
				guard titles.insert(heading.text).inserted else {
					errors.append(file.error(line: heading.line, "The question “\(heading.text)” is in the file twice. Keep one, and pick it with its ID."))
					continue
				}

				let hasAnswer = blocks.dropFirst().contains { !$0.isCommentOnly }

				// The answer of the general FAQ, after the heading of the question, without its directives, like `<!-- @faq.general -->`.
				if let generalID = heading[AnswerOf.self] {
					guard !hasAnswer else {
						errors.append(file.error(line: heading.line, "The question “\(heading.text)” has its own answer and takes the answer of the general FAQ (`@\(AnswerOf.name)`). Keep one."))
						continue
					}

					guard let generalAnswer = generalAnswers[generalID] else {
						let suggestion = generalID.rawValue.closest(in: generalAnswers.keys.map(\.rawValue)).map { " Did you mean `\($0)`?" } ?? ""
						errors.append(file.error(line: heading.line, "`@\(AnswerOf.name) \(generalID)` is not the ID of a question in `\(AnswerOf.generalFAQPath)`.\(suggestion)"))
						continue
					}

					// A link of the general FAQ to one of its questions, like `#refund`, would go to the app page.
					let fragmentLinks = generalAnswer.flatMap { $0.descendants(of: Markdown.Link.self) }.compactMap(\.destination).filter { $0.hasPrefix("#") }

					guard fragmentLinks.isEmpty else {
						errors.append(file.error(line: heading.line, "The answer of `\(generalID)` in `\(AnswerOf.generalFAQPath)` links to \(fragmentLinks.map { "`\($0)`" }.formattedList(.and)), which would go to the app pages. Use a site path, like `/apps/faq#refund`."))
						continue
					}

					questionsByID[heading.id] = CommonQuestion(title: heading.text, blocks: [blocks[0]] + generalAnswer, isFirst: heading.contains(First.self))
					questionHeadings.append(heading)
					continue
				}

				// The blocks start with the heading, and a directive below it, like `<!-- @faq.first -->`, is not an answer.
				guard hasAnswer else {
					errors.append(file.missingAnswerError(question: heading.text, line: heading.line))
					continue
				}

				// The IDs are unique, as the parse of the file reports a heading ID that is used twice.
				questionsByID[heading.id] = CommonQuestion(title: heading.text, blocks: blocks, isFirst: heading.contains(First.self))
				questionHeadings.append(heading)
			}

			guard errors.isEmpty else {
				throw ContentErrors(errors)
			}

			return (questionsByID, questionHeadings)
		}

		/**
		The sections of a file: each heading at the top level and the blocks up to the next heading, by the line of the heading.
		*/
		private static func sections(of document: Markdown.Document, in file: MarkdownFile) -> [SiteKit.SourceLocation.Line: [any BlockMarkup]] {
			var sectionsByLine = [SiteKit.SourceLocation.Line: [any BlockMarkup]]()
			var sectionLine: SiteKit.SourceLocation.Line?

			for block in document.blockChildren {
				if block is Markdown.Heading {
					sectionLine = file.line(of: block)
				}

				if let sectionLine {
					sectionsByLine[sectionLine, default: []].append(block)
				}
			}

			return sectionsByLine
		}
	}
}

extension App.SharedQuestions {
	/**
	The question takes its answer from a question of the general FAQ, by the ID of its heading, like `<!-- @faq.answer-of export-settings -->`, so the answer is in one place, and the app pages show it without a link to another page. The question has no answer of its own.

	The answer is shown on the app pages, so a link in it to a section of the general FAQ, like `#refund`, is an error: it must be a site path, like `/apps/faq#refund`. The general FAQ has no relative links to files.
	*/
	enum AnswerOf: HeadingDirective {
		static let name: HeadingDirectiveName = "faq.answer-of"
		typealias Value = ElementID

		/**
		The path of the general FAQ, relative to the root of the project.
		*/
		static let generalFAQPath = "content/pages/apps/faq.md"

		static func decode(values: [String]) throws(ContentError) -> ElementID {
			guard values.count == 1 else {
				throw ContentError(reason: "Give the ID of one question of the general FAQ, like `export-settings`.")
			}

			return try ElementID(validating: values[0])
		}

		/**
		The answers of the questions of the general FAQ, by the IDs of their headings, without the headings and their directives.
		*/
		fileprivate static func generalAnswers(project: Project) throws -> [ElementID: [any BlockMarkup]] {
			let file = try MarkdownFile(url: project.root.appending(path: generalFAQPath))
			let parsed = file.parsedMarkdown(options: .faqPage(file, project: project))
			let sectionsByLine = App.SharedQuestions.sections(of: parsed.document, in: file)
			var answers = [ElementID: [any BlockMarkup]]()

			for heading in try parsed.rendered().headings {
				guard
					let line = heading.line,
					let blocks = sectionsByLine[line]
				else {
					continue
				}

				answers[heading.id] = blocks.dropFirst().filter { !$0.isCommentOnly }
			}

			return answers
		}
	}
}

// swift-markdown does not mark its nodes as `Sendable`, but they are immutable values: a node only reads its tree, and a change to a node makes a new tree. The only mutable state is the source ranges, which the parser sets while it parses, before the nodes get here. So the questions can be used on other threads, like the shared questions in the `rewrite` closure of the app page, which must be `@Sendable`. Check this again when swift-markdown is updated.
extension CommonQuestion: @unchecked Sendable {}

extension [any BlockMarkup] {
	/**
	The blocks of the FAQ section of an app page, after its heading. `nil` when the page has no FAQ section.
	*/
	fileprivate var faqSection: Range<Int>? {
		guard let headingIndex = firstIndex(of: .faq) else {
			return nil
		}

		let content = contentOfSection(afterHeadingAt: headingIndex, level: App.Section.faq.level) { block in
			(block as? Markdown.Heading)?.headingLevel
		}

		return content.startIndex..<content.endIndex
	}

	/**
	The heading that ends the FAQ section of an app file when a question that the build adds to the FAQ section comes after it, like `## More questions` above “Can you localize the app into my language?”, as the question is then not in the FAQ section, so the build adds it again, with the same ID. `nil` when the file has no such question after the FAQ section. A section after it, like “Scripting”, can have other level 3 headings.

	- Parameter questionTitles: The titles of the questions that the build adds (``App/Frontmatter/commonQuestionTitles(sharedQuestions:)``).
	*/
	func headingEndingFAQSection(before questionTitles: Set<String>) -> Markdown.Heading? {
		guard
			let section = faqSection,
			self[section.upperBound...].contains(where: { block in
				guard let heading = block as? Markdown.Heading else {
					return false
				}

				return heading.headingLevel == .h3 && questionTitles.contains(heading.title)
			})
		else {
			return nil
		}

		return self[section.upperBound] as? Markdown.Heading
	}

	/**
	Where the questions of the FAQ section start: at its first heading, after any text under the FAQ heading.
	*/
	fileprivate func faqQuestionsStart(in section: Range<Int>) -> Int {
		self[section].firstIndex { $0 is Markdown.Heading } ?? section.upperBound
	}

	/**
	Adds the common questions that the FAQ section does not have yet: the first ones before the other questions, and the rest after them.
	*/
	fileprivate mutating func addCommonQuestions(_ questions: [CommonQuestion]) {
		guard let section = faqSection else {
			return
		}

		let questionsStart = faqQuestionsStart(in: section)
		let existingTitles = Set(self[section].compactMap { ($0 as? Markdown.Heading)?.title })
		let newQuestions = questions.filter { !existingTitles.contains($0.title) }
		// The later position first, so the earlier one stays the same.
		insert(contentsOf: newQuestions.filter { !$0.isFirst }.flatMap(\.blocks), at: section.upperBound)
		insert(contentsOf: newQuestions.filter(\.isFirst).flatMap(\.blocks), at: questionsStart)
	}

	/**
	Adds the feedback question to the FAQ section, or adds the answer to an existing question with the same title.
	*/
	fileprivate mutating func addFeedbackQuestion(appTitle: String) {
		guard let section = faqSection else {
			return
		}

		let answer = Paragraph(
			Markdown.Text("Click the feedback button in the app or "),
			Markdown.Link(destination: App.feedbackURL(appTitle: appTitle, referrer: .faq), text: "send it here"),
			Markdown.Text(".")
		)

		let question = App.Section.feedbackQuestion

		if
			let questionIndex = self[section].firstIndex(where: { block in
				guard let heading = block as? Markdown.Heading else {
					return false
				}

				return heading.headingLevel == question.level && heading.title == question.title
			}),
			var heading = self[questionIndex] as? Markdown.Heading
		{
			// The question gets the feedback ID instead of its own. Its title is plain text, as it is the same as the plain title. The heading is changed, not replaced, so it keeps its line, where the answer of the question above it ends (``App/faqAnswerLines(of:)``).
			heading.setTitle(question.title, id: question.id)
			self[questionIndex] = heading

			// After the directives of the question, which must be directly below it.
			let answerIndex = self[(questionIndex + 1)...].firstIndex { ($0 as? HTMLBlock)?.isOnlyDirectives != true } ?? endIndex
			insert(answer, at: answerIndex)
		} else {
			insert(contentsOf: [question.heading, answer] as [any BlockMarkup], at: faqQuestionsStart(in: section))
		}
	}

	/**
	The number of questions in the FAQ section, like for the button that searches the questions of a long FAQ (``SiteSearch/OpenButton``). Zero without a FAQ section.
	*/
	var faqQuestionCount: Int {
		guard let faqIndex = firstIndex(of: .faq) else {
			return 0
		}

		return contentOfSection(afterHeadingAt: faqIndex, level: App.Section.faq.level) { ($0 as? Markdown.Heading)?.headingLevel }
			.count { ($0 as? Markdown.Heading)?.headingLevel == .h3 }
	}

	/**
	The index of the heading of the section, by its level and its ID.
	*/
	fileprivate func firstIndex(of section: App.Section) -> Int? {
		firstIndex { block in
			guard let heading = block as? Markdown.Heading else {
				return false
			}

			return section.isHeading(level: heading.headingLevel, id: heading.customID)
		}
	}
}

extension [App.OlderVersion] {
	/**
	The “Older Versions” section of an app page.

	The section ends with how to install a zip file, like the download cards (``AppDownloadCard/installSentence``), in the small text of a side note.
	*/
	func markdownSection(isPaid: Bool, renderComponent: (any GeneratedComponent) -> [any BlockMarkup]) -> [any BlockMarkup] {
		var section: [any BlockMarkup] = [App.Section.olderVersions.heading]
		section += renderComponent(OlderVersionList(versions: self, isPaid: isPaid))

		if isPaid {
			section.append(Paragraph(Markdown.Text("These are free for everyone, but they will not run on newer macOS versions.")))
		}

		section.append(Paragraph(Emphasis(Markdown.Text(AppDownloadCard.installSentence))))

		return section
	}
}

/**
A part of an app page that the build adds from the facts of the app, like a download card, which the page shows as HTML, and the Markdown copy of the page as plain Markdown (``App/Frontmatter/addingGeneratedSections(to:sharedQuestions:faqIntroduction:renderComponent:)``).
*/
protocol GeneratedComponent: HTML {
	/**
	The same content as plain Markdown, without the presentation of the page.
	*/
	var plainBlocks: [any BlockMarkup] { get }
}

extension AppDownloadCard: GeneratedComponent {}

/**
The downloads of the “Older Versions” section of an app page, with the macOS version first, as a visitor knows the version of their Mac, not the version of the app. On the page, the macOS versions and the downloads are two columns, so the downloads start at one edge. The Markdown copy is a list.

The versions of paid apps are free, but they only run on their macOS version, so they do not say “or later”.
*/
struct OlderVersionList: GeneratedComponent {
	let versions: [App.OlderVersion]
	let isPaid: Bool

	var body: some HTML<HTMLTag.ul> {
		// Keep the list semantics in Safari, as the styles remove its bullets.
		ul(.role(.list)) {
			for version in versions {
				li {
					span {
						macOSText(of: version)
					}

					a(.href(.url(version.url))) {
						version.version.value
					}
				}
			}
		}
		.style(Styles.root)
	}

	var plainBlocks: [any BlockMarkup] {
		let items = versions.map { version in
			ListItem(
				Paragraph(
					Markdown.Link(destination: .url(version.url), text: version.version.value),
					Markdown.Text(" for \(macOSText(of: version))")
				)
			)
		}

		return [UnorderedList(items)]
	}

	/**
	The macOS version that the download runs on, like “macOS 14”, or “macOS 13 or later” for a free app, whose older versions also run on newer macOS versions.
	*/
	private func macOSText(of version: App.OlderVersion) -> String {
		isPaid ? version.macOS.title : version.macOS.requirement.description
	}

	enum Styles: String, StyleSet {
		case root

		var style: Style {
			switch self {
			case .root:
				// A grid without bullets, with a row for each item, so the columns have the width of their widest text, and the downloads start at one edge.
				Style()
					.grid(columns: .auto, .auto)
					.justifyContent(.start)
					.gap(row: ProseStyles.listItemSpacing, column: .rootEm(2))
					.padding(.zero)
					.children("li") {
						$0
							.grid(rawColumns: "subgrid")
							.gridColumnSpanAll()
							.margin(.zero)
							.padding(.zero)
					}
			}
		}
	}
}
