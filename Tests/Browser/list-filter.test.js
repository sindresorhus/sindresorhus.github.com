import assert from 'node:assert/strict';
import test from 'node:test';
import {filterByWords, searchKey, wordStarts} from '../../public/scripts/edit-distance.js';

function entry(name, detail, onlyWordStarts = false) {
	const text = `${name} ${detail}`;
	return {
		name,
		nameKey: searchKey(name),
		textKey: searchKey(text),
		wordStarts: onlyWordStarts ? wordStarts(text) : undefined,
	};
}

test('list filtering ranks each matching name once', () => {
	let nameReads = 0;
	const descriptionMatch = entry('p-limit', 'Limit concurrent promises');
	const nameMatch = entry('Promise Tools', 'Map asynchronous work');
	const noMatch = entry('escape-string-regexp', 'Escape regular expressions');
	const items = [descriptionMatch, nameMatch, noMatch].map(item => ({
		...item,
		get nameKey() {
			nameReads++;
			return item.nameKey;
		},
	}));

	assert.deepEqual(filterByWords('promise', items).matches, [items[1], items[0]]);
	assert.equal(nameReads, 2);
});

test('clearing a list filter restores its original order without ranking', () => {
	const items = [entry('Menu Bar Calendar', '', true), entry('Gifski', '', true)].map(item => ({
		...item,
		get nameKey() {
			assert.fail('An empty query needs no name ranking.');
		},
	}));

	for (const query of ['', '   ', '—']) {
		const result = filterByWords(query, items);
		assert.deepEqual(result, {matches: items, isClosest: false});
		assert.notEqual(result.matches, items);
	}
});

test('name ties keep list order, and typographical mistakes keep the closest fallback', () => {
	const items = [
		entry('Folder Peek', 'Browse files from the menu bar', true),
		entry('Menu Bar Spacing', 'Change the gap', true),
		entry('Menu Bar Calendar', 'See the month', true),
		entry('Gifski', 'Convert videos to GIF', true),
	];

	assert.deepEqual(filterByWords('menubar', items), {matches: [items[1], items[2], items[0]], isClosest: false});
	assert.deepEqual(filterByWords('gifksi', items), {matches: [items[3]], isClosest: true});
	assert.deepEqual(filterByWords('completely separate', items), {matches: [], isClosest: false});
});

test('the app picker recognizes words after punctuation without splitting contractions', () => {
	const apps = [entry('Utility', 'Wi‑Fi, video/audio and drag–and–drop', true), entry('Other', 'Don’t train', true)];
	for (const query of ['fi', 'audio', 'drop', 'wifi', 'video audio']) {
		assert.deepEqual(filterByWords(query, apps).matches, [apps[0]], query);
	}

	assert.deepEqual(filterByWords('ai', apps).matches, []);
	assert.deepEqual(filterByWords('t', apps.slice(0, 1)).matches, []);
	assert.deepEqual(wordStarts('Don’t re-open O\'Brien'), [0, 4, 6, 10]);
});
