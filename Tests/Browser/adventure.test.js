import assert from 'node:assert/strict';
import test from 'node:test';
import {beep, characters, drawSprite, palette, showChoices} from '../../public/scripts/geocities-adventure.js';

function pixels(rows, options) {
	const painted = [];
	drawSprite({
		fillRect(x, y, width, height) {
			painted.push([x, y, width, height, this.fillStyle]);
		},
	}, rows, 10, 20, options);
	return painted;
}

test('a wider bottom row keeps both feet and a shorter row has no extra pixels', () => {
	const rows = ['k.', 'k..s'];
	for (const isFlipped of [false, true]) {
		const left = isFlipped ? 12 : 6;
		const right = isFlipped ? 6 : 12;
		assert.deepEqual(pixels(rows, {isFlipped, colors: {s: 'pink'}}), [
			[left, 16, 2, 2, palette.k],
			[left, 18, 2, 2, palette.k],
			[right, 18, 2, 2, 'pink'],
		]);
	}
});

test('the shared characters face the other way without losing pixels or changing colors', () => {
	for (const rows of [characters.sindre, characters.seagull]) {
		const right = pixels(rows, {});
		const left = pixels(rows, {isFlipped: true});
		assert.equal(right.length, rows.join('').replaceAll('.', '').length);
		assert.deepEqual(left, right.map(([x, ...rest]) => [18 - x, ...rest]));
	}
});

test('the flipped seagull faces the player on the left', () => {
	const beak = pixels(characters.seagull, {isFlipped: true}).filter(([, y, , , color]) => y === 10 && color === palette.o);
	assert.deepEqual(beak.map(([x]) => x).sort((first, second) => first - second), [0, 2]);
});

test('a shorter conversation removes obsolete choices and calls only the new handler', () => {
	const buttons = [{}, {}, {}];
	const selections = [];
	const options = [{text: 'First'}, {text: 'Second'}];
	showChoices(buttons, options, choice => selections.push(choice));
	buttons[1].onclick();
	showChoices(buttons, [{text: 'Next'}], choice => selections.push(choice.text));
	assert.deepEqual(buttons.map(button => button.hidden), [false, true, true]);
	assert.equal(buttons[1].onclick, undefined);
	assert.equal(buttons[1].textContent, '');
	buttons[0].onclick();
	assert.deepEqual(selections, [options[1], 'Next']);
});

test('a game opened after the sound button changed uses the current setting', () => {
	let enabled = false;
	let calls = 0;
	const game = {
		ownerDocument: {
			querySelector(selector) {
				assert.equal(selector, '[data-adventure-action="sound"][aria-pressed="true"]');
				return enabled ? {} : undefined;
			},
		},
		sound() {
			calls++;
		},
	};

	beep(game, 440);
	assert.equal(calls, 0);
	enabled = true;
	beep(game, 440);
	beep({...game}, 440);
	assert.equal(calls, 2);
	enabled = false;
	beep(game, 440);
	assert.equal(calls, 2);
});
