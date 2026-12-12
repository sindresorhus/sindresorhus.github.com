import assert from 'node:assert/strict';
import test from 'node:test';
import {wordMatcher} from '../../public/scripts/words.js';

const {wordsMatch} = wordMatcher({
	stopwords: [],
	wordPatterns: {word: '[a-z]+', apostrophe: "['’]", menuBar: 'menu bar'},
	wordForms: {
		endings: ['', 's', 'es', 'ed', 'ing', 'er', 'ly'],
		vowelEndings: ['es', 'ed', 'ing', 'er'],
		stemSteps: [
			{pattern: 'ie[sd]$', replacement: 'y'},
			{pattern: '(?:ing|ed|es|s)$', replacement: ''},
			{pattern: '(.)(?=\\1$)', replacement: ''},
			{pattern: 'e$', replacement: ''},
		],
	},
});

test('word forms match in both directions across suffixes and spelling changes', () => {
	for (const [word, form] of [['pin', 'pinning'], ['copy', 'copied'], ['crashed', 'crashing'], ['freeze', 'freezing'], ['nice', 'nicely'], ['quit', 'quitting'], ['file', 'files'], ['ads', 'ads']]) {
		assert.ok(wordsMatch(word, form), word);
		assert.ok(wordsMatch(form, word), form);
	}
});

test('similar prefixes and short stems alone do not make words equivalent', () => {
	for (const [word, other] of [['free', 'freezing'], ['one', 'only'], ['ads', 'added'], ['high', 'highlight'], ['air', 'airport']]) {
		assert.equal(wordsMatch(word, other), false, word);
		assert.equal(wordsMatch(other, word), false, other);
	}
});
