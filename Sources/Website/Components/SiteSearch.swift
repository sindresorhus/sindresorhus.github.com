import Elementary
import Foundation
import Markdown
import SiteKit

/**
The search of the whole site, in the header (``SiteHeader``): a round button with a magnifying glass, which opens a dialog with one field that finds the apps, the pages, the guides, the sections and the shortcuts of the app pages, the questions of the FAQs, the tips, the posts, and the open-source projects. Command+K or Control+K toggles the dialog. The `/` key and a link with the query in `?q=` also open it, like the search of a browser (``openSearchPath``). The button has the shortcut in its tooltip. Before the visitor types, the dialog shows the featured apps, the most read guides, and links to the lists of the site (``startGroups``). The results are in groups, at most 5 in each, and a group with more ends with a button that shows the others. The Down Arrow and Up Arrow keys go through the results, and Return in the field opens the first result.

The script loads the index (``indexPath``) when the pointer or the focus gets to the button, or when the dialog opens, as it is large. It gives each entry one score for the query (`searchMatcher` in the script), from where the words of the query are, how rare they are, and what the entry is. On a page, its own sections, questions, and tips are first, in the group “On This Page”. The best result is always the first one, as the top hit when its group is not first. The query is tried with the aliases of the index (``Index/aliases``), and with a typo corrected. When nothing matches, the dialog shows the app with the closest name, like Gifski for “gifksi”, or links to the lists of the site, and counts the search with a GoatCounter event, so the owner sees what visitors look for (`website check` prints them). A row at the end asks ChatGPT or Claude. Without JavaScript, the button is hidden.
*/
struct SiteSearch: ScriptedElement {
	static let script = ElementScript()

	var config: Config? {
		Config()
	}

	var content: some HTML {
		button(
			.part(Parts.button),
			.type(.button),
			.popoverTarget(Self.dialogID),
			.custom(name: "aria-keyshortcuts", value: "Meta+K Control+K /")
		) {
			Icon.search
		}
		.accessibilityLabel("Search")
		.style(Styles.button)

		div(.part(Parts.dialog)) {
			p(.id(Self.titleID)) {
				"Search"
			}
			.style(VisuallyHidden.Styles.root)

			div {
				Icon.search
				input(
					.part(Parts.field),
					.type(.search),
					// Short enough for the field on a phone with a width of 360 pixels.
					.placeholder("Apps, guides, FAQs"),
					.autocomplete("off"),
					.enterKeyHint(.search),
					.autofocus
				)
				.autocorrectionDisabled()
				.accessibilityLabel("Search")
				.style(Styles.field)

				// On touch screens, where the results can fill the screen, and there is no Escape key. The look of the close button of the dialogs of an app page, but in the row of the field, not in the corner of the dialog, as the field starts at the top. With a mouse or a trackpad, Escape and a click outside close the dialog, and the hint says so.
				button(.type(.button), .popoverTarget(Self.dialogID)) {
					Icon.closeButtonIcon
				}
				.accessibilityLabel("Close")
				.style(AppHero.Styles.closeButton)
				.style {
					$0
						.position(.static)
						.flexShrink(0)
						.margin(.trailing, .rootEm(-0.375))
						.media(.finePointer) {
							$0.hidden()
						}
				}
			}
			.style(Styles.fieldRow)

			// The number of results, which the script sets when they change, so screen readers hear it while the visitor types.
			p(.part(Parts.status), .role(.status)) {}
				.style(VisuallyHidden.Styles.root)

			// Above the results of a query with a corrected typo, like “calender”. The script also gives its text to screen readers.
			// In a paragraph of its own, as the message is a stack, which would put the query on a line of its own.
			div(.part(Parts.correctionNote), .hidden) {
				p {
					"Showing results for “"
					span(.part(Parts.correctedQuery)) {}
					"”."
				}
			}
			.style(Styles.message)
			.style(Styles.note)

			// Above results that only have some of the words of the query. The script also gives its text to screen readers.
			p(.part(Parts.partialNote), .hidden) {
				"Results with only some of the words:"
			}
			.style(Styles.message)
			.style(Styles.note)

			// Above the links to the lists of the site.
			div(.part(Parts.empty), .hidden) {
				p {
					"No results for “"
					span(.part(Parts.emptyQuery)) {}
					"”."
				}

				p {
					"A question about an app? "
					a(.href(.feedback)) {
						"Ask me"
					}
					"."
				}
			}
			.style(Styles.message)
			.style {
				$0.padding(.bottom, .zero)
			}

			// The index loads when the dialog opens, so on a slow connection, the dialog would else be empty while the visitor types.
			p(.part(Parts.loading), .hidden) {
				"Loading…"
			}
			.style(Styles.message)
			// About as high as the results, so the dialog does not get small and large again while the visitor types.
			.style {
				$0.frame(height: .rootEm(33))
			}

			// A slow or failed request would else leave the dialog without results and without a reason.
			p(.part(Parts.loadError), .hidden) {
				"The search did not load. Check your connection, and open the search again."
			}
			.style(Styles.message)

			div(.part(Parts.scroller)) {
				// The script keeps the start groups, and shows them again when the field is empty.
				div(.part(Parts.results)) {
					for group in Self.startGroups {
						StartGroup(group: group)
					}
				}
				.style(Styles.results)

				// After the results, as the search finds words, and an assistant can answer a question that has them in no title. Not a result, so the arrow keys skip it. The script puts the query in the prompt of the links.
				p(.part(Parts.assistants), .hidden) {
					"Not what you need? Ask "
					AssistantLinks.Assistant.chatGPT.link(prompt: "")
					" or "
					AssistantLinks.Assistant.claude.link(prompt: "")
					" about my apps and guides."
				}
				.style(Styles.assistants)
			}
			.style(Styles.scroller)

			// Only for a keyboard, so not on touch screens.
			p {
				span {
					MarkdownTheme.site.keyboardShortcut("▲")
					" "
					MarkdownTheme.site.keyboardShortcut("▼")
					" to choose"
				}

				span {
					MarkdownTheme.site.keyboardShortcut("Return")
					" to open"
				}

				span {
					MarkdownTheme.site.keyboardShortcut("Esc")
					" to close"
				}
			}
			.accessibilityHidden()
			.style(Styles.hint)

			template(.part(Parts.groupTemplate)) {
				// Not a heading, as the dialog is in the header, before the title of the page. The script gives the list the title as its name.
				div {
					p(.part(Parts.groupTitle)) {}
						.accessibilityHidden()
						.style(Styles.groupTitle)

					// Keep the list semantics in Safari, as the styles remove its bullets.
					ul(.part(Parts.groupList), .role(.list)) {}
						.style(Styles.groupList)
				}
			}

			template(.part(Parts.resultTemplate)) {
				li {
					a(.part(Parts.link)) {
						img(.part(Parts.icon), .alt(""), .width(32), .height(32))
							.style(Styles.icon)

						// The symbol of the group, which the script shows for an entry without an icon (``Index/Symbol``).
						for symbol in Index.Symbol.allCases {
							span(.part(symbol.part), .hidden) {
								symbol.icon.size(.rootEm(1.125))
							}
							.style(Styles.symbol)
						}

						span {
							span(.part(Parts.title)) {}
								.style(Styles.title)

							span(.part(Parts.detail)) {}
								.style(Styles.detail)
						}
						.style(Styles.text)

						// A result that leaves the site, like a project on GitHub. The symbol and the title of the group already say it to screen readers.
						span(.part(Parts.externalSymbol), .hidden) {
							"↗"
						}
						.accessibilityHidden()
						.style(Styles.externalSymbol)
					}
					.style(Styles.row)
				}
			}

			// The last row of a group with more than 5 results, which shows the others.
			template(.part(Parts.moreTemplate)) {
				li {
					button(.part(Parts.moreButton), .type(.button)) {
						span {
							Icon.ellipsis.size(.rootEm(1.125))
						}
						.style(Styles.symbol)

						span(.part(Parts.moreLabel)) {}
					}
					.style(Styles.row, Styles.moreButton)
				}
			}
		}
		.dialogPopover(id: Self.dialogID, labelledBy: Self.titleID)
		.style(Styles.dialog)
	}

