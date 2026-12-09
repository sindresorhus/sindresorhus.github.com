import Foundation
import SiteKit
import Subprocess
import System
import Testing

struct BrowserRegressionTests {
	@Test
	func `Internet Explorer stops retired page actions from changing its current state`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/geocities-windows.js', 'utf8');
		const browser = source.slice(source.indexOf('// Internet Explorer, which needs'), source.indexOf('// The folders: My Documents'));
		const setUp = (dialUp = {state: 'connected'}) => {
			const windows = {dataset: {}, querySelectorAll: () => [], addEventListener() {}};
			const address = {};
			const page = {contains: () => false, replaceChildren() {}};
			const status = {};
			const progress = {style: {width: '0'}};
			const waits = [];
			const prompts = [];
			const closedWindows = [];
			let restarts = 0;
			const context = vm.createContext({
				windowOf: () => windows,
				document: {querySelector: selector => ({
					'#geocities-win-ie-address': address,
					'#geocities-win-ie-page': page,
					'#geocities-win-ie-status': status,
					'#geocities-win-ie-progress': progress,
				}[selector] ?? windows)},
				cloneTemplate: () => ({querySelectorAll: () => []}),
				setTitle() {}, updateTasks() {}, setBusy() {},
				setEnabled(button, enabled) { button.disabled = !enabled; },
				dialUp, onOpen: {}, onClose: {}, commands: {}, updateRestarts: 0,
				openWindow() {}, connectDialUp() {}, closeWindow(name) { closedWindows.push(name); },
				restart() { restarts++; },
				randomInteger: () => 1,
				wait() {
					const pending = Promise.withResolvers();
					waits.push(pending);
					return pending.promise;
				},
				ask(options) {
					const pending = Promise.withResolvers();
					prompts.push({...pending, title: options.title});
					return pending.promise;
				},
			});
			const actions = vm.runInContext(`${browser}\nieActions`, context);
			return {actions, address, status, progress, prompts, closedWindows, get restarts() { return restarts; }, close() { context.onClose.ie?.(); }, async advance() {
				waits.shift().resolve();
				await new Promise(resolve => setImmediate(resolve));
			}};
		};

		test('only the current navigation can close Dial-Up after connecting', async () => {
			for (const shouldStop of [true, false]) {
				const dialUp = {state: 'idle'};
				const view = setUp(dialUp);
				view.actions.connect();
				view.prompts[0].resolve('Connect');
				await new Promise(resolve => setImmediate(resolve));
				const onConnect = dialUp.onConnect;
				assert.equal(typeof onConnect, 'function');
				if (shouldStop) {
					view.actions.stop();
				}
				onConnect();
				assert.deepEqual(view.closedWindows, shouldStop ? [] : ['dialup']);
			}
		});

		test('Stop and Close retire pending actions and make their buttons available again', async () => {
			for (const name of ['ram', 'update']) {
				for (const shouldClose of [false, true]) {
					const view = setUp();
					const button = {};
					const action = view.actions[name](button);
					assert.equal(button.disabled, true);
					if (shouldClose) {
						view.close();
					} else {
						view.actions.stop();
					}
					await view.advance();
					assert.equal(button.disabled, false);
					assert.equal(view.status.textContent, 'Done');
					assert.equal(view.progress.style.width, '0');
					assert.equal(view.prompts.length, 0);
					await action;
				}
			}
		});

