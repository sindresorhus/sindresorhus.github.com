import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/Calculator.js', import.meta.url), 'utf8');
const arithmetic = source.slice(source.indexOf('class CalculatorError'), source.indexOf('const display = new Display()'));
const graph = source.slice(source.indexOf('const graphColumns ='), source.indexOf('// MARK: TABLE'));

function calculator(settings = {}) {
	const memory = {
		variables: {},
		answer: 0,
		settings: {notation: 'normal', digits: 'float', angle: 'radian', ...settings},
		window: {xMinimum: 0, xMaximum: 94, yMinimum: 0, yMaximum: 62, xScale: 0, yScale: 0},
	};
	return vm.runInNewContext(`${arithmetic}\n${graph}\n({calculate, memory, graphScreen, drawAxes})`, {
		memory, screen: undefined, go() {}, drainBatteries() {}, ti83: {say() {}},
		clamp: (value, minimum, maximum) => Math.max(minimum, Math.min(value, maximum)),
		Display: class {
			clear() { this.rows = []; }
			line() {}
			set(column, row) { this.rows.push(row); }
		},
	});
}

test('combinations and permutations bind more tightly than products and division', () => {
	const {calculate} = calculator();
	assert.equal(calculate(['2', '*', '5', ' nCr ', '2']), '20');
	assert.equal(calculate(['4', '0', '/', '5', ' nPr ', '2']), '2');
	assert.equal(calculate(['2', '(', '5', ')', ' nCr ', '2']), '20');
	assert.equal(calculate(['2', '^', '3', ' nCr ', '2']), '28');
});

test('an overflowing input cannot disappear into a valid result or change memory', () => {
	const {calculate, memory} = calculator();
	calculate(['7', '→', 'A']);
	for (const tokens of [['1', '/', '1', 'ᴇ', '1', '0', '0'], ['0', '*', '1', 'ᴇ', '1', '0', '0', '→', 'A'], ['log(', '1', 'ᴇ', '1', '0', '0', ')']]) {
		assert.throws(() => calculate(tokens), /OVERFLOW/);
	}
	assert.equal(memory.answer, 7);
	assert.equal(memory.variables.A, 7);
	assert.equal(calculate(['1', 'ᴇ', '9', '9']), '1ᴇ99');
});

test('round without a precision follows the selected display precision', () => {
	const {calculate, memory} = calculator();
	calculate(['round(', '1', '/', '3', ')']);
	assert.equal(memory.answer, 0.3333333333);
	calculate(['round(', '1', 'ᴇ', '⁻', '1', '2', ')']);
	assert.equal(memory.answer, 1e-12);
	memory.settings.digits = 2;
	calculate(['round(', 'π', ')']);
	assert.equal(memory.answer, 3.14);
	calculate(['round(', 'π', ',', '4', ')']);
	assert.equal(memory.answer, 3.1416);
});

test('trigonometry preserves small nonzero angles as well as exact zeros', () => {
	const {calculate, memory} = calculator();
	for (const name of ['sin(', 'tan(']) {
		calculate([name, '1', 'ᴇ', '⁻', '1', '4', ')']);
		assert.equal(memory.answer, 1e-14);
		assert.equal(calculate([name, 'π', ')']), '0');
	}
	assert.equal(calculate(['cos(', 'π', '/', '2', ')']), '0');
	memory.settings.angle = 'degree';
	assert.equal(calculate(['sin(', '1', '8', '0', ')']), '0');
	assert.equal(calculate(['cos(', '2', '7', '0', ')']), '0');
});

test('tangent only has a pole on the vertical axis', () => {
	const {calculate, memory} = calculator({angle: 'degree'});
	for (const angle of ['90', '270', '⁻90']) {
		assert.throws(() => calculate(['tan(', ...angle, ')']), /DOMAIN/);
	}

	calculate(['tan(', ...'89.99999999999', ')']);
	assert.ok(memory.answer > 1e12);
});