	/**
	A group of the dialog before the visitor types, with the look of the groups that the script makes from the templates.
	*/
	private struct StartGroup: HTML {
		let group: Index.Group

		var body: some HTML {
			div {
				p {
					group.kind.title
				}
				.accessibilityHidden()
				.style(Styles.groupTitle)

				ul(.role(.list), .ariaLabel(group.kind.title)) {
					for entry in group.entries {
						li {
							a(.href(entry.url)) {
								if let icon = entry.icon {
									// The dialog is closed at first, so the icons load when it opens.
									img(
										.src(icon),
										.alt(""),
										.width(32),
										.height(32),
										.lazyLoading
									)
									.style(Styles.icon)
								} else {
									span {
										(entry.symbol ?? group.kind.symbol).icon.size(.rootEm(1.125))
									}
									.style(Styles.symbol)
								}

								span {
									span {
										entry.title
									}
									.style(Styles.title)

									if let detail = entry.detail {
										span {
											detail
										}
										.style(Styles.detail)
									}
								}
								.style(Styles.text)
							}
							.style(Styles.row)
						}
					}
				}
				.style(Styles.groupList)
			}
		}
	}

	/**
	The groups that the dialog shows before the visitor types (``startGroups(for:)``), which only a build sets, as the header of a page has no content. They are in the HTML, so the dialog has them at once, also while the index loads.
	*/
	@TaskLocal static var startGroups = [Index.Group]()

	/**
	The featured apps, the most read guides, and the lists of the site. The script shows the last group, the lists, also below “No results”.
	*/
	static func startGroups(for content: SiteContent) -> [Index.Group] {
		[
			Index.Group(kind: .featuredApps, entries: content.featuredApps.map(Index.Entry.init(app:))),
			Index.Group(
				kind: .mostReadGuides,
				entries: content.mostReadGuides.map { resolved in
					Index.Entry(
						title: resolved.guide.task,
						detail: resolved.apps.map(\.title).formattedList(.and),
						url: .path(resolved.guide.path),
						icon: resolved.app.iconPath
					)
				}
			),
			Index.Group(
				kind: .browse,
				entries: [
					Index.Entry(
						title: "All Apps",
						detail: "\(content.activeApps.count.formatted(counting: "app")) for \(AppCategory.platformList(in: content))",
						url: .path(.apps)
					),
					Index.Entry(
						title: LabeledLink.guides.title,
						detail: LabeledLink.guides.description,
						url: LabeledLink.guides.destination
					),
					Index.Entry(
						title: "Frequently Asked Questions",
						detail: "Refunds, Family Sharing, privacy, and bug reports",
						url: LabeledLink.faq.destination
					),
				]
			),
		]
		.filter { !$0.entries.isEmpty }
	}

	private static let dialogID = ElementID("site-search")

	private static let titleID = ElementID("site-search-title")

	/**
	The index of the search (``Index``), which the script loads when the dialog opens the first time.
	*/
	static let indexPath = #path("/search.json")

	/**
	The description of the search for browsers (OpenSearch), which the head of each page links to, so a browser can add the search of the site to its address bar, like “sindresorhus.com gifski”. The browser opens the home page with the query in `?q=`, and the script opens the dialog with it.
	*/
	static let openSearchPath = #path("/opensearch.xml")

	/**
	The OpenSearch description at ``openSearchPath``.
	*/
	static var openSearchDescription: String {
		"""
		<?xml version="1.0" encoding="UTF-8"?>
		<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
			<ShortName>\(Site.name)</ShortName>
			<Description>Search the apps, guides, and questions of \(Site.name)</Description>
			<InputEncoding>UTF-8</InputEncoding>
			<Image width="96" height="96" type="image/png">\(#path("/favicon.png").absoluteURL.absoluteString)</Image>
			<Url type="text/html" template="\(RoutePath.root.absoluteURL.absoluteString)?q={searchTerms}"/>
		</OpenSearchDescription>

		"""
	}

	/**
	A button outside the header that opens the search, like in the footer. With a query, the field starts with it, like “Dato ” below the FAQ heading of Dato, so the results are about the app, and the visitor types the rest. Hidden without JavaScript, like the button of the header, as the dialog needs the script.
	*/
	struct OpenButton<Label: HTML>: HTML {
		/**
		The text that the field starts with, like “Dato ”, or empty.
		*/
		let query: String

