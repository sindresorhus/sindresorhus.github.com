import Elementary
import SiteKit

/**
A quiet list of blog posts at the end of a page, below a line, with a link to all the posts, like the “More Posts” below a post, and the posts about open source at the end of the open source page. The page sets its width and the space above it.

```swift
MorePosts(title: "More Posts", posts: posts)
```
*/
struct MorePosts: HTML {
	let title: String
	let posts: [BlogPost]

	private static let titleID = ElementID("more-posts")

	var body: some HTML<HTMLTag.aside> {
		aside(.ariaLabelledBy(Self.titleID)) {
			// The title and the link to all posts share a row, lined up with the posts.
			div {
				h2(.id(Self.titleID)) {
					title
				}
				.style(Styles.title)

				a(.href(.blog)) {
					"All Posts"
				}
				.style(Styles.allPosts)
			}
			.style(Styles.header)

			ul {
				for post in posts {
					li {
						ArticleRow(.post(post), headingLevel: .h3)
					}
				}
			}
			// The same space between the posts as on the blog page.
			.style {
				$0
					.vstack(spacing: .rootEm(2.5))
					.from(.tablet) {
						$0.gap(.rootEm(4))
					}
			}
		}
		.style(Styles.root)
	}

	enum Styles: String, StyleSet {
		case root
		case header
		case title
		case allPosts

		var style: Style {
			switch self {
			case .root:
				// A little faded, so it does not draw attention from the page.
				Style()
					.opacity(0.8)
					// The rule after the page is as wide as the text, inside the space of the page at the sides, with the same space above and below it.
					.before {
						$0
							.content("")
							.display(.block)
							.border(.top, .separator)
							.margin(.bottom, .rootEm(4))
					}
			case .header:
				Style()
					.hstack(alignment: .baseline, justification: .spaceBetween, spacing: .rootEm(1))
					.margin(.bottom, .rootEm(2.5))
			case .title:
				Style()
					.textStyle(.lead, weight: .semibold)
					.color(.secondaryText)
			case .allPosts:
				// The arrow is only on the screen, so the name of the link is its text. The size of the text, like “All Guides” at the end of a guide.
				Style()
					.moreLink()
					.trailingArrow()
			}
		}
	}
}
