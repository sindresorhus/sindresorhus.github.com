import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-mac.js', import.meta.url), 'utf8');
const graphSource = source.slice(source.indexOf('const functions = {sin:'), source.indexOf('const drawAxes ='));
const equation = vm.runInNewContext(`${graphSource}\nparseEquation`);

test('the Graphing Calculator rejects more than one decimal point in a number', () => {
	for (const input of ['1.2.3', '.1.2x', '1..2', '2 3x', '2^3 4']) {
		assert.throws(() => equation(input), {message: /number/i}, input);
	}
});

test('trailing decimal points stay part of the number', () => {
	assert.equal(equation('y = 2.x')(3), 6);
	assert.equal(equation('3. + .5x')(4), 5);
});

test('explicit products, exponents and implicit factors still work', () => {
	assert.equal(equation('2*.3')(0), 0.6);
	assert.equal(equation('2(x + 1)')(4), 10);
	assert.equal(equation('(x + 1)2')(4), 10);
	assert.equal(equation('2x^2 + sin(x)/x')(Math.PI), 2 * Math.PI ** 2);
	assert.equal(equation('-2^2 + 2^-2')(0), -3.75);
});