		let label: Label

		init(query: String = "", @HTMLBuilder label: () -> Label) {
			self.query = query
			self.label = label()
		}

		var body: some HTML<HTMLTag.button> {
			button(.type(.button), .popoverTarget(SiteSearch.dialogID), .hook(SiteSearch.Hooks.query, value: query)) {
				self.label
			}
			.style {
				$0.hiddenWithoutScripting()
			}
		}
	}

	struct Config: Encodable {
		let indexPath = LinkDestination.path(SiteSearch.indexPath)

		/**
		The prompt of the links to the assistants, with `{query}` where the script puts the query. The Markdown copies have the facts of all the apps, the short answers of all the guides, and the FAQ, so the answer is about my apps and guides.
		*/
		let assistantPrompt = "Read \([RoutePath.apps, .faq, .guides].map(\.markdownCopy.absoluteURL.absoluteString).formattedList(.and)). Answer this question about the apps and guides of \(Site.name) only from these pages: “{query}”."
	}

	/**
	The data attributes that the script finds elements by.
	*/
	enum Hooks: String, ScriptDataAttributeSet {
		/**
		The query of a button that opens the search (``OpenButton``).
		*/
		case query = "search-query"
	}

	enum Parts: String, ElementPartSet {
		case button
		case dialog
		case field
		case status
		case scroller
		case results
		case assistants
		case correctionNote
		case correctedQuery
		case partialNote
		case loading
		case loadError
		case empty
		case emptyQuery
		case groupTemplate
		case groupTitle
		case groupList
		case resultTemplate
		case link
		case icon
		case questionSymbol
		case pageSymbol
		case githubSymbol
		case appsSymbol
		case guidesSymbol
		case title
		case detail
		case externalSymbol
		case moreTemplate
		case moreButton
		case moreLabel
	}

	enum States: String, ElementStateSet {
		/**
		The best result, which Return in the field opens.
		*/
		case best
	}

	enum Styles: String, ElementStyleSet {
		case root
		case button
		case dialog
		case fieldRow
		case field
		case scroller
		case results
		case assistants
		case message
		case note
		case hint
		case groupTitle
		case groupList
		case row
		case moreButton
		case icon
		case symbol
		case text
		case title
		case detail
		case externalSymbol

		/**
		The space at the sides of the field and the hint, which the text of the results lines up with.
		*/
		private static let inset = LengthPercentage.rootEm(1.25)

		/**
		The size of the icon of a result, and of the symbol of a result without an icon, so the titles line up.
		*/
		private static let iconSize = LengthPercentage.rootEm(2)

