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

test('the π symbol is a separate factor next to a variable or a function', () => {
	assert.equal(equation('2πx')(3), 6 * Math.PI);
	assert.equal(equation('xπ')(2), 2 * Math.PI);
	assert.equal(equation('πsin(x)')(Math.PI / 2), Math.PI);
	assert.equal(equation('ππ')(0), Math.PI ** 2);
	assert.equal(equation('pi * x')(2), 2 * Math.PI);
	assert.throws(() => equation('pixel'), /pixel/);
});

test('equations pasted with math symbols use the same operators as typed equations', () => {
	assert.equal(equation('y = −x^2')(3), -9);
	assert.equal(equation('π ÷ 2 − x')(1), Math.PI / 2 - 1);
	assert.equal(equation('2 × x ÷ −4')(8), -4);
});

test('an explicit positive sign works on a factor or an exponent', () => {
	assert.equal(equation('+x')(5), 5);
	assert.equal(equation('2^+3')(0), 8);
	assert.equal(equation('3 * +(x - 1)')(4), 9);
	assert.throws(() => equation('x+'), /ends too early/);
});

test('a jump in a graph lifts the pen without losing the first point of the new segment', () => {
	const graph = source.slice(source.indexOf('let demoAngle ='), source.indexOf('// The Demo: z ='));
	const points = [];
	const context = {
		beginPath() {}, stroke() {},
		moveTo: (x, y) => points.push(['move', x, y]),
		lineTo: (x, y) => points.push(['line', x, y]),
	};
	vm.runInNewContext(`${graph}\ngraph();`, {
		plot: {width: 20, height: 10, getContext: () => context},
		parseEquation: equation, part: () => ({value: '12 * floor(x / 10)'}), graphing: {},
		drawAxes() {}, announce() {}, graphStatus: {},
	});
	assert.deepEqual(points.slice(9, 12), [['line', 9, 17], ['move', 10, 5], ['line', 11, 5]]);
	assert.equal(points.length, 21);
});
