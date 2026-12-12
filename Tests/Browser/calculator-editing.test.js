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

test('a percentage supplies a new operand and cannot be edited as typed digits', () => {
	const enter = calculator();
	assert.equal(enter('2', '0', '0', '+', '1', '0', '%'), '20.');
	assert.equal(enter('Backspace', '='), '220.');
	assert.equal(enter('5', '0', '-', '2', '0', '%', '3', '='), '47.');
	assert.equal(enter('5', '0', '+', '%', '*', '2', '='), '150.');
});

test('a finished calculation no longer supplies a base to the percent key', () => {
	const enter = calculator();
	assert.equal(enter('5', '0', '+', '1', '0', '='), '60.');
	assert.equal(enter('2', '0', '%'), '0.');
	assert.equal(enter('2', '+', '2', '='), 'Error: Y2K');
	assert.equal(enter('5', '%'), '0.');
	assert.equal(enter('1', '0', '0', '+', '1', '0', '%', '='), '110.');
});

test('changing the sign of a result keeps its precision and exponent formatting', () => {
	const enter = calculator();
	const root = enter('2', 'sqrt');
	assert.equal(enter('+/-'), `-${root}`);
	assert.equal(enter('+/-'), root);
	assert.equal(enter('1', '/', '1', ...'0000000', '='), '1e-7');
	assert.equal(enter('+/-'), '-1e-7');
	assert.equal(enter('1', '.', '0', '0', '+/-'), '-1.00');
	assert.equal(enter('Backspace'), '-1.0');
});

test('overflow ends a calculation and the next digit starts a new one', () => {
	const enter = calculator();
	const large = [...'1000000000000000'];
	enter(...large);
	for (let index = 1; index < 20; index++) {
		enter('*', ...large, '=');
	}

	assert.equal(enter('*', ...large, '='), 'Overflow.');
	assert.equal(enter('6', '+', '1', '='), '7.');
});

test('percentage and reciprocal overflow reset the operator just like binary overflow', () => {
	const enter = calculator();
	const large = [...'1000000000000000'];
	enter(...large);
	for (let index = 1; index < 20; index++) {
		enter('*', ...large, '=');
	}

	assert.equal(enter('MS', '+', ...large, '%'), 'Overflow.');
	assert.equal(enter('4', '+', '1', '='), '5.');
	assert.equal(enter('1', '/', 'MR', '=', '/', ...large, '=', '1/x'), 'Overflow.');
	assert.equal(enter('6', '/', '2', '='), '3.');
});

test('overflow in memory addition preserves the last finite memory', () => {
	const enter = calculator();
	enter('1');
	for (let index = 0; index < 22; index++) {
		enter('*', '1', ...'00000000000000', '=');
	}

	assert.equal(enter('MS'), '1e+308');
	assert.equal(enter('M+'), 'Overflow.');
	assert.equal(enter('MR'), '1e+308');
	assert.equal(enter('+', '1', '0', '0', '%'), '1e+308');
});

test('editing a negative fraction back to an integer drops the leading zero', () => {
	const enter = calculator();
	assert.equal(enter('.', '3', '+/-', 'Backspace', 'Backspace', '5'), '-5.');
	assert.equal(enter('C', '.', '4', '+/-', 'Backspace', 'Backspace', '.', '7'), '-0.7');
	assert.equal(enter('Backspace', 'Backspace', 'Backspace'), '0.');
	assert.equal(enter('0', '0', '8'), '8.');
});

test('a 16 digit safe integer survives calculation, recall and sign changes', () => {
	const enter = calculator();
	const value = '1234567890123456';
	assert.equal(enter(...value, '+', '1', '='), '1234567890123457.');
	assert.equal(enter('MS', 'C', 'MR', '+/-'), '-1234567890123457.');
	assert.equal(enter('C', ...'9007199254740991', '-', '1', '='), '9007199254740990.');
	assert.equal(enter('C', '0', '.', '1', '+', '0', '.', '2', '='), '0.3');
});