		var style: Style {
			switch self {
			case .root:
				// The element only adds the behavior, so the button is laid out as if it were not there, next to the menu button on phones, and after the links from tablets (``SiteHeader``).
				Style().display(.contents)
			case .button:
				// The look of the menu button and the contact link next to it. On phones, it goes to the end of the row, next to the menu button. From tablets, it is after the links, like a second icon link.
				Style()
					.iconButton()
					.flexShrink(0)
					.hiddenWithoutScripting()
					// After the margin of the larger target for fingers of the icon button, so it wins over it. On phones, it fades out with the site name while the bar of an app replaces them, as the “Get” button of the bar is at its place. From tablets, the site navigation that it is in fades out.
					.below(.tablet) {
						$0
							.margin(.leading, .auto)
							.navigationSwap(isShownWhileScrolledAway: false)
					}
					.from(.tablet) {
						$0
							.order(1)
							.margin(.leading, .rootEm(0.25))
					}
			case .dialog:
				// Near the top of the window, so the results grow down, and the field stays at the same place while the visitor types. The results scroll in the dialog.
				AppHero.Styles.dialogSurface
					.padding(.zero)
					.margin(top: .rootEm(1), horizontal: .auto, bottom: .auto)
					// From the width where the dialog has space at its sides, it floats below the top, also in a window of half a screen. On phones, it stays at the top, as the keyboard needs the space.
					.from(.smallTablet) {
						$0.margin(top: .viewportHeight(12), horizontal: .auto, bottom: .auto)
					}
					.frame(
						width: .length(.min(.rootEm(40), .viewportWidth(100) - .pageGutter * 2)),
						maxHeight: .length(.dynamicViewportHeight(80))
					)
					.overflow(.hidden)
					.color(.bodyText)
					// Visible also while the navigation around it is hidden, like on an app page from tablets, where the navigation of the app replaces it after a scroll, but Command+K still opens the search.
					.visibility(true)
					.popoverOpen {
						$0.vstack()
					}
			case .fieldRow:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.75))
					.flexShrink(0)
					.padding(vertical: .rootEm(1), horizontal: Self.inset)
					.border(.bottom, .separator)
					.color(.secondaryText)
					// The magnifying glass is as wide as the icon of a result, with the glass in the middle, so the typed text starts where the titles of the results start.
					.children("svg") {
						$0
							.padding(horizontal: .rootEm(0.375))
							.boxSizing(.contentBox)
					}
			case .field:
				// The row is the box of the field, so the field itself has no border, and the caret shows the focus.
				Style()
					.flex(1)
					.frame(minWidth: .zero)
					.padding(.zero)
					.border(width: .zero)
					.background(.transparent)
					.declaration(raw: .appearance, .none)
					.textStyle(.lead)
					.color(.primaryText)
					.placeholder {
						$0
							.color(.secondaryText)
							.opacity(1)
					}
					// Escape closes the dialog, and the text is short, so the field needs no clear button.
					.searchCancelButton {
						$0.hidden()
					}
			case .scroller:
				// A swipe at the end of the results does not scroll the page behind the dialog.
				Style()
					.overflow(.auto)
					.overscrollBehavior(.contain)
					// The height of the title of a group, which covers the top of the results, so a result that gets the focus with the Up Arrow key is not under it.
					.scrollPadding(top: .rootEm(2.5))
					// On a touch screen, which shows no hint below the results, the results fade at the bottom, so a list that goes on does not look like its end. At the end, the fade is in the space below the last row.
					.media(.coarsePointer) {
						$0
							.padding(.bottom, .rootEm(1.5))
							.maskImage(.linearGradient(.toTop, Color.transparent.at(.zero), Color.black.at(.rootEm(2.5))))
					}
			case .results:
				// Less space between the groups than it looks like, as each title has space above it too.
				Style()
					.vstack(spacing: .rootEm(0.25))
					.padding(.rootEm(0.5))
					.empty {
						$0.hidden()
					}
			case .assistants:
				// On a phone, keep the two lines about the same length.
				Style()
					.textWrap(.balance)
					.margin(.zero)
					.padding(top: .rootEm(0.5), horizontal: Self.inset, bottom: .rootEm(1))
					.textStyle(.caption)
					.color(.secondaryText)
					.textLinks()
			case .message:
				Style()
					.vstack(spacing: .rootEm(0.25))
					.margin(.zero)
					.padding(vertical: .rootEm(1), horizontal: Self.inset)
					// On a phone, a message of two lines does not end with one word.
					.textWrap(.balance)
					.color(.secondaryText)
					// A long query without spaces, like a pasted URL, stays in the dialog.
					.overflowWrap(.anywhere)
					.textLinks()
			case .note:
				// Above the results, in the size of the group titles below it, so the note is not larger than them.
				Style()
					.padding(.bottom, .zero)
					.textStyle(.caption)
			case .hint:
				Style()
					.hstack(alignment: .center, spacing: .rootEm(1.25))
					.flexWrap()
					.flexShrink(0)
					.margin(.zero)
					.padding(vertical: .rootEm(0.625), horizontal: Self.inset)
					.border(.top, .separator)
					.textStyle(.caption)
					.color(.secondaryText)
					.combined(with: ProseStyles.keyboardKeys)
					.media(.coarsePointer) {
						$0.hidden()
					}
			case .groupTitle:
				// Like the title of the sections of an app in the menu of the header. It stays at the top of the results while the rows of its group scroll below it, with the fill of the dialog, so a row is not under it, and the title of the next group pushes it away.
				Style()
					.position(.sticky)
					.top(.zero)
					.zIndex(1)
					.margin(.zero)
					.padding(top: .rootEm(0.75), horizontal: .rootEm(0.75), bottom: .rootEm(0.375))
					.background(.white, dark: .darkPopoverBackground)
					.textStyle(.caption, weight: .semibold)
					.color(.secondaryText)
			case .groupList:
				Style().vstack()
			case .row:
				// The pointer underlines the label. Keyboard focus fills the row, so the two are distinct even if the pointer rests over another result.
				Style()
					.hstack(alignment: .center, spacing: .rootEm(0.75))
					.padding(vertical: .rootEm(0.5), horizontal: .rootEm(0.75))
					.cornerRadius(.rootEm(0.75))
					.hover {
						$0.descendants("\(class: Self.title)") {
							$0.underline()
						}
					}
					.focusVisible {
						$0.background(.cardHover)
					}
					.active {
						$0.background(.card)
					}
					// Filled while the focus is in the field, so the visitor sees which result Return opens.
					.when(States.best) {
						$0.nested(":is(\(Styles.fieldRow.selector)):focus-within ~ :is(\(Styles.scroller.selector)) &") {
							$0.background(.card)
						}
					}
			case .moreButton:
				// As wide as a row, with the text at the start, like the rows above it.
				Style()
					.frame(width: .percent(100))
					.textAlign(.leading)
					.color(.secondaryText)
					.hover {
						$0.children("span:last-child") {
							$0.underline()
						}
					}
			case .icon:
				// An app icon has its shape, with transparent corners, so the corners only round a square image. The shadow of the other app icons gives a white icon an edge on the white dialog.
				Style()
					.frame(size: .length(Self.iconSize))
					.flexShrink(0)
					.cornerRadius(.percent(22.5))
					.filter(AppIcon.shadow)
			case .symbol:
				// On a square with the fill of a card and the corners of an app icon, so it lines up with the icons of the other groups.
				Style()
					.hstack(alignment: .center, justification: .center)
					.frame(size: .length(Self.iconSize))
					.flexShrink(0)
					.cornerRadius(.percent(22.5))
					.background(.card)
					.color(.secondaryText)
			case .text:
				Style().frame(minWidth: .zero)
			case .externalSymbol:
				Style()
					.margin(.leading, .auto)
					.color(.secondaryText)
			case .title:
				// The words that match the query are bold (`<strong>`), so the visitor sees why a result is there. A title of two lines does not end with “on Mac” alone.
				Style()
					.display(.block)
					.textWrap(.balance)
					.fontWeight(.medium)
					.color(.primaryText)
					.children("strong") {
						$0.fontWeight(.bold)
					}
			case .detail:
				// The start of an answer and the short answer of a guide are longer than other details, so they show at most two lines, and a result stays one row on a phone.
				// The words that match the query are bold too when the title has none of them, like “caffeinate” in the short answer of “Keep Your Mac Awake”, so the visitor sees why the result is there.
				Style()
					.lineClamp(2)
					.textStyle(.caption)
					.color(.secondaryText)
					.children("strong") {
						$0
							.fontWeight(.semibold)
							.color(.primaryText)
					}
			}
		}
	}
}

extension SiteSearch {
	/**
	What the search finds, at ``indexPath``: the groups of entries, in the order of the dialog, the words that the search leaves out and adds (``stopwords``, ``aliases``), and the word rules of ``SuggestedQuestion``, which `/scripts/words.js` uses for the query.
	*/
	struct Index: Encodable {
		/**
		What a result without an icon shows in its place, so the kinds of results are clear, and the titles line up. The encoded value is the name of its part in the template of a result.
		*/
		enum Symbol: CaseIterable, Encodable {
			case question
			case page
			case github
			case apps
			case guides

			/**
			The symbol of a list of the site, so “All Apps”, “Guides”, and “Frequently Asked Questions” each have their own, like on the page of the feeds, and so a category of the apps and a topic of the guides show what they list. `nil` for another page, which has the symbol of its group.
			*/
			init?(listPath path: RoutePath) {
				switch path {
				case .apps:
					self = .apps
				case .guides:
					self = .guides
				case .faq:
					self = .question
				case _ where AppCategory.allCases.contains { $0.path == path }:
					self = .apps
				case _ where Guide.Topic.allCases.contains { $0.path == path } || Guide.Audience.allCases.contains { $0.path == path }:
					self = .guides
				default:
					return nil
				}
			}

