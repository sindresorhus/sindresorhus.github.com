import Elementary
import SiteKit

/**
Help below the feedback message, which its script shows while the visitor types: a request for a crash report when the message is about a crash, with the steps to attach it on a Mac, and the FAQ questions, the tips, and the guides that the message is about. The script fills the list with the suggestion template.

The message field is the `for` attribute of the element, like the `for` of a label, and the questions are its `questions` attribute. The page script sets the `app` attribute to the title of the selected app, so its questions are suggested too.

The page has the questions (``Questions``) at its end, not in the element, as they are large data, and the element is in a form, whose fields below it would wait for the data to load. The script reads them on the first input.
*/
struct FAQSuggestions: ScriptedElement {
	static let script = ElementScript()

	/**
	The ID of the message field, whose text the suggestions are about.
	*/
	let messageID: ElementID

	/**
	The ID of the questions (``Questions``), which the `questions` attribute of the element names, so the script does not find them on the page by a fixed ID.
	*/
	static let questionsID = ElementID("faq-questions")

	var rootAttributes: [HTMLAttribute<ElementTag<Self>>] {
		[
			.custom(name: "for", value: messageID.rawValue),
			.custom(name: "questions", value: Self.questionsID.rawValue)
		]
	}

	var content: some HTML {
		// A live region, so screen readers announce the crash warning and the number of suggestions while the visitor types. It is around it, as screen readers only announce changes in a live region that is already on the page, not one that is shown with its content.
		div(.role(.status)) {
			div(.part(Parts.crashWarning), .hidden) {
				"Looks like you’re reporting a crash. It would be very helpful if you could also attach a "
				Link("crash report", destination: .crashReportQuestion, opensInNewTab: true)
					.style(Styles.crashReportLink)
				"."

				macCrashReportSteps
			}
			.style(Styles.crashWarning)

			// The number of suggestions, which the script sets when they change, so screen readers hear the number, not all the questions again.
			span(.part(Parts.count)) {}
				.style(VisuallyHidden.Styles.root)
		}

		// Not a live region, as it would read all the questions again for each change. The live region above has their number, and the links are reached with Tab.
		div(.part(Parts.panel), .hidden) {
			div {
				span {
					"Related Help"
				}
				.style(Styles.title)

				button(.part(Parts.dismiss), .type(.button)) {
					Icon.closeButtonIcon
				}
				.accessibilityLabel("Dismiss")
				.style(Styles.dismissButton)
			}
			.style(Styles.header)

			ul(.part(Parts.list)) {}
				.style(Styles.list)
		}
		.style(Styles.panel)

		template(.part(Parts.template)) {
			li {
				a(.target(.blank), .rel("noopener noreferrer")) {
					span {
						Icon.chevronRight.size(.rootEm(0.75))
					}
					.style(Styles.chevron)

					// The script fills the label for a guide or a tip, like “Guide: ”, and removes it for an answer of a FAQ.
					span {
						span(.part(Parts.label)) {}
							.style(Styles.label)

						span(.part(Parts.question)) {}
							.style(Styles.question)
					}

					VisuallyHidden(" (opens in a new tab)")
				}
				.attributes(.part(Parts.link))
				.style(Styles.link)
			}
		}
	}

	/**
	The steps to attach the crash reports from the file dialog, which the script shows for an app on macOS in a browser on a Mac, with the name of the app. The file dialog of the browser is the open panel of macOS, which goes to a folder with the same shortcut as “Go to Folder…” in Finder. The keys have the markup of a keyboard shortcut of the Markdown (``SiteKit/MarkdownTheme/site``).
	*/
	private var macCrashReportSteps: some HTML {
		div(.part(Parts.macCrashReportSteps), .hidden) {
			"Click "

			// It opens the file dialog of the file picker of the form (``AttachmentPicker``), with its look, so the visitor follows the steps here, and does not look for the picker below the other fields.
			button(.type(.button), .part(Parts.attachFiles)) {
				Icon.paperclip.size(.rootEm(0.875))
				"Attach Files"
			}
			// A word of the sentence, so its text is on the baseline of the text around it, and only the paper clip is centered.
			.style {
				$0
					.chip(hasIcon: true)
					.verticalAlign(.baseline)
					.alignItems(.baseline)
					.nested(Icon.selector) {
						$0.alignSelf(.center)
					}
			}

			", press "

			MarkdownTheme.site.keyboardShortcut("Shift+Command+G")

			", paste the folder below, and pick the newest files that start with “"
			span(.part(Parts.appName)) {}
			"”."

			// On a line of its own, so the button does not break the lines of the text.
			div {
				code(.notTranslated) {
					Self.crashReportsFolder
				}

				// The look of the “Attach Files” button above it, so the small actions of the box look the same.
				CopyButton(title: "Copy", text: Self.crashReportsFolder, look: .chip)
			}
			.style {
				$0
					.hstack(alignment: .center, spacing: .rootEm(0.5))
					.flexWrap()
					.margin(.top, .rootEm(0.5))
			}
		}
		.style {
			$0.margin(.top, .rootEm(0.5))
		}
	}

	/**
	The folder of the crash reports of the apps of the user.
	*/
	private static let crashReportsFolder = "~/Library/Logs/DiagnosticReports"

	/**
	The questions that the script suggests, and the words that it leaves out of the message, as JSON that the script finds by the ID in the `questions` attribute of the element.
	*/
	struct Questions: HTML, Encodable {
		struct AppQuestions: Encodable {
			let title: String
			let platforms: [Platform]
			let questions: [SuggestedQuestion]
		}

