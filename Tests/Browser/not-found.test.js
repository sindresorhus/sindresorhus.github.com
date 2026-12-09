import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {editDistance} from '../../public/scripts/edit-distance.js';

const source = fs.readFileSync(new URL('../../public/scripts/not-found.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');
const pages = ['/dato', '/apps/macos', '/contact', '/supporters'].map(path => ({path, label: path}));

function suggest(path) {
	let comparisons = 0;
	const link = {hidden: true};
	vm.runInNewContext(source, {
		location: new URL(path, 'https://example.com'),
		URL,
		document: {querySelector: selector => selector === '#closest-page-link' ? link : {}},
		scriptData: () => ({pages, feedback: '/feedback', apps: {}, platformPaths: {mac: '/apps/macos'}}),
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