			var icon: Icon {
				switch self {
				case .question:
					.questionMark
				case .page:
					.file
				case .github:
					.github
				case .apps:
					.apps
				case .guides:
					.book
				}
			}

			var part: Parts {
				switch self {
				case .question:
					.questionSymbol
				case .page:
					.pageSymbol
				case .github:
					.githubSymbol
				case .apps:
					.appsSymbol
				case .guides:
					.guidesSymbol
				}
			}

			func encode(to encoder: any Encoder) throws {
				try part.rawValue.encode(to: encoder)
			}
		}

		struct Group: Encodable {
			/**
			The group’s identity in the index, independent of its position and its displayed title.
			*/
			enum Kind: String, Encodable {
				case apps
				case pages
				case guides
				case sections
				case questions
				case tips
				case posts
				case openSource
				case featuredApps
				case mostReadGuides
				case browse

				var title: String {
					switch self {
					case .apps:
						"Apps"
					case .pages:
						"Pages"
					case .guides:
						"Guides"
					case .sections:
						"Sections"
					case .questions:
						"Questions"
					case .tips:
						"Tips"
					case .posts:
						"Posts"
					case .openSource:
						"Open Source"
					case .featuredApps:
						"Featured Apps"
					case .mostReadGuides:
						"Most Read Guides"
					case .browse:
						"Browse"
					}
				}

				/**
				The symbol of the entries of the group that have no icon.
				*/
				var symbol: Symbol {
					switch self {
					case .questions:
						.question
					case .openSource:
						.github
					default:
						.page
					}
				}
			}

			let kind: Kind

			let entries: [Entry]

			private enum CodingKeys: String, CodingKey {
				case kind
				case title
				case symbol
				case entries
			}

			func encode(to encoder: any Encoder) throws {
				var container = encoder.container(keyedBy: CodingKeys.self)
				try container.encode(kind, forKey: .kind)
				try container.encode(kind.title, forKey: .title)
				try container.encode(kind.symbol, forKey: .symbol)
				try container.encode(entries, forKey: .entries)
			}
		}

		struct Entry: Encodable {
			let title: String

			/**
			The page that a part of a page is on, like the app of a question, a section, or a tip, or “General FAQ”. The script shows it before the detail, like “Dato · ”, but not in the group “On This Page”, whose title already says it.
			*/
			let source: String?

			/**
			The small text below the title, like the subtitle of an app, or the start of the answer of a question.
			*/
			let detail: String?

			let url: LinkDestination

			/**
			The icon of an app, of the first app of a guide, of the app of a section or a tip, or of a shortcut. The others show a symbol (``symbol``).
			*/
			let icon: RoutePath?

			/**
			The own symbol of a list of the site, like the app grid of “All Apps” (``Symbol/init(listPath:)``). The other entries without an icon show the symbol of their group (``Group/symbol``).
			*/
			let symbol: Symbol?

			/**
			The words of the title and the keywords, with their synonyms (``SuggestedQuestion/matchableWords(of:)``), and the names with a hyphen or a short part as one word (``joinedWords(in:)``).
			*/
			let words: [String]

			/**
			The other words of the whole text, like the steps of a guide and the answer of a question, without the words that many entries have (``Index/removingCommonTextWords(from:)``). The script only searches them when no entry has all the words of the query, and they count less. `nil` for an entry without a text.
			*/
			fileprivate(set) var textWords: [String]?

			/**
			- Parameter keywords: More text that the entry is found by, like the name of the app of a question.
			- Parameter shortcuts: The keyboard shortcuts that the entry is found by, like `Shift+Command+5`.
			- Parameter text: The whole text of the entry, like the answer of a question (``textWords``).
			*/
			init(
				title: String,
				source: String? = nil,
				detail: String?,
				url: LinkDestination,
				icon: RoutePath? = nil,
				keywords: [String] = [],
				shortcuts: [String] = [],
				text: String? = nil
			) {
				self.title = title
				self.source = source
				self.detail = detail
				self.url = url
				self.icon = icon

				if case .path(let path, _, .none) = url {
					self.symbol = Symbol(listPath: path)
				} else {
					self.symbol = nil
				}

				let mainText = ([title] + keywords).joined(separator: " ")
				self.words = SuggestedQuestion.matchableWords(of: Self.indexWords(in: mainText)) + shortcuts.map(Self.shortcutWord(of:))

				guard let text else {
					return
				}

				// The script already has the words of what the result shows.
				let knownWords = Set(words + Self.indexWords(in: [source, detail].compactMap(\.self).joined(separator: " ")))
				self.textWords = Self.indexWords(in: text)
					.filter { !knownWords.contains($0) && !$0.allSatisfy(\.isNumber) }
					.uniqued(by: \.self)
			}

			init(app: App) {
				self.init(
					title: app.title,
					detail: app.isArchived ? "Archived · \(app.subtitle)" : app.subtitle,
					url: .path(app.path),
					icon: app.iconPath,
					keywords: [app.subtitle]
				)
			}

			/**
			The words of both the main text and the full text. A name like “Wi-Fi” would otherwise lose both of its short parts.
			*/
			private static func indexWords(in text: String) -> [String] {
				SuggestedQuestion.words(in: text.replacing("_", with: " ")) + joinedWords(in: text)
			}

			/**
			A keyboard shortcut as one word, like “5+command+shift” for `Shift+Command+5`: its keys in lowercase, sorted, so the order that a visitor types does not matter. The script makes the same word from a query that is only a shortcut (`shortcutWord()`).
			*/
			private static func shortcutWord(of shortcut: String) -> String {
				shortcut.lowercased().split(separator: "+").sorted().joined(separator: "+")
			}

			/**
			The names with a hyphen, and any word of two capital letters with the next word, as one word, like “wifi” for “Wi-Fi”, “plimit” for “p-limit”, “vscode” for “VS Code”, and “aiactions” for “AI Actions”, as a part of fewer than 3 letters is not a word (``SuggestedQuestion/WordPatterns``), so a visitor finds them in any spelling.
			*/
			private static func joinedWords(in text: String) -> [String] {
				text.matches(of: joinedName).map { match in
					String(match.output.lowercased().filter { $0.isLetter || $0.isNumber })
				}
			}

