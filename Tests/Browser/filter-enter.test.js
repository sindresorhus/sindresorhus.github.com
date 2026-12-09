import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {filterByWords, searchKey, wordStarts} from '../../public/scripts/edit-distance.js';

const projectURL = new URL('../../', import.meta.url);
const control = () => Object.assign(new EventTarget(), {value: ''});

function npmFilter(filter, open) {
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
		filterByWords, searchKey, URL, isComposingKey: () => false, history: {},
		document: {createTreeWalker: () => ({nextNode: () => false})},
		NodeFilter: {SHOW_TEXT: 4}, CSS: {highlights: new Map()}, Highlight: class {},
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
}

function appFilter(filter, open) {
	const source = fs.readFileSync(new URL('public/scripts/feedback.js', projectURL), 'utf8');
	const script = source.slice(source.indexOf('function setUpAppFilter()'), source.indexOf('// --- The message after a send ---'));
	const row = {
		textContent: 'The Package',
		dataset: {appFilterText: 'The Package'},
		parentElement: {append() {}},
		querySelector: () => ({click: open}),
	};
	vm.runInNewContext(`${script}\nsetUpAppFilter();`, {
		searchKey, filterByWords, wordStarts, isComposingKey: () => false, finePointer: {matches: false},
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
