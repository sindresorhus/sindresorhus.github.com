import SiteKit

extension ProseStyles {
	/**
	The color of the edge of a key, and of the line at its bottom.
	*/
	private static let keyEdgeColor = Color.lightDark(.gray(300), .white.opacity(0.15))

	/**
	Keys, like ⌘ and K, with a line at the bottom, like a key cap. The fill is see-through, so a key on a card or in a box of tips takes the tint of the box, like inline code. A `<kbd>` with keys in it is a shortcut (``keyboardShortcutStyle``), not a key.
	*/
	static let keyboardKeys = Style()
		.nested("kbd:not(:has(kbd))") {
			$0
				.inherits(.fontFamily)
				.font(size: .em(0.8))
				.background(.white.opacity(0.6), dark: .white.opacity(0.06))
				.color(.bodyText)
				.border(keyEdgeColor)
				.shadow(BoxShadow(y: .pixels(-1), color: keyEdgeColor, isInset: true))
				.cornerRadius(.smallRadius)
				.padding(vertical: .em(0.1), horizontal: .em(0.45))
				// A little above the baseline, so the labels of the keys are on the line of the capital letters of the text, and the key is in the middle of its line, like the `+` between the keys (``keySeparatorStyle``).
				.verticalAlign(.em(0.09))
				// A key with a name of two words, like “Caps Lock”, goes to the next line as a whole, so the key cap is not cut in two.
				.textWrap(.nowrap)
				// A key is never narrower than it is high, so a key with one character, like “.”, is a square, like on a keyboard. The height is the line, the padding, and the border. A key with its padding and border is not higher than the line of the text, so it does not make its line taller, also in a table, which has tighter lines.
				.display(.inlineBlock)
				.lineHeight(1.2)
				.frame(minWidth: .length(.em(1.4) + .pixels(2)))
				.textAlign(.center)
		}

	/**
	A shortcut of more than one key, which stays on one line, so “Shift +” and “Command” are not on two lines. It is one inline block, which goes to the next line as a whole, and only a shortcut that is wider than the column, like on a phone with large text, breaks between its keys, after a `+`. The keys are inline blocks, not flex items, so a copied shortcut stays “Command+C” on one line.

	On phones, a shortcut of four or more keys, like the Hyper key “Control+Option+Shift+Command”, is inline (``longShortcutOnPhones``), as it is often wider than the column, and an inline block that does not fit takes whole lines for itself, so the text before it ends early.
	*/
	static let keyboardShortcutStyle = Style()
		.inherits(.fontFamily)
		.display(.inlineBlock)
		.frame(maxWidth: .percent(100))
		.combined(with: longShortcutOnPhones)
		// The normal line breaking, not the `pretty` wrapping of the paragraph, which can break before a `+`, so a line starts with “+ ⌘ Command”.
		.textWrapStyle(.auto)
		// In a table, a shortcut stays on one line, and makes its column wider, as the table scrolls instead of the page. Also when it is in another element, like with the punctuation after it.
		.inside("td, th") {
			$0
				.display(.inline)
				.textWrap(.nowrap)
		}

	/**
	A key or a shortcut and the punctuation right before and after it, like a parenthesis and a comma, or the rest of a word, like “-click”. A line can break before and after an inline block, even after an opening parenthesis and before a comma, so this element is the inline block instead of the shortcut, and keeps the punctuation next to the first and the last key. A shortcut that wraps between its keys is as wide as the column, so punctuation after its inline block would be at the edge of the column, far from the last key.
	*/
	static let keyboardShortcutWithPunctuationStyle = Style()
		.display(.inlineBlock)
		.frame(maxWidth: .percent(100))
		.textWrap(.nowrap)
		.combined(with: longShortcutOnPhones)
		// It keeps the text on one line, except after a `+` (``keySeparatorStyle``). Chrome lets the style of the shortcut decide whether a line can break after its last key, not the style of this element, so the shortcut must not wrap.
		.children(ProseStyles.keyboardShortcut.selector) {
			$0.display(.inline)
		}

	/**
	On phones, a shortcut of four or more keys is inline, in the line of the text, and it breaks after a `+` where the line ends (``keySeparatorStyle``). A shorter shortcut stays one block.
	*/
	private static let longShortcutOnPhones = Style()
		.below(.smallTablet) {
			$0.hasDescendant("kbd:nth-of-type(4)") {
				$0.display(.inline)
			}
		}

	/**
	A modifier key, like Command, with its glyph before its name, like “⌘ Command”, as the menus of macOS show only the glyphs, and the keys of a Mac keyboard show both. The glyph is only in the style, so a copied shortcut stays “Command+C”, and screen readers only read the name.

	In a table on phones, the key only shows its glyph, like “⌘”, so the column of the actions has more space. A table of shortcuts is a reference, where the glyph is enough, like in the menus of macOS, and the text keeps the names, so a new user still learns them. The name stays in the HTML, but its font size is zero.
	*/
	static func modifierKeyStyle(_ modifier: KeyboardKey.Modifier) -> Style {
		// The glyph of Control, “⌃”, is drawn at the top of its line, like an accent, so in a table on phones, it is lower, in the middle of the key. The other glyphs are drawn in the middle.
		glyphKeyStyle(String(modifier.glyph), lowersGlyphInTable: modifier == .control)
	}