			nonisolated(unsafe) private static let joinedName = /[A-Za-z0-9]+(?:[-‐‑][A-Za-z0-9]+)+|\b[A-Z]{2}\s+[A-Za-z0-9]+/
		}

		let groups: [Group]

		/**
		The words that a query is searched without, when it also has other words: the ones of the related help, and the short ones, which the related help leaves out with all the words of 1 and 2 letters. The search does not, as the “q” of “command q” says which guide it is. It also leaves out some longer words, like “maker” of “gif maker”, which would otherwise find guides with “Make” in the title.
		*/
		let stopwords = SuggestedQuestion.stopwords.union([
			"a", "am", "an", "as", "at", "be", "by", "do", "go", "i", "if", "im", "in", "is", "it", "me", "my", "no", "of", "on", "or", "so", "to", "up", "us", "we",
			// The other words for an app, and the words of a question that say little.
			"maker", "program", "software", "tool", "tools", "utility",
			"anything", "cant", "coming", "didnt", "doesnt", "dont", "everything", "isnt", "possible", "someone", "something", "wont", "work", "working", "works",
		]).sorted()

		/**
		What visitors type, and the words of the site that it means, like “checksum” for “md5”. The search tries them like the word itself, also for another form of the word, like “sponsoring”. An alias of two words, like “color picker”, is found where a text has the two next to each other, and a name of two words that visitors type, like “task manager”, is here without its space.

		Only the search uses them, as a message of the feedback page is a longer text, where a word like “bin” can be about something else (``SuggestedQuestion``). The searches without results that `website check` prints show which words to add.
		*/
		let aliases: [String: [String]] = [
			// Other names and spellings.
			"jpeg": ["jpg"],
			"jpg": ["jpeg"],
			"greyscale": ["grayscale"],
			"grey": ["gray", "grayscale"],
			"licence": ["license"],
			// The British spellings that are one letter from the word of the site. Without them, the search corrects them, with a note about a typo.
			"colour": ["color"],
			"customise": ["customize", "change"],
			"favourite": ["favorite"],
			"localise": ["localize"],
			"maximise": ["maximize"],
			"minimise": ["minimize"],
			"organise": ["organize"],
			"gmt": ["utc"],
			"epoch": ["unix"],
			"gpt": ["chatgpt"],
			"openai": ["chatgpt"],
			"llm": ["ai"],
			"stt": ["transcribe"],
			"dictation": ["transcribe"],
			"captions": ["subtitles"],
			"mic": ["microphone"],
			"pic": ["photo"],
			"picture": ["image", "photo"],
			"movie": ["video"],
			"clip": ["video"],
			"url": ["link"],
			"mail": ["email"],
			"directory": ["folder"],
			"faq": ["frequently asked"],
			"frequentlyasked": ["faq"],
			"ios": ["iphone"],
			"computer": ["device"],
			"macs": ["devices"],
			"phone": ["iphone"],
			"kalender": ["calendar"],
			"ical": ["calendar"],
			"appointment": ["event"],
			"alarm": ["reminder"],
			"cursor": ["pointer"],
			"icon": ["item"],
			"todolist": ["todo"],
			"node": ["nodejs"],
			"mp3": ["audio"],
			"wav": ["audio"],
			"m4a": ["audio"],
			"mp4": ["video"],
			"mov": ["video"],
			"monitor": ["display"],
			"symlink": ["symbolic link"],
			"softlink": ["symbolic link"],
			"journal": ["notes"],
			"diary": ["notes"],
			"jot": ["notes"],
			"checklist": ["todo"],
			"airpods": ["audio output"],
			"headphones": ["audio output"],
			"screencap": ["screenshot"],
			"screengrab": ["screenshot"],
			"ram": ["memory"],
			"outage": ["internet"],
			"lag": ["slow"],
			"itunes": ["music"],
			"clipboardmanager": ["clipboard history"],

			// What a thing does, or is for.
			"customize": ["change"],
			"detect": ["check"],
			"extract": ["copy"],
			"prevent": ["stop"],
			"reload": ["refresh"],
			"swap": ["switch"],
			"declutter": ["clean"],
			"chooser": ["picker"],
			"exif": ["metadata"],
			"md5": ["checksum"],
			"sha256": ["checksum"],
			"hash": ["checksum"],
			"ocr": ["text lens", "copy text", "unselectable"],
			"dice": ["die"],
			"eyedropper": ["color picker"],
			"incognito": ["private"],
			"dotfiles": ["hidden files"],
			"unmount": ["eject"],
			"caffeine": ["awake"],
			"sleep": ["awake"],
			"mousejiggler": ["awake"],
			"amphetamine": ["awake"],
			"insomnia": ["awake"],
			"coffee": ["awake"],
			"dim": ["awake"],
			"dimming": ["awake"],
			"startup": ["login"],
			"autostart": ["login"],
			"boot": ["login"],
			"reboot": ["restart"],
			"close": ["quit"],
			"wipe": ["clear"],
			"erase": ["clear"],
			"unzip": ["zip"],
			"merge": ["combine"],
			"combine": ["merge"],
			"compress": ["smaller"],
			"shrink": ["smaller"],
			"censor": ["redact"],
			"cover": ["redact"],
			"pixelate": ["redact", "blur"],
			"sensitive": ["redact"],
			"anonymize": ["redact"],
			"obfuscate": ["redact"],
			"mask": ["redact"],
			"personal": ["sensitive"],
			"closertogether": ["spacing"],
			"gap": ["spacing"],
			"country": ["time zone"],
			"countries": ["time zone"],
			"backdrop": ["wallpaper"],
			"background": ["wallpaper"],
			"selfie": ["camera"],
			"paint": ["draw"],
			"sketch": ["draw"],
			"whiteboard": ["draw"],
			"coin": ["random"],
			"randomize": ["shuffle", "random"],
			"generator": ["generate"],
			"generation": ["generate"],
			"coinflip": ["random"],
			"calculator": ["calculate"],
			"pomodoro": ["break reminder"],
			"strain": ["break reminder"],
			"dictaphone": ["recordia"],
			"interview": ["transcribe"],
			"lecture": ["transcribe"],
			"speaker": ["diarization"],
			"speaking": ["diarization"],
			"shell": ["terminal"],
			"ssh": ["terminal"],
			"utm": ["tracking"],
			"slow": ["delay"],
			"tweaks": ["supercharge"],

			// The keys.
			"cmd": ["command"],
			"ctrl": ["control"],
			"opt": ["option"],
			"alt": ["option"],
			"fn": ["function"],
			"esc": ["escape"],
			"del": ["delete"],

			// The names of Windows.
			"taskmanager": ["force quit"],
			"taskbar": ["dock"],
			"explorer": ["finder"],
			"recyclebin": ["trash"],
			"bin": ["trash"],
			"snipping": ["screenshot"],
			"printscreen": ["screenshot"],

			// Buying an app, and the owner of the site.
			"paypal": ["pay"],
			"payment": ["pay"],
			"cost": ["price", "expensive"],
			"price": ["expensive"],
			"brew": ["homebrew"],
			"education": ["educational", "student"],
			"coupon": ["discount"],
			"voucher": ["discount"],
			"receipt": ["invoice"],
			"vat": ["invoice"],
			"lost": ["restore"],
			"replacement": ["alternative"],
			"replace": ["alternative"],
			"translate": ["localize"],
			"featurerequest": ["report"],
			"testflight": ["beta"],
			"gdpr": ["privacy"],
			"safe": ["privacy"],
			"withai": ["vibe coded"],
			"author": ["contact"],
			"sponsor": ["donate", "supporters"],
			"newsletter": ["rss"],
			"job": ["hire"],
			"twitter": ["contact"],
			"mastodon": ["contact"],

			// The versions of macOS by their names, like in the error of the App Store.
			"tahoe": ["macos 26"],
			"sequoia": ["macos 15"],
			"sonoma": ["macos 14"],
			"ventura": ["macos 13"],
			"monterey": ["macos 12"],
			"bigsur": ["macos 11"],
			// The two numbers of “macOS 10.15”, which are next to each other like two words.
			"catalina": ["10 15"],
			"mojave": ["10 14"],
			"highsierra": ["10 13"],
		]

