import Elementary
import SiteKit

/**
A row of short facts, like “63 apps · 11 years of craft”, with dots between them from small tablets, like a window that fills half of a laptop screen, and one fact on each line on phones. Centered facts, which are short, are two on each line on phones.
*/
struct StatList: HTML {
	let stats: [String]

	/**
	Centers the facts, like below a centered title.
	*/
	var isCentered = false

	var body: some HTML<HTMLTag.p> {
		p {
			for (index, stat) in stats.enumerated() {
				// A space between the facts, for copied text and reader modes. The flex layout does not show it.
				if index > 0 {
					" "
				}

				span {
					stat
				}
				.style(isCentered ? Styles.centeredStat : Styles.stat)
			}
		}
		.style(Styles.root)
		.style(isCentered ? Styles.centered : Styles.leading)
	}

	enum Styles: String, StyleSet {
		case root
		case leading
		case centered
		case stat
		case centeredStat

		var style: Style {
			switch self {
			case .root:
				// The digits keep the widths of the font, as the facts do not change, so a “1” at the start of a line on phones does not leave a space before it.
				Style()
					.vstack(spacing: .rootEm(0.25))
					.secondaryText()
					.from(.smallTablet) {
						// No space between the facts in a row, as the space is around the dots, so the dots are in the middle.
						$0
							.flexDirection(.row)
							.flexWrap()
							.gap(row: .rootEm(0.25), column: .zero)
					}
			case .leading:
				// The dot of a fact is before it, and the dot of a fact that starts a line is outside the list, where its width (1.25 rem, with the space around it) is cut off, so no line starts or ends with a dot when the row wraps, like with the six facts of the open source page on a tablet. An offset, not a margin, as the pages set the margins of the list.
				Style()
					.from(.smallTablet) {
						$0
							.offset(x: .rootEm(-1.25))
							.declaration(raw: .clipPath, CSSValue(raw: "inset(0 0 0 1.25rem)"))
					}
			case .centered:
				// On phones, the first two facts are on the first line, and the others on the next line, like “64 apps · 13 years of craft” above “6M+ users · 10K+ support emails answered”, so the list is two lines, not four. The break is an empty item of the whole width after the second fact (`order`), and a fact that does not fit still goes to a line of its own.
				Style()
					.alignItems(.center)
					.below(.smallTablet) {
						$0
							.flexDirection(.row)
							.flexWrap()
							.justifyContent(.center)
							// The empty line of the break has a row gap above and below it, so together they are the space between the lines of the other lists.
							.gap(row: .rootEm(0.125), column: .zero)
							.after {
								$0
									.content("")
									.frame(width: .percent(100))
									.order(1)
							}
							.children(":nth-child(n + 3)") {
								$0.order(2)
							}
							.children(":not(:nth-child(2), :last-child)") {
								$0.after {
									$0.statSeparator()
								}
							}
					}
					.from(.smallTablet) {
						$0.justifyContent(.center)
					}
			case .stat:
				Style()
					.from(.smallTablet) {
						$0.before {
							$0
								.statSeparator()
								.display(.inlineBlock)
								.margin(.zero)
								.frame(width: .rootEm(1.25))
								.textAlign(.center)
						}
					}
			case .centeredStat:
				// The dot is at the end of the fact before it, like in ``FactLine``, so no line starts with a dot when the row wraps. Limitation: a line of a centered list that wraps ends with a dot.
				Style()
					.from(.smallTablet) {
						$0.notLastChild {
							$0.after {
								$0.statSeparator()
							}
						}
					}
			}
		}
	}
}

extension Style {
	/**
	The dot between two facts of a ``StatList``, in a pseudo-element. Screen readers skip it, as its alternative text is empty. The space between the facts is around it.
	*/
	fileprivate func statSeparator() -> Self {
		content("·", alternativeText: "")
			.margin(vertical: .zero, horizontal: .rootEm(0.5))
			.opacity(0.5)
	}
}

/**
A line of short facts in text, like “May 2023 · 4 min read”, with a dot and an en space at each side between them. Each fact is an element, like a `span` or a `time`, and the line breaks only between the facts. A link that is not the last fact is in a `span`, so the dot after it is not part of the link. The dot is at the end of the fact before it, so no line starts with a dot.

Limitation: the dots and the spaces are drawn by the styles, so copied text has no space between the facts.

```swift
FactLine {
	span {
		"2021"
	}

	span {
		"Translated from German"
	}
}
```
*/
struct FactLine<Content: HTML>: HTML {
	/**
	Plain-text facts before any richer content, each wrapped as one item.
	*/
	var facts = [String]()
	@HTMLBuilder let content: Content

	var body: some HTML<HTMLTag.span> {
		span {
			for fact in facts {
				span {
					fact
				}
			}

			content
		}
		.style(FactLineStyles.root)
	}
}

/**
The styles of ``FactLine``, outside of it, as a generic type cannot have a static style set.
*/
enum FactLineStyles: String, StyleSet {
	case root

	var style: Style {
		switch self {
		case .root:
			// Each fact is a box, so a line only breaks between the facts, or inside a fact that is longer than the line. Screen readers skip the dots, as their alternative text is empty (``Style/factSeparator()``).
			Style()
				.children("*") {
					$0.display(.inlineBlock)
				}
				.children(":not(:last-child)") {
					$0.after {
						$0.factSeparator()
					}
				}
		}
	}
}

extension Style {
	/**
	The dot after a fact, in a pseudo-element, which screen readers skip, as its alternative text is empty. The dot of the font is in the middle of the lowercase letters, but the facts are mostly capitals and digits, like “October 2026 · 7 min read”, so it is a little higher, in their middle. A relative position does not change the line box, so no line moves.
	*/
	func factSeparator() -> Self {
		content("\u{2002}·\u{2002}", alternativeText: "")
			.position(.relative)
			.top(.em(-0.075))
	}

	/**
	Each fact of a ``FactLine`` on its own line, without the dots, for a line of facts that would otherwise wrap after a dot, like on a small screen.
	*/
	func stackedFacts() -> Self {
		children("*") {
			$0.display(.block)
		}
		.children(":not(:last-child)") {
			$0.after {
				$0.hidden()
			}
		}
	}
}
