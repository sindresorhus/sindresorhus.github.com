import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {closest, searchKey} from '../../public/scripts/edit-distance.js';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/SiteSearch.js', import.meta.url), 'utf8');
const searchSource = source.slice(source.indexOf('const maximumGroupCount'), source.indexOf('class SiteSearch'));
const highlighted = vm.runInNewContext(`${searchSource}
(text, query, queryWords) => highlightedText(text, highlightPattern(query, queryWords))
`, {document: {createElement: tag => ({tag})}});

function markedText(text, query, queryWords) {
	return Array.from(highlighted(text, query, queryWords), part => typeof part === 'string' ? part : `[${part.textContent}]`).join('');
}

test('search marks a whole phrase across the same separators that match result titles', () => {
	assert.equal(markedText('DS_Store Inspector', 'ds store', ['store']), '[DS_Store] Inspector');
	assert.equal(markedText('A Node.js API', 'node js', ['node']), 'A [Node.js] API');
	assert.equal(markedText('CLI/GUI tool', 'cli gui', ['cli', 'gui']), '[CLI/GUI] tool');
});

test('search marks a word after an underscore and leaves embedded terms alone', () => {
	assert.equal(markedText('DS_Store Inspector', 'store', ['store']), 'DS_[Store] Inspector');
	assert.equal(markedText('A datastore', 'store', ['store']), 'A datastore');
});

test('search still marks joined terms across their optional hyphens', () => {
	assert.equal(markedText('Connect to Wi-Fi', 'wifi', ['wifi']), 'Connect to [Wi-Fi]');
	assert.equal(markedText('Send Email', 'e-mail', ['email']), 'Send [Email]');
	assert.equal(markedText('C++ tools', 'C++', []), '[C++] tools');
});

test('search treats typographic hyphens in a pasted query and title like a hyphen', () => {
	const createMatcher = vm.runInNewContext(`${searchSource}\nsearchMatcher`);
	const first = {title: 'Connect to Wi-Fi on Mac', url: '/connect', words: ['connect', 'network']};
	const second = {title: 'Diagnose Wi‑Fi on Mac', url: '/diagnose', words: ['diagnose', 'network']};
	const match = createMatcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', symbol: 'guide', entries: [first, second]}]}, {
		wordsMatch: (word, other) => word === other,
		closest,
		searchKey,
	});

	for (const query of ['Wi-Fi', 'Wi‐Fi', 'Wi‑Fi', 'wifi']) {
		const result = match(query, '/');
		assert.equal(result.effectiveQuery, query);
		// Both are there, in any order, as their titles match equally well.
		assert.deepEqual(Array.from(result.groups.flatMap(({entries}) => entries), ({url}) => url).sort(), ['/connect', '/diagnose']);
	}

	assert.equal(markedText('Diagnose Wi‑Fi on Mac', 'wifi', ['wifi']), 'Diagnose [Wi‑Fi] on Mac');
	assert.equal(markedText('Connect to Wi-Fi on Mac', 'Wi‐Fi', ['wifi']), 'Connect to [Wi-Fi] on Mac');
});

test('a short word at the end of a phrase must match a whole word', () => {
	assert.equal(markedText('Command+Tab', 'Command+T', ['command', 't']), '[Command]+Tab');
	assert.equal(markedText('Command-Tab', 'Command‑T', ['command', 't']), '[Command]-Tab');
	assert.equal(markedText('Command+T', 'Command+T', ['command', 't']), '[Command+T]');
	assert.equal(markedText('My app issue', 'my app is', ['app']), 'My [app] issue');
});

test('pasted shortcut separators match the same guide as key glyphs', () => {
	const matcher = vm.runInNewContext(`${searchSource}\nsearchMatcher`);
	const entry = {title: 'Take a screenshot', url: '/capture', words: ['5+command+shift']};
	const match = matcher({stopwords: [], aliases: {}, groups: [{kind: 'guides', title: 'Guides', entries: [entry]}]}, {wordsMatch: (word, other) => word === other, closest, searchKey});
	for (const query of ['Command‑Shift‑5', 'Shift‐Cmd‐5', 'cmd-shift-5', '⌘⇧5', 'command + shift + 5']) {
		const result = match(query, '/');
		assert.equal(result.groups[0]?.entries[0].url, '/capture', query);
		assert.equal(result.fallback, undefined, query);
	}

	assert.equal(match('cmd shift 5 unrelated', '/').fallback, 'partial');
});

test('long pasted text still marks the words that fit in a result', () => {
	assert.equal(markedText('A calendar', 'calendar '.repeat(3000), ['calendar']), 'A [calendar]');
	const longWord = 'z'.repeat(50000);
	assert.equal(markedText('Menu bar', longWord, [longWord]), 'Menu bar');
});

test('straight and typographic apostrophes mark the same contractions', () => {
	assert.equal(markedText('What’s new?', "what's new", ['whats', 'new']), '[What’s new]?');
	assert.equal(markedText("Can't open", 'can’t', ['cant']), "[Can't] open");
	assert.equal(markedText('What’s new?', 'whats', ['whats']), '[What’s] new?');
	assert.equal(markedText('Watt', "what's", ['whats']), 'Watt');
});

test('a hyphenated word is highlighted in full before its shorter search terms', () => {
	assert.equal(markedText('Email settings', 'e-mail settings', ['email', 'settings']), '[Email settings]');
	assert.equal(markedText('Email backups', 'e‑mail', ['mail']), '[Email] backups');
	assert.equal(markedText('Time zone settings', 'timezone', ['time zone']), '[Time zone] settings');
});