test('axis ticks stop when a large offset makes adjacent indexes indistinguishable', () => {
	const {drawAxes} = calculator();
	const normal = {xMinimum: -1, xMaximum: 1, xScale: 0.5, yMinimum: -1, yMaximum: 1, yScale: 0.5};
	for (const axis of ['x', 'y']) {
		let pixels = 0;
		const target = {
			line() {},
			set() {
				assert.ok(++pixels <= 404, 'At most 101 ticks per axis');
			},
		};
		drawAxes(target, normal);
		assert.equal(pixels, 20);
		pixels = 0;
		drawAxes(target, {...normal, [axis + 'Minimum']: 1e16, [axis + 'Maximum']: 1e16 + 4, [axis + 'Scale']: 1});
		assert.equal(pixels, 0);
	}
});

test('a reciprocal cannot overflow and silently cancel later in a product', () => {
	const {calculate} = calculator();
	assert.equal(calculate(['1', 'ᴇ', '⁻', '9', '9', '¹']), '1ᴇ99');
	assert.throws(() => calculate(['1', 'ᴇ', '⁻', '1', '0', '1', '¹', '*', '0']), /OVERFLOW/);
	assert.throws(() => calculate(['0', '¹']), /DIVIDE BY 0/);
});

test('an exponent cannot contain another exponent or decimal point', () => {
	const {calculate, memory} = calculator();
	assert.equal(calculate([...'ᴇ3']), '1000');
	assert.equal(calculate([...'2ᴇ⁻1', '(', '5', ')']), '1');
	for (const expression of ['1ᴇ2.3', '1ᴇ2ᴇ3', '1ᴇ⁻.5', '.ᴇ2', '1ᴇ⁻', '1..2']) {
		assert.throws(() => calculate([...expression]), /SYNTAX/, expression);
		assert.equal(memory.answer, 1);
	}
});

test('fixed decimals and round agree at decimal ties and at zero', () => {
	const {calculate, memory} = calculator({digits: 2});
	for (const [input, expected] of [['1.005', '1.01'], ['⁻1.005', '⁻1.01'], ['2.675', '2.68'], ['⁻.004', '.00'], ['.004', '.00']]) {
		assert.equal(calculate([...input]), expected);
		assert.equal(calculate(['round(', ...input, ')']), expected);
		assert.equal(memory.answer, Number(expected.replace('⁻', '-')));
	}
	memory.settings.digits = 0;
	assert.equal(calculate([...'⁻.1']), '0');
	assert.equal(memory.answer, -0.1);
	memory.settings.notation = 'sci';
	memory.settings.digits = 2;
	assert.equal(calculate([...'10.05']), '1.01ᴇ1');
});

test('Fix rounds only once just below a decimal tie', () => {
	for (const notation of ['normal', 'sci', 'eng']) {
		const {calculate} = calculator({notation, digits: 2});
		for (const input of ['1.0049999999', '⁻1.0049999999', '9.9949999999']) {
			assert.equal(calculate([...input]), calculate(['round(', ...input, ')']), notation);
		}
	}
});

test('scientific and engineering notation normalize tiny numbers and rounded carries', () => {
	const {calculate, memory} = calculator({notation: 'sci'});
	assert.equal(calculate([...'5ᴇ⁻324']), '5ᴇ⁻324');
	memory.settings.digits = 2;
	assert.equal(calculate([...'9.999']), '1.00ᴇ1');
	assert.equal(calculate([...'⁻9.999']), '⁻1.00ᴇ1');
	memory.settings.notation = 'eng';
	assert.equal(calculate([...'999.999']), '1.00ᴇ3');
	assert.equal(calculate([...'⁻0.000999999']), '⁻1.00ᴇ⁻3');
	assert.equal(calculate([...'0.019']), '19.00ᴇ⁻3');
	assert.equal(calculate([...'0']), '.00ᴇ0');
});

