import Elementary
import Foundation
import SiteKit

/**
All the npm packages, most downloaded first, each as a row with its name, which links to the package on npm, its description, its place among the 1000 most downloaded packages on npm, like “No. 3 on npm”, and its weekly downloads (only the number, below one label above the list), with a field above them that filters the rows by name and description, and stays below the site header while the list scrolls. JavaScript shows the first 20, with a button that says how many more it shows, twice as many each time, and filtering searches the whole list, with the packages whose name has the words first, and marks the words in the names and the descriptions that show. After a reload, the list shows as many rows as before, so the visitor is back at the package they read. The matching rows that the list does not show yet are hidden “until found”, so find in page also finds them. When no package matches, the package with the closest name shows, so a small typo still finds the package, and Enter opens the first package that shows. All the rows are in the HTML, so search engines and visitors without JavaScript see the whole list. Without JavaScript, there is no filter.
*/
struct NPMPackageList: ScriptedElement {
	static let script = ElementScript()

	/**
	The number of packages in the first batch. The script gets it from the `page-size` attribute, and the styles show only this many rows before the script runs.
	*/
	static let pageSize = 20

	var rootAttributes: [HTMLAttribute<ElementTag<Self>>] {
		[.custom(name: "page-size", value: String(Self.pageSize))]
	}

	/**
	The packages, in the order of the list.
	*/
	let packages: [NPMStatistics.Package]

	/**
	The places of the most downloaded packages on npm, by name (``NPMStatistics/mostDownloadedRanks``).
	*/
	let ranks: [String: Int]