		let wordPatterns = SuggestedQuestion.wordPatterns
		let wordForms = SuggestedQuestion.wordForms

		init(site: Site) {
			let content = site.content
			let apps = content.activeAppsWithPages

			// The archived apps are last, so they do not push the active apps out of the group.
			let appEntries = (apps + content.archivedAppsWithPages).map(Entry.init(app:))

			// The lists of the site, the pages of `content/pages`, and the release notes of the apps, with the words that people search them by (``Page/searchKeywords``), like “black friday” for the discounts.
			let pageEntries = (site.specialPages + site.contentPages)
				.filter { $0.path != .root && $0.metadata.isIndexed }
				.map { page in
					Entry(
						// In a list of results, “About” alone does not say about what, and visitors search for the name.
						title: page.path == .about ? "About \(Site.name)" : page.linkTitle,
						detail: page.path == .faq ? "General FAQ" : nil,
						url: .path(page.path),
						keywords: page.searchKeywords
					)
				}

			let releaseNotesEntries = apps.compactMap { app -> Entry? in
				guard let releaseNotes = app.releaseNotes else {
					return nil
				}

				let page = ReleaseNotesPage(
					app: app,
					releaseNotes: releaseNotes,
					releases: content.listing(of: app).releases,
					project: content.project
				)

				return Entry(
					title: page.metadata.title,
					detail: nil,
					url: .path(page.path),
					icon: app.iconPath,
					keywords: page.searchKeywords
				)
			}

			// The title without “How to”, like the lists of guides. The short answer (`description`) has the words that people search for, like “caffeinate” for “Keep Your Mac Awake”, and the title still ranks first. The names of the Terminal commands of the guide are words too, like “sips”, as a visitor who knows the command searches for it, and so are the keyboard shortcuts of the short answer (`@QuickAnswer`), like Shift+Command+5, but not the ones of the steps, as a guide can name Command+Space only on the way to Spotlight.
			let guideEntries = content.guides.map { resolved -> Entry in
				let guide = resolved.guide
				let appTitles = resolved.apps.map(\.title)
				let document = guide.file.parsedBody
				let frontmatter = guide.frontmatter

				var shortcuts = document.blockDirectives
					.filter { $0.siteName == .quickAnswer }
					.flatMap { $0.descendants(of: Markdown.Text.self) }
					.flatMap { $0.string.matches(of: Substring.keyboardShortcut) }
					.map { String($0.1) }

				var commandNames = document
					.descendants(of: Markdown.CodeBlock.self)
					.flatMap { codeBlock in
						// The fence uses the same language and file name syntax as the rendered block.
						let language = codeBlock.fenceInfo.language.flatMap(CodeBlock.Language.init(rawValue:))
						return CodeBlock(source: codeBlock.code, language: language).commandNames
					}

				// The shortcut or command above the answer need not appear again in the body.
				if let shortcut = frontmatter.shortcut {
					shortcuts.append(shortcut)
				}

				if let command = frontmatter.command {
					commandNames += CodeBlock(source: command, language: .console).commandNames
				}

				return Entry(
					title: guide.task,
					detail: "\(appTitles.formattedList(.and)) · \(guide.description)",
					url: .path(guide.path),
					icon: resolved.app.iconPath,
					keywords: appTitles + [guide.description] + commandNames,
					shortcuts: shortcuts.uniqued(by: \.self),
					text: document.searchText
				)
			}

			// The sections of the older versions, one for each macOS version, like “Older Versions for macOS 15”, as the error of the App Store names the version, like “requires macOS 26”, and a visitor searches for it. Only the numbers, not the names of the versions, like “Sequoia”.
			let olderVersionEntries = content.macOSVersionsWithOlderDownloads.map { version in
				Entry(
					title: "Older Versions for \(version.title)",
					detail: "The older versions of my apps for this macOS version",
					url: .path(.olderVersions, fragment: version.olderDownloadsSectionID)
				)
			}

			// The sections of the app pages, like “URL scheme” and “Scripting”, and the shortcuts that they share, like “Presentation Mode” of Supercharge, which are deep in long pages. A shortcut opens the page of its app, as its card has no ID.
			let sectionEntries = apps.flatMap { app in
				app.searchSections.map { heading in
					Entry(
						title: heading.text,
						source: app.title,
						detail: nil,
						url: .path(app.path, fragment: heading.id),
						icon: app.iconPath,
						keywords: [app.title]
					)
				}
			}

			// A visitor can open the whole FAQ, like “velja faq”, as well as its individual questions.
			let faqEntries = apps.compactMap { app in
				app.faqDestination.map { destination in
					Entry(
						title: "\(app.title) FAQ",
						detail: App.Section.faq.title,
						url: destination,
						icon: app.iconPath,
						keywords: [App.Section.faq.title]
					)
				}
			}

			// The shortcuts of a page are in no order, so they are sorted by name, and a shortcut that several pages share is there once, with the first app.
			let shortcutEntries = apps
				.flatMap { app in
					app.shortcuts
						.sorted(using: KeyPathComparator(\Shortcut.name))
						.map { shortcut in
							(
								id: shortcut.id,
								entry: Entry(
									title: shortcut.name,
									detail: "\(app.title) · Shortcut",
									url: .path(app.path),
									icon: shortcut.iconPath,
									keywords: [app.title]
								)
							)
						}
				}
				.uniqued { $0.id }
				.map(\.entry)

			func questionEntry(_ question: SectionPreview, sourceTitle: String, keywords: [String] = []) -> Entry {
				Entry(
					title: question.heading.text,
					source: sourceTitle,
					detail: question.snippet,
					url: question.destination,
					keywords: keywords + (question.heading[FAQDirectives.Keywords.self] ?? []),
					text: question.searchText
				)
			}

			// A question that many apps have with the same answer, like the ones that the build adds and the shared questions, is there once, with the first app that has it, so it does not fill the results. A question with the own answer of an app, like “Can you localize the app?”, is there for each app. The detail has the start of the answer (the text of a link preview), so the visitor sees if it is the right question. Its words count less than the words of the question.
			let appQuestionEntries = apps.flatMap { app in
				app.faqQuestionPreviews().map { question in
					(
						answer: app.faqAnswerMarkdown(of: question.heading),
						entry: questionEntry(question, sourceTitle: app.title, keywords: [app.title])
					)
				}
			}
			.uniqued { [$0.entry.title, $0.answer ?? ""] }
			.map(\.entry)

			let generalQuestionEntries = content.page(.faq)?.faqQuestionPreviews().map { question in
				questionEntry(question, sourceTitle: "General FAQ")
			} ?? []

			// The tips with a custom ID, which the feedback form also suggests (``App/tipHeadings``), like “Batch transcribe” of Aiko.
			let tipEntries = apps.flatMap { app in
				app.tipPreviews.map { tip in
					Entry(
						title: tip.heading.text,
						source: app.title,
						detail: nil,
						url: tip.destination,
						icon: app.iconPath,
						keywords: [app.title] + (tip.heading[FAQDirectives.Keywords.self] ?? []),
						text: tip.searchText
					)
				}
			}

			let postEntries = content.listedPostsWithPages.map { post in
				Entry(
					title: post.title,
					detail: post.frontmatter.description,
					url: .path(post.path),
					keywords: post.frontmatter.description.map { [$0] } ?? []
				)
			}

			// The projects of the open-source page, like Chalk and Ky, with the repo as the link. Not the apps on GitHub, which are already apps. A developer searches for the kind and the language too, like “swift keyboard shortcuts package”.
			let openSourceEntries = OpenSourceProject.Group.allCases
				.filter { $0 != .apps }
				.flatMap(content.openSourceProjects.projects(of:))
				.map { project in
					Entry(
						title: project.name,
						detail: project.summary.hasSuffix(".") ? String(project.summary.dropLast()) : project.summary,
						url: .url(project.repository.url),
						keywords: [project.summary, "package library module", project.language?.rawValue].compactMap(\.self)
					)
				}

			self.groups = Self.removingCommonTextWords(from: [
				Group(kind: .apps, entries: appEntries),
				Group(kind: .pages, entries: pageEntries + releaseNotesEntries),
				Group(kind: .guides, entries: guideEntries),
				Group(kind: .sections, entries: sectionEntries + faqEntries + shortcutEntries + olderVersionEntries),
				Group(kind: .questions, entries: appQuestionEntries + generalQuestionEntries),
				Group(kind: .tips, entries: tipEntries),
				Group(kind: .posts, entries: postEntries),
				Group(kind: .openSource, entries: openSourceEntries),
			])
		}

