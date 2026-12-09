import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import {setImmediate} from 'node:timers/promises';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities.js', import.meta.url), 'utf8');
const quizSource = source.slice(source.indexOf('const quizPrize = '), source.indexOf('// The report about the computer'));

function openQuiz() {
	const nodes = new Map();
	const makeControl = () => Object.assign(new EventTarget(), {
		dataset: {},
		focus() {
			document.activeElement = this;
		},
	});
	const document = {
		body: {},
		activeElement: undefined,
		querySelector(selector) {
			if (!nodes.has(selector)) {
				nodes.set(selector, makeControl());
			}

			return nodes.get(selector);
		},
	};
	const answerButtons = Array.from({length: 4}, makeControl);
	const lifelineButtons = [Object.assign(makeControl(), {dataset: {quizLifeline: 'phone'}})];
	const answers = document.querySelector('#geocities-quiz-answers');
	answers.querySelectorAll = () => answerButtons;
	answers.contains = element => answerButtons.includes(element);
	document.querySelector('#geocities-quiz-lifelines').querySelectorAll = () => lifelineButtons;
	const {promise, resolve} = Promise.withResolvers();
	vm.runInNewContext(quizSource, {
		document,
		quiz: [{prize: '$1,000,000', question: 'How many legs has a unicorn?', answers: ['Four', 'Three', 'Six', 'Eight'], correct: 0}],
		shuffled: values => [...values],
		wait: () => promise,
		glitterCheers() {},
		celebrate() {},
	});
	const start = document.querySelector('#geocities-quiz-start');
	start.dispatchEvent(new Event('click'));

	return {document, start, answerButtons, resolve, outside: makeControl()};
}

for (const [outcome, answer] of [['winning', 0], ['losing', 1]]) {
	test(`${outcome} the quiz leaves focus outside the game`, async () => {
		const {answerButtons, document, outside, resolve, start} = openQuiz();
		answerButtons[answer].focus();
		answerButtons[answer].dispatchEvent(new Event('click'));
		outside.focus();
		resolve();
		await setImmediate();

		assert.equal(start.hidden, false);
		assert.equal(start.textContent, 'Play Again');
		assert.equal(document.activeElement, outside);
	});
}

test('finishing the quiz moves focus from the disabled answer to Play Again', async () => {
	const {answerButtons, document, resolve, start} = openQuiz();
	answerButtons[1].focus();
	answerButtons[1].dispatchEvent(new Event('click'));
	resolve();
	await setImmediate();

	assert.equal(answerButtons[1].disabled, true);
	assert.equal(document.activeElement, start);
});
