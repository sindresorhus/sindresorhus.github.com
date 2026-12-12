import Elementary
import SiteKit

/**
A small dialog with the keyboard shortcuts of the site, which opens when the visitor presses `?`, like on GitHub. `site.js` listens for the key, not while the focus is in a field or another dialog is open. Nothing else opens it, so a visitor without a keyboard never sees it.
*/
struct SiteShortcuts: HTML {
	var body: some HTML {
		div {
			p(.id(Self.titleID)) {
				"Keyboard Shortcuts"
			}
			.style(AppHero.Styles.dialogTitle)

			dl {
				dt {
					// `site.js` shows the one with Control on a computer that is not a Mac.
					span(.id(IDs.commandShortcut)) {
						MarkdownTheme.site.keyboardShortcut("Command+K")
					}

					span(.id(IDs.controlShortcut), .hidden) {
						MarkdownTheme.site.keyboardShortcut("Control+K")
					}

					" or "
					MarkdownTheme.site.keyboardShortcut("/")
				}
				dd {
					"Search the site"
				}

				dt {
					MarkdownTheme.site.keyboardShortcut("▲")
					" "
					MarkdownTheme.site.keyboardShortcut("▼")
				}
				dd {
					"Choose a result"
				}

				dt {
					MarkdownTheme.site.keyboardShortcut("Return")
				}
				dd {
					"Open the result"
				}

				dt {
					MarkdownTheme.site.keyboardShortcut("Esc")
				}
				dd {
					"Close a dialog"
				}

				dt {
					MarkdownTheme.site.keyboardShortcut("?")
				}
				dd {
					"Show these shortcuts"
				}
			}
			.style(Styles.list)

			// The Konami code (``UnicornEasterEgg``).
			p {
				"There is one more. It is a classic."
			}
			.style(Styles.hint)
		}
		.dialogPopover(id: IDs.dialog.id, labelledBy: Self.titleID)
		.hiddenFromSearchSnippets()
		.style(Styles.dialog)
	}

	private static let titleID = ElementID("site-shortcuts-title")

	/**
	The IDs that `site.js` finds the elements by.
	*/
	enum IDs: String, ScriptIDSet {
		case dialog = "site-shortcuts"
		case commandShortcut = "site-shortcuts-command"
		case controlShortcut = "site-shortcuts-control"
	}

	enum Styles: String, StyleSet {
		case dialog
		case list
		case hint

		var style: Style {
			switch self {
			case .dialog:
				AppHero.Styles.dialogSurface
					.frame(maxWidth: .length(.viewportWidth(100) - .pageGutter * 2))
					.color(.bodyText)
					.popoverOpen {
						$0.vstack(spacing: .rootEm(1.25))
					}
			case .list:
				// The keys in a column as wide as the widest shortcut, so what they do lines up.
				Style()
					.grid(columns: .auto, .auto)
					.gap(row: .rootEm(0.75), column: .rootEm(1.5))
					.children("dt") {
						$0.textWrap(.nowrap)
					}
					.combined(with: ProseStyles.keyboardKeys)
			case .hint:
				// The unicorn is not for visitors who prefer reduced motion.
				Style()
					.textStyle(.caption)
					.color(.secondaryText)
					.reducedMotion {
						$0.hidden()
					}
			}
		}
	}
}