		test('only the current completed update can restart Windows', async () => {
			const view = setUp();
			for (const shouldLeave of [true, false]) {
				const button = {};
				const action = view.actions.update(button);
				for (let update = 0; update < 3; update++) {
					await view.advance();
				}
				assert.equal(button.disabled, false);
				if (shouldLeave) {
					view.actions.home();
					assert.equal(view.address.value, 'about:home');
				}
				view.prompts.at(-1).resolve('Yes');
				await action;
				assert.equal(view.restarts, shouldLeave ? 0 : 1);
			}
		});
		"""#)
	}

	@Test
	func `the feedback form accepts a trailing hyphen before the email domain`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';

		const moduleURL = source => `data:text/javascript;base64,${Buffer.from(source).toString('base64')}`;
		const editDistanceURL = moduleURL(fs.readFileSync('public/scripts/edit-distance.js', 'utf8'));
		const typosSource = fs.readFileSync('public/scripts/email-typos.js', 'utf8');
		const {intendedDomain} = await import(moduleURL(typosSource.replace('/scripts/edit-distance.js', editDistanceURL)));
		const source = fs.readFileSync('public/scripts/feedback.js', 'utf8');
		const setUp = source.slice(source.indexOf('function setUpEmailTypoDetection('), source.indexOf('// --- The filter of the app picker ---'));

		const warningFor = value => {
			const listeners = new Map();
			const emailInput = {
				value,
				addEventListener(type, callback) {
					listeners.set(type, callback);
				},
			};
			const warning = {
				textContent: '',
				replaceChildren(content) {
					this.textContent = content.suggestedEmail?.textContent ?? content;
				},
			};
			const document = {querySelector: () => warning};
			const cloneTemplate = () => ({suggestedEmail: {addEventListener() {}}});
			const parts = root => root;
			new Function('document', 'cloneTemplate', 'parts', 'intendedDomain', 'emailInput', `${setUp}\nsetUpEmailTypoDetection(emailInput);`)(document, cloneTemplate, parts, intendedDomain, emailInput);
			listeners.get('change')();
			return warning.textContent;
		};

		test('a valid trailing hyphen does not show a warning', () => {
			assert.equal(warningFor('help-@example.com'), '');
		});

		test('domain suggestions keep the trailing hyphen', () => {
			assert.equal(warningFor('help-@gmial.com'), 'help-@gmail.com');
		});

		test('an invalid local part still shows a warning', () => {
			assert.equal(warningFor('help..box@example.com'), 'Your email address looks incorrect.');
		});
		"""#)
	}

	@Test
	func `only the latest section link copy can update the page`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/site.js', 'utf8').replace(/^import .*\n/gm, '');
		const dom = fs.readFileSync('public/scripts/dom.js', 'utf8');
		const copyHelper = dom.slice(dom.indexOf('async function copy('), dom.indexOf('// The page that an element shares'));

		const setup = () => {
			const clicks = [];
			const destinations = [];
			const writes = [];
			const window = new EventTarget();
			vm.runInNewContext(`${copyHelper}\n${source}`, {
				console: {log() {}},
				location: {set href(value) {destinations.push(value);}},
				history: {},
				navigator: {
					clipboard: {
						writeText() {
							const write = Promise.withResolvers();
							writes.push(write);
							return write.promise;
						},
					},
				},
				clearTimeout() {},
				setTimeout() {},
				elementForFragment: () => undefined,
				HTMLDetailsElement: class {},
				finePointer: {matches: false},
				isMac: true,
				window,
				document: {
					querySelector: () => undefined,
					querySelectorAll: () => [],
					addEventListener(type, handler) {
						if (type === 'click') {
							clicks.push(handler);
						}
					},
				},
			});
			const link = name => ({
				href: `https://example.com/${name}`,
				dataset: {},
				announcements: [],
				ariaNotify(message) {
					this.announcements.push(message);
				},
			});
			const click = link => Promise.all(clicks.map(handle => handle({
				target: {closest: selector => selector === '[data-copy-link]' ? link : undefined},
				button: 0,
				preventDefault() {},
			})));
			return {link, click, destinations, writes, leave: () => window.dispatchEvent(new Event('pagehide'))};
		};

		test('an older failure cannot navigate after a newer success', async () => {
			const {link, click, destinations, writes} = setup();
			const firstLink = link('first');
			const secondLink = link('second');
			const firstClick = click(firstLink);
			const secondClick = click(secondLink);
			writes[1].resolve();
			await secondClick;
			writes[0].reject(new Error('Clipboard denied'));
			await firstClick;

			assert.equal(secondLink.dataset.state, 'copied');
			assert.deepEqual(secondLink.announcements, ['Copied']);
			assert.deepEqual(destinations, []);
		});

		test('the latest failure still navigates and an older success gives no feedback', async () => {
			const {link, click, destinations, writes} = setup();
			const firstLink = link('first');
			const secondLink = link('second');
			const firstClick = click(firstLink);
			const secondClick = click(secondLink);
			writes[1].reject(new Error('Clipboard denied'));
			await secondClick;
			writes[0].resolve();
			await firstClick;

			assert.deepEqual(destinations, [secondLink.href]);
			assert.equal(firstLink.dataset.state, undefined);
			assert.deepEqual(firstLink.announcements, []);
		});

		test('leaving the page retires a copy without blocking the next one', async () => {
			const {link, click, destinations, writes, leave} = setup();
			const first = link('first');
			const firstClick = click(first);
			leave();
			writes[0].reject(new Error('Clipboard denied'));
			await firstClick;
			assert.deepEqual(destinations, []);

			const second = link('second');
			const secondClick = click(second);
			writes[1].resolve();
			await secondClick;
			assert.equal(second.dataset.state, 'copied');
		});
		"""#)
	}

	@Test
	func `contact pointer updates share one animation frame`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/contact.js', 'utf8').replace(/^import .*\n/gm, '');

		test('a new pointer position or exit replaces the entire pending update', async () => {
			const section = new EventTarget();
			const style = () => ({
				values: new Map(),
				setProperty(name, value) {
					this.values.set(name, value);
				},
			});
			const letter = Object.assign(new EventTarget(), {
				style: style(),
				toggleAttribute() {},
				getBoundingClientRect: () => ({left: 100, top: 50, width: 10, height: 10}),
			});
			const email = Object.assign(new EventTarget(), {
				style: style(),
				dataset: {},
				href: 'mailto:info@example.com',
				querySelectorAll: () => [letter],
				closest: () => section,
				getBoundingClientRect: () => ({left: 0, top: 0, width: 110, height: 10}),
			});
			const document = Object.assign(new EventTarget(), {
				fonts: {ready: Promise.resolve()},
				querySelector: id => id === '#contact-email' ? email : undefined,
			});
			const frames = new Map();
			let nextFrame = 0;
			vm.runInNewContext(source, {
				document, URL, URLSearchParams, location: new URL('https://example.com/contact'),
				history: {state: null},
				addEventListener() {},
				scrollX: 0,
				scrollY: 0,
				prefersReducedMotion: false,
				ResizeObserver: class {observe() {}},
				requestAnimationFrame(callback) {
					const frame = ++nextFrame;
					frames.set(frame, callback);
					return frame;
				},
				cancelAnimationFrame: frame => frames.delete(frame),
			});
			await document.fonts.ready;

			const move = (x, y, pointerType = 'mouse') => document.dispatchEvent(Object.assign(new Event('pointermove'), {pointerType, pageX: x, pageY: y, clientX: x, clientY: y}));
			const drawFrame = () => {
				for (const [frame, callback] of [...frames]) {
					frames.delete(frame);
					callback();
				}
			};
			const counts = [];
			move(0, 0);
			move(105, 55);
			move(500, 500, 'touch');
			counts.push(frames.size);
			drawFrame();
			assert.equal(letter.style.values.get('--strength'), 1);
			const pointedTilt = email.style.values.get('--tilt-x');
			assert.ok(pointedTilt < 0);
			assert.ok(email.style.values.get('--tilt-y') > 0);
			assert.equal(email.dataset.rainbow, '');

			move(0, 0);
			document.dispatchEvent(new Event('mouseleave'));
			counts.push(frames.size);
			drawFrame();
			assert.equal(letter.style.values.get('--strength'), 0);
			assert.ok(Math.abs(email.style.values.get('--tilt-x')) < Math.abs(pointedTilt));
			assert.equal(email.dataset.rainbow, undefined);

			for (let index = 0; index < 100 && frames.size > 0; index++) {
				drawFrame();
			}

			assert.equal(frames.size, 0);
			assert.deepEqual(counts, [1, 1]);
		});
		"""#)
	}

	@Test
	func `only the current section navigation can scroll after a transition`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import {setImmediate} from 'node:timers/promises';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/site.js', 'utf8').replace(/^import .*\n/gm, '');

		const setup = (state = {openSections: ['first'], scrollPosition: 42}) => {
			const scrolls = [];
			const window = new EventTarget();
			const location = {hash: '#first'};
			class Disclosure {
				constructor(id) {
					this.id = id;
				}

				scrollIntoView() {
					scrolls.push(this.id);
				}
			}

			class Transition {
				completion = Promise.withResolvers();
				finished = this.completion.promise;
			}

			const first = new Disclosure('first');
			const second = new Disclosure('second');
			const sections = new Map([[first.id, first], [second.id, second]]);
			const originalTransition = new Transition();
			let visibleTransitions = [originalTransition];
			const document = Object.assign(new EventTarget(), {
				querySelector: () => undefined,
				querySelectorAll: () => [],
				getElementById: id => sections.get(id),
				getAnimations: () => visibleTransitions,
			});
			vm.runInNewContext(source, {
				console: {log() {}},
				document, window, location, history: {state}, finePointer: {matches: false},
				elementForFragment: fragment => sections.get(fragment.slice(1)),
				HTMLDetailsElement: Disclosure,
				CSSTransition: Transition,
				isMac: true,
				scrollTo: ({top}) => scrolls.push(top),
			});

			return {
				first,
				scrolls,
				originalTransition,
				leave() {
					window.dispatchEvent(new Event('pagehide'));
				},
				navigate(fragment, transitions) {
					visibleTransitions = transitions;
					location.hash = fragment;
					window.dispatchEvent(new Event('hashchange'));
				},
				newTransition: () => new Transition(),
			};
		};

		test('returning to one fragment creates a new section scroll', async () => {
			const page = setup();
			const currentTransition = page.newTransition();
			page.navigate('#second', [page.originalTransition, currentTransition]);
			page.navigate('#first', [page.originalTransition, currentTransition]);
			page.originalTransition.completion.resolve();
			await setImmediate();
			assert.deepEqual(page.scrolls, []);

			currentTransition.completion.resolve();
			await setImmediate();
			assert.deepEqual(page.scrolls, ['first']);
		});

		test('the initial navigation restores its saved scroll position', async () => {
			const page = setup();
			assert.equal(page.first.open, true);
			page.originalTransition.completion.resolve();
			await setImmediate();
			assert.deepEqual(page.scrolls, [42]);
		});

		test('leaving a page retires its pending scroll before a cached return', async () => {
			const page = setup();
			page.leave();
			page.originalTransition.completion.resolve();
			await setImmediate();
			assert.deepEqual(page.scrolls, []);

			page.navigate('#second', []);
			await setImmediate();
			assert.deepEqual(page.scrolls, ['second']);
		});

		test('a fresh disclosure that was closed while opening does not scroll', async () => {
			const page = setup({});
			assert.equal(page.first.open, true);
			page.first.open = false;
			page.originalTransition.completion.reject(new Error('Transition cancelled'));
			await setImmediate();
			assert.deepEqual(page.scrolls, []);
		});
		"""#)
	}

	@Test
	func `only the current audio attempt can open the fallback player`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import {setImmediate} from 'node:timers/promises';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/site.js', 'utf8').replace(/^import .*\n/gm, '');

		const setup = () => {
			const actions = [];
			const plays = [];
			let players = 0;
			const window = new EventTarget();
			const document = Object.assign(new EventTarget(), {querySelector: () => undefined, querySelectorAll: () => []});
			const href = 'https://example.com/pronunciation.m4a';
			class Audio {
				constructor() {
					players++;
				}

				set src(value) {
					assert.equal(value, href);

					// Loading a new source can report the previous source's queued failure before restarting.
					plays.at(-1)?.reject(new DOMException('The first load failed', 'NotSupportedError'));
				}

				play() {
					const playback = Promise.withResolvers();
					plays.push(playback);
					return playback.promise;
				}
			}

			vm.runInNewContext(source, {
				console: {log() {}},
				document, window, history: {}, Audio,
				location: {set href(value) {actions.push(value);}},
				finePointer: {matches: false},
				elementForFragment: () => undefined,
				HTMLDetailsElement: class {},
				isMac: true,
			});

			return {
				actions, plays, href,
				leave: () => window.dispatchEvent(new Event('pagehide')),
				get players() {
					return players;
				},
				click({metaKey = false} = {}) {
					const event = Object.assign(new Event('click', {cancelable: true}), {button: 0, metaKey});
					Object.defineProperty(event, 'target', {
						value: {closest: selector => selector === 'a[href$=".m4a"]' ? {href} : undefined},
					});
					document.dispatchEvent(event);
					return event.defaultPrevented;
				},
			};
		};

		test('the previous source failure cannot navigate after a restart', async () => {
			const audio = setup();
			assert.ok(audio.click());
			assert.ok(audio.click());
			assert.equal(audio.players, 1);
			assert.equal(audio.plays.length, 2);
			audio.plays[1].resolve();
			await setImmediate();
			assert.deepEqual(audio.actions, []);
		});

		test('current playback failure opens the normal link', async () => {
			const audio = setup();
			assert.ok(audio.click());
			audio.plays[0].reject(new DOMException('Playback denied', 'NotAllowedError'));
			await setImmediate();
			assert.deepEqual(audio.actions, [audio.href]);
		});

		test('leaving the page retires the audio fallback', async () => {
			const audio = setup();
			assert.ok(audio.click());
			audio.leave();
			audio.plays[0].reject(new DOMException('Playback denied', 'NotAllowedError'));
			await setImmediate();
			assert.deepEqual(audio.actions, []);

			assert.ok(audio.click());
			audio.plays[1].reject(new DOMException('Playback denied', 'NotAllowedError'));
			await setImmediate();
			assert.deepEqual(audio.actions, [audio.href]);
		});

		test('a modifier click keeps native navigation and a cancellation stays in place', async () => {
			const audio = setup();
			assert.equal(audio.click({metaKey: true}), false);
			assert.equal(audio.plays.length, 0);
			assert.ok(audio.click());
			audio.plays[0].reject(new DOMException('Playback was aborted', 'AbortError'));
			await setImmediate();
			assert.deepEqual(audio.actions, []);
		});
		"""#)
	}

	@Test
	func `latest commits stop waiting when GitHub sends an invalid commit`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';

		const source = fs.readFileSync('public/scripts/now.js', 'utf8').replace(/^import .*\n/gm, '');
		const AsyncFunction = Object.getPrototypeOf(async () => {}).constructor;

		const render = async response => {
			let now = Date.parse('2026-02-01T10:01:00Z');
			const clock = class extends Date {
				static now() {
					return now;
				}
			};
			const list = {
				hidden: false,
				isBusy: true,
				replaceChildren(...rows) {
					this.rows = rows;
				},
				querySelectorAll(selector) {
					assert.equal(selector, 'time[datetime]');
					return (this.rows ?? []).flatMap(row => row.time.children);
				},
				removeAttribute(name) {
					assert.equal(name, 'aria-busy');
					this.isBusy = false;
				},
			};
			const section = {hidden: true};
			const container = {list, closest: () => section};
			const fallback = {hidden: true};
			const elements = {
				'#latest-commits': container,
				'#commit-template': {},
				'#latest-commits-error': fallback,
			};
			const document = {
				querySelector: selector => elements[selector],
				createElement: localName => ({localName}),
			};
			const listeners = new Map();
			const window = {addEventListener: (type, listener) => listeners.set(type, listener)};
			const errors = [];
			const console = {error: error => errors.push(error)};
			const scriptData = () => ({gitHubAccount: 'sindresorhus', commitCount: 6});
			const cloneTemplate = () => ({
				link: {replaceChildren() {}},
				repository: {},
				time: {
					children: [],
					append(timestamp) {
						this.children.push(timestamp);
					},
				},
			});
			const parts = root => root;
			const fetch = async () => response;
			const run = new AsyncFunction('document', 'window', 'console', 'scriptData', 'cloneTemplate', 'parts', 'fetch', 'prerendered', 'Date', source);
			await run(document, window, console, scriptData, cloneTemplate, parts, fetch, undefined, clock);

			const showPageAt = (date, persisted) => {
				now = Date.parse(date);
				listeners.get('pageshow')({persisted});
			};
			return {list, section, fallback, errors, showPageAt};
		};

		const commit = date => ({
			commit: {message: 'Add a calendar view', author: {date}},
			repository: {full_name: 'sindresorhus/calendar'},
			html_url: 'https://github.com/sindresorhus/calendar/commit/abc',
		});

		test('a failed render shows the fallback and clears the loading state', async () => {
			const {list, section, fallback, errors, showPageAt} = await render(Response.json({items: [commit('invalid date')]}));
			assert.equal(errors.length, 1);
			assert.equal(fallback.hidden, false);
			assert.equal(section.hidden, false);
			assert.equal(list.hidden, true);
			assert.equal(list.isBusy, false);
			showPageAt('2026-02-01T10:05:00Z', true);
		});

		test('a healthy response shows its row and refreshes the rendered time after restoration', async () => {
			const date = '2026-02-01T10:00:00Z';
			const {list, section, fallback, errors, showPageAt} = await render(Response.json({items: [commit(date)]}));
			assert.equal(errors.length, 0);
			assert.equal(fallback.hidden, true);
			assert.equal(section.hidden, false);
			assert.equal(list.hidden, false);
			assert.equal(list.isBusy, false);
			assert.equal(list.rows[0].repository.textContent, 'calendar');
			const [timestamp] = list.rows[0].time.children;
			assert.equal(timestamp?.localName, 'time');
			assert.equal(timestamp.dateTime, '2026-02-01T10:00:00.000Z');
			assert.equal(timestamp.textContent, '1 minute ago');
			showPageAt('2026-02-01T10:04:00Z', false);
			assert.equal(timestamp.textContent, '1 minute ago');
			showPageAt('2026-02-01T10:05:00Z', true);
			assert.equal(timestamp.textContent, '5 minutes ago');
		});
		"""#)
	}

	@Test
	func `not found suggestions skip impossible edit distances for long paths`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import {editDistance} from './public/scripts/edit-distance.js';

		const source = fs.readFileSync('public/scripts/not-found.js', 'utf8').replace(/^import .*\n/gm, '');
		const browserScript = new Function('document', 'location', 'scriptData', 'editDistance', source);
		const data = {
			pages: ['/dato', '/dato/privacy', '/dato/privacy-policy', '/apps/ios'].map(path => ({path, label: path})),
			apps: {dato: {feedback: '/feedback?product=Dato'}},
			feedback: '/feedback',
			platformPaths: {'apps/ipad': '/apps/ios'},
		};

		const suggest = pathname => {
			const link = {hidden: true};
			const home = {hidden: false};
			const document = {querySelector: selector => selector === '#closest-page-link' ? link : home};
			const calls = [];
			browserScript(document, new URL(pathname, 'https://sindresorhus.com'), () => data, (first, second) => {
				calls.push(first);
				return editDistance(first, second);
			});
			return {href: link.href, calls};
		};

		test('a long unmatched suffix skips impossible edit distances and suggests the app', () => {
			const {href, calls} = suggest('/dato/' + 'calendar'.repeat(375));
			assert.equal(href, '/dato');
			assert.ok(calls.every(request => request.length < 100), 'Compared a long path to a much shorter candidate.');
		});

		test('short typos and shared words still order candidates by edit distance', () => {
			assert.equal(suggest('/dato/privcay').href, '/dato/privacy');
			assert.equal(suggest('/dato/privacy-' + 'other-'.repeat(30) + 'policy').href, '/dato/privacy-policy');
		});

		test('help and platform aliases still take precedence', () => {
			assert.equal(suggest('/dato/suport').href, '/feedback?product=Dato');
			assert.equal(suggest('/apps/ipad').href, '/apps/ios');
		});
		"""#)
	}

	@Test
	func `demo videos pause when their tab is hidden`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';

		const source = fs.readFileSync('Sources/Website/Components/Scripts/AppMedia.js', 'utf8').replace(/^import .*\n/gm, '');

		const setup = (prefersReducedMotion = false) => {
			const document = new EventTarget();
			document.hidden = false;
			const video = new EventTarget();
			video.parentElement = {dataset: {}};
			video.paused = true;
			video.play = async () => {
				video.paused = false;
			};
			video.pause = () => {
				video.paused = true;
			};

			const observers = [];
			class IntersectionObserver {
				constructor(callback) {
					this.callback = callback;
					this.entries = [];
					observers.push(this);
				}
				observe() {}
				disconnect() {}
				takeRecords() {
					return this.entries.splice(0);
				}
				queue(...ratios) {
					this.entries.push(...ratios.map(intersectionRatio => ({target: video, intersectionRatio})));
				}
				deliver() {
					const entries = this.takeRecords();
					if (entries.length > 0) {
						this.callback(entries);
					}
				}
			}

			let Media;
			const customElements = {define(name, constructor) { Media = constructor; }};
			const HTMLElement = class {
				querySelectorAll() {
					return [video];
				}
			};
			const parts = () => ({scroller: {children: [{}]}});
			new Function('document', 'IntersectionObserver', 'customElements', 'HTMLElement', 'parts', 'prefersReducedMotion', source)(document, IntersectionObserver, customElements, HTMLElement, parts, prefersReducedMotion);
			const media = new Media();
			media.connectedCallback();

			return {
				video,
				media,
				observers,
				show(...ratios) {
					const observer = observers.at(-1);
					observer.queue(...ratios);
					observer.deliver();
				},
				setHidden(hidden) {
					document.hidden = hidden;
					document.dispatchEvent(new Event('visibilitychange'));
				},
			};
		};

		test('the active video stops in the background and resumes on return', () => {
			const {video, show, setHidden} = setup();
			show(0.75);
			assert.equal(video.paused, false);
			setHidden(true);
			assert.equal(video.paused, true);
			setHidden(false);
			assert.equal(video.paused, false);
			video.dispatchEvent(new Event('click'));
			assert.equal(video.paused, true);
			setHidden(true);
			setHidden(false);
			assert.equal(video.paused, true);
		});

		test('an intersection reported while hidden no longer starts the video', () => {
			const {video, show, setHidden} = setup();
			setHidden(true);
			show(0.75);
			assert.equal(video.paused, true);
			show(0.25);
			setHidden(false);
			assert.equal(video.paused, true);
		});

		test('a visitor who prefers reduced motion still controls playback', () => {
			const {video, show, setHidden} = setup(true);
			show(0.75);
			assert.equal(video.paused, true);
			video.dispatchEvent(new Event('click'));
			assert.equal(video.paused, false);
			setHidden(true);
			assert.equal(video.paused, true);
			setHidden(false);
			assert.equal(video.paused, true);
		});

		test('one observer delivery uses the last visibility change', () => {
			const {video, show} = setup(true);
			show(0.75);
			video.dispatchEvent(new Event('click'));
			assert.equal(video.paused, false);

			show(0.25, 0.75);
			assert.equal(video.paused, false);

			show(0.75, 0.25);
			assert.equal(video.paused, true);
		});

		test('a disconnected observer cannot start playback after reconnecting', () => {
			const {video, media, observers, show} = setup();
			const [previousObserver] = observers;
			previousObserver.queue(0.75);
			media.disconnectedCallback();
			media.connectedCallback();

			previousObserver.deliver();
			assert.equal(video.paused, true);

			show(0.75);
			assert.equal(video.paused, false);
		});

		test('reconnecting a playing slide waits for a new visibility sample', () => {
			const {video, media, show, setHidden} = setup();
			const {dataset} = video.parentElement;
			show(0.75);
			video.dispatchEvent(new Event('play'));
			assert.equal(video.paused, false);
			assert.equal(dataset.state, undefined);

			media.disconnectedCallback();
			assert.equal(video.paused, true);
			media.connectedCallback();
			assert.equal(dataset.state, 'paused');
			setHidden(false);
			assert.equal(video.paused, true);
			video.dispatchEvent(new Event('play'));
			assert.equal(dataset.state, 'paused');

			show(0.75);
			video.dispatchEvent(new Event('pause'));
			assert.equal(video.paused, false);
			assert.equal(dataset.state, undefined);

			video.dispatchEvent(new Event('click'));
			media.disconnectedCallback();
			media.connectedCallback();
			show(0.75);
			assert.equal(video.paused, true);
		});
		"""#)
	}

	@Test
	func `the Print Shop cancels a fold when another action takes over`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';

		let source = fs.readFileSync('Sources/Website/Pages/1999/Scripts/PrintShop.js', 'utf8').replace(/^import .*\n/gm, '');
		const connected = source.indexOf('\tconnected() {');
		const controls = source.indexOf("\t\tthis.on(throwAway, 'click'");
		const afterControls = source.indexOf('\t\t// MARK: The banner over the page', controls);
		const disconnected = source.indexOf('\tdisconnected() {', afterControls);
		assert.ok(connected >= 0 && controls > connected && afterControls > controls && disconnected > afterControls);
		// Wire the actual card controls with a ready printout, without running the unrelated printer simulation.
		source = source.slice(0, connected) + `
		connected() {
			const {throwAway, fold, turn, printerCanvas} = this.parts;
			this.#printer = {ink: 1};
			this.#printout = {peeled: [1, 1], rows: [], spec: {texts: ['HI', 'THERE'], graphic: 'none', border: 'none', font: 'block'}};
			${source.slice(controls, afterControls)}
		}
		` + source.slice(disconnected);

		const frames = new Map();
		const timers = new Map();
		const schedule = (queue, callback) => {
			const handle = Symbol();
			queue.set(handle, callback);
			return handle;
		};
		const requestAnimationFrame = callback => schedule(frames, callback);
		const setTimeout = callback => schedule(timers, callback);
		const flush = async queue => {
			for (const [handle, callback] of [...queue]) {
				if (queue.delete(handle)) {
					callback();
					await Promise.resolve();
				}
			}
		};

		const canvas = {getContext: () => ({fillRect() {}})};
		const card = {hidden: true, dataset: {}, scrollCount: 0, scrollIntoView() { this.scrollCount++; }};
		class GeoCitiesElement {
			parts = {card, fold: new EventTarget(), turn: new EventTarget(), throwAway: new EventTarget(), cardFront: canvas, cardInside: canvas, printoutBox: {}, printerCanvas: {focus() {}}};
			on(target, name, callback) { target.addEventListener(name, callback); }
			timeout(milliseconds, callback) {
				const handle = setTimeout(callback);
				return {cancel: () => timers.delete(handle)};
			}
			say() {}
			celebrate() {}
		}
		let PrintShop;
		const customElements = {define(name, constructor) { PrintShop = constructor; }};
		const nextFrame = () => new Promise(resolve => requestAnimationFrame(resolve));
		new Function('GeoCitiesElement', 'customElements', 'requestAnimationFrame', 'cancelAnimationFrame', 'setTimeout', 'clearTimeout', 'nextFrame', 'randomItem', 'clamp', 'hash', source)(GeoCitiesElement, customElements, requestAnimationFrame, handle => frames.delete(handle), setTimeout, handle => timers.delete(handle), nextFrame, items => items[0], (value, minimum, maximum) => Math.min(Math.max(value, minimum), maximum), () => 1);
		const shop = new PrintShop();
		shop.connected();
		const click = part => shop.parts[part].dispatchEvent(new Event('click'));

		click('fold');
		assert.equal(card.dataset.state, '');
		await flush(frames);
		await flush(frames);
		assert.equal(card.dataset.state, 'folding');
		await flush(timers);
		assert.equal(card.dataset.state, 'standing');
		assert.equal(card.scrollCount, 1);

		click('fold');
		await flush(frames);
		click('turn');
		await flush(frames);
		assert.equal(card.dataset.state, 'turning');
		await flush(timers);
		assert.equal(card.dataset.state, 'back');

		click('fold');
		click('throwAway');
		await flush(frames);
		await flush(frames);
		await flush(timers);
		assert.equal(card.hidden, true);
		assert.equal(card.dataset.state, '');
		assert.equal(card.scrollCount, 1);

		shop.parts.fold = new EventTarget();
		shop.connected();
		click('fold');
		await flush(frames);
		shop.disconnected();
		assert.equal(frames.size, 0);
		assert.equal(timers.size, 0);
		assert.equal(card.scrollCount, 1);
		"""#)
	}

	@Test
	func `the teletext decoder owns the request until it finishes or the viewer changes page`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import vm from 'node:vm';

		const source = fs.readFileSync('Sources/Website/Pages/1999/Scripts/TekstTV.js', 'utf8').replace(/^import .*\n/gm, '');
		const element = () => ({
			style: {}, children: [], textContent: '',
			replaceChildren(...children) { this.children = children; },
			append(child) { this.children.push(child); },
		});
		const handlers = new Map();
		const timers = new Map();
		const announcements = [];
		class GeoCitiesElement {
			parts = {header: element(), page: element(), translate: {}};
			on(target, name, handler) {
				if (target === this) {
					handlers.set(name, handler);
				}
			}
			say(message) { announcements.push(message); }
			interval(delay, callback) {
				timers.set(delay, callback);
				return {cancel: () => timers.delete(delay)};
			}
		}
		let television;
		vm.runInNewContext(source, {
			GeoCitiesElement, document: {createElement: element},
			customElements: {define(name, Television) { television = new Television(); }},
			randomInteger: minimum => minimum,
		});
		television.connected();
		const click = (type, dataset) => handlers.get('click')({
			target: {closest: selector => selector === `[data-tekst-tv-${type}]` ? {dataset} : undefined},
		});
		const jump = number => click('jump', {tekstTvJump: String(number)});
		const digit = number => click('digit', {tekstTvDigit: String(number)});
		const tick = count => {
			for (let index = 0; index < count; index++) {
				timers.get(70)();
			}
		};
		const header = () => television.parts.header.children.map(child => child.textContent).join('').replaceAll('\u00A0', ' ');

		jump(101);
		tick(6);
		assert.match(header(), /P101 +NRK +101/);
		jump(150);
		tick(1);
		click('step', {tekstTvStep: '1'});
		assert.match(header(), /P101 +NRK +101/);
		assert.match(announcements.at(-1), /subpage 2 of 3/);
		assert.equal(timers.has(70), false);

		jump(150);
		assert.match(header(), /P150/);
		digit(7);
		assert.match(header(), /P150/);
		tick(6);
		assert.match(header(), /P150 +NRK +150/);
		for (const number of [8, 8, 8]) {
			digit(number);
		}
		assert.match(header(), /P888/);
		tick(40);
		assert.match(header(), /P150 +NRK +150/);
		assert.match(announcements.at(-1), /Page 888 is not on the air/);

		jump(101);
		television.disconnected();
		television.connected();
		assert.equal(timers.has(70), false);
		digit(1);
		assert.match(header(), /P1--/);
		"""#)
	}

	@Test
	func `a pending keygen copy cannot select text from a newer generation`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import vm from 'node:vm';

		let source = fs.readFileSync('Sources/Website/Pages/1999/Scripts/Keygen.js', 'utf8').replace(/^import .*\n/gm, '');
		// Run the actual Generate and Copy controls without setting up the scroller or the other windows.
		const connect = source.indexOf('\tconnected() {');
		const disconnect = source.indexOf('\tdisconnected() {', connect);
		assert.ok(connect >= 0 && disconnect > connect);
		source = source.slice(0, connect) + 'connected() { this.#setUpKeygen(); }\n' + source.slice(disconnect);
		const scroller = source.indexOf('\t\t// The scroller of the keygen');
		const nag = source.indexOf('\t#setUpNag() {', scroller);
		assert.ok(scroller >= 0 && nag > scroller);
		const close = source.lastIndexOf('\n\t}', nag);
		source = source.slice(0, scroller) + source.slice(close);

		const name = {value: ''};
		const selections = [];
		const serial = {value: '', select() { selections.push(this.value); }};
		const writes = [];
		const messages = [];
		const handlers = new Map();
		class GeoCitiesElement {
			parts = {form: {}, copy: {}, name, serial};
			on(target, event, handler) { handlers.set(event, handler); }
			say(message) { messages.push(message); }
			interval() { return {cancel() {}}; }
		}
		vm.runInNewContext(source, {
			GeoCitiesElement, pattern() {}, customElements: {define(type, Keygen) { new Keygen().connected(); }},
			navigator: {clipboard: {writeText(value) {
				const write = Promise.withResolvers();
				writes.push({value, ...write});
				return write.promise;
			}}},
		});
		const generate = value => {
			name.value = value;
			handlers.get('submit')({preventDefault() {}});
		};
		const copy = handlers.get('click');
		generate('Ada');
		const oldFailure = copy();
		const adaSerial = serial.value;
		assert.equal(writes[0].value, adaSerial);
		generate('Grace');
		const previousMessage = messages.at(-1);
		writes[0].reject(new Error('Clipboard unavailable'));
		await oldFailure;
		assert.deepEqual(selections, []);
		assert.equal(messages.at(-1), previousMessage);

		const currentFailure = copy();
		const graceSerial = serial.value;
		assert.notEqual(graceSerial, adaSerial);
		assert.equal(writes[1].value, graceSerial);
		writes[1].reject(new Error('Clipboard unavailable'));
		await currentFailure;
		assert.deepEqual(selections, [graceSerial]);

		const oldSuccess = copy();
		generate('Katherine');
		const currentSuccess = copy();
		writes[3].resolve();
		await currentSuccess;
		assert.match(messages.at(-1), /Copied!/);
		const messageCount = messages.length;
		writes[2].resolve();
		await oldSuccess;
		assert.equal(messages.length, messageCount);

		const firstAttempt = copy();
		const latestAttempt = copy();
		writes[5].resolve();
		await latestAttempt;
		writes[4].reject(new Error('Clipboard unavailable'));
		await firstAttempt;
		assert.deepEqual(selections, [graceSerial]);
		assert.match(messages.at(-1), /Copied!/);
		"""#)
	}

	@Test
	func `the neon sign cancels its ambient flicker during a kick or when hidden`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import vm from 'node:vm';

		const source = fs.readFileSync('Sources/Website/Pages/1999/Scripts/NeonSign.js', 'utf8').replace(/^import .*\n/gm, '');
		const letters = [...'Sindre'].map(textContent => ({textContent, dataset: {}}));
		const sign = {dataset: {}, querySelectorAll: () => letters, animate() {}};
		const scheduled = new Map();
		let setVisible;
		let kick;
		class GeoCitiesElement {
			parts = {sign};
			watchVisibility(target, handler) {
				const state = {isVisible: false};
				setVisible = isVisible => {
					state.isVisible = isVisible;
					handler(isVisible);
				};
				return state;
			}
			timeout(delay, callback) {
				assert.equal(scheduled.has(delay), false);
				scheduled.set(delay, callback);
				return {cancel: () => scheduled.delete(delay)};
			}
			wait(delay) {
				return new Promise(resolve => this.timeout(delay, resolve));
			}
			on(target, name, handler) { kick = handler; }
			say() {}
		}
		const fire = async delay => {
			const callback = scheduled.get(delay);
			assert.ok(scheduled.delete(delay), `No timer for ${delay} ms`);
			callback();
			await new Promise(setImmediate);
		};
		vm.runInNewContext(source, {
			GeoCitiesElement,
			customElements: {define(name, NeonSign) { new NeonSign().connected(); }},
			randomItem: items => items[3],
			randomBetween: minimum => minimum,
			shuffled: () => ['dark'],
		});

		setVisible(true);
		await fire(900);
		assert.equal(letters[3].dataset.state, 'off');
		const blackout = kick();
		assert.equal(scheduled.has(50), false);
		assert.ok(letters.every(letter => letter.dataset.state === 'off'));
		await fire(500);
		for (const letter of letters) {
			await fire(60);
			assert.equal(letter.dataset.state, undefined);
		}
		await blackout;

		await fire(900);
		assert.equal(letters[3].dataset.state, 'off');
		setVisible(false);
		assert.equal(letters[3].dataset.state, undefined);
		assert.equal(scheduled.size, 0);
		setVisible(true);
		assert.deepEqual([...scheduled.keys()], [900]);
		"""#)
	}

	@Test
	func `a camera PNG keeps the number of the photo it captured`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import vm from 'node:vm';

		const source = fs.readFileSync('Sources/Website/Pages/1999/Scripts/HandheldCamera.js', 'utf8');
		const start = source.indexOf("this.on(pngButton, 'click'");
		const end = source.indexOf('// The stamps on a photo', start);
		assert.ok(start >= 0 && end > start);
		const state = {selected: 0};
		const album = [{}, {}];
		const composed = [];
		const downloads = [];
		let click;
		let finishEncoding;
		const document = {
			createElement(tag) {
				if (tag === 'a') {
					return {click() { downloads.push(this.download); }};
				}

				return {
					getContext: () => ({drawImage() {}}),
					toBlob(callback) { finishEncoding = callback; },
				};
			},
		};
		vm.runInNewContext(`
			(function () { ${source.slice(start, end)} }).call(camera);
		`, {
			state, album, document, pngButton: {}, width: 128, height: 112,
			camera: {on(target, name, handler) { click = handler; }, say() {}},
			paintShades() {},
			compose(photo, number) {
				composed.push([photo, number]);
				return {pixels: []};
			},
			URL: {createObjectURL: () => 'blob:photo'},
			setTimeout() {},
		});
		click();
		state.selected = 1;
		finishEncoding({});
		assert.deepEqual(composed, [[album[0], 1]]);
		assert.deepEqual(downloads, ['camera-photo-01.png']);
		"""#)
	}

	@Test
	func `Handheld Camera restarts music with a fresh playback clock`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import vm from 'node:vm';

		const source = fs.readFileSync('Sources/Website/Pages/1999/Scripts/HandheldCamera.js', 'utf8');
		const start = source.indexOf('const music = {');
		const end = source.indexOf('// The race: 100 meters', start);
		assert.ok(start >= 0 && end > start);
		const timers = new Map();
		const announcements = [];
		const pressed = [];
		const playedNotes = [];
		const musicEvents = [];
		const audio = {context: {currentTime: 10}, output: {}, start: sound => Boolean(sound)};
		const outputs = [];
		class GainNode {
			constructor(context) {
				assert.equal(context, audio.context);
				outputs.push(this);
			}
			connect(destination) { this.destination = destination; }
			disconnect() { this.destination = undefined; }
		}
		let soundAvailable = true;
		const setInterval = (callback, delay) => {
			assert.equal(delay, 25);
			const handle = Symbol();
			timers.set(handle, callback);
			return handle;
		};
		const clearInterval = handle => timers.delete(handle);
		const camera = {
			interval(delay, callback) {
				const handle = setInterval(callback, delay);
				return {cancel: () => clearInterval(handle)};
			},
			sound: () => soundAvailable,
			say: message => announcements.push(message),
			music: isPlaying => musicEvents.push(isPlaying),
		};
		const playback = vm.runInNewContext(`
			(function () {
				${source.slice(start, end)}
				return {startMusic, stopMusic, currentStep};
			}).call(camera);
		`, {
			camera, audio, GainNode, setInterval, clearInterval,
			song: {tempo: 120, melody: Array(16).fill(0), bass: [], kick: [], snare: [], hat: []},
			melodyNotes: [523.25], tone: (frequency, start, duration, {output}) => playedNotes.push({frequency, output}),
			setSound() {}, loop: {start() {}},
			musicPlayButton: {setAttribute(name, value) { pressed.push(value); }},
		});
		const tick = () => timers.values().next().value();

		playback.startMusic();
		assert.equal(timers.size, 1);
		assert.equal(playback.currentStep(), -1);
		tick();
		audio.context.currentTime = 10.1;
		assert.equal(playback.currentStep(), 0);
		assert.equal(outputs.length, 1);
		assert.equal(playedNotes[0].output, outputs[0]);
		assert.equal(outputs[0].destination, audio.output);
		playback.stopMusic();
		playback.stopMusic();
		assert.equal(timers.size, 0);
		assert.equal(playback.currentStep(), -1);
		assert.equal(outputs[0].destination, undefined);

		soundAvailable = false;
		playback.startMusic();
		assert.equal(timers.size, 0);
		assert.equal(outputs.length, 1);
		assert.match(announcements.at(-1), /no sound/);
		soundAvailable = true;
		audio.context.currentTime = 20;
		playback.startMusic();
		tick();
		audio.context.currentTime = 20.1;
		assert.equal(playback.currentStep(), 0);
		assert.deepEqual(playedNotes.map(note => note.frequency), [523.25, 523.25]);
		assert.equal(outputs.length, 2);
		assert.equal(playedNotes[1].output, outputs[1]);
		assert.equal(outputs[1].destination, audio.output);
		playback.stopMusic();
		assert.equal(timers.size, 0);
		assert.equal(outputs[1].destination, undefined);
		assert.deepEqual(musicEvents, [true, false, true, false]);
		assert.deepEqual(pressed, ['true', 'false', 'true', 'false']);
		"""#)
	}

	@Test
	func `minute displays refresh on restoration and stop when disconnected`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import vm from 'node:vm';

		let now = Date.parse('2026-11-15T04:12:30Z');
		const window = new EventTarget();
		const timers = new Map();
		const constructors = new Map();
		class HTMLElement {
			parts = Object.fromEntries(['value', 'detail', 'text', 'time'].map(name => [name, {
				parentElement: this,
				getAttribute: () => name,
			}]));
			icon = {href: {baseVal: '/icons.svg#moon'}};
			dataset = {config: JSON.stringify({utcOffsetMinutes: 0, statuses: [
				{beforeHour: 7, state: 'asleep', icon: 'moon', text: 'Asleep'},
				{beforeHour: 24, state: 'awake', icon: 'sun', text: 'Awake'},
			]})};
			getAttribute() { return 'utc-time'; }
			querySelectorAll() { return Object.values(this.parts); }
			querySelector() { return this.icon; }
		}
		const context = vm.createContext({
			window, document: {}, navigator: {}, matchMedia: () => ({matches: false}),
			AbortController, HTMLElement,
			Date: class extends Date {
				constructor(...arguments_) { super(...(arguments_.length ? arguments_ : [now])); }
			},
			customElements: {define(name, constructor) { constructors.set(name, constructor); }},
			setTimeout(callback, delay) {
				const handle = Symbol();
				timers.set(handle, {callback, delay});
				return handle;
			},
			clearTimeout: handle => timers.delete(handle),
		});
		vm.runInContext(fs.readFileSync('public/scripts/dom.js', 'utf8').replace(/^export /gm, ''), context);
		for (const name of ['LiveFact', 'AwakeStatus']) {
			vm.runInContext(fs.readFileSync(`Sources/Website/Components/Scripts/${name}.js`, 'utf8').replace(/^import .*\n/gm, ''), context);
		}
		const clock = new (constructors.get('live-fact'))();
		const awake = new (constructors.get('awake-status'))();
		const showPage = persisted => window.dispatchEvent(Object.assign(new Event('pageshow'), {persisted}));
		const delays = () => [...timers.values()].map(timer => timer.delay);
		clock.connectedCallback();
		awake.connectedCallback();
		assert.equal(clock.parts.value.textContent, '04:12 UTC');
		assert.equal(awake.dataset.state, 'asleep');
		assert.deepEqual(delays(), [30_000, 30_000]);

		now = Date.parse('2026-11-16T08:03:12Z');
		showPage(false);
		assert.equal(clock.parts.value.textContent, '04:12 UTC');
		showPage(true);
		assert.equal(clock.parts.value.textContent, '08:03 UTC');
		assert.equal(awake.parts.time.textContent, '08:03 my time');
		assert.equal(awake.dataset.state, 'awake');
		assert.deepEqual(delays(), [48_000, 48_000]);

		clock.disconnectedCallback();
		awake.disconnectedCallback();
		now = Date.parse('2026-11-16T12:06:00Z');
		showPage(true);
		assert.equal(timers.size, 0);
		assert.equal(clock.parts.value.textContent, '08:03 UTC');
		assert.equal(awake.parts.time.textContent, '08:03 my time');
		clock.connectedCallback();
		assert.equal(clock.parts.value.textContent, '12:06 UTC');
		assert.deepEqual(delays(), [60_000]);
		clock.disconnectedCallback();
		"""#)
	}

	@Test
	func `the app navigation updates its section offset when the window changes size`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';

		const source = fs.readFileSync('Sources/Website/Components/Scripts/AppSecondaryNavigation.js', 'utf8').replace(/^import .*\n/gm, '');

		test('the active section in both menus and the observer follow the short-screen scroll padding', () => {
			const links = [{hash: '#first'}, {hash: '#second'}];
			const mobileLinks = links.map(link => ({...link}));
			const headings = new Map(links.map((link, index) => [link.hash, {
				index,
				compareDocumentPosition(other) {
					return index < other.index ? 4 : 2;
				},
				getBoundingClientRect() {
					return {top: index === 0 ? 12 : 60};
				},
			}]));
			const header = {};
			const window = new EventTarget();
			const document = {getElementById: () => undefined};
			const observers = [];
			let scrollPaddingTop = '88px';
			class IntersectionObserver {
				constructor(callback, options) {
					this.report = callback;
					this.rootMargin = options.rootMargin;
					observers.push(this);
				}
				observe() {}
				disconnect() {
					this.disconnected = true;
				}
			}

			let Navigation;
			const customElements = {define(name, constructor) { Navigation = constructor; }};
			const HTMLElement = class {
				closest() {
					return header;
				}
			};
			const browser = {
				document,
				IntersectionObserver,
				customElements,
				HTMLElement,
				partList: (root, name) => {
					assert.equal(name, 'sectionLink');
					return root === header ? mobileLinks : links;
				},
				elementForFragment: fragment => headings.get(fragment),
				getComputedStyle: () => ({scrollPaddingTop}),
				addEventListener: window.addEventListener.bind(window),
				Node: {DOCUMENT_POSITION_FOLLOWING: 4},
			};
			new Function(...Object.keys(browser), source)(...Object.values(browser));
			const navigation = new Navigation();
			navigation.connectedCallback();
			observers[0].report();
			assert.deepEqual(links.map(link => link.ariaCurrent), [null, 'location']);
			assert.deepEqual(mobileLinks.map(link => link.ariaCurrent), [null, 'location']);

			scrollPaddingTop = '8px';
			window.dispatchEvent(new Event('resize'));
			assert.deepEqual(links.map(link => link.ariaCurrent), ['location', null]);
			assert.deepEqual(mobileLinks.map(link => link.ariaCurrent), ['location', null]);
			assert.equal(observers.length, 2);
			assert.equal(observers[0].disconnected, true);
			assert.equal(observers[1].rootMargin, '-28px 0px 0px 0px');

			window.dispatchEvent(new Event('resize'));
			assert.equal(observers.length, 2);
			navigation.disconnectedCallback();
			assert.equal(observers[1].disconnected, true);
		});
		"""#)
	}

	@Test
	func `hidden feedback suggestions clear their announced count`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';

		const source = fs.readFileSync('Sources/Website/Components/Scripts/FAQSuggestions.js', 'utf8').replace(/^import .*\n/gm, '');
		const wordsSource = fs.readFileSync('public/scripts/words.js', 'utf8');
		const {wordMatcher} = await import('data:text/javascript,' + encodeURIComponent(wordsSource));

		test('the count follows the visible answers, and dismiss leaves crash help active', () => {
			const attachment = {type: 'file', files: []};
			const form = Object.assign(new EventTarget(), {elements: [attachment]});
			const message = Object.assign(new EventTarget(), {
				form,
				focus() {
					this.focused = true;
				},
			});
			const parts = {
				panel: {hidden: true},
				list: {
					renderCount: 0,
					replaceChildren(...items) {
						this.renderCount++;
						this.items = items;
					},
				},
				crashWarning: {},
				macCrashReportSteps: {},
				appName: {},
				count: {textContent: ''},
				dismiss: new EventTarget(),
				attachFiles: new EventTarget(),
			};
			let Suggestions;
			let pending;
			const browser = {
				customElements: {
					define(_name, constructor) {
						Suggestions = constructor;
					},
				},
				HTMLElement: class {
					getAttribute() {}
				},
				document: {getElementById: () => message},
				window: new EventTarget(),
				parts: element => element instanceof Suggestions ? parts : element,
				cloneTemplate: () => ({link: {}, label: {remove() {}}, question: {}}),
				wordMatcher,
				isMac: false,
				scriptData: () => ({
					apps: [],
					generalQuestions: [
						{question: 'How do I synchronize?', url: '/faq#sync', questionWords: ['synchronize'], extraWords: []},
						{question: 'Can I get a refund?', url: '/faq#refund', questionWords: ['refund'], extraWords: []},
					],
					stopwords: [],
					wordPatterns: {apostrophe: "'", menuBar: 'menu bar', word: '[a-z]{3,}'},
					wordForms: {endings: [''], vowelEndings: [], stemSteps: []},
				}),
				setTimeout(callback) {
					pending = callback;
				},
				clearTimeout() {
					pending = undefined;
				},
			};
			new Function(...Object.keys(browser), source)(...Object.values(browser));
			new Suggestions().connectedCallback();

			const type = text => {
				message.value = text;
				message.dispatchEvent(new Event('input'));
			};

			type('Synchronize');
			pending();
			assert.equal(parts.panel.hidden, false);
			assert.equal(parts.count.textContent, '1 related help answer');

			type('Synchronize refund');
			pending();
			assert.equal(parts.list.renderCount, 1);
			assert.equal(parts.panel.hidden, false);

			type('');
			pending();
			assert.equal(parts.panel.hidden, true);
			assert.equal(parts.count.textContent, '');

			type('Synchronize');
			pending();
			assert.equal(parts.list.renderCount, 2);
			assert.equal(parts.count.textContent, '1 related help answer');

			type('The app crashes');
			parts.dismiss.dispatchEvent(new Event('click'));
			assert.equal(parts.panel.hidden, true);
			assert.equal(parts.count.textContent, '');
			assert.equal(message.focused, true);
			pending();
			assert.equal(parts.panel.hidden, true);
			assert.equal(parts.crashWarning.hidden, false);

			attachment.files = [{name: 'Crash.ips'}];
			form.dispatchEvent(new Event('change'));
			pending();
			assert.equal(parts.crashWarning.hidden, true);
		});
		"""#)
	}

	@Test
	func `the physical Mac power button does not queue another shutdown alert`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		test('a second Power press while the prompt is open cannot show a stale prompt after shutdown', async () => {
			const source = fs.readFileSync('public/scripts/geocities-mac.js', 'utf8');
			const alertScript = source.slice(source.indexOf('let alertQueue'), source.indexOf('// The menu bar:'));
			const powerScript = source.slice(source.indexOf('const shutDown ='), source.indexOf("speakersButton.addEventListener('click'"));
			const control = () => Object.assign(new EventTarget(), {dataset: {}, focus() {}});
			const powerButton = control();
			const alertBox = Object.assign(control(), {hidden: true});
			const alertButtons = {
				children: [],
				replaceChildren() { this.children = []; },
				append(button) { this.children.push(button); },
				get lastElementChild() { return this.children.at(-1); },
			};
			const session = {power: 'on'};
			const click = button => button.dispatchEvent(new Event('click'));
			const settle = () => new Promise(resolve => setImmediate(resolve));
			vm.runInNewContext(alertScript + powerScript, {
				powerButton, alertBox, alertButtons, session, clearTimeout,
				alertIcon: {}, alertText: {}, alertDetail: {}, desktop: {}, status: {}, settings: {},
				document: {}, buttonTemplate: {}, cloneTemplate: control,
				drawSpriteOnCanvas() {}, focusSomething() {}, beep() {}, announce() {},
				turnOff() { session.power = 'off'; },
			});

			click(powerButton);
			await settle();
			assert.equal(alertBox.hidden, false);
			click(powerButton);
			await settle();

			const shutDown = alertButtons.lastElementChild;
			assert.equal(shutDown.textContent, 'Shut Down');
			click(shutDown);
			await settle();
			assert.equal(session.power, 'off');
			assert.equal(alertBox.hidden, true);
		});
		"""#)
	}

	@Test
	func `leaving the 1999 page cancels a pending jukebox play`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		test('a pending Play stays canceled when the tab becomes visible before audio wakes', async () => {
			const source = fs.readFileSync('public/scripts/geocities.js', 'utf8');
			const script = source.slice(source.indexOf('// The jukebox plays'), source.indexOf('// The pop-up:'));
			const play = new EventTarget();
			const stop = Object.assign(new EventTarget(), {disabled: true});
			const status = {};
			const parts = {
				'#geocities-midi-tune': new EventTarget(),
				'#geocities-midi-play': play,
				'#geocities-midi-stop': stop,
				'#geocities-midi-status': status,
			};
			const document = Object.assign(new EventTarget(), {hidden: false, querySelector: selector => parts[selector]});
			const pending = [];
			const settle = () => new Promise(resolve => setImmediate(resolve));
			vm.runInNewContext(script, {
				document, CustomEvent, clearTimeout,
				tunes: [{file: 'test', title: 'Test', tempo: 60, speedUp: 1, notes: [[0, 1]]}],
				setTimeout() { return 1; },
				AudioContext: class {
					currentTime = 0;
					resume() {
						const request = Promise.withResolvers();
						pending.push(request);
						return request.promise;
					}
					suspend() {}
				},
				GainNode: class { connect(node) { return node; } },
				BiquadFilterNode: class { connect() {} },
			});

			play.dispatchEvent(new Event('click'));
			for (const hidden of [true, false]) {
				document.hidden = hidden;
				document.dispatchEvent(new Event('visibilitychange'));
			}

			pending[0].resolve();
			await settle();
			assert.equal(stop.disabled, true);
			assert.equal(status.textContent, 'Stopped, as you left the page.');

			play.dispatchEvent(new Event('click'));
			pending[1].resolve();
			await settle();
			assert.equal(stop.disabled, false);
			assert.equal(status.textContent, 'Now playing: test (Test) ♪');
		});
		"""#)
	}

	@Test
	func `the Windows startup screen gives input to the current operation`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import {getEventListeners} from 'node:events';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/geocities-windows.js', 'utf8');
		const startup = source.slice(source.indexOf('// Restart shows the startup screen'), source.indexOf('// The 3D Maze screen saver:'));
		const standby = source.slice(source.indexOf('// Stand by turns the screen black'), source.indexOf('// MS-DOS mode: Windows goes away'));
		const settle = () => new Promise(resolve => setImmediate(resolve));
		const setUp = () => {
			const boot = Object.assign(new EventTarget(), {dataset: {}, focus() {}});
			const bootText = {};
			const elements = {'#geocities-win-boot': boot, '#geocities-win-boot-text': bootText, '#geocities-win-boot-logo': {}};
			const windows = [];
			const waits = [];
			const context = vm.createContext({
				document: {querySelector: selector => elements[selector]},
				tray: {}, backgroundTasks: new Set(), startButton: {}, clearTimeout,
				closeStartMenu() {}, closeAllWindows() {}, leaveDosMode() {}, setBusy() {},
				openWindow(name) { windows.push(name); },
				wait(milliseconds) {
					const {promise, resolve} = Promise.withResolvers();
					waits.push({milliseconds, resolve});
					return promise;
				},
			});
			vm.runInContext(startup + standby, context);
			return {
				bootText, windows, waits,
				restart: () => vm.runInContext('restart()', context),
				standBy: () => vm.runInContext('standBy()', context),
				press: key => boot.dispatchEvent(Object.assign(new Event('keydown'), {key})),
				tap: () => boot.dispatchEvent(new Event('click')),
				listenerCounts: () => ['keydown', 'click'].map(type => getEventListeners(boot, type).length),
			};
		};

		test('Escape skips a restart but wakes a machine in standby', async () => {
			const machine = setUp();
			const restart = machine.restart();
			machine.press('Escape');
			assert.deepEqual(machine.windows, ['logon']);
			machine.waits.shift().resolve();
			await restart;
			assert.deepEqual(machine.windows, ['logon']);

			const standby = machine.standBy();
			machine.press('Escape');
			await settle();
			assert.equal(machine.bootText.textContent, 'Windows is resuming…');
			assert.deepEqual(machine.windows, ['logon']);
			assert.equal(machine.waits[0].milliseconds, 2500);
			machine.waits.shift().resolve();
			await settle();
			assert.match(machine.bootText.textContent, /could not resume from standby/);
			machine.waits.shift().resolve();
			await standby;
			assert.match(machine.bootText.textContent, /ScanDisk/);
		});

		test('a wake by key or tap retires both input paths', async () => {
			for (const wake of [machine => machine.press('Enter'), machine => machine.tap()]) {
				const machine = setUp();
				const initialListeners = machine.listenerCounts();
				machine.standBy();
				wake(machine);
				await settle();
				assert.equal(machine.bootText.textContent, 'Windows is resuming…');
				assert.deepEqual(machine.listenerCounts(), initialListeners);
			}
		});
		"""#)
	}

	@Test
	func `the 1999 download status stays current when an animation frame is delayed`() async throws {
		try await Self.runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/geocities.js', 'utf8');
		const script = source.slice(source.indexOf('// The downloads take forever'), source.indexOf('// The Display Properties:'));
		const setUp = () => {
			const frames = [];
			let progress;
			let textNodes = [];
			const status = {
				get textContent() { return textNodes.map(node => node.data).join(''); },
				set textContent(data) { textNodes = [{data}]; },
				replaceChildren(...nodes) { textNodes = nodes; },
			};
			const cancel = new EventTarget();
			const files = ['waffles.txt', 'glitter.exe'].map(download => Object.assign(new EventTarget(), {dataset: {download}}));
			const elements = {
				'#geocities-download': {},
				'#geocities-download-title': {},
				'#geocities-download-text': status,
				'#geocities-download-bar': {style: {}},
				'#geocities-download-time': {},
				'#geocities-download-cancel': cancel,
			};
			const document = Object.assign(new EventTarget(), {
				querySelector: selector => elements[selector],
				querySelectorAll: () => files,
				createTextNode: data => ({data}),
			});
			vm.runInNewContext(script, {
				document,
				requestAnimationFrame(callback) { frames.push(callback); },
				setInterval(callback) { progress = callback; return 1; },
				clearInterval() { progress = undefined; },
			});
			return {
				status, cancel, frames,
				download: index => files[index].dispatchEvent(new Event('click')),
				finish() {
					while (progress) {
						progress();
					}
				},
			};
		};

		test('a finished download keeps its result when the first frame arrives late', () => {
			const page = setUp();
			page.download(0);
			page.finish();
			assert.equal(page.cancel.textContent, 'Close');
			assert.match(page.status.textContent, /^Download complete!/);
			page.frames.shift()();
			assert.match(page.status.textContent, /^Download complete!/);
		});

		test('starting a replacement keeps the old first frame from writing its status', () => {
			const page = setUp();
			page.download(0);
			page.download(1);
			page.frames.shift()();
			assert.equal(page.status.textContent, '');
			page.frames.shift()();
			assert.match(page.status.textContent, /^Saving glitter\.exe/);
		});
		"""#)
	}

	/**
	Runs a Node harness against the original browser scripts. Local Swift-only runs can skip it when Node is absent.
	*/
	private static func runNode(_ harness: String) async throws {
		do {
			let result = try await Subprocess.run(
				.name("node"),
				arguments: Arguments(["--input-type=module"]),
				workingDirectory: FilePath(Project.website.root.path(percentEncoded: false)),
				input: .string(harness),
				output: .string(limit: 100_000),
				error: .string(limit: 100_000)
			)
			let diagnostics = [result.standardOutput, result.standardError].compactMap(\.self).joined(separator: "\n")
			#expect(result.terminationStatus.isSuccess, "\(diagnostics)")
		} catch let error as SubprocessError where error.code == .executableNotFound && ProcessInfo.processInfo.environment["CI"] == nil {
			return
		}
	}
}
