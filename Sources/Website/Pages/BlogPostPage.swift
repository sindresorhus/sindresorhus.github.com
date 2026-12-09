import Elementary
import Foundation
import SiteKit

struct BlogPostPage: Page {
	let post: BlogPost
	let content: SiteContent

	var path: RoutePath {
		post.path
	}

	/**
	An unlisted post is left out, as it is not indexed, like it is left out of the blog and the feeds. The date is the one of the page and of the structured data, as Google ignores the dates of a sitemap that do not match the pages.
	*/
	var sitemapEntry: SitemapEntry {
		SitemapEntry(lastModified: post.publicationDate)
	}

	var socialImage: SocialImage {
		.card(OpenGraphCard(post: post, project: content.project))
	}

	var metadata: PageMetadata {
		PageMetadata(
			article: post,
			title: post.title,
			description: post.description,
			// The page shows only the month that the post was published, and an update is in the text of the post, like the “Update, October 2026” alerts. The sitemap has the same day (``sitemapEntry``). Not the last commit of the file, which is often only a small fix of the text or the frontmatter.
			modifiedOn: post.publicationDate,
			tags: post.tags,
			// Search engines do not index an unlisted post, like it is not in the sitemap.
			isIndexed: post.isListed
		)
	}

	var body: some HTML {
		section {
			article {
				div {
					p {
						PublicationInfo(post: post)
					}
					.style(Styles.meta)

					PageHeader(title: post.title, intro: post.description)

					hr()
						.style(Styles.rule)
				}
				.style(Styles.header)

				Prose(markdown: post.markdown.content, variant: .article)
					.style {
						$0.margin(.top, .rootEm(2))
					}
			}

			if !morePosts.isEmpty {
				MorePosts(title: "More Posts", posts: morePosts)
					.style {
						$0
							.contentColumn(.prose)
							.margin(.top, .rootEm(4))
					}
			}
		}
		.style(Styles.root)

		JSONScript(schema: structuredData)
	}

	/**
	The two other posts with the most shared tags, newest first, for readers who reach the end.
	*/
	private var morePosts: [BlogPost] {
		let tags = Set(post.tags)

		return content.listedPosts
			.filter { $0.slug != post.slug }
			.map { (post: $0, sharedTags: tags.intersection($0.tags).count) }
			.sorted(using: [
				KeyPathComparator(\.sharedTags, order: .reverse),
				KeyPathComparator(\.post.frontmatter.publicationDate, order: .reverse)
			])
			.prefix(2)
			.map(\.post)
	}

	private var structuredData: Schema.Article {
		Schema.Article(
			document: post,
			type: .blogPosting,
			title: post.title,
			description: post.description,
			dateModified: post.publicationDate,
			images: [socialImageURL],
			keywords: post.tags.map(\.rawValue).nilIfEmpty
		)
	}
}

extension BlogPostPage {
	enum Styles: String, StyleSet {
		case root
		case header
		case meta
		case rule

		var style: Style {
			switch self {
			case .root:
				Style().pagePadding()
			case .header:
				// Lines up with the text of the post. From small tablets, the description is one step larger than the text of the post, like the same description on the blog (``ArticleRow``), so it reads as the deck of the post, not as its first paragraph.
				Style()
					.contentColumn(.prose)
					.nested(PageHeaderStyles.intro.selector) {
						$0.from(.smallTablet) {
							$0.font(.extraLarge)
						}
					}
			case .meta:
				// The same text as the other dates and numbers of the site, like on the blog index.
				Style()
					.margin(.bottom, .rootEm(0.5))
					.secondaryText()
			case .rule:
				Style()
					.margin(top: .rootEm(2), horizontal: .zero, bottom: .zero)
					.border(.top, .separator, style: .dashed)
			}
		}
	}
}
