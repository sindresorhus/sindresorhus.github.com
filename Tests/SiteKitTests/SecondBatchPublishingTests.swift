import Foundation
import Testing
@testable import SiteKit

struct SecondBatchPublishingTests {
	@Test
	func `named anchors are fragment targets but do not supply referenced IDs`() async {
		let html = #"""
		<a href="#release-notes">Old bookmark</a>
		<a href="#inside-template">Unavailable bookmark</a>
		<a href="#not-an-anchor">Unavailable target</a>
		<a href="#release%20guide">URL with a literal escaped target</a>
		<a href="#caf%C3%A9">URL with a decoded target</a>
		<button aria-labelledby="release-notes">Needs an ID</button>
		<a name="release-notes"></a>
		<a id="shared" name="shared"></a>
		<h2 id="release%20guide">Release guide</h2>
		<h2 id="café">Café</h2>
		<a href="#shared">Shared target</a>
		<div name="not-an-anchor"></div>
		<template><a name="inside-template"></a></template>
		"""#
		let routes = [Route.page(.root) { html }]
		let published = PublishedSite(routeFiles: ["index.html": Data(html.utf8)], publicFiles: [])
		let validator = LinkValidator(site: SiteOrigin(#URL("https://example.com")))
		let problems = await validator.brokenLinks(in: routes, published: published)

		#expect(problems.map(\.link) == ["#inside-template", "#not-an-anchor", #"aria-labelledby="release-notes""#])
	}

	@Test
	func `the link checker ignores surrounding URL whitespace as browsers do`() async {
		let html = """
		<a href="  /target#point \t">Working fragment</a>
		<a href="  /tar\ng\ret#point\t ">Working multiline link</a>
		<a href="  https://elsewhere.example/missing  ">External</a>
		<a href="  /missing  ">Broken link</a>
		<a href="/%C2%A0target">A nonbreaking space is part of the path</a>
		"""
		let routes = [
			Route.page(.root) { html },
			Route.page(#path("/target")) { "<h1 id=\"point\">Target</h1>" },
		]
		let published = PublishedSite(routeFiles: [
			"index.html": Data(html.utf8),
			"target.html": Data("<h1 id=\"point\">Target</h1>".utf8),
		], publicFiles: [])

		let validator = LinkValidator(site: SiteOrigin(#URL("https://example.com")))
		let problems = await validator.brokenLinks(in: routes, published: published)
		#expect(Set(problems.map(\.link)) == ["  /missing  ", "/%C2%A0target"])
		#expect(await validator.unlinkedPages(in: routes, published: published) == [.root])
	}
}
