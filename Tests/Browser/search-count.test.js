import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import {setImmediate} from 'node:timers/promises';
import vm from 'node:vm';
import {closest, searchKey} from '../../public/scripts/edit-distance.js';
import {wordMatcher} from '../../public/scripts/words.js';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/SiteSearch.js', import.meta.url), 'utf8')
	.replace(/^import .*\n/gm, '')
	.replace("import('/scripts/words.js')", 'wordsModule')
	.replace("import('/scripts/edit-distance.js')", 'distanceModule');

async function openSearch() {
	const window = {};
	const document = new EventTarget();
	const location = new URL('https://example.com/');
	const dialog = Object.assign(new EventTarget(), {matches: () => true});
	const field = Object.assign(new EventTarget(), {value: ''});
	const parts = {
		button: new EventTarget(), dialog, field, scroller: {}, loading: {}, loadError: {}, assistants: {querySelectorAll: () => []}, partialNote: {}, correctionNote: {}, correctedQuery: {}, empty: {}, emptyQuery: {}, status: {},
		results: Object.assign(new EventTarget(), {children: [], replaceChildren() {}}),
	};
	const index = {groups: [], stopwords: [], aliases: {}, wordPatterns: {word: '[a-z]{3,}'}, wordForms: {endings: [], vowelEndings: [], stemSteps: []}};
	let SiteSearch;
	let timer;
	vm.runInNewContext(source, {
		window, document, location, URLSearchParams,
		wordsModule: {wordMatcher},
		distanceModule: {closest, searchKey},
		parts: () => parts,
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
		window,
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