	/**
	A key that is not a modifier, with its glyph before its name, like “↩ Return”, like a modifier key (``modifierKeyStyle(_:)``). In a table on phones, Fn shows only its name, as only the newer keyboards have the globe on the key.
	*/
	static func keyWithGlyphStyle(_ key: KeyboardKey.KeyWithGlyph) -> Style {
		switch key {
		case .function:
			Style()
				.glyph(key.glyph)
				.inTableOnPhones {
					$0.before {
						$0.hidden()
					}
				}
		case .return, .tab, .escape:
			glyphKeyStyle(key.glyph)
		}
	}

	/**
	The Delete key, which the text has as its glyph, with its name after it, like “⌫ Delete”, as the key of a Mac keyboard has the name. Screen readers already read the name of the glyph. In a table on phones, it only shows the glyph, like the modifier keys.
	*/
	static let deleteKeyStyle = Style()
		.after {
			$0
				.content(KeyboardKey.Glyph.delete.spokenName, alternativeText: "")
				.margin(.leading, keyGlyphSpacing)
		}
		.inTableOnPhones {
			$0.after {
				$0.hidden()
			}
		}

	/**
	The space between the glyph and the name of a key.
	*/
	fileprivate static let keyGlyphSpacing = AutoLength.em(0.3)

	/**
	A key with its glyph before its name, which only shows the glyph in a table on phones.
	*/
	private static func glyphKeyStyle(_ glyph: String, lowersGlyphInTable: Bool = false) -> Style {
		Style()
			.glyph(glyph)
			// The padding and the glyph are in `rem`, as `em` is zero here, with the size and the padding of the other keys in the 15 px text of a table (0.8 em), so all the keys of a shortcut have one height. The space at the sides is on the `+` (``keySeparatorStyle``), like for the other keys.
			.inTableOnPhones {
				$0
					.font(size: .zero)
					.padding(vertical: .rootEm(0.075), horizontal: .rootEm(0.3375))
					.frame(minWidth: .length(.rootEm(1.05) + .pixels(2)))
					// The raise of the other keys (``keyboardKeys``), of their 12 px text.
					.verticalAlign(.rootEm(0.0675))
					.before {
						let glyph = $0
							.font(size: .rootEm(0.75))
							.margin(.zero)

						return lowersGlyphInTable ? glyph.position(.relative).top(.em(0.14)) : glyph
					}
			}
	}

	/**
	The `+` between the keys of a shortcut. It can be selected, so a copied shortcut is “Command+C”, not “CommandC”. Screen readers skip it, as they read each key.

	The space between the keys is on the `+`, not on the keys, so a key has no space at its outer sides, and a comma or a period after a key touches it, like it touches a word.
	*/
	static let keySeparatorStyle = Style()
		.font(size: .em(0.6))
		.margin(.horizontal, .em(0.2))
		.fontWeight(.semibold)
		.color(.secondaryText)
		// In the middle of the labels of the keys, which are capitals and glyphs, not in the middle of the lowercase letters of the text (`middle`).
		.verticalAlign(.em(0.15))
		// A shortcut that is wider than the column can wrap after a `+`, also when it is kept on one line with the punctuation after it, but not in a table.
		.textWrap(.wrap)
		.inside("td, th") {
			$0.textWrap(.nowrap)
		}
}

extension Style {
	/**
	The glyph of a key before its name. It is only in the style, so it is not copied, and screen readers skip it.
	*/
	fileprivate func glyph(_ glyph: String) -> Self {
		before {
			$0
				.content(glyph, alternativeText: "")
				.margin(.trailing, ProseStyles.keyGlyphSpacing)
		}
	}

	/**
	Styles for a key in a table on phones. The `table` in the selector makes it as specific as the style of the keys (``ProseStyles/keyboardKeys``), so it wins over that style.
	*/
	fileprivate func inTableOnPhones(_ content: (Self) -> Self) -> Self {
		inside("table td, table th") {
			$0.below(.smallTablet, content)
		}
	}
}

extension KeyboardKey.Modifier {
	/**
	The style that shows the glyph of the modifier before its name (``ProseStyles/modifierKeyStyle(_:)``).
	*/
	var style: ProseStyles {
		switch self {
		case .control:
			.controlKey
		case .option:
			.optionKey
		case .shift:
			.shiftKey
		case .command:
			.commandKey
		}
	}
}

extension KeyboardKey.KeyWithGlyph {
	/**
	The style that shows the glyph of the key before its name (``ProseStyles/keyWithGlyphStyle(_:)``).
	*/
	var style: ProseStyles {
		switch self {
		case .function:
			.functionKey
		case .return:
			.returnKey
		case .tab:
			.tabKey
		case .escape:
			.escapeKey
		}
	}
}
