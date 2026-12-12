import Elementary
import Foundation
import SiteKit

/**
A page that shows a document of `content/pages`, with its path, its title and description, and its day in the sitemap.
*/
protocol DocumentPage: Page {
	var page: MarkdownPage { get }
}

extension DocumentPage {
	var path: RoutePath {
		page.path
	}

	var metadata: PageMetadata {
		page.metadata
	}

	var sitemapEntry: SitemapEntry {
		page.sitemapEntry
	}

	/**
	The titles of its sections, like “Black Friday” on the discounts page, and the words of its frontmatter, like “coupon”.
	*/
	var searchKeywords: [String] {
		page.markdown.headings.filter { $0.level == .h2 }.map(\.text) + page.frontmatter.searchKeywords
	}
}

/**
A page written in Markdown, like `/donate`. The about page is ``AboutPage``.
*/
struct MarkdownContentPage: DocumentPage {
	let page: MarkdownPage
	let content: SiteContent

	var socialImage: SocialImage {
		.card(OpenGraphCard(page: self, project: content.project))
	}

	/**
	“Apps” for a page below the apps page, like in ``Page/parents``, and for the tiny apps page, which keeps its path outside `/apps`, as other sites link to it.
	*/
	var parents: [LabeledLink] {
		path == .tinyApps || (path != .apps && path.starts(with: .apps)) ? [.apps] : []
	}

	var body: some HTML {
		// A page below the apps page, like the discounts, has a link up to it, like the category pages.
		ProsePage(photo: page.frontmatter.photo, backLink: parents == [.apps] ? .allApps : nil) {
			page.markdown.content
		}
	}
}
