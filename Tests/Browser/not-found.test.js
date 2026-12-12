import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {editDistance} from '../../public/scripts/edit-distance.js';

const source = fs.readFileSync(new URL('../../public/scripts/not-found.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');
const pages = ['/dato', '/apps/macos', '/contact', '/supporters', '/shortcutie/release-notes', '/supercharge/release-notes'].map(path => ({path, label: path}));

function suggest(path) {
	let comparisons = 0;
	const link = {hidden: true};
	vm.runInNewContext(source, {
		location: new URL(path, 'https://example.com'),
		URL,
		document: {querySelector: selector => selector === '#closest-page-link' ? link : {}},
		scriptData: () => ({pages, feedback: '/feedback', apps: {dato: {feedback: '/feedback?product=Dato', faq: '/dato#faq'}}, platformPaths: {mac: '/apps/macos'}}),
		editDistance(first, second) {
			comparisons++;
			return editDistance(first, second);
		},
	});
	return {link: link.href, comparisons};
}

test('explicit not-found destinations skip fuzzy comparisons', () => {
	assert.deepEqual(suggest('/Dato.html?source=guide#faq'), {link: '/dato?source=guide#faq', comparisons: 0});
	assert.deepEqual(suggest('/mac'), {link: '/apps/macos', comparisons: 0});
	assert.deepEqual(suggest('/support'), {link: '/feedback', comparisons: 0});
});

test('not-found destinations still recover adjacent typos and ignore distant paths', () => {
	const typo = suggest('/daot');
	assert.equal(typo.link, '/dato');
	assert.ok(typo.comparisons > 0);
	assert.equal(suggest('/nothing-in-this-catalogue').link, undefined);
});

test('extra separators in copied links do not lose the app or its help destination', () => {
	assert.equal(suggest('/apps//dato///support/').link, '/feedback?product=Dato');
	assert.equal(suggest('/dato//faq#index').link, '/dato#faq');
	assert.equal(suggest('/apps///macos//index.html?ref=page').link, '/apps/macos?ref=page');
	assert.equal(suggest('/dato%2F%2Fsupport').link, '/feedback?product=Dato');
	assert.equal(suggest('/%E0//something').link, undefined);
});

test('a typo in a single slug needs only one comparison per candidate', () => {
	assert.deepEqual(suggest('/daot'), {link: '/dato', comparisons: 1});
	assert.equal(suggest('/apps/daot').link, '/dato');
	assert.equal(suggest('/macso').link, '/apps/macos');
});

test('a unique last component wins before fuzzy matches and ambiguous ones do not', () => {
	assert.deepEqual(suggest('/macos'), {link: '/apps/macos', comparisons: 0});
	assert.equal(suggest('/release-notes').link, undefined);
	assert.equal(suggest('/dato/release-notes').link, '/dato');
});

test('a destination keeps its own query or fragment and inherits the other component', () => {
	for (const path of ['/support/dato', '/apps/dato/support', '/dato/suport']) {
		assert.equal(suggest(path + '?product=Wrong#files').link, '/feedback?product=Dato#files');
	}
	assert.equal(suggest('/faq/dato?via=app#old').link, '/dato?via=app#faq');
	assert.equal(suggest('/apps/daot?source=app#faq').link, '/dato?source=app#faq');
});