		let apps: [AppQuestions]
		let generalQuestions: [SuggestedQuestion]

		/**
		The words that are left out of the message, as ``SuggestedQuestion`` leaves them out of the questions.
		*/
		let stopwords = SuggestedQuestion.stopwords.sorted()

		/**
		The patterns that split the message into words, as ``SuggestedQuestion`` splits the questions.
		*/
		let wordPatterns = SuggestedQuestion.wordPatterns

		/**
		The rules that make two words forms of one word, as ``SuggestedQuestion/isForm(_:of:)`` uses them for the keywords.
		*/
		let wordForms = SuggestedQuestion.wordForms

		var body: some HTML {
			JSONScript(id: FAQSuggestions.questionsID, self)
		}

		/**
		The questions of an app are the questions of its FAQ section, its tips (``App/tipHeadings``), and the guides about it, which the script scores in the same way.

		- Parameter faq: The general FAQ page, for the questions that are useful for every app (`<!-- @faq.general -->`).
		- Parameter guides: The published guides.
		*/
		init(apps: [App], faq: MarkdownPage?, guides: [Guide] = []) {
			self.apps = apps.map { app in
				AppQuestions(
					title: app.title,
					platforms: app.platforms,
					questions: app.faqHeadings.map { heading in
						SuggestedQuestion(heading, url: .path(app.path, fragment: heading.id))
					}
						+ app.tipHeadings.map { heading in
							SuggestedQuestion(heading, url: .path(app.path, fragment: heading.id), label: .tip)
						}
						+ guides.filter { $0.frontmatter.apps.contains(app.slug) }.map(SuggestedQuestion.init)
				)
			}

			self.generalQuestions = (faq?.markdown.headings ?? [])
				.filter { $0.contains(FAQDirectives.General.self) }
				.map { heading in
					SuggestedQuestion(heading, url: .path(.faq, fragment: heading.id))
				}
		}
	}

	enum Parts: String, ElementPartSet {
		case crashWarning
		case macCrashReportSteps

		/**
		The button in the steps for a Mac that opens the file dialog of the form.
		*/
		case attachFiles

		case appName
		case count
		case panel
		case dismiss
		case list
		case template
		case link
		case label
		case question
	}

	enum Styles: String, ElementStyleSet {
		case root

		/**
		The suggestions.
		*/
		case panel

		case crashWarning
		case crashReportLink
		case header
		case title
		case dismissButton
		case list
		case link
		case chevron
		case label
		case question

		var style: Style {
			switch self {
			case .root:
				// The element only adds the behavior, so the warning and the suggestions are laid out as if it were not there.
				Style().display(.contents)
			case .panel:
				// A card, like the other help on the site. Fades in when shown, and out when hidden. The discrete transition of `display` keeps it displayed until the fade ends.
				Style()
					.margin(.top, .rootEm(0.75))
					.padding(.rootEm(1))
					.textStyle(.caption)
					// Less round than a card, like the fields above and below it.
					.fieldBox()
					.transition(
						.opacity,
						.offset,
						.display,
						timing: .easeOut(duration: .milliseconds(150))
					)
					.startingStyle {
						$0
							.opacity(0)
							.offset(y: .rootEm(-0.25))
					}
					.nested("&[hidden]") {
						$0
							.opacity(0)
							.offset(y: .rootEm(-0.25))
					}
			case .crashWarning:
				// The look of a warning alert of the text (``ProseStyles/alertStyle(_:)``), with the corners of the fields above and below it.
				Style()
					.margin(.top, .rootEm(0.75))
					.padding(vertical: .rootEm(0.75), horizontal: .rootEm(1.125))
					.border(.leading, width: ProseStyles.alertBorderWidth)
					.combined(with: ProseStyles.alertStyle(.warning))
					.cornerRadius(.fieldRadius)
					.textStyle(.caption)
					.color(.bodyText)
					// The keys and the folder of the steps for a Mac look like in the text of the site.
					.combined(with: ProseStyles.keyboardKeys)
					.combined(with: ProseStyles.inlineCode)
			case .crashReportLink:
				// Like a link in an alert: the underline has the color of the line of the alert, and it is thicker under the pointer and with the focus of the keyboard.
				Style()
					.textLink()
					.underlineColor(ProseStyles.alertLinkColor.value)
					.hoverOrFocusVisible {
						$0
							.underlineColor(ProseStyles.alertLinkColor.value)
							.underlineThickness(.pixels(4))
					}
			case .header:
				Style()
					.hstack(alignment: .center, justification: .spaceBetween)
					.margin(.bottom, .rootEm(0.5))
			case .title:
				Style()
					.fontWeight(.semibold)
					.color(.secondaryText)
			case .dismissButton:
				// It reaches into the padding of the box, so the icon lines up with the end of the questions.
				Style()
					.closeButton()
					.margin(.rootEm(-0.375))
					.minimumTapArea()
			case .list:
				Style().vstack(spacing: .rootEm(0.5))
			// A question that wraps keeps its lines next to the chevron.
			case .link:
				Style()
					.hstack(alignment: .start, spacing: .rootEm(0.375))
					.fontWeight(.medium)
			case .chevron:
				// Next to the first line of the question, and never smaller.
				Style()
					.hstack(alignment: .center)
					.frame(height: .lineHeight(1), minWidth: .rootEm(0.75))
					.color(.secondaryText)
			case .label:
				// Quieter than the title, so the titles still line up for the eye.
				Style()
					.fontWeight(.regular)
					.color(.secondaryText)
			case .question:
				Style()
					.color(.primaryText)
					.hover {
						$0.underline()
					}
			}
		}
	}
}
