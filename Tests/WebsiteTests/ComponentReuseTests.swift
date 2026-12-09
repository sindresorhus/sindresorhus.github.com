import Elementary
import Foundation
import Testing
@testable import SiteKit
@testable import Website

struct ComponentReuseTests {
	@Test
	func `scrolling chips put page links in keyboard order at each breakpoint`() throws {
		let resources = PageResources()
		let html = try resources.collect {
			ChipNavigation(
				label: "Topics",
				links: [LabeledLink("Menu Bar", destination: .fragment("menu-bar"))],
				lastChip: .pageLinks([.init(link: LabeledLink("Random Guide", destination: .path(.randomGuide)))]),
				scrollsOnPhones: true
			).render()
		}
		let pageLinks = html.ranges(of: #"href="/guides/random""#)
		let topic = try #require(html.range(of: ##"href="#menu-bar""##))
		#expect(pageLinks.count == 2)
		#expect(pageLinks.first.map { $0.lowerBound < topic.lowerBound } == true)
		#expect(pageLinks.last.map { $0.lowerBound > topic.lowerBound } == true)

		let css = Stylesheet {
			Layer(.components) {
				resources.styleNodes
			}

			Layer(.elements) {
				resources.elementStyleNodes
			}
		}.css
		let linkClasses = html.matches(of: /href="\/guides\/random" class="[^"]+ (chip-navigation-[a-z0-9]+)"/).map { $0.1 }
		let phoneLinkClass = try #require(linkClasses.first)
		let desktopLinkClass = try #require(linkClasses.last)
		#expect(css.contains(".\(phoneLinkClass) {\n\t\t@media (width >= 40rem) {\n\t\t\tdisplay: none;"))
		#expect(css.contains(".\(desktopLinkClass) {\n\t\t@media (width < 40rem) {\n\t\t\tdisplay: none;"))
		#expect(!css.contains("order: -1;"))
	}

	@Test
	func `wrapping chips render each page link once after the section links`() {
		let html = ChipNavigation(
			label: "Topics",
			links: [LabeledLink("Menu Bar", destination: .fragment("menu-bar"))],
			lastChip: .pageLinks([.init(link: LabeledLink("Random Guide", destination: .path(.randomGuide)))])
		).render()

		let links = html.ranges(of: #"href="/guides/random""#)
		let topic = html.range(of: ##"href="#menu-bar""##)
		#expect(links.count == 1)
		#expect(links.first.flatMap { link in topic.map { $0.lowerBound < link.lowerBound } } == true)
	}

	@Test
	func `form fields own their base control style while preserving custom control styling`() throws {
		let resources = PageResources()
		let html = try resources.collect {
			FormField(label: "Message", controlID: ElementID("message"), hint: "A hint") {
				textarea(.name("message")) {}
					.style { $0.frame(minHeight: .rootEm(8)) }
			}
			.render()
		}
		let css = Stylesheet {
			resources.styleNodes
			resources.elementStyleNodes
		}.css
		#expect(html.contains("form-field-control"))
		#expect(html.contains(#"id="message" aria-describedby="message-hint""#))
		#expect(css.contains(".form-field-control {"))
		#expect(css.contains("min-height: 8rem;"))
	}

	@Test
	func `grouped menu links retain encoded destinations and escaped labels`() {
		let link = LabeledLink("Read & Go", destination: .path(.apps, query: [URLQueryItem(name: "source", value: "a&b")], fragment: "faq"))
		let html = OverflowMenu(label: "Pages", groups: [LinkGroup(title: "More", links: [link])], variant: .chip).render()
		#expect(html.contains(#"<optgroup label="More"><option value="/apps?source=a%26b#faq">Read &amp; Go</option></optgroup>"#))
		#expect(!html.contains("data-menu-popover"))
	}

	@Test
	func `overflow menus show focus on the visible container of the select`() {
		let css = Stylesheet {
			Rule(OverflowMenu.Styles.container.selector, OverflowMenu.Styles.container.style)
		}.css
		#expect(css.contains("&:has(:focus-visible) {\n\t\tbackground-color: var(--card-hover);"))
	}

	@Test
	func `plain facts and rich content remain separate escaped items`() {
		let html = FactLine(facts: ["A & B", "<C>"]) {
			a(.href(RoutePath.apps)) {
				"More"
			}
		}
		.render()
		#expect(html == #"<span class="fact-line"><span>A &amp; B</span><span>&lt;C&gt;</span><a href="/apps">More</a></span>"#)
		#expect(FactLine(facts: ["Only"]) {}.render() == #"<span class="fact-line"><span>Only</span></span>"#)
	}

	@Test
	func `semantic color composition preserves ordinary contrast and page metadata colors`() {
		let css = Stylesheet { Rule(":root", SemanticColor.customProperties) }.css
		#expect(css.contains("--primary-text: light-dark(var(--gray-900), #fff);"))
		#expect(css.contains("--secondary-text: light-dark(var(--gray-500), var(--gray-400));"))
		#expect(css.contains("--secondary-text: light-dark(var(--gray-700), var(--gray-300));"))
		#expect(css.contains("--page-background: light-dark(#fff, #07090e);"))
		#expect(SemanticColor.pageBackgroundColors.light.resolved.description == "#fff")
		#expect(SemanticColor.pageBackgroundColors.dark.resolved.description == "#07090e")
	}

	@Test
	func `typography metadata preserves semantic roles inherited traits and explicit overrides`() {
		let headline = Style().textStyle(.headline)
		#expect(headline.declarations.map(\.value.description) == ["1.1875rem", "1.3", "600", "-.01em"])
		#expect(Style().textStyle(.body).declarations.map(\.property) == [.fontSize, .lineHeight])
		#expect(Style().textStyle(.caption, weight: .bold).declarations.map(\.value.description) == [".875rem", "1.5", "700"])
		#expect(Style().font(.extraLarge3).declarations.map(\.value.description) == ["1.875rem", "1.2"])
		#expect(Style().font(.extraLarge9).declarations.map(\.value.description) == ["8rem", "1"])
	}

	@Test
	func `hover fills retain the same background and optional text color for pointer, keyboard, and press`() {
		let plain = Stylesheet { Rule(".plain", Style().hoverFill(.white)) }.css
		let colored = Stylesheet { Rule(".colored", Style().hoverFill(.white, color: .black)) }.css
		#expect(plain.contains("transition: background-color .15s;"))
		#expect(!plain.contains("color: #000;"))
		#expect(colored.contains("transition: background-color .15s, color .15s;"))
		#expect(colored.ranges(of: "background-color: #fff;").count == 3)
		#expect(colored.ranges(of: "color: #000;").count == 3)
		#expect(colored.contains("&:focus-visible"))
		#expect(colored.contains("&:hover"))
		#expect(colored.contains("&:active"))
	}
}
