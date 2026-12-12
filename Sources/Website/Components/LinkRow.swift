import Elementary
import SiteKit

/**
A list item with a link and a description on its own line below it, like “Dato” and “Menu bar calendar”, so a row that wraps does not mix the link and the description on one line.
*/
struct LinkRow: HTML {
	let link: LabeledLink

	var body: some HTML<HTMLTag.li> {
		li {
			a(.href(link.destination)) {
				link.title
			}

			if let description = link.description {
				span {
					description
				}
				.style(Styles.description)
			}
		}
	}

	enum Styles: String, StyleSet {
		case description

		var style: Style {
			switch self {
			case .description:
				// Smaller, like the descriptions of the rows of the App Timeline, and balanced like them, so a last word, like “Mac”, is not alone on the second line.
				Style()
					.display(.block)
					.secondaryText()
					.textWrap(.balance)
			}
		}
	}
}

extension Style {
	/**
	A list of link rows (``LinkRow``) in prose: without bullets, as each row is already a name with a line below it, so the rows start at the edge of the text around them, with the space between the items of a list.
	*/
	func linkRowList() -> Self {
		plainList()
			.children("li") {
				$0.margin(vertical: .length(ProseStyles.listItemSpacing), horizontal: .zero)
			}
	}
}

extension LinkRow {
	/**
	The app with its subtitle.
	*/
	init(app: App) {
		self.init(link: LabeledLink(app.title, destination: app.url, description: app.displaySubtitle))
	}
}
