import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {wordMatcher} from '../../public/scripts/words.js';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/FAQSuggestions.js', import.meta.url), 'utf8');
const matcherSource = source.slice(source.indexOf('const logLinePattern'), source.indexOf('class FAQSuggestions'));
const settings = {
	stopwords: [],
	wordPatterns: {apostrophe: "'", menuBar: '\\bmenu ?bar\\b', word: '[a-z]{3,}'},
	wordForms: {endings: ['', 's', 'ing'], vowelEndings: [], stemSteps: []},
};
const makeQuestion = (question, questionWords, extraWords = [], other = {}) => ({question, url: '/' + question.replaceAll(' ', '-'), questionWords, extraWords, ...other});

function matchQuestions(data, app) {
	const calls = new Map();
	const factory = vm.runInNewContext(`${matcherSource}\nquestionMatcher`, {
		wordMatcher(data) {
			const matcher = wordMatcher(data);
			return {
				...matcher,
				wordsMatch(first, second) {
					const key = `${first} ${second}`;
					calls.set(key, (calls.get(key) ?? 0) + 1);
					return matcher.wordsMatch(first, second);
				},
			};
		},
	});

	return {match: factory({...settings, ...data}, app), calls};
}

test('feedback matches each unique pair of message and question words once', () => {
	const {match, calls} = matchQuestions({generalQuestions: [
		makeQuestion('sync widgets reliably', ['sync', 'widgets', 'reliably'], ['synchronize']),
		makeQuestion('move widgets', ['move', 'widgets'], ['sync']),
		makeQuestion('sync notes', ['sync', 'notes']),
	]});
	assert.deepEqual(Array.from(match('syncing widgets alien'), item => item.question), ['sync widgets reliably', 'move widgets']);
	assert.equal(calls.get('syncing sync'), 1);
	assert.ok([...calls.values()].every(count => count === 1));
});

test('feedback ranking still prefers matched pinned and app-specific questions', () => {
	const general = [
		makeQuestion('sync widgets elsewhere', ['sync', 'widgets']),
		makeQuestion('sync clocks', ['sync', 'clocks'], [], {pinnedRank: 0}),
	];
	const app = {title: 'Dato', platforms: ['macOS'], questions: [
		makeQuestion('connect widgets securely', ['widgets', 'securely'], ['sync']),
	]};
	const {match} = matchQuestions({generalQuestions: general}, app);
	assert.deepEqual(Array.from(match('Dato sync widgets'), item => item.question), ['connect widgets securely', 'sync widgets elsewhere']);
	assert.equal(match('sync')[0].question, 'sync clocks');
	assert.equal(match('sync [0x10939e154]').length, 0);
	assert.equal(match('unknown language').length, 0);
});

test('feedback only compares words that can share a stem', () => {
	const {match, calls} = matchQuestions({generalQuestions: [
		makeQuestion('sync widgets', ['sync', 'widgets']),
		makeQuestion('browser settings', ['browser', 'settings'], ['web']),
	]});
	assert.equal(match('syncing widgets')[0].question, 'sync widgets');
	assert.deepEqual([...calls.keys()].sort(), ['syncing settings', 'syncing sync', 'widgets web', 'widgets widgets']);
});

test('a general answer below the four visible answers needs no similarity comparisons', () => {
	let reads = 0;
	const later = {toLowerCase() {
		reads++;
		return 'fifth answer';
	}};
	const generalQuestions = [makeQuestion('fifth answer', ['sync'], [], {question: later}), makeQuestion('other', ['other'])];
	const app = {title: 'Dato', platforms: ['macOS'], questions: ['first', 'second', 'third', 'fourth'].map(name => makeQuestion(name, ['sync']))};
	const {match} = matchQuestions({generalQuestions}, app);
	assert.equal(match('sync').length, 4);
	assert.equal(reads, 0);
});
