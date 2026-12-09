import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-windows.js', import.meta.url), 'utf8');
const calculatorSource = source.slice(source.indexOf('const calcDisplay ='), source.indexOf('for (const button of document.querySelectorAll(\'[data-win-calc-key]\'))'));

function calculator() {
	const display = {};
	const controls = new Map([['#geocities-win-calc-display', display]]);
	const pressKey = vm.runInNewContext(`${calculatorSource}\npressCalcKey`, {
		announce() {},
		document: {querySelector: selector => controls.getOrInsert(selector, {})},
	});
	return (...keys) => {
		for (const key of keys) {
			pressKey(key);
		}

		return display.textContent;
	};
}

test('backspace clears the minus sign with the last digit', () => {
	const enter = calculator();
	assert.equal(enter('9', '+/-'), '-9.');
	assert.equal(enter('Backspace'), '0.');
	assert.equal(enter('+', '4', '='), '4.');
});

test('backspace keeps the sign while a negative number still has a digit', () => {
	const enter = calculator();
	assert.equal(enter('1', '.', '5', '+/-'), '-1.5');
	assert.equal(enter('Backspace', 'Backspace'), '-1.');
	assert.equal(enter('Backspace'), '0.');
	assert.equal(enter('5'), '5.');
});

test('chaining an operation uses a calculated or recalled second operand', () => {
	const enter = calculator();
	assert.equal(enter('5', '+', '9', 'sqrt', '+'), '8.');
	assert.equal(enter('4', '='), '12.');
	assert.equal(enter('5', '+', '4', '1/x', '*', '2', '='), '10.5');
	assert.equal(enter('3', 'MS', '5', '+', 'MR', '*', '2', '='), '16.');
	assert.equal(enter('5', '+', 'CE', '*', '2', '='), '10.');
});

test('operators can be replaced before the second operand, and digits replace a result', () => {
	const enter = calculator();
	assert.equal(enter('5', '+', '-', '4', '='), '1.');
	assert.equal(enter('5', '+', '9', 'sqrt', '4', '='), '9.');
	assert.equal(enter('5', '+', '4', 'M+', '*', '2', '='), '18.');
	assert.equal(enter('8', '/', '0', '1/x'), 'Cannot divide by zero.');
	assert.equal(enter('6', '+', '2', '='), '8.');
});