		/**
		The groups without the words of the texts (``Entry/textWords``) that more than 40 entries have, like “settings” and “click”, as they find too much to help, and are more than half of the words, and each visitor who searches loads the index.
		*/
		private static func removingCommonTextWords(from groups: [Group]) -> [Group] {
			let counts = groups.flatMap(\.entries).flatMap { $0.textWords ?? [] }.frequencies

			return groups.map { group in
				Group(
					kind: group.kind,
					entries: group.entries.map { entry in
						var entry = entry
						entry.textWords = entry.textWords?.filter { counts[$0, default: 0] <= 40 }.nilIfEmpty
						return entry
					}
				)
			}
		}
	}

	/**
	The index as the JSON file at ``indexPath``.
	*/
	static func index(for site: Site) -> Data {
		Data(JSONEncoder.pageJSON(Index(site: site)).utf8)
	}
}

extension App {
	/**
	The sections of the page that the search finds (``SiteSearch/Index``): the level 2 and 3 headings that the file writes, like “Scripting” and “URL scheme”, without the FAQ section and the “Tips” section, whose questions and tips are in groups of their own.
	*/
	fileprivate var searchSections: [SiteKit.Heading] {
		var sections = [SiteKit.Heading]()
		var isInFAQOrTips = false

		for heading in markdown.headings {
			if heading.level <= .h2 {
				isInFAQOrTips = [App.Section.faq, .tips].contains { $0.isHeading(level: heading.level, id: heading.id) }
			}

			if
				heading.line != nil,
				!isInFAQOrTips,
				heading.level == .h2 || heading.level == .h3
			{
				sections.append(heading)
			}
		}

		return sections
	}
}
