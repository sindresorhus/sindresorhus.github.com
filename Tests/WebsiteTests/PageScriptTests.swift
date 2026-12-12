import Elementary
import Foundation
import SiteKit
import Testing
import UniformTypeIdentifiers
import WebKit
@testable import Website

/**
Runs the scripts of the pages in WebKit, the engine of most visitors, as the other tests only read the scripts as text, so a selector that no longer matches, or an error when a script runs, would only show in a browser. The pages are served from the rendered pages and the files of the project, without a build, and requests to other sites are blocked.
*/
@MainActor
struct PageScriptTests {
	@Test(arguments: ["dato", "unknown-app"])
	func `the apps page hides sets only when the filter excludes an app`(slug: String) async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: "/apps?exclude=\(slug)") == [])

		let visible: Bool = try await webView.result(of: """
		return document.querySelector('\(AppsPage.Styles.sets.selector)').checkVisibility();
		""")
		#expect(visible == (slug != "dato"))
	}

	@Test
	func `the random pages use published destinations and fall back to their own lists`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: RoutePath.faq.description) == [])

		let firstApp = try await App(frontmatter: "appStoreID: 1")
		let secondApp = try await App(frontmatter: "appStoreID: 2", slug: "other")
		let archivedApp = try await App(frontmatter: "isArchived: true", slug: "archived")
		let firstGuide = try await Guide(markdown: Guide.testMarkdown(), slug: "first-guide")
		let secondGuide = try await Guide(markdown: Guide.testMarkdown(), slug: "second-guide")
		let firstResolved = try #require(Guide.Resolved(guide: firstGuide, apps: [firstApp]))
		let secondResolved = try #require(Guide.Resolved(guide: secondGuide, apps: [firstApp]))
		let several = SiteContent.test(apps: [firstApp, secondApp, archivedApp], guides: [firstResolved, secondResolved])
		let single = SiteContent.test(apps: [firstApp], guides: [firstResolved])
		let empty = SiteContent.test(apps: [archivedApp])

		func redirect(_ kind: RandomPage.Kind, in content: SiteContent, referrer: String = "") async throws -> String {
			let page = RandomPage(kind: kind, content: content)
			let head = page.head.render()
			let script = try #require(head.scriptTags.first { $0.type == nil && $0.source == nil })

			return try await webView.result(of: #"""
			let destination;
			const document = new DOMParser().parseFromString(head, 'text/html');
			Object.defineProperty(document, 'referrer', {value: referrer});
			const location = {href, origin: new URL(href).origin, replace: value => { destination = value; }};
			const Math = {floor: window.Math.floor, random: () => 0};
			\#(script.body)
			return destination;
			"""#, arguments: ["href": page.path.absoluteURL.absoluteString, "referrer": referrer, "head": head])
		}

		#expect(try await redirect(.app, in: several, referrer: "https://sindresorhus.com/test/privacy-policy") == "/other#another-random-app")
		#expect(try await redirect(.app, in: single, referrer: "https://sindresorhus.com/test") == "/test#another-random-app")
		#expect(try await redirect(.app, in: empty) == "/apps")
		#expect(try await redirect(.guide, in: several, referrer: "https://sindresorhus.com/guides/first-guide?from=test") == "/guides/second-guide")
		#expect(try await redirect(.guide, in: several, referrer: "https://example.com/guides/first-guide") == "/guides/first-guide")
		#expect(try await redirect(.guide, in: single, referrer: "https://sindresorhus.com/guides/first-guide") == "/guides/first-guide")
		#expect(try await redirect(.guide, in: empty) == "/guides")
	}

	@Test(arguments: ["simple-color-palette", "ds-store-inspector"])
	func `app back links fit on a phone with enlarged text`(slug: String) async throws {
		let webView = try await Self.makeWebView()
		webView.frame.size = CGSize(width: 390, height: 844)
		#expect(try await webView.loadingErrors(of: App.path(slug: ContentSlug(slug)).appending("privacy-policy").description) == [])

		let fits: Bool = try await webView.result(of: """
		document.documentElement.style.fontSize = '200%';
		const link = document.querySelector('.prose-page > div:first-child > a');
		const linkBounds = link.getBoundingClientRect();
		const rowBounds = link.parentElement.getBoundingClientRect();
		return linkBounds.left >= rowBounds.left && linkBounds.right <= rowBounds.right + 1 && link.parentElement.scrollWidth <= link.parentElement.clientWidth + 1;
		""")

		#expect(fits)
	}

	@Test
	func `the Scratchpad terminal examples show a space before the quoted URL`() async throws {
		let webView = try await Self.makeWebView()
		webView.frame.size = CGSize(width: 1058, height: 700)
		#expect(try await webView.loadingErrors(of: "/scratchpad") == [])

		let gaps: [Double] = try await webView.result(of: """
		return [...document.querySelectorAll('.code-block-console > span')]
			.filter(command => command.textContent.startsWith("open --background 'scratchpad:"))
			.map(command => {
				const [program, option] = [...command.children].map(word => word.getBoundingClientRect());
				const url = command.querySelector('.code-block-string').firstChild;
				const openingQuote = new Range();
				openingQuote.setStart(url, 0);
				openingQuote.setEnd(url, 1);
				return (openingQuote.getBoundingClientRect().left - option.right) / (option.left - program.right);
			});
		""")

		#expect(gaps.count == 3)
		#expect(gaps.allSatisfy { (0.9...1.1).contains($0) }, "The quote gaps, in space widths, are \(gaps).")
	}

	@Test
	func `the first changed line of a diff does not cover its copy button`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: "/blog/goodbye-nodejs-buffer") == [])
		let canClick: Bool = try await webView.result(of: """
		const block = document.querySelector('.code-block:has(.code-block-diff)');
		const button = block.querySelector('button');
		button.closest('copy-button').hidden = false;
		button.focus();
		block.scrollIntoView({block: 'center', behavior: 'instant'});
		const {left, top, width, height} = button.getBoundingClientRect();
		return button.contains(document.elementFromPoint(left + width / 2, top + height / 2));
		""")

		#expect(canClick)
	}

	@Test
	func `the wall of love keeps the requested source when the app has no matching quotes`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: RoutePath.reviews.description + "?app=system-color-picker&from=users") == [])
		let state: [String] = try await webView.result(of: """
		const filter = document.querySelector('#reviews-source-filter');
		const visible = document.querySelectorAll('#reviews-wall > :not([hidden])');
		return [String(visible.length), document.querySelector('#reviews-no-quotes').checkVisibility().toString(), filter.querySelector('[aria-current="page"]').innerText, document.querySelector('#reviews-show-all a').search];
		""")

		#expect(state == ["0", "true", "Users", "?from=users"])
	}

	@Test
	func `the selected review app fits on a phone with enlarged text`() async throws {
		let webView = try await Self.makeWebView()
		webView.frame.size = CGSize(width: 390, height: 844)
		#expect(try await webView.loadingErrors(of: RoutePath.reviews.description + "?app=system-color-picker") == [])

		let fits: Bool = try await webView.result(of: """
		document.documentElement.style.fontSize = '200%';
		const link = document.querySelector('#reviews-filter-app');
		const linkBounds = link.getBoundingClientRect();
		const paragraphBounds = link.parentElement.getBoundingClientRect();
		return !link.hidden && link.textContent === 'System Color Picker' && linkBounds.left >= paragraphBounds.left && linkBounds.right <= paragraphBounds.right + 1 && link.parentElement.scrollWidth <= link.parentElement.clientWidth + 1;
		""")

		#expect(fits)
	}

	@Test
	func `the scripts of the pages run without errors`() async throws {
		let post = try #require(try await SiteContent.website.posts.first)

		// Supercharge has inline notes.
		let paths = [
			App.path(slug: "dato").description,
			App.path(slug: "supercharge").description,
			Self.feedbackPath,
			Self.sentFeedbackPath,
			RoutePath.contact.description,
			RoutePath.apps.description,
			RoutePath.now.description,
			post.path.description,
			RoutePath.notFound.description
		]

		// Each page in its own web view, at the same time, so the waits of the pages overlap. The tasks run on the main actor, like the web views.
		let loads = paths.map { path in
			Task {
				(path: path, errors: try await Self.makeWebView().loadingErrors(of: path))
			}
		}

		for load in loads {
			let page = try await load.value
			#expect(page.errors == [], "\(page.path) has script errors.")
		}
	}

	@Test
	func `the filter of the app picker finds apps by a name without spaces and punctuation, and with a typo, by the start of a word, with the names first`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: RoutePath.feedback.description) == [])

		let visibleApps = """
		const filter = document.querySelector('#app-filter');
		filter.value = query;
		filter.dispatchEvent(new Event('input'));
		return [...document.querySelectorAll('[data-app-filter-text]:not([hidden])')].map(item => item.textContent);
		"""

		let withoutSpaces: [String] = try await webView.result(of: visibleApps, arguments: ["query": "zonebar"])
		#expect(withoutSpaces == ["Zone Bar"])
		let withTypo: [String] = try await webView.result(of: visibleApps, arguments: ["query": "gifksi"])
		#expect(withTypo == ["Gifski"])
		let withPunctuation: [String] = try await webView.result(of: visibleApps, arguments: ["query": "dsstore"])
		#expect(withPunctuation == ["DS_Store Inspector"])
		let afterUnderscore: [String] = try await webView.result(of: visibleApps, arguments: ["query": "store"])
		#expect(afterUnderscore.contains("DS_Store Inspector"))
		let afterHyphen: [String] = try await webView.result(of: visibleApps, arguments: ["query": "quality"])
		#expect(afterHyphen.contains("Gifski"))

		// A word matches only at the start of a word, so “ai” does not find an app with “remaining” in its subtitle.
		let atWordStart: [String] = try await webView.result(of: visibleApps, arguments: ["query": "ai"])
		#expect(atWordStart.contains("Aiko"), "\(atWordStart)")
		#expect(!atWordStart.contains("Battery Indicator"), "\(atWordStart)")

		// The apps whose name has the words come before the apps whose subtitle has them.
		let byNameFirst: [String] = try await webView.result(of: visibleApps, arguments: ["query": "menu bar"])
		#expect(byNameFirst.first?.contains("Menu Bar") == true, "\(byNameFirst)")
		#expect(byNameFirst.contains { !$0.contains("Menu Bar") }, "\(byNameFirst)")
	}

	@Test
	func `the feedback page finds an app by the name that the app sends`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: RoutePath.feedback.description + "?product=Color%20Picker") == [])
		let product: String = try await webView.result(of: "return document.querySelector('#product-name').textContent")
		#expect(product == "System Color Picker")
	}

	@Test(arguments: ["MacIntel", "Win32"])
	func `feedback notes link to System Settings only on a Mac`(platform: String) async throws {
		let webView = try await Self.makeWebView()
		webView.configuration.userContentController.addUserScript(WKUserScript(
			source: "Object.defineProperty(navigator, 'platform', {value: '\(platform)'});",
			injectionTime: .atDocumentStart,
			forMainFrameOnly: true
		))

		#expect(try await webView.loadingErrors(of: RoutePath.feedback.description + "?product=Velja") == [])
		let isLinked: Bool = try await webView.result(of: #"""
		const notes = document.querySelector('#feedback-notes');

		if (!notes.textContent.replaceAll('\u00A0', ' ').includes('System Settings › Privacy & Security › Files & Folders › Velja')) {
			throw new Error('Missing System Settings path');
		}

		return Boolean(notes.querySelector('a[href^="x-apple.systempreferences:"]'));
		"""#)
		#expect(isLinked == (platform == "MacIntel"))
	}

	@Test(arguments: [false, true])
	func `a fresh FAQ link opens its question and a saved closed question stays closed`(hasSavedState: Bool) async throws {
		let webView = try await Self.makeWebView()

		if hasSavedState {
			webView.configuration.userContentController.addUserScript(WKUserScript(source: "history.replaceState({openSections: [], scrollPosition: 0}, '');", injectionTime: .atDocumentStart, forMainFrameOnly: true))
		}

		#expect(try await webView.loadingErrors(of: RoutePath.faq.description + "#refund") == [])
		let isQuestionOpen: Bool = try await webView.result(of: "return document.getElementById('refund').open;")
		#expect(isQuestionOpen == !hasSavedState)
	}

	@Test(arguments: [("/tiny-apps", "tiny-app-card"), ("/supercharge", "#trial + app-download-card")])
	func `a zip download changes only its own card and keeps the download link`(path: String, selector: String) async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: path) == [])

		let states: [String: Bool] = try await webView.result(of: """
		const card = document.querySelector(selector);
		const link = card.querySelector('[data-part="download"]');
		const destination = link.href;
		const original = link.querySelector('\(AppDownloadCard.Styles.downloadLabel.selector)');
		const again = link.querySelector('\(AppDownloadCard.Styles.downloadAgainLabel.selector)');
		const note = card.querySelector('\(AppDownloadCard.Styles.startedNote.selector)');
		const steps = card.querySelector('ol');
		const ready = original.checkVisibility() && !again.checkVisibility() && !note.checkVisibility() && !steps.checkVisibility();
		link.addEventListener('click', event => event.preventDefault());
		link.click();
		return {
			ready,
			canDownloadAgain: !original.checkVisibility() && again.checkVisibility() && link.href === destination,
			showsInstructions: note.checkVisibility() && steps.checkVisibility(),
			onlyThisCard: document.querySelectorAll('[data-part="download"]').length > 1 && document.querySelectorAll('[data-state="started"]').length === 1,
		};
		""", arguments: ["selector": selector])

		#expect(states == ["ready": true, "canDownloadAgain": true, "showsInstructions": true, "onlyThisCard": true])
	}

	@Test
	func `the keyboard shortcuts dialog leaves other dialogs alone`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: RoutePath.faq.description) == [])

		let states: [Bool] = try await webView.result(of: """
		const shortcuts = document.getElementById('site-shortcuts');
		const panel = document.createElement('div');
		panel.role = 'dialog';
		document.body.append(panel);
		const press = () => {
			document.body.dispatchEvent(new KeyboardEvent('keydown', {key: '?', bubbles: true}));
			return shortcuts.matches(':popover-open');
		};
		const blocked = press();
		panel.hidden = true;
		return [blocked, press(), press()];
		""")

		#expect(states == [false, true, false])
	}

	@Test
	func `search keyboard navigation follows the results after showing more`() async throws {
		let webView = try await Self.makeWebView()
		let index = SiteSearch.index(for: Site(content: try await SiteContent.website))
		webView.configuration.userContentController.addUserScript(WKUserScript(
			source: """
			const originalFetch = window.fetch.bind(window);
			window.fetch = (url, ...options) => url === '\(SiteSearch.indexPath)' && options[0]?.cache === 'no-cache'
				? Promise.resolve({ok: true, json: async () => (\(String(decoding: index, as: UTF8.self)))})
				: originalFetch(url, ...options);
			""",
			injectionTime: .atDocumentStart,
			forMainFrameOnly: true
		))
		#expect(try await webView.loadingErrors(of: RoutePath.faq.description) == [])

		let states: [Bool] = try await webView.result(of: """
		const search = document.querySelector('site-search');
		const part = name => search.querySelector(`[data-part="${name}"]`);
		const results = part('results');
		const field = part('field');
		const controls = () => [...results.querySelectorAll('a, button')];
		const press = key => field.dispatchEvent(new KeyboardEvent('keydown', {key, bubbles: true}));
		part('button').click();
		field.value = 'menu bar';
		field.dispatchEvent(new Event('input'));
		for (let attempt = 0; attempt < 50 && !results.firstElementChild; attempt++) {
			await new Promise(resolve => setTimeout(resolve, 20));
		}
		field.focus();
		press('ArrowDown');
		const states = [document.activeElement === controls()[0]];
		const more = results.querySelector('button');
		const index = controls().indexOf(more);
		more.click();
		states.push(document.activeElement === controls()[index] && controls()[index].matches('a'));
		let opened;
		results.addEventListener('click', event => {
			event.preventDefault();
			opened = event.target;
		});
		field.focus();
		press('Enter');
		states.push(opened === controls()[0]);
		return states;
		""")

		#expect(states == [true, true, true])
	}

	@Test(arguments: ["data", "icon"], ["escape", "pagehide"])
	func `dismissal cancels a link preview while its data or icon loads`(delayedResource: String, dismissal: String) async throws {
		let webView = try await Self.makeWebView()
		webView.configuration.userContentController.addUserScript(WKUserScript(source: """
		const originalMatchMedia = window.matchMedia.bind(window);
		window.matchMedia = query => query === '(hover: hover) and (pointer: fine)' ? {matches: true} : originalMatchMedia(query);
		window.fetch = () => new Promise(resolve => {
			window.finishPreviewData = () => resolve(Response.json({'/dato': {name: 'Dato', icon: '/dato/icon.png', facts: 'macOS'}}));
		});
		HTMLImageElement.prototype.decode = () => new Promise(resolve => {
			window.finishPreviewIcon = resolve;
		});
		""", injectionTime: .atDocumentStart, forMainFrameOnly: true))
		#expect(try await webView.loadingErrors(of: RoutePath.faq.description) == [])

		let states: [Bool] = try await webView.result(of: """
		const container = document.createElement('div');
		container.setAttribute('data-link-previews', '');
		const link = document.createElement('a');
		link.href = '/dato';
		link.textContent = 'Dato';
		container.append(link);
		document.body.append(container);
		// Dismissal can happen with the pointer still on the link. Synthetic pointer events do not set :hover.
		const originalMatches = link.matches.bind(link);
		link.matches = selector => selector === ':hover' || originalMatches(selector);
		const enter = () => link.dispatchEvent(new PointerEvent('pointerover', {bubbles: true, pointerType: 'mouse'}));
		const wait = () => new Promise(resolve => setTimeout(resolve, 500));
		const otherLink = link.cloneNode();
		container.append(otherLink);
		enter();
		// A second pointer can leave an unrelated link while the mouse is still on this one.
		otherLink.dispatchEvent(new PointerEvent('pointerout', {bubbles: true, pointerType: 'touch'}));
		await wait();
		if (delayedResource === 'icon') {
			finishPreviewData();
			await wait();
		}
		const states = [typeof (delayedResource === 'data' ? window.finishPreviewData : window.finishPreviewIcon) === 'function'];
		if (dismissal === 'escape') {
			document.dispatchEvent(new KeyboardEvent('keydown', {key: 'Escape'}));
		} else {
			window.dispatchEvent(new PageTransitionEvent('pagehide', {persisted: true}));
		}
		if (delayedResource === 'data') {
			finishPreviewData();
			await wait();
		}
		window.finishPreviewIcon?.();
		await wait();
		states.push(Boolean(document.querySelector('[popover]:popover-open')));
		// A new entry still opens the preview, so cancellation does not disable later previews.
		HTMLImageElement.prototype.decode = async () => {};
		enter();
		await wait();
		states.push(Boolean(document.querySelector('[popover]:popover-open')));
		link.dispatchEvent(new PointerEvent('pointerout', {bubbles: true, pointerType: 'mouse'}));
		states.push(Boolean(document.querySelector('[popover]:popover-open')));
		return states;
		""", arguments: ["delayedResource": delayedResource, "dismissal": dismissal])

		#expect(states == [true, false, true, false])
	}

	@Test
	func `attachments accumulate across picks and removing an oversized file makes the field valid again`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])

		let observations: [String] = try await webView.result(of: """
		const picker = document.querySelector('attachment-picker');
		const input = picker.querySelector('input');
		// A small limit exercises validation without allocating a large attachment.
		picker.setAttribute('maximum-file-size', '4');
		const observations = [];
		const add = file => {
			const transfer = new DataTransfer();
			transfer.items.add(file);
			input.files = transfer.files;
			input.dispatchEvent(new Event('change'));
		};

		add(new File(['text'], 'first.txt'));
		const filename = 'Screen Recording 👨‍👩‍👧‍👦 é.png';
		add(new File(['large'], filename));
		observations.push([...input.files].map(file => file.name).join('|'));
		observations.push(String(input.validity.valid));
		const chips = picker.querySelector('[data-part="fileList"]').children;
		const oversizedChip = chips[1];
		observations.push(oversizedChip.querySelector('[data-part="nameStart"]').textContent + oversizedChip.querySelector('[data-part="nameEnd"]').textContent);
		observations.push(oversizedChip.querySelector('[data-part="nameEnd"]').textContent);
		observations.push(String(input.validationMessage.includes(filename)));

		oversizedChip.querySelector('button').click();
		observations.push([...input.files].map(file => file.name).join('|'));
		observations.push(String(input.validity.valid));
		observations.push(String(chips.length));
		return observations;
		""")

		// The space before the end of the name goes to the start, so a cut name has no gap after the ellipsis.
		#expect(observations == ["first.txt|Screen Recording 👨‍👩‍👧‍👦 é.png", "false", "Screen Recording 👨‍👩‍👧‍👦 é.png", "👨‍👩‍👧‍👦 é.png", "true", "first.txt", "true", "1"])
	}

	/**
	A word that leaves no question, like a second word that no question has with the first, keeps the questions on screen, so the fields below do not jump while the visitor writes. An empty message hides them.
	*/
	@Test
	func `the related help stays while the visitor writes`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])

		let isPanelShown = """
		const message = document.querySelector('#feedback-form').elements.message;
		message.value = text;
		message.dispatchEvent(new Event('input'));
		await new Promise(resolve => setTimeout(resolve, 500));
		return !document.querySelector('faq-suggestions [data-part="panel"]').hidden;
		"""

		let withMatch: Bool = try await webView.result(of: isPanelShown, arguments: ["text": "refund"])
		#expect(withMatch)
		let withoutMatch: Bool = try await webView.result(of: isPanelShown, arguments: ["text": "refund calendar"])
		#expect(withoutMatch)
		let empty: Bool = try await webView.result(of: isPanelShown, arguments: ["text": ""])
		#expect(!empty)
	}

	@Test
	func `an empty attachment shows as empty, not as 1 kB`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])

		let sizes: [String] = try await webView.result(of: """
		const picker = document.querySelector('attachment-picker');
		const input = picker.querySelector('input');
		const transfer = new DataTransfer();
		transfer.items.add(new File([], 'empty.log'));
		transfer.items.add(new File(['text'], 'small.log'));
		input.files = transfer.files;
		input.dispatchEvent(new Event('change'));
		return [...picker.querySelectorAll('[data-part="size"]')].map(size => size.textContent);
		""")

		#expect(sizes.count == 2)
		#expect(sizes.first == "Empty")
		#expect(sizes.last?.contains("1") == true, "\(sizes)")
	}

	@Test
	func `the crash report reminder follows the attached reports`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])

		let reminderStates: [Bool] = try await webView.result(of: """
		const message = document.querySelector('#feedback-form').elements.message;
		const picker = document.querySelector('attachment-picker');
		const input = picker.querySelector('input');
		const reminder = document.querySelector('faq-suggestions [data-part="crashWarning"]');
		const states = [];
		const record = async () => {
			await new Promise(resolve => setTimeout(resolve, 500));
			states.push(!reminder.hidden);
		};
		const attach = name => {
			const transfer = new DataTransfer();
			transfer.items.add(new File(['Report'], name));
			input.files = transfer.files;
			input.dispatchEvent(new Event('change', {bubbles: true}));
		};

		message.value = 'Dato quits unexpectedly.';
		message.dispatchEvent(new Event('input'));
		await record();
		attach('Screenshot.png');
		await record();
		attach('Dato.IPS');
		await record();
		picker.querySelector('[data-part="fileList"]').lastElementChild.querySelector('button').click();
		await record();
		return states;
		""")

		#expect(reminderStates == [true, true, false, true])
	}

	@Test
	func `the feedback page shows the message after a send`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.sentFeedbackPath) == [])
		// The text that shows, as the picker and the form are in the HTML too.
		let text: String = try await webView.result(of: "return document.body.innerText")
		#expect(text.contains("Message sent!"))
		#expect(!text.contains("Which app is it about?"))
		// The message stays, with a link to the apps, instead of a timer that leaves the page.
		let appsLink: String = try await webView.result(of: "return [...document.querySelectorAll('a')].find(link => link.textContent === 'Back to the Apps')?.getAttribute('href') ?? ''")
		#expect(appsLink == RoutePath.apps.description)
	}

	@Test
	func `the message after a send shows the address of the reply once`() async throws {
		let webView = try await Self.makeWebView()
		webView.configuration.userContentController.addUserScript(WKUserScript(
			source: """
			sessionStorage.setItem('\(FeedbackPage.sentAppStorageKey)', 'Dato');
			sessionStorage.setItem('\(FeedbackPage.sentEmailStorageKey)', 'me@example.com');
			""",
			injectionTime: .atDocumentStart,
			forMainFrameOnly: true
		))
		#expect(try await webView.loadingErrors(of: Self.sentFeedbackPath) == [])

		let state: [String] = try await webView.result(of: """
		const note = document.querySelector('#feedback-success-reply-note');
		return [note.innerText, new URL(note.querySelector('a').href).search, String(sessionStorage.getItem('\(FeedbackPage.sentEmailStorageKey)'))];
		""")
		#expect(state == ["My reply goes to me@example.com. Wrong address? Send the message again.", "?product=Dato", "null"])

		let returnsToForm: Bool = try await webView.result(of: """
		let wentBack = false;
		history.back = () => {
			wentBack = sessionStorage.getItem('\(FeedbackPage.sentStorageKey)') === null;
		};
		const link = document.querySelector('#feedback-success-send-again-link');
		const click = new MouseEvent('click', {bubbles: true, cancelable: true});
		link.dispatchEvent(click);
		return wentBack && click.defaultPrevented;
		""")
		#expect(returnsToForm)
	}

	/**
	The time of a send is in seconds, like the feedback form of the apps, which sends to the same form. A `submit` event that the test sends runs the listeners of the script without sending the form.
	*/
	@Test
	func `the feedback form sends the time in seconds`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])
		let timestamp: String = try await webView.result(of: """
		const form = document.querySelector('#feedback-form');
		form.dispatchEvent(new Event('submit', {cancelable: true}));
		return form.elements.timestamp.value;
		""")
		let seconds = try #require(Double(timestamp))
		#expect(abs(seconds - Date.now.timeIntervalSince1970) < 60)
	}

	/**
	A URL parameter with the name of a field, like `email`, is not added as a second field, which would make `form.elements.email` a list and stop the script.
	*/
	@Test
	func `the feedback form can be sent with a URL parameter that has the name of a field`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath + "&email=a@example.com") == [])
		let isDisabled: Bool = try await webView.result(of: "return document.querySelector('#submit-button').disabled")
		#expect(!isDisabled)
		let emailFieldCount: Int = try await webView.result(of: "return document.querySelectorAll('#feedback-form [name=\"email\"]').length")
		#expect(emailFieldCount == 1)
	}

	@Test
	func `extra feedback parameters preserve the form controls and methods`() async throws {
		let webView = try await Self.makeWebView()
		let parameters = "&utm_source=app&addEventListener=unused&reset=unused"
		#expect(try await webView.loadingErrors(of: Self.feedbackPath + parameters) == [])

		let canSubmit: Bool = try await webView.result(of: """
		const form = document.querySelector('#feedback-form');
		return !document.querySelector('#submit-button').disabled
			&& new FormData(form).get('utm_source') === 'app'
			&& typeof form.addEventListener === 'function'
			&& typeof form.reset === 'function';
		""")
		#expect(canSubmit)
	}

	/**
	While the visitor types, an address that is not complete yet, like `anna@fastm`, gets no warning. It does when the visitor leaves the field.
	*/
	@Test
	func `the feedback form says that an email address looks incorrect only when the field is done`() async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])

		let warning = """
		const field = document.querySelector('#email');
		field.value = 'anna@fastm';
		field.dispatchEvent(new Event(eventName));
		await new Promise(resolve => setTimeout(resolve, 700));
		return document.querySelector('#email-warning').textContent;
		"""

		let whileTyping: String = try await webView.result(of: warning, arguments: ["eventName": "input"])
		#expect(whileTyping.isEmpty)
		let whenDone: String = try await webView.result(of: warning, arguments: ["eventName": "change"])
		#expect(whenDone == "Your email address looks incorrect.")
	}

	/**
	The feedback page adds the details of the browser to the form, after it waits for them. When the details fail, the script sends only the user agent, so the test checks the lines that only the details have.
	*/
	@Test
	func `the feedback form gets the details of the browser`() async throws {
		let webView = try await Self.makeWebView()
		let errors = try await webView.loadingErrors(of: Self.feedbackPath)
		#expect(errors == [])
		let metadata = try await webView.evaluateJavaScript("document.querySelector('input[name=\"metadata\"]')?.value ?? ''") as? String
		#expect(metadata?.hasPrefix("OS: ") == true)
		#expect(metadata?.contains("\nBrowser: ") == true)
	}

	@Test
	func `the feedback form decodes fragment metadata and keeps it out of the address`() async throws {
		let webView = try await Self.makeWebView()
		// The last line exercises both URL-safe characters and omitted padding.
		let metadata = String(repeating: "OS: macOS 27.3 + % & # café\n", count: 333) + "Test: Café?🧪"
		let encoded = Data(metadata.utf8).base64EncodedString()
			.replacing("+", with: "-")
			.replacing("/", with: "_")
			.replacing("=", with: "")
		let path = Self.feedbackPath + "&referrer=app"
		#expect(try await webView.loadingErrors(of: path + "#metadata=" + String(encoded.reversed()), settlingAt: path) == [])

		let fields: [String] = try await webView.result(of: """
		const form = new FormData(document.querySelector('#feedback-form'));
		const changeApp = new URL(document.querySelector('#change-app-link').href);
		const fallbackEmail = new URL(document.querySelector('#email-link').href);
		return [form.get('metadata'), history.state.metadata, form.get('referrer'), changeApp.search, changeApp.hash, fallbackEmail.searchParams.get('body')];
		""")
		#expect(fields == [metadata, metadata, "app", "?referrer=app", "", "\n\n---\n" + metadata])
	}

	@Test(arguments: ["#email-link", "#metadata=Qnbl12ZhJnR"])
	func `legacy feedback metadata keeps its precedence and unrelated anchors`(fragment: String) async throws {
		let webView = try await Self.makeWebView()
		let expectedFragment = fragment.hasPrefix("#metadata=") ? "" : fragment
		#expect(try await webView.loadingErrors(
			of: Self.feedbackPath + "&metadata=Original" + fragment,
			settlingAt: Self.feedbackPath + expectedFragment
		) == [])

		let metadata: [String] = try await webView.result(of: """
		const form = new FormData(document.querySelector('#feedback-form'));
		return [form.get('metadata'), history.state.metadata];
		""")
		#expect(metadata == ["Original", "Original"])
	}

	@Test(arguments: ["!", "w_"])
	func `invalid fragment metadata falls back to browser details`(encoded: String) async throws {
		let webView = try await Self.makeWebView()
		#expect(try await webView.loadingErrors(of: Self.feedbackPath + "#metadata=" + encoded, settlingAt: Self.feedbackPath) == [])

		let metadata: String = try await webView.result(of: """
		return new FormData(document.querySelector('#feedback-form')).get('metadata');
		""")
		#expect(metadata.contains("\nBrowser: "))
	}

	@Test
	func `restoring feedback only unlocks a send and waits for pending browser details`() async throws {
		let webView = try await Self.makeWebView()
		webView.configuration.userContentController.addUserScript(WKUserScript(
			source: """
			Object.defineProperty(navigator, 'userAgentData', {value: {
				platform: 'macOS',
				getHighEntropyValues: () => new Promise(resolve => {
					window.finishBrowserDetails = resolve;
				}),
			}});
			""",
			injectionTime: .atDocumentStart,
			forMainFrameOnly: true
		))
		#expect(try await webView.loadingErrors(of: Self.feedbackPath) == [])

		let restoredStates: [String: [Bool]] = try await webView.result(of: """
		const form = document.querySelector('#feedback-form');
		const button = document.querySelector('#submit-button');
		const restore = () => window.dispatchEvent(new PageTransitionEvent('pageshow', {persisted: true}));
		const states = [button.disabled];
		form.elements.message.value = 'Unsent draft';
		sessionStorage.setItem('feedback-sent', '1');
		restore();
		const draft = [form.elements.message.value === 'Unsent draft', sessionStorage.getItem('feedback-sent') === '1'];
		states.push(button.disabled);
		window.finishBrowserDetails({platformVersion: '27.0'});
		await new Promise(resolve => setTimeout(resolve, 0));
		states.push(button.disabled);
		form.dispatchEvent(new Event('submit', {bubbles: true}));
		states.push(button.disabled);
		restore();
		states.push(button.disabled);
		const sent = [form.elements.message.value === '', sessionStorage.getItem('feedback-sent') === null];

		form.elements.message.value = 'Retry later';
		form.dispatchEvent(new Event('submit', {bubbles: true}));
		restore();
		const failed = [form.elements.message.value === 'Retry later', !button.disabled];
		return {states, draft, sent, failed};
		""")

		#expect(restoredStates["states"] == [true, true, false, true, false])
		#expect(restoredStates["draft"] == [true, true])
		#expect(restoredStates["sent"] == [true, true])
		#expect(restoredStates["failed"] == [true, true])
	}

	private static let feedbackPath = RoutePath.feedback.description + "?product=Dato"
	private static let sentFeedbackPath = RoutePath.feedback.description + "?success"

	/**
	A web view that loads the site from ``SiteSchemeHandler``, collects the errors of the scripts in `pageErrors`, and blocks requests to other sites.
	*/
	private static func makeWebView() async throws -> WKWebView {
		let configuration = WKWebViewConfiguration()
		// So what a script stores, like a dismissed banner, does not change the next run.
		configuration.websiteDataStore = .nonPersistent()
		let handler = SiteSchemeHandler(pages: try await RenderedPage.website)
		configuration.setURLSchemeHandler(handler, forURLScheme: SiteSchemeHandler.scheme)

		let errorCollector = """
		window.pageErrors = [];

		addEventListener('error', event => {
			// The scripts of other sites, like the counter of the visits, are blocked. An inline module has no `src`, and fails when its imports do not load.
			if (event.target instanceof HTMLScriptElement) {
				if (!event.target.src || event.target.src.startsWith('\(SiteSchemeHandler.scheme):')) {
					pageErrors.push(`The script ${event.target.src} could not load.`);
				}

				return;
			}

			if (event.target === window) {
				pageErrors.push(`${event.message} at ${event.filename}:${event.lineno}`);
			}
		}, true);

		addEventListener('unhandledrejection', event => {
			pageErrors.push(`An unhandled rejection: ${event.reason} at ${event.reason?.stack}`);
		});
		"""
		configuration.userContentController.addUserScript(WKUserScript(source: errorCollector, injectionTime: .atDocumentStart, forMainFrameOnly: true))

		let blockOtherSites = #"[{"trigger": {"url-filter": "^https?:"}, "action": {"type": "block"}}]"#
		// In a temporary folder, not in the WebKit data of the user (`default()`), which each run would write to.
		let ruleListStore = try #require(WKContentRuleListStore(url: URL.temporaryDirectory.appending(path: "PageScriptTests", directoryHint: .isDirectory)))
		let ruleList = try #require(try await ruleListStore.compileContentRuleList(forIdentifier: "block-other-sites", encodedContentRuleList: blockOtherSites))
		configuration.userContentController.add(ruleList)

		let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 1280, height: 800), configuration: configuration)
		// The handler keeps the page from navigating away after it has loaded, so a test can read a page that sends the visitor on, like the message after a send.
		webView.navigationDelegate = handler
		return webView
	}
}

extension WKWebView {
	/**
	Loads the page at the path of the site, waits until it and its scripts have loaded, and a moment more for the work that they wait for, and returns the errors of its scripts.
	*/
	fileprivate func loadingErrors(of path: String, settlingAt settledPath: String? = nil) async throws -> [String] {
		let url = try #require(URL(string: "\(SiteSchemeHandler.scheme)://site\(path)"))
		let settledURL = try #require(URL(string: "\(SiteSchemeHandler.scheme)://site\(settledPath ?? path)"))
		load(URLRequest(url: url))

		// Long, as it only catches a page that never loads: the pages load at the same time, and the site handler serves them one after the other on the main actor. It is even longer for CI, where the whole suite runs at once on a slower machine.
		let deadline = ContinuousClock.now + .seconds(120)

		// The URL of the document first, as the previous page is still complete until the navigation starts.
		while try await evaluateJavaScript("document.readyState === 'complete' ? document.URL : ''") as? String != settledURL.absoluteString || isLoading {
			try #require(ContinuousClock.now < deadline, "\(path) did not load in 120 seconds.")
			try await Task.sleep(for: .milliseconds(50))
		}

		try await Task.sleep(for: .milliseconds(500))
		try #require(try await evaluateJavaScript("document.body?.childElementCount ?? 0") as? Int ?? 0 > 0, "\(path) is not a page of the site.")

		return try await evaluateJavaScript("pageErrors") as? [String] ?? ["The errors could not be read."]
	}

	/**
	Runs the body of an async function in the page, with the arguments as its parameters, and returns what it returns.
	*/
	fileprivate func result<Value>(of functionBody: String, arguments: [String: Any] = [:]) async throws -> Value {
		try #require(try await callAsyncJavaScript(functionBody, arguments: arguments, contentWorld: .page) as? Value)
	}
}

/**
The stylesheet and the scripts of the elements, made once for all the web views, as each web view has its own handler, and the handlers run on the main actor, one request after the other.
*/
private let siteStylesheet = Data(Stylesheet.site.css.utf8)
private let elementScripts = Project.website.elementScripts()

/**
Serves the site to the web view like a build: the rendered pages, the stylesheet, the icons, the scripts of the elements, and the public files.
*/
private final class SiteSchemeHandler: NSObject, WKURLSchemeHandler, WKNavigationDelegate {
	static let scheme = "sitetest"

	private let pages: [RenderedPage]
	private var hasLoadedPage = false

	init(pages: [RenderedPage]) {
		self.pages = pages
	}

	/**
	A page could send the visitor on after a moment. The test reads the page that it asked for, so a navigation after the first page loaded is canceled.
	*/
	func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
		hasLoadedPage ? .cancel : .allow
	}

	func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
		hasLoadedPage = true
	}

	func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
		guard let url = task.request.url else {
			return
		}

		let path = RoutePath(url.path(percentEncoded: false).isEmpty ? "/" : url.path(percentEncoded: false))
		let (data, mimeType) = response(for: path)
		task.didReceive(HTTPURLResponse(url: url, statusCode: data == nil ? 404 : 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": mimeType])!)
		task.didReceive(data ?? Data())
		task.didFinish()
	}

	func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}

	private func response(for path: RoutePath) -> (data: Data?, mimeType: String) {
		if let page = pages.first(where: { $0.route.path == path }) {
			return (Data(page.html.utf8), "text/html")
		}

		if path == Stylesheet.sitePath {
			return (siteStylesheet, "text/css")
		}

		if path == Icon.spritePath {
			return (Data(Icon.sprite.utf8), "image/svg+xml")
		}

		let file = elementScripts.first { $0.path == path }?.source ?? Project.website.publicFile(path)
		let mimeType = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
		return (try? Data(contentsOf: file), mimeType)
	}
}