	var content: some HTML {
		// The field stays below the site header while the list scrolls, so a visitor far down the list can change the words without scrolling back.
		div {
			FilterField("Filter packages", attribute: .part(Parts.filter))
		}
		.style {
			$0
				.stickyFilterField()
				.hiddenWithoutScripting()
				// The list then shows all the packages, like without JavaScript.
				.when(ancestorHas: ScriptLoadFailure.Hooks.failed) {
					$0.hidden()
				}
		}

		// The script says how many packages match the filter, or that none does. Between the field and the list, where the eyes are while typing. A polite live region that is always on the page, so screen readers announce the text without interrupting the typing.
		p(.part(Parts.status), .role(.status)) {}
			.style {
				$0
					.margin(top: .zero, horizontal: .zero, bottom: .rootEm(0.5))
					.color(.secondaryText)
			}

		// When no package of the list matches, the script shows a search of all my packages on npm with the words of the filter, as the list only has the packages with a repository, and a visitor may know a package by another name. The script keeps the maintainer of this link and adds the words.
		a(.part(Parts.npmSearch), .href(.url(#URL("https://www.npmjs.com/search?q=maintainer%3Asindresorhus"))), .hidden) {
			"Search all my packages on npm"
		}
		.style {
			$0.textLink()
		}

		// The unit of the numbers of the rows, once, above their column, so the rows only have the numbers. Screen readers say the whole label on each row instead.
		p {
			"Downloads a week"
		}
		.accessibilityHidden()
		.style {
			$0
				.margin(top: .zero, horizontal: .zero, bottom: .rootEm(0.25))
				.secondaryText()
				.textAlign(.trailing)
				// Not above a list that shows no row, like when no package matches the filter.
				.nested("&:not(:has(+ \(Styles.list.selector) > :not([hidden])))") {
					$0.hidden()
				}
		}

		// Keep the list semantics in Safari, as the styles remove its bullets.
		ul(.role(.list), .part(Parts.list)) {
			for package in packages {
				li(.part(Parts.row)) {
					// The name and the description are the text that the filter reads.
					div(.part(Parts.text)) {
						a(.part(Parts.link), .href(.url(package.url)), .notTranslated) {
							package.name
						}
						.style(Styles.name)

						if let description = package.description {
							span {
								description
							}
							.style(Styles.description)
						}
					}
					// Its name and its description are parts of the grid of the row.
					.style {
						$0.display(.contents)
					}

					// Not a part of the text that the filter reads, as “npm” would then match each of these packages.
					if let rank = ranks[package.name] {
						span {
							Badge(NPMStatistics.rankLabel(rank))
						}
						.style(Styles.rank)
					}

					// Only the number, like “950M+”, as the label above the list says what it counts.
					if
						let downloads = package.weeklyDownloads,
						let label = package.weeklyDownloadsLabel
					{
						span {
							span {
								downloads.approximateCount
							}
							.accessibilityHidden()

							VisuallyHidden(label)
						}
						.style(Styles.downloads)
					}
				}
				.style(Styles.row)
			}
		}
		.style(Styles.list)

		button(.part(Parts.showMore), .type(.button), .hidden) {
			"Show More"
		}
		.buttonStyle(.secondary)
		.style {
			$0.margin(.top, .rootEm(1))
		}
	}

	enum Parts: String, ElementPartSet {
		case filter
		case list
		case row
		case text
		case link
		case status
		case npmSearch
		case showMore
	}

	enum Styles: String, ElementStyleSet {
		case root
		case list
		case row
		case name
		case description
		case rank
		case downloads

		var style: Style {
			switch self {
			case .root:
				// The width of prose, like the introduction of the page, so the eye does not travel far from the name to the downloads on wide screens.
				Style()
					.display(.block)
					.frame(maxWidth: .length(Style.ColumnWidth.prose.maximum))
			case .list:
				// Not `plainList()`, which makes the rows blocks.
				Style()
					.margin(.zero)
					.padding(.zero)
					// Between the shown rows, so the first shown row has no line above it when the filter hides the rows before it.
					.children(":not([hidden]) ~ :not([hidden])") {
						$0.border(.top, .separator)
					}
					// A row that is hidden until find in page finds it keeps its box, but not its content, so without its padding it takes no space.
					.children(.attribute("hidden", value: "until-found")) {
						$0.padding(.zero)
					}
			case .row:
				// The downloads are at the end of the line of the name. On phones, the description is below them at the full width, and from small tablets, next to them, so the numbers are a column of their own. The column between them has the place on npm (``rank``), and is empty for most packages. The link of the name covers the row.
				Style()
					.position(.relative)
					.grid(columns: .flexible(), .auto, .auto)
					.alignItems(.baseline)
					.gap(row: .rootEm(0.25), column: .rootEm(0.75))
					.padding(.vertical, .rootEm(0.75))
					// Before the script runs, only the first batch shows, like after it, so the page does not start with all the rows and then jump when the script hides them. The script defines the element, so the element is not defined until then. Without JavaScript, all the rows show, and also when the page marks that the script did not load (`ScriptLoadFailure`).
					.media(!MediaCondition.scriptingDisabled) {
						$0.nested(":root:not(\(ScriptLoadFailure.Hooks.failed.selector())) \(Self.root.selector):not(:defined) &:nth-child(n + \(raw: String(NPMPackageList.pageSize + 1)))") {
							$0.hidden()
						}
					}
			case .name:
				// Long names, like `@sindresorhus/is`, break anywhere, so they fit a phone. The link covers the row, so the whole row is the link, like the rows of the projects above the list, but its name is only the name of the package.
				Style()
					.rowLink()
					.overflowWrap(.anywhere)
					.filterMatchHighlight()
					.after {
						$0
							.content("")
							.position(.absolute)
							.inset(.zero)
					}
			case .description:
				// A long list without spaces, like the one of `into-stream` (“string/promise/array/…”), breaks anywhere too.
				Style()
					.gridRowSpan(1, from: 2)
					.gridColumnSpan(2, from: 1)
					.below(.smallTablet) {
						$0.gridColumnSpanAll()
					}
					.secondaryText(.body)
					.overflowWrap(.anywhere)
					.filterMatchHighlight()
			case .rank:
				// On phones, a row of its own below the description, as a long name needs the width.
				Style()
					.textWrap(.nowrap)
					.below(.smallTablet) {
						$0
							.gridRowSpan(1, from: 3)
							.gridColumnSpanAll()
					}
			case .downloads:
				// Each row is a grid of its own, so the column has the same width for a short number, like “1B+”, and a long one, like “780M+”, and the places on npm before it end at one edge.
				Style()
					.gridColumnSpan(1, from: 3)
					.frame(minWidth: .rootEm(3))
					.textAlign(.trailing)
					.secondaryText()
					.monospacedDigit()
			}
		}
	}
}

extension Style {
	/**
	Marks the words of the filter in the text, which the script of ``NPMPackageList`` finds (`npm-filter-match`), in the color of the selection.
	*/
	fileprivate func filterMatchHighlight() -> Self {
		highlight("npm-filter-match") {
			$0.background(.selectionFill)
		}
	}
}