test('multiples of π keep their exact axes across several rotations', () => {
	const {calculate} = calculator();
	for (const turns of ['11', '⁻11', '15', '19']) {
		assert.equal(calculate(['sin(', ...turns, 'π', ')']), '0');
		assert.equal(calculate(['cos(', ...turns, 'π', '/', '2', ')']), '0');
		assert.throws(() => calculate(['tan(', ...turns, 'π', '/', '2', ')']), /DOMAIN/);
	}

	assert.notEqual(calculate(['sin(', '1', '1', 'π', '+', ...'1ᴇ⁻11', ')']), '0');
	assert.notEqual(calculate(['sin(', ...'1ᴇ20', ')']), '0');
});

test('scientific and engineering display round trips leave stored values untouched', () => {
	for (const notation of ['sci', 'eng']) {
		const {calculate, memory} = calculator({notation});
		for (const power of [-99, -98, -7, -3, -1, 0, 2, 3, 8, 97, 99]) {
			const result = calculate(['⁻', '2', '.', '5', 'ᴇ', ...String(power).replace('-', '⁻'), '→', 'A']);
			const expected = Number(`-2.5e${power}`);
			assert.equal(memory.answer, expected);
			assert.equal(memory.variables.A, expected);
			assert.equal(Number(result.replaceAll('⁻', '-').replace('ᴇ', 'e')), expected);
			if (notation === 'eng') {
				assert.ok(Number(result.split('ᴇ')[1].replace('⁻', '-')) % 3 === 0);
			}
		}
	}
});

test('failed computations preserve both Ans and a previous variable assignment', () => {
	const {calculate, memory} = calculator();
	calculate(['7', '→', 'A']);
	calculate(['3']);
	for (const [tokens, error] of [
		[['1', '/', '0'], /DIVIDE BY 0/],
		[['⁻', '1', 'ᴇ', '2', '.'], /SYNTAX/],
		[['√(', '⁻', '1', ')'], /NONREAL ANS/],
		[['7', '0', '!'], /OVERFLOW/],
	]) {
		assert.throws(() => calculate([...tokens, '→', 'A']), error);
		assert.equal(memory.answer, 3);
		assert.equal(memory.variables.A, 7);
	}
});

test('unrelated calculations keep the graph, including when X is stored on the home screen', () => {
	const {calculate, memory, graphScreen} = calculator();
	memory.functions = [{isEnabled: true, tokens: ['X']}, {isEnabled: true, tokens: ['X', '+', 'A']}];
	graphScreen.start();
	graphScreen.finishDrawing();
	for (const tokens of [['3'], ['4', '→', 'B'], ['5', '→', 'X']]) {
		calculate(tokens);
		graphScreen.start();
		assert.equal(graphScreen.isBusy(), false);
	}

	calculate(['2', '→', 'A']);
	graphScreen.start();
	assert.equal(graphScreen.isBusy(), true);
});

test('changing Ans or a stored variable invalidates completed and unfinished graphs', () => {
	const {calculate, memory, graphScreen} = calculator();
	memory.functions = [{isEnabled: true, tokens: ['A', '+', 'Ans']}];
	calculate(['2', '→', 'A']);
	graphScreen.start();
	graphScreen.finishDrawing();
	assert.equal(graphScreen.buffer.rows[0], 58);
	assert.throws(() => calculate(['1', '/', '0']), /DIVIDE BY 0/);
	graphScreen.start();
	assert.equal(graphScreen.isBusy(), false);
	calculate(['5', '→', 'A']);
	graphScreen.start();
	assert.equal(graphScreen.isBusy(), true);
	graphScreen.update(0.03);
	assert.equal(graphScreen.buffer.rows[0], 52);
	graphScreen.key('enter');
	assert.equal(graphScreen.isPaused(), true);
	calculate(['3']);
	graphScreen.start();
	assert.equal(graphScreen.isPaused(), false);
	graphScreen.finishDrawing();
	assert.equal(graphScreen.buffer.rows[0], 54);
});
