import Elementary
import protocol Markdown.BlockMarkup
import struct Markdown.InlineCode
import struct Markdown.Paragraph
import struct Markdown.Text
import SiteKit

/**
The arguments of `@PromoCode(code: "LD13WY0")`.
*/
@Frontmatter
struct PromoCodeArguments {
	@PlainText var code: String
}

/**
A promo code for a checkout, like the code for schools on the discounts page: `@PromoCode(code: "LD13WY0")`. A line with the code and a “Copy” chip after it, as a code is only useful in the checkout, and on a phone, selecting a word of inline code is hard. Without JavaScript, or without access to the clipboard, the button is hidden (``CopyButton``). It has no content.
*/
extension PromoCodeArguments: BlockDirectiveDefinition {
	typealias Arguments = Self
	static let name = BlockDirectiveName.promoCode.rawValue
	static let content = MarkdownDocument.Options.BlockDirectiveRenderer.Content.empty

	static func render(arguments: Self, content: HTMLFragment, context: MarkdownDocument.Options.BlockDirectiveRenderer.Context) -> HTMLFragment {
		p {
			"Promo code: "

			Elementary.code {
				arguments.code
			}

			" "

			CopyButton(title: "Copy", text: arguments.code, look: .chip)
		}
		.renderFragment()
	}

	/**
	The code in a sentence, as plain Markdown.
	*/
	static func plainBlocks(arguments: Self, content: [any BlockMarkup]) -> [any BlockMarkup] {
		[Paragraph(Markdown.Text("Promo code: "), InlineCode(arguments.code))]
	}
}
