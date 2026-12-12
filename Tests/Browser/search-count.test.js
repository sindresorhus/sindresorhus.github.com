import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import {setImmediate} from 'node:timers/promises';
import vm from 'node:vm';
import {closest, searchKey} from '../../public/scripts/edit-distance.js';
import {wordMatcher} from '../../public/scripts/words.js';

const helpers = fs.readFileSync(new URL('../../public/scripts/dom.js', import.meta.url), 'utf8').replace(/^export /gm, '');
const {isSearchEnter, isComposingKey} = vm.runInNewContext(`${helpers}\n({isSearchEnter, isComposingKey})`, {matchMedia: () => ({matches: false}), navigator: {}, document: {}});

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/SiteSearch.js', import.meta.url), 'utf8')
	.replace(/^import .*\n/gm, '')
	.replace("import('/scripts/words.js')", 'wordsModule')
	.replace("import('/scripts/edit-distance.js')", 'distanceModule');

async function openSearch(onLookup = () => {}) {
	const window = {};
	const document = new EventTarget();
	const location = new URL('https://example.com/');
	const dialog = Object.assign(new EventTarget(), {matches: () => true});
	const field = Object.assign(new EventTarget(), {value: ''});
	const parts = {
		button: new EventTarget(), dialog, field, scroller: new EventTarget(), loading: {}, loadError: {}, assistants: {querySelectorAll: () => []}, partialNote: {}, correctionNote: {}, correctedQuery: {}, empty: {}, emptyQuery: {}, status: {},
		results: Object.assign(new EventTarget(), {children: [], replaceChildren() {}}),
	};
	const index = {groups: [], stopwords: [], aliases: {}, wordPatterns: {word: '[a-z]{3,}'}, wordForms: {endings: [], vowelEndings: [], stemSteps: []}};
	let SiteSearch;
	let timer;
	vm.runInNewContext(source, {
		window, document, location, URLSearchParams, isComposingKey, isSearchEnter,
		wordsModule: {wordMatcher},
		distanceModule: {closest, searchKey},
		parts: () => {
			onLookup();
			return parts;
		},
		isMac: false,
		fetch: async () => ({ok: true, json: async () => index}),
		HTMLElement: class {dataset = {config: '{"indexPath":"/search.json","assistantPrompt":"{query}"}'};},
		customElements: {define(_tag, constructor) { SiteSearch = constructor; }},
		setTimeout(callback) {
			timer = callback;
			return 1;
		},
		clearTimeout() {
			timer = undefined;
		},
	});
	const search = new SiteSearch();
	search.connectedCallback();
	await setImmediate();
	assert.equal(parts.loadError.hidden, true);
	return {
		window, parts,
		searchFor(query) {
			field.value = query;
			field.dispatchEvent(new Event('input'));
			assert.equal(parts.status.textContent, 'No results');
			assert.ok(timer);
			timer();
		},
	};
}

test('an unmatched query only counts once the asynchronous counter is ready', async () => {
	const {window, searchFor} = await openSearch();
	searchFor('Missing Guide');
	window.goatcounter = {};
	searchFor('Missing App');

	const events = [];
	window.goatcounter = {count: event => events.push({...event})};
	searchFor('missing guide');
	searchFor(' MISSING GUIDE ');
	searchFor('missing app');
	assert.deepEqual(events, [
		{path: 'search: missing guide', title: 'No search results', event: true},
		{path: 'search: missing app', title: 'No search results', event: true},
	]);
});

test('truncating a search event never splits a character outside the BMP', async () => {
	const {window, searchFor} = await openSearch();
	const paths = [];
	window.goatcounter = {count: event => paths.push(event.path)};
	const start = 'x'.repeat(49);
	searchFor(start + '🌍A');
	searchFor(start + '🌍B');
	searchFor(start + '🌙');
	assert.deepEqual(paths, ['search: ' + start + '🌍', 'search: ' + start + '🌙']);
});

test('holding Return in site search only opens the first result once', async () => {
	const {parts} = await openSearch();
	const clicks = [];
	parts.results.querySelectorAll = () => [{click: () => clicks.push('first')}, {click: () => clicks.push('second')}];
	parts.field.value = 'gifski';
	parts.empty.hidden = true;
	for (const repeat of [false, true, true]) {
		parts.field.dispatchEvent(Object.assign(new Event('keydown'), {key: 'Enter', repeat}));
	}

	assert.deepEqual(clicks, ['first']);
});

test('typing from a result only moves focus for unhandled keys outside text composition', async () => {
	const {parts} = await openSearch();
	let focusCount = 0;
	parts.field.focus = () => {
		focusCount++;
	};

	const handled = Object.assign(new Event('keydown', {cancelable: true}), {key: 'a'});
	handled.preventDefault();
	parts.dialog.dispatchEvent(handled);
	parts.dialog.dispatchEvent(Object.assign(new Event('keydown'), {key: 'a', isComposing: true}));
	assert.equal(focusCount, 0);

	parts.dialog.dispatchEvent(Object.assign(new Event('keydown'), {key: '/'}));
	assert.equal(focusCount, 1);
});

test('typing does not rescan all the existing result elements for the fixed search controls', async () => {
	let lookups = 0;
	const {searchFor} = await openSearch(() => {
		lookups++;
	});
	for (const query of ['mis', 'miss', 'missi', 'missin', 'missing']) {
		searchFor(query);
	}

	assert.equal(lookups, 1);
});

test('modified Enter does not replace the page with the first search result', async () => {
	const {parts} = await openSearch();
	let clicks = 0;
	parts.results.querySelectorAll = () => [{click() { clicks++; }}];
	parts.field.value = 'calendar';
	parts.empty.hidden = true;
	for (const key of ['ctrlKey', 'metaKey', 'altKey', 'shiftKey']) {
		const event = Object.assign(new Event('keydown', {cancelable: true}), {key: 'Enter', [key]: true});
		parts.field.dispatchEvent(event);
		assert.equal(event.defaultPrevented, false);
	}

	assert.equal(clicks, 0);
});
