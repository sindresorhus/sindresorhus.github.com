import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {filterByWords, searchKey, wordStarts} from '../../public/scripts/edit-distance.js';

const helpers = fs.readFileSync(new URL('../../public/scripts/dom.js', import.meta.url), 'utf8').replace(/^export /gm, '');
const {isSearchEnter} = vm.runInNewContext(`${helpers}\n({isSearchEnter})`, {matchMedia: () => ({matches: false}), navigator: {}, document: {}});

const projectURL = new URL('../../', import.meta.url);
const control = () => Object.assign(new EventTarget(), {value: ''});

function npmFilter(filter, open, visits = []) {
	const highlights = new Map();
	const source = fs.readFileSync(new URL('Sources/Website/Components/Scripts/NPMPackageList.js', projectURL), 'utf8').replace(/^import .*\n/gm, '');
	const row = {parts: {
		text: {textContent: '@example/the-package'},
		link: {textContent: '@example/the-package', click: open},
	}};
	let PackageList;
	vm.runInNewContext(source, {
		HTMLElement: class {getAttribute() {return '20';}},
		customElements: {define: (_name, constructor) => { PackageList = constructor; }},
		parts: element => element.parts,
		partList: () => [row],
		filterByWords, searchKey, URL, isSearchEnter, history: {},
		document: {createTreeWalker(text) {
			visits.push(text);
			let pending = true;
			return {
				currentNode: {data: text.textContent},
				nextNode() {
					const visit = pending;
					pending = false;
					return visit;
				},
			};
		}},
		Range: class {setStart() {} setEnd() {}},
		NodeFilter: {SHOW_TEXT: 4}, CSS: {highlights}, Highlight: class extends Array {},
	});
	const element = new PackageList();
	element.parts = {
		filter,
		list: {children: [row], firstElementChild: row},
		status: {},
		npmSearch: {href: 'https://www.npmjs.com/search?q=maintainer%3Aexample'},
		showMore: control(),
	};
	element.connectedCallback();
	return highlights;
}

function appFilter(filter, open, onMove = () => {}) {
	const source = fs.readFileSync(new URL('public/scripts/feedback.js', projectURL), 'utf8');
	const script = source.slice(source.indexOf('function setUpAppFilter()'), source.indexOf('// --- The message after a send ---'));
	const row = {
		textContent: 'The Package',
		dataset: {appFilterText: 'The Package'},
		parentElement: {append: onMove},
		querySelector: () => ({click: open}),
	};
	row.parentElement.children = [row];
	vm.runInNewContext(`${script}\nsetUpAppFilter();`, {
		searchKey, filterByWords, wordStarts, isSearchEnter, finePointer: {matches: false},
		document: {querySelector: selector => selector === '#app-filter' ? filter : row, querySelectorAll: () => [row]},
	});
}

for (const [name, setup] of [['npm packages', npmFilter], ['feedback apps', appFilter]]) {
	test(`Enter on a blank search for ${name} does not open an arbitrary result`, () => {
		const filter = control();
		const opened = [];
		setup(filter, () => opened.push(filter.value));

		for (const value of ['', '   ', '- _', '.', ' — ', 'the-package']) {
			filter.value = value;
			filter.dispatchEvent(new Event('input'));
			filter.dispatchEvent(Object.assign(new Event('keydown'), {key: 'Enter'}));
		}

		assert.deepEqual(opened, ['the-package']);
	});
}

for (const [name, setup] of [['npm packages', npmFilter], ['feedback apps', appFilter]]) {
	test(`holding Enter in the filter for ${name} does not repeatedly open a result`, () => {
		const filter = control();
		let opens = 0;
		setup(filter, () => {
			opens++;
		});
		filter.value = 'the-package';
		filter.dispatchEvent(new Event('input'));
		for (const repeat of [false, true, true]) {
			filter.dispatchEvent(Object.assign(new Event('keydown'), {key: 'Enter', repeat}));
		}

		assert.equal(opens, 1);
	});
}

test('filtering feedback apps leaves rows in place when only visibility changes', () => {
	const filter = control();
	const moves = [];
	appFilter(filter, () => {}, (...rows) => moves.push(rows));
	for (const value of ['the', 'the p', 'no matches', '']) {
		filter.value = value;
		filter.dispatchEvent(new Event('input'));
	}

	assert.equal(moves.length, 0);
});

test('package highlights ignore punctuation without a search word and remove old highlights without walking the rows', () => {
	const filter = control();
	const visits = [];
	const highlights = npmFilter(filter, () => {}, visits);
	for (const [value, count] of [['the', 1], ['-', 0], [' ', 0], ['the package', 2], ['', 0]]) {
		filter.value = value;
		filter.dispatchEvent(new Event('input'));
		assert.equal(highlights.get('npm-filter-match').length, count, value);
	}

	assert.equal(visits.length, 2);
});

test('repeated search words mark each occurrence of a package name once', () => {
	const filter = control();
	const highlights = npmFilter(filter, () => {});
	filter.value = 'the '.repeat(500);
	filter.dispatchEvent(new Event('input'));
	assert.equal(highlights.get('npm-filter-match').length, 1);
});

for (const [name, setup] of [['npm packages', npmFilter], ['feedback apps', appFilter]]) {
	test(`the filter for ${name} leaves modified and canceled Enter events alone`, () => {
		const filter = control();
		const opened = [];
		setup(filter, () => opened.push(filter.value));
		filter.value = 'the-package';
		filter.dispatchEvent(new Event('input'));
		for (const modifier of ['ctrlKey', 'metaKey', 'altKey', 'shiftKey', 'isComposing', 'cancel']) {
			const event = Object.assign(new Event('keydown', {cancelable: true}), {key: 'Enter', [modifier]: true});
			if (modifier === 'cancel') {
				event.preventDefault();
			}

			filter.dispatchEvent(event);
		}
		assert.deepEqual(opened, []);
	});
}
