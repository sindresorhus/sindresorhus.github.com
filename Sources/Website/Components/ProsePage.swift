import Elementary
import SiteKit

/**
A page that is a column of prose, like `/about`, optionally with a title and a link back to the app it is about, or up to the page above it.

```swift
ProsePage(app: app, title: "Privacy Policy") {
	p {
		"No data is collected."
	}
}
```
*/
struct ProsePage<Accessory: HTML>: HTML {
	/**
	Only this component can pair an app heading with its back link.
	*/
	private enum Header {
		case plain(ProsePageTitle)
		case app(App, String)
	}

	private let title: Header?
	private let photo: ImageSource?
	private let backLink: BackLink?

	/**
	The content renders on its own (``SiteKit/AnyHTML``), as it is most of the page.
	*/
	private let content: AnyHTML
	private let accessory: Accessory

	/**
	- Parameter photo: A round photo at the start of the text, like a portrait. With a title, it is level with the title from laptops, so it is not between the title and the text. Limitation: the title does not wrap around it, so a long title would go under it.
	- Parameter backLink: The link above the title, also above the `#` title of a Markdown page, like back to an app.
	- Parameter accessory: Shown next to the back link, like an RSS feed link.
	*/
	init(
		title: ProsePageTitle? = nil,
		photo: ImageSource? = nil,
		backLink: BackLink? = nil,
		@ContentBuilder content: () -> some HTML, @ContentBuilder accessory: () -> Accessory
	) {
		self.title = title.map(Header.plain)
		self.photo = photo
		self.backLink = backLink
		self.content = AnyHTML(content())
		self.accessory = accessory()
	}

	/**
	Creates an app section whose title and optional back link identify the same app.
	*/
	init(
		app: App,
		title: String,
		linksBack: Bool = true,
		@ContentBuilder content: () -> some HTML, @ContentBuilder accessory: () -> Accessory
	) {
		self.title = .app(app, title)
		self.photo = nil
		self.backLink = linksBack ? BackLink(app: app) : nil
		self.content = AnyHTML(content())
		self.accessory = accessory()
	}

	var body: some HTML<HTMLTag.section> {
		section {
			if let backLink {
				BackLinkRow(backLink) {
					accessory
				}
				// Lines up with the text of the prose, like the title.
				.style {
					$0.padding(.horizontal, .pageGutter)
				}
			}

			if let title {
				div {
					switch title {
					case .plain(let title):
						PageHeader(title: title.text, intro: title.intro)
					case .app(let app, let title):
						AppHeader(app: app, title: title)
					}
				}
				.style(ProsePageStyles.header)
			}

			Prose {
				// In the prose, so the text flows around it. It is in view when the page opens, so it is not lazy.
				if let photo {
					img(
						.src(photo),
						.alt(""),
						.width(112),
						.height(112)
					)
						.style(ProsePageStyles.photo)
						.style(ProsePageStyles.photoNextToTitle, when: title != nil)
				}

				content
			}
		}
		.style(ProsePageStyles.root)
	}
}

extension ProsePage where Accessory == EmptyHTML {
	/**
	Creates an app section without accessory content.
	*/
	init(
		app: App,
		title: String,
		linksBack: Bool = true,
		@ContentBuilder content: () -> some HTML
	) {
		self.init(
			app: app,
			title: title,
			linksBack: linksBack,
			content: content
		) {
			EmptyHTML()
		}
	}

	init(
		title: ProsePageTitle? = nil,
		photo: ImageSource? = nil,
		backLink: BackLink? = nil,
		@ContentBuilder content: () -> some HTML
	) {
		self.init(
			title: title,
			photo: photo,
			backLink: backLink,
			content: content
		) {
			EmptyHTML()
		}
	}
}

/**
The title of a ``ProsePage``. A string literal is a plain title.
*/
struct ProsePageTitle: ExpressibleByStringInterpolation {
	let text: String
	let intro: String?

	/**
	A title, like “Older Versions”, with an optional introduction below it. App headings use ProsePage's app initializer instead.
	*/
	static func plain(_ text: String, intro: String? = nil) -> Self {
		Self(text: text, intro: intro)
	}

	init(stringLiteral value: String) {
		self = .plain(value)
	}

	private init(text: String, intro: String?) {
		self.text = text
		self.intro = intro
	}
}

/**
The styles of ``ProsePage``, outside the generic type, so the class names are the same for every content type.
*/
private enum ProsePageStyles: String, StyleSet {
	case root
	case header
	case photo
	case photoNextToTitle

	var style: Style {
		switch self {
		case .root:
			// As wide as the prose, which has the space of the page at its sides, so the header lines up with the text, and the title is where the titles of the other pages are (``Style/pagePadding()``).
			Style()
				.centeredColumn(.prose)
				.pagePadding()
		case .header:
			// Lines up with the text of the prose. The space below is the same as below the `#` title of Markdown pages.
			Style()
				.margin(.bottom, .rootEm(2.5))
				.padding(.horizontal, .pageGutter)
		case .photo:
			// It is in the prose, so it starts without the margins and the shadow of the images of prose.
			Style()
				.plainImage()
				.float(.trailing)
				// Next to the first paragraph, and not taller than it, so the second paragraph starts below it, and its first line is not short.
				.frame(width: .pixels(112))
				.margin(.top, .pixels(4))
				.margin(.leading, .pixels(30))
				.cornerRadius(.circle)
				// A thin, still ring in the colors of the brand, like the photo on the home page, so the two photos look the same. The padding shows the background around the photo.
				.padding(.pixels(3))
				.backgroundImage(.brandRing)
				// Smaller on phones, where the column is narrow, so the text next to it still has room.
				.below(.smallTablet) {
					$0
						.frame(width: .rootEm(4.5))
						.margin(.leading, .rootEm(1))
				}
		case .photoNextToTitle:
			// From laptops, the photo moves up next to the title, like the photo next to the `#` title of a Markdown page, so it is not between the title and the text. It has the text style of the title, so `lh` is the height of the line of the title. The space between the title and the prose is 0.5rem, as the about page, the only page with a title and a photo, pulls its numbers up into the space below the header (``AboutPage``). On narrower screens, the photo stays next to the first paragraph, as it would still be next to the first line of the paragraph and make that line short.
			Style()
				.from(.laptop) {
					$0
						.textStyle(.largeTitle)
						.margin(.top, .length(LengthPercentage.pixels(4) - .lineHeight(1) - .rootEm(0.5)))
				}
		}
	}
}
