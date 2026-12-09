import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {closest, searchKey} from '../../public/scripts/edit-distance.js';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/SiteSearch.js', import.meta.url), 'utf8');
const matcherSource = source.slice(source.indexOf('const maximumGroupCount'), source.indexOf('class SiteSearch'));
const createMatcher = vm.runInNewContext(`${matcherSource}\nsearchMatcher`);

test('partial search compares a word of the query with a word of the index only once', () => {
	let comparisons = 0;
	const first = {title: 'Help me', url: '/first', words: ['help', 'zoom', 'word']};
	const second = {title: 'A', url: '/second', words: ['word', 'mornings']};
	const third = {title: 'B', url: '/third', words: ['other']};
	const match = createMatcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', symbol: 'guide', entries: [first, second, third]}]}, {
		wordsMatch(word, other) {
			if (word === 'zzz' && other === 'zoom') {
				comparisons++;
			}

			return word === other;
		},
		closest,
		searchKey,
	});
	// Pasted text can be longer than a typed query.
	const query = 'aaa bbb ccc ddd eee fff ggg hhh iii jjj kkk lll mmm nnn ooo ppp help word zzz';
	const result = match(query, '/');
	assert.equal(result.fallback, 'partial');
	assert.deepEqual(Array.from(result.groups[0].entries, ({url}) => url), ['/first']);
	assert.equal(comparisons, 1);
});
