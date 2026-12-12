import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {closest, searchKey} from '../../public/scripts/edit-distance.js';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/SiteSearch.js', import.meta.url), 'utf8');
const matcherSource = source.slice(source.indexOf('const maximumGroupCount'), source.indexOf('class SiteSearch'));
const createMatcher = vm.runInNewContext(`${matcherSource}\nsearchMatcher`);

test('two adjacent words can find one word that occurs only in an answer', () => {
	const entry = {title: 'Check the connection', url: '/online-check#offline', words: ['connection'], textWords: ['cloudflare']};
	const index = {stopwords: [], aliases: {}, groups: [{kind: 'questions', title: 'Questions', entries: [entry]}]};
	const search = createMatcher(index, {wordsMatch: (word, other) => word === other, closest, searchKey});

	for (const query of ['cloudflare', 'cloud flare']) {
		const result = search(query, '/');
		assert.equal(result.fallback, undefined, query);
		assert.equal(result.groups[0]?.entries[0].url, entry.url, query);
	}
});

test('a correction is kept when the other word is only in the answer', () => {
	const entry = {title: 'Hide an event', url: '/dato#hide-event', words: ['dato'], textWords: ['unhide']};
	const index = {stopwords: [], aliases: {}, groups: [{kind: 'questions', title: 'Questions', entries: [entry]}]};
	const search = createMatcher(index, {wordsMatch: (word, other) => word === other, closest, searchKey});
	const result = search('daot unhide', '/');
	assert.equal(result.effectiveQuery, 'dato unhide');
	assert.equal(result.fallback, undefined);
	assert.equal(result.groups[0].entries[0].url, entry.url);

	const partial = search('daot missing', '/');
	assert.equal(partial.effectiveQuery, 'daot missing');
	assert.equal(partial.groups.length, 0);
});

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

test('matched search results use the text score already computed for the cutoff', () => {
	const entries = [
		{title: 'Calendar', url: '/calendar', words: ['calendar']},
		{title: 'Events', url: '/events', words: ['events']},
		{title: 'Calendar events', url: '/both', words: ['calendar', 'events']},
	];
	const index = {stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', entries}]};
	let scans = 0;
	const instrumented = matcherSource.replace('const textScoreOf = item => {', 'const textScoreOf = item => { count();');
	const matcher = vm.runInNewContext(`${instrumented}\nsearchMatcher`, {count() { scans++; }});
	const search = matcher(index, {wordsMatch: (word, other) => word === other, closest, searchKey});

	for (const query of ['calendar', 'calendar events', 'calendar missing']) {
		scans = 0;
		const result = search(query, '/');
		assert.equal(result.groups[0].entries[0].url, query === 'calendar events' ? '/both' : '/calendar');
		assert.equal(scans, entries.length);
	}
});

test('a shortcut made of two modifiers finds the guide that uses it', () => {
	const entry = {title: 'Change the volume in smaller steps', url: '/volume', words: ['option+shift']};
	const match = createMatcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', entries: [entry]}]}, {wordsMatch: (word, other) => word === other, closest, searchKey});
	for (const query of ['Option+Shift', 'shift opt', '⌥⇧']) {
		assert.equal(match(query, '/').groups[0]?.entries[0].url, '/volume', query);
		assert.equal(match(query, '/').fallback, undefined, query);
	}

	assert.equal(match('shift', '/').groups.length, 0);
});

test('pasting a nonbreaking hyphen in to-do matches the same search word', () => {
	const entry = {title: 'Task manager', url: '/tasks', words: ['todo', 'dock']};
	const match = createMatcher({stopwords: ['how', 'to', 'do'], aliases: {}, groups: [{kind: 'apps', title: 'Apps', entries: [entry]}]}, {wordsMatch: (word, other) => word === other, closest, searchKey});
	for (const query of ['To-do', 'To‑Do', 'to‐do']) {
		assert.deepEqual(Array.from(match(query, '/').queryWords), ['todo'], query);
	}

	assert.equal(match('how to do this', '/').queryWords.includes('todo'), false);
	assert.equal(match('how-to-dock', '/').effectiveQuery, 'how-to-dock');
	assert.deepEqual(Array.from(match('how-to-dock', '/').queryWords), ['dock']);
});

test('the names and glyphs of a shortcut key find the same guides', () => {
	for (const [key, forms] of [['⌫', ['Delete', '⌫', 'Backspace']], ['▲', ['Up', '↑', '▲']], ['▼', ['Down', '↓', '▼']], ['esc', ['Escape', 'Esc', '⎋']]]) {
		const entry = {title: 'A keyboard guide', url: '/keys', words: ['command+' + key]};
		const match = createMatcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', entries: [entry]}]}, {wordsMatch: (word, other) => word === other, closest, searchKey});
		for (const form of forms) {
			const result = match('Command+' + form, '/');
			assert.equal(result.groups[0]?.entries[0].url, '/keys', form);
			assert.equal(result.fallback, undefined, form);
		}
	}
});

test('joined words can use a later occurrence of the same query word', () => {
	const entry = {title: 'Send a file', url: '/send', words: ['travel', 'airdrop']};
	const match = createMatcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', entries: [entry]}]}, {wordsMatch: (word, other) => word === other, closest, searchKey});
	for (const query of ['air travel air drop', 'air drop travel air', 'drop travel air drop']) {
		const result = match(query, '/');
		assert.equal(result.fallback, undefined, query);
		assert.equal(result.groups[0]?.entries[0].url, '/send');
	}
	assert.equal(match('air travel drop', '/').fallback, 'partial');
});

test('normalizing a shortcut preserves search by the original key name', () => {
	const entry = {title: 'Remove a file', url: '/remove', words: ['delete+shift']};
	const match = createMatcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', entries: [entry]}]}, {wordsMatch: (word, other) => word === other, closest, searchKey});
	for (const query of ['delete', 'delete shift', '⇧⌫', 'shift backspace']) {
		assert.equal(match(query, '/').groups[0]?.entries[0].url, '/remove', query);
	}
});
