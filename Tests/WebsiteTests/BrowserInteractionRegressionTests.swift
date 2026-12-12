import Testing

struct BrowserInteractionRegressionTests {
	@Test
	func `feedback links submit one normalized product field`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';

		const source = fs.readFileSync('public/scripts/feedback.js', 'utf8');
		const formScript = source.slice(source.indexOf('function addHiddenField('), source.indexOf('// --- Email typos ---'));
		const AsyncFunction = Object.getPrototypeOf(async () => {}).constructor;
		const addFields = new AsyncFunction('document', 'parameters', 'product', 'appMetadata', 'form', `${formScript}\nawait addHiddenFields(form);`);

		test('the first product picks the app and contributes exactly one value', async () => {
			const fields = [];
			const form = {
				elements: {namedItem: name => fields.find(field => field.name === name)},
				append: input => fields.push(input),
			};
			const document = {createElement: () => ({})};
			const parameters = new URLSearchParams('product=dato&product=aiko&timestamp=old&referrer=Help&referrer=Duplicate');
			await addFields(document, parameters, 'Dato', 'App version', form);

			assert.deepEqual(fields.filter(field => field.name === 'product').map(field => field.value), ['Dato']);
			assert.deepEqual(fields.filter(field => field.name === 'timestamp').map(field => field.value), ['']);
			assert.deepEqual(fields.filter(field => field.name === 'referrer').map(field => field.value), ['Help']);
		});
		"""#)
	}

	@Test
	func `copy link fallback navigates to the section already in the address`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('public/scripts/site.js', 'utf8').replace(/^import .*\n/gm, '');

		test('a rejected clipboard write activates even the current fragment', async () => {
			const clicks = [];
			const destinations = [];
			const location = {
				get hash() {return '#faq';},
				set hash(value) {
					// The browser does not navigate when the fragment matches the current one.
					if (value !== this.hash) {
						destinations.push(value);
					}
				},
				set href(value) {destinations.push(value);},
			};
			vm.runInNewContext(source, {
				console: {log() {}}, location, history: {},
				copy: async () => false,
				elementForFragment: () => undefined,
				HTMLDetailsElement: class {},
				finePointer: {matches: false}, isMac: true,
				window: {addEventListener() {}},
				document: {
					querySelector: () => undefined,
					addEventListener(type, handler) {
						if (type === 'click') {
							clicks.push(handler);
						}
					},
				},
			});
			const link = {href: 'https://example.com/dato?from=help#faq', hash: '#faq'};
			const event = {
				target: {closest: selector => selector === '[data-copy-link]' ? link : undefined},
				button: 0,
				preventDefault() {},
			};

			for (const handle of clicks) {
				await handle(event);
			}

			assert.deepEqual(destinations, [link.href]);
		});
		"""#)
	}

	@Test
	func `reconnecting the npm list preserves its original package order and search link`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';
		import {filterByWords, searchKey} from './public/scripts/edit-distance.js';

		const source = fs.readFileSync('Sources/Website/Components/Scripts/NPMPackageList.js', 'utf8').replace(/^import .*\n/gm, '');
		const makeList = () => {
			const control = () => ({value: '', listeners: new Map(), addEventListener(type, handler) {this.listeners.set(type, handler);}});
			const filter = control();
			const showMore = control();
			const npmSearch = {href: 'https://www.npmjs.com/search?q=maintainer%3Aexample'};
			const changes = {orders: 0, hidden: 0};
			const rows = ['first', 'second', 'third'].map(name => ({
				parts: {text: {textContent: name}, link: {textContent: name, focus() {this.focused = true;}}},
				get hidden() {return this.hiddenValue ?? false;},
				set hidden(value) {this.hiddenValue = value; changes.hidden++;},
			}));
			let Component;
			vm.runInNewContext(source, {
				HTMLElement: class {getAttribute() {return '2';}},
				customElements: {define: (_name, constructor) => {Component = constructor;}},
				parts: element => element.parts,
				partList: () => rows,
				filterByWords, searchKey, URL,
				history: {replaceState() {}},
				document: {createTreeWalker: () => ({nextNode: () => false})},
				NodeFilter: {SHOW_TEXT: 4},
				CSS: {highlights: new Map()},
				Highlight: class {},
			});
			const element = new Component();
			const list = {children: rows, append(...nextRows) {changes.orders++; rows.splice(0, rows.length, ...nextRows);}};
			element.parts = {filter, npmSearch, showMore, status: {}, list};
			element.connectedCallback();
			const change = value => {
				filter.value = value;
				filter.listeners.get('input')();
			};
			return {element, rows, npmSearch, change, changes, showMore: () => showMore.listeners.get('click')()};
		};

		test('clearing the filter after a move restores download order', () => {
			const {element, rows, change} = makeList();
			change('third');
			assert.equal(rows[0].parts.link.textContent, 'third');
			element.connectedCallback();
			change('');

			assert.deepEqual(rows.map(row => row.parts.link.textContent), ['first', 'second', 'third']);
		});

		test('a move while the fallback is visible does not add the old query to a new one', () => {
			const {element, npmSearch, change} = makeList();
			change('unlisted-package');
			element.connectedCallback();
			change('missing-library');

			assert.equal(new URL(npmSearch.href).searchParams.get('q'), 'maintainer:example missing-library');
		});

		test('loading the next batch touches only the new visible row and focuses its link', () => {
			const {changes, rows, showMore} = makeList();
			assert.equal(rows[2].hidden, 'until-found');
			changes.orders = 0;
			changes.hidden = 0;
			showMore();

			assert.equal(rows[2].hidden, false);
			assert.equal(rows[2].parts.link.focused, true);
			assert.deepEqual(changes, {orders: 0, hidden: 1});
		});
		"""#)
	}

	@Test
	func `attachment previews follow the attached files`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';

		const source = fs.readFileSync('Sources/Website/Components/Scripts/AttachmentPicker.js', 'utf8').replace(/^import .*\n/gm, '');

		const makePicker = () => {
			const scans = {picker: 0, chips: 0};
			const sizeLimit = 10_000_000;
			const input = new EventTarget();
			input.files = [];
			input.form = new EventTarget();
			input.focus = () => { input.focused = true; };
			input.setCustomValidity = message => { input.validationMessage = message; };
			const fileList = {
				children: [],
				append(chip) {
					chip.parentElement = this;
					this.children.push(chip);
				},
				replaceChildren() {
					this.children = [];
				},
			};
			const pick = file => {
				input.files = [file];
				input.dispatchEvent(new Event('change'));
			};
			const requestedThumbnails = [];
			const releasedThumbnails = [];
			const warning = 'This file is too large.';
			const window = new EventTarget();
			let Component;
			vm.runInNewContext(source, {
				HTMLElement: class extends EventTarget {getAttribute() {return String(sizeLimit);}},
				AbortController,
				Event,
				customElements: {define: (_name, constructor) => {Component = constructor;}},
				parts: element => {
					scans[element.parts.input ? 'picker' : 'chips']++;
					return element.parts;
				},
				partList: (container, name) => container.children.map(chip => chip.parts[name]),
				window,
				URL: {
					createObjectURL(file) {
						requestedThumbnails.push(file);
						return `blob:${file.name}`;
					},
					revokeObjectURL(url) {
						releasedThumbnails.push(url);
					},
				},
				DataTransfer: class {
					files = [];
					items = {add: file => this.files.push(file)};
				},
				cloneTemplate: () => {
					const thumbnail = new EventTarget();
					thumbnail.remove = () => { thumbnail.removed = true; };
					thumbnail.replaceWith = icon => { thumbnail.replacement = icon; };
					const removeButton = new EventTarget();
					removeButton.focus = () => { removeButton.focused = true; };
					return {
						dataset: {},
						remove() {
							fileList.children.splice(fileList.children.indexOf(this), 1);
						},
						parts: {
							thumbnail,
							fileIcon: {remove() {this.removed = true;}},
							removeButton,
							nameStart: {}, nameEnd: {}, size: {}, tooLargeNotice: {textContent: warning},
						},
					};
				},
			});
			const element = new Component();
			element.parts = {input, fileList, summary: {}};
			element.connectedCallback();
			return {element, scans, sizeLimit, input, fileList, pick, requestedThumbnails, releasedThumbnails, warning, window};
		};

		test('picking files only scans the new chips for controls', () => {
			const {pick, fileList, scans} = makePicker();
			for (let index = 0; index < 12; index++) {
				pick({name: `image ${index}.jpg`, size: 1, type: 'image/jpeg'});
			}

			assert.equal(fileList.children.length, 12);
			assert.equal(scans.picker, 1);
			assert.equal(scans.chips, 12);
		});

		test('each oversized file uses only its own template and the first error follows removal', () => {
			const {input, sizeLimit, fileList, pick, scans, warning} = makePicker();
			for (const name of ['one', 'two', 'three']) {
				pick({name, size: sizeLimit + 1, type: 'image/png'});
			}

			assert.equal(input.validationMessage, `“one”: ${warning}`);
			fileList.children[0].parts.removeButton.dispatchEvent(new Event('click'));
			assert.equal(input.validationMessage, `“two”: ${warning}`);
			assert.equal(scans.chips, 3);
		});

		test('only connected pickers restore files on pageshow', () => {
			const {input, window, element, fileList} = makePicker();
			element.disconnectedCallback?.();
			input.files = [{name: 'file', size: 1, type: 'text/plain'}];
			window.dispatchEvent(new Event('pageshow'));
			assert.equal(fileList.children.length, 0);
			element.connectedCallback();
			window.dispatchEvent(new Event('pageshow'));
			assert.equal(fileList.children.length, 1);
		});

		test('only the current form can reset attachments after a move', () => {
			const {input, element, fileList, pick} = makePicker();
			const oldForm = input.form;
			pick({name: 'log.txt', size: 1, type: 'text/plain'});
			input.form = new EventTarget();
			element.disconnectedCallback();
			element.connectedCallback();
			oldForm.dispatchEvent(new Event('reset'));
			assert.equal(fileList.children.length, 1);
			input.form.dispatchEvent(new Event('reset'));
			assert.equal(fileList.children.length, 0);
		});

		test('a crash report with malformed optional fields still identifies its app', async () => {
			const {readCrashReport} = vm.runInNewContext(source + '\n({readCrashReport})', {HTMLElement: class {}, customElements: {define() {}}});
			const report = header => readCrashReport(new File([JSON.stringify(header), '\n{}'], 'app.IPS'));
			assert.equal((await report({app_name: 'Dato', app_version: {}, os_version: 27}))?.details, 'Dato');
			assert.equal((await report({app_name: 'Dato', app_version: '5.2', os_version: 'macOS 27.2 (26B118)'})).details, 'Dato 5.2 · macOS 27.2');
			assert.equal((await report({app_name: 'Aiko'})).details, 'Aiko');
			const padded = await report({app_name: ' Dato ', app_version: ' ', os_version: ' macOS 27 (26B118)'});
			assert.equal(padded.name, 'Dato');
			assert.equal(padded.details, 'Dato · macOS 27');
			assert.equal(await report({app_name: '  '}), undefined);
		});

		test('a rejected image has a file icon and does not start loading a thumbnail', () => {
			const {sizeLimit, input, fileList, pick, requestedThumbnails, warning} = makePicker();
			const accepted = {name: 'accepted.png', size: sizeLimit, type: 'image/png'};
			const rejected = {name: 'large.png', size: sizeLimit + 1, type: 'image/png'};

			pick(accepted);
			assert.equal(input.validationMessage, '');
			assert.equal(fileList.children[0].parts.fileIcon.removed, true);
			pick(rejected);
			assert.equal(fileList.children[1].dataset.state, 'too-large');
			assert.equal(input.validationMessage, `“${rejected.name}”: ${warning}`);
			assert.deepEqual(requestedThumbnails, [accepted]);
			assert.equal(fileList.children[1].parts.thumbnail.removed, true);
			assert.equal(fileList.children[1].parts.fileIcon.removed, undefined);
		});

		test('removing a file and resetting the form release pending previews', () => {
			const {input, fileList, pick, requestedThumbnails, releasedThumbnails, window} = makePicker();
			const first = {name: 'first.png', size: 1, type: 'image/png'};
			const second = {name: 'second.png', size: 1, type: 'image/png'};
			pick(first);
			pick(second);
			window.dispatchEvent(new Event('pageshow'));
			assert.deepEqual(requestedThumbnails, [first, second]);
			const [firstChip, secondChip] = fileList.children;

			firstChip.parts.removeButton.dispatchEvent(new Event('click'));
			assert.deepEqual(releasedThumbnails, ['blob:first.png']);
			assert.deepEqual([...input.files], [second]);
			assert.equal(secondChip.parts.removeButton.focused, true);

			input.form.dispatchEvent(new Event('reset'));
			assert.deepEqual(releasedThumbnails, ['blob:first.png', 'blob:second.png']);
			assert.equal(fileList.children.length, 0);
			assert.equal(input.files.length, 0);
			secondChip.parts.thumbnail.dispatchEvent(new Event('error'));
			assert.equal(secondChip.parts.thumbnail.replacement, undefined);
			assert.deepEqual(releasedThumbnails, ['blob:first.png', 'blob:second.png']);
		});

		test('a loaded preview or a file icon remains after its preview URL is released', () => {
			const {input, fileList, pick, releasedThumbnails} = makePicker();
			pick({name: 'loaded.png', size: 1, type: 'image/png'});
			pick({name: 'unsupported.heic', size: 1, type: 'image/heic'});
			const [loaded, unsupported] = fileList.children;

			loaded.parts.thumbnail.dispatchEvent(new Event('load'));
			unsupported.parts.thumbnail.dispatchEvent(new Event('error'));
			assert.equal(loaded.parts.thumbnail.replacement, undefined);
			assert.equal(unsupported.parts.thumbnail.replacement, unsupported.parts.fileIcon);
			assert.deepEqual(releasedThumbnails, ['blob:loaded.png', 'blob:unsupported.heic']);

			unsupported.parts.removeButton.dispatchEvent(new Event('click'));
			assert.equal(loaded.parts.removeButton.focused, true);
			loaded.parts.removeButton.dispatchEvent(new Event('click'));
			assert.equal(input.focused, true);
			assert.deepEqual(releasedThumbnails, ['blob:loaded.png', 'blob:unsupported.heic']);
		});
		"""#)
	}

	@Test
	func `not found suggestions open an exact normalized path before aliases`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';
		import {editDistance} from './public/scripts/edit-distance.js';

		const source = fs.readFileSync('public/scripts/not-found.js', 'utf8').replace(/^import .*\n/gm, '');
		const suggest = requestedPath => {
			const link = {};
			const pages = ['/contact', '/guides', '/guides/new-mac', '/feedback', '/supporters'].map(path => ({path, label: path}));
			vm.runInNewContext(source, {
				URL,
				editDistance,
				location: new URL(requestedPath, 'https://example.com'),
				scriptData: () => ({pages, feedback: '/feedback', apps: {}, platformPaths: {}}),
				document: {querySelector: selector => selector === '#closest-page-link' ? link : {}},
			});
			return link.href;
		};

		test('a file link goes to the contact page and preserves its parameters', () => {
			assert.equal(suggest('/contact.html?subject=Hello'), '/contact?subject=Hello');
			assert.equal(suggest('/contact/index.html'), '/contact');
			assert.equal(suggest('/support'), '/feedback');
		});

		test('a trailing slash after an index file keeps the intended nested page', () => {
			assert.equal(suggest('/guides/new-mac/index.html/#settings'), '/guides/new-mac#settings');
		});
		"""#)
	}

	@Test
	func `opening an npm package by its full name selects the exact package`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';
		import {filterByWords, searchKey} from './public/scripts/edit-distance.js';

		const source = fs.readFileSync('Sources/Website/Components/Scripts/NPMPackageList.js', 'utf8').replace(/^import .*\n/gm, '');
		test('Enter prefers the exact scoped name over an earlier partial match', () => {
			const opened = [];
			const control = () => ({value: '', listeners: new Map(), addEventListener(type, handler) {this.listeners.set(type, handler);}});
			const rows = ['@ava/babel-preset-stage-4', '@ava/babel', 'slugify', '@sindresorhus/slugify'].map(name => ({parts: {
				text: {textContent: name},
				link: {textContent: name, click() {opened.push(name);}},
			}}));
			let Component;
			vm.runInNewContext(source, {
				HTMLElement: class {getAttribute() {return '20';}},
				customElements: {define: (_name, constructor) => {Component = constructor;}},
				parts: element => element.parts,
				partList: () => rows,
				filterByWords, searchKey, URL, isSearchEnter: event => event.key === 'Enter',
				history: {},
				document: {createTreeWalker: () => ({nextNode: () => false})},
				NodeFilter: {SHOW_TEXT: 4},
				CSS: {highlights: new Map()},
				Highlight: class {},
			});
			const list = {children: rows, get firstElementChild() {return rows[0];}, append: (...nextRows) => rows.splice(0, rows.length, ...nextRows)};
			const filter = control();
			const element = new Component();
			element.parts = {filter, list, status: {}, npmSearch: {href: 'https://www.npmjs.com/search?q=maintainer%3Aexample'}, showMore: control()};
			element.connectedCallback();
			for (const name of ['@ava/babel', 'babel', 'slugify', '@sindresorhus/slugify']) {
				filter.value = name;
				filter.listeners.get('input')();
				filter.listeners.get('keydown')({key: 'Enter'});
			}
			assert.deepEqual(opened, ['@ava/babel', '@ava/babel', 'slugify', '@sindresorhus/slugify']);
		});
		"""#)
	}

	@Test
	func `keyboard controls leave input method keys to the browser`() async throws {
		try await runNode(#"""
		import assert from 'node:assert/strict';
		import fs from 'node:fs';
		import test from 'node:test';
		import vm from 'node:vm';
		import {filterByWords, searchKey, wordStarts} from './public/scripts/edit-distance.js';

		globalThis.document = {};
		globalThis.matchMedia = () => ({matches: false});
		const {isComposingKey, isSearchEnter} = await import('./public/scripts/dom.js');
		const control = () => ({
			value: 'package',
			listeners: [],
			addEventListener(type, handler) {
				if (type === 'keydown') {
					this.listeners.push(handler);
				}
			},
			keydown(event) {
				for (const handler of this.listeners) {
					handler({preventDefault() {}, ...event});
				}
			},
		});
		const load = (name, context) => {
			const source = fs.readFileSync(`Sources/Website/Components/Scripts/${name}.js`, 'utf8').replace(/^import .*\n/gm, '');
			let Component;
			vm.runInNewContext(source, {
				HTMLElement: class {getAttribute() {return '20';}},
				customElements: {define: (_name, constructor) => {Component = constructor;}},
				parts: element => element.parts,
				isComposingKey, isSearchEnter,
				isMac: true,
				...context,
			});
			return new Component();
		};
		const checkEnter = (target, calls) => {
			target.keydown({key: 'Enter', isComposing: false, keyCode: 229});
			target.keydown({key: 'Enter', isComposing: true, keyCode: 13});
			assert.equal(calls.length, 0);
			target.keydown({key: 'Enter', isComposing: false, keyCode: 13});
			assert.equal(calls.length, 1);
		};

		test('confirming a candidate does not open an npm package', () => {
			const calls = [];
			const filter = control();
			const row = {parts: {text: {textContent: 'package'}, link: {textContent: 'package', click() {calls.push('open');}}}};
			const element = load('NPMPackageList', {
				partList: () => [row], filterByWords, searchKey, URL, history: {},
				document: {createTreeWalker: () => ({nextNode: () => false})},
				NodeFilter: {SHOW_TEXT: 4}, CSS: {highlights: new Map()}, Highlight: class {},
			});
			element.parts = {filter, list: {children: [row], firstElementChild: row, append() {}}, status: {}, npmSearch: {href: 'https://www.npmjs.com/search?q=maintainer%3Aexample'}, showMore: control()};
			element.connectedCallback();
			checkEnter(filter, calls);
		});

		test('confirming a candidate does not open an app feedback form', () => {
			const calls = [];
			const filter = control();
			const row = {
				textContent: 'Package', dataset: {appFilterText: 'Package'}, parentElement: {children: [], append() {}},
				querySelector: () => ({click() {calls.push('open');}}),
			};
			const source = fs.readFileSync('public/scripts/feedback.js', 'utf8');
			const script = source.slice(source.indexOf('function setUpAppFilter()'), source.indexOf('// --- The message after a send ---'));
			vm.runInNewContext(`${script}\nsetUpAppFilter();`, {
				filterByWords, searchKey, wordStarts, isSearchEnter, finePointer: {matches: false},
				document: {querySelector: selector => selector === '#app-filter' ? filter : row, querySelectorAll: () => [row]},
			});
			checkEnter(filter, calls);
		});

		test('site search leaves Enter, Down Arrow, and Escape to the input method', () => {
			const calls = [];
			const focusChanges = [];
			const closes = [];
			const field = control();
			const dialog = {...control(), matches: () => false, hidePopover: () => closes.push('close')};
			const link = {click: () => calls.push('open'), focus: () => focusChanges.push('focus')};
			const element = load('SiteSearch', {
				URLSearchParams, location: new URL('https://example.com'),
				document: {activeElement: field, addEventListener() {}},
			});
			element.parts = {button: control(), dialog, field, scroller: control(), empty: {hidden: true}, results: {children: [], addEventListener() {}, querySelectorAll: () => [link]}};
			element.connectedCallback();
			checkEnter(field, calls);
			dialog.keydown({key: 'ArrowDown', isComposing: false, keyCode: 229});
			field.keydown({key: 'Escape', isComposing: false, keyCode: 229});
			assert.deepEqual([focusChanges.length, closes.length], [0, 0]);
			dialog.keydown({key: 'ArrowDown', isComposing: false, keyCode: 40});
			field.keydown({key: 'Escape', isComposing: false, keyCode: 27});
			assert.deepEqual([focusChanges.length, closes.length], [1, 1]);
		});
		"""#)
	}
}
