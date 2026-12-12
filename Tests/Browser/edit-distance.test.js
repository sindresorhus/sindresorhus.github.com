import assert from 'node:assert/strict';
import test from 'node:test';
import {closest, editDistance, searchKey, wordStarts} from '../../public/scripts/edit-distance.js';

test('edit distance counts insertions, deletions, substitutions and adjacent swaps symmetrically', () => {
	for (const [first, second, distance] of [
		['', '', 0],
		['', 'word', 4],
		['form', 'from', 1],
		['iced', 'ice', 1],
		['cut', 'cat', 1],
		['CA', 'ABC', 3],
	]) {
		assert.equal(editDistance(first, second), distance);
		assert.equal(editDistance(second, first), distance);
	}
});

test('closest names keep ties stable without overlooking a later exact match', () => {
	const items = [
		{title: 'Dao', key: 'dao'},
		{title: 'Data', key: 'data'},
		{title: 'Date', key: 'date'},
		{title: 'Dato', key: 'dato'},
	];
	const key = item => item.key;
	assert.equal(closest('dato', items.slice(0, -1), {key}), items[0]);
	assert.equal(closest('dato', items, {key}), items[3]);
	assert.equal(closest('dato', items.slice(0, -1), {key, maximumRatio: 0.2}), undefined);
	assert.equal(closest('cat', ['cot']), undefined);
});

test('word starts count the normalized form of accented and punctuation-separated text', () => {
	const title = 'Café - DS_Store Inspector';
	const key = searchKey(title);
	assert.equal(key, 'cafedsstoreinspector');
	assert.deepEqual(wordStarts(title), [0, 4, 6, 11]);
	assert.deepEqual(wordStarts(title).map(start => key.slice(start, start + 2)), ['ca', 'ds', 'st', 'in']);
});

test('an exact name ends the search even if later items have the same key', () => {
	const first = {name: 'Dato'};
	const seen = [];
	const best = closest('dato', [{name: 'Data'}, first, {name: 'DATO'}, {name: 'Day'}], {
		key(item) {
			seen.push(item.name);
			return searchKey(item.name);
		},
	});
	assert.equal(best, first);
	assert.deepEqual(seen, ['Data', 'Dato']);
	assert.equal(closest('abcd', ['abc', 'abcdx']), 'abcdx');
	assert.equal(closest('ab', ['ab', 'ba'], {maximumRatio: 0}), 'ab');
});
