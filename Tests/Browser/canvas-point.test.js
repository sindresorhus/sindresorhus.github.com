import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import * as canvas from '../../public/scripts/geocities-canvas.js';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-canvas.js', import.meta.url), 'utf8').replace(/^export /gm, '');
const canvasPoint = vm.runInNewContext(`${source}\ncanvasPoint`, {getComputedStyle: canvas => ({
	getPropertyValue: property => `${canvas.insets[property] ?? 0}px`,
})});

function renderedCanvas(rectangle, insets = {}) {
	return {width: 640, height: 440, insets, getBoundingClientRect: () => rectangle};
}

test('pointer coordinates map to the drawing inside the marble board border', () => {
	const canvas = renderedCanvas({left: 10, top: 20, width: 326, height: 226}, {
		'border-left-width': 3, 'border-right-width': 3, 'border-top-width': 3, 'border-bottom-width': 3,
	});
	const {x, y} = canvasPoint(canvas, {clientX: 23, clientY: 43});
	assert.deepEqual([x, y], [20, 40]);
});

test('canvas coordinates account for individual borders and padding on each side', () => {
	const canvas = renderedCanvas({left: 10, top: 20, width: 335, height: 236}, {
		'border-left-width': 3, 'border-right-width': 1, 'border-top-width': 2, 'border-bottom-width': 6,
		'padding-left': 9, 'padding-right': 2, 'padding-top': 3, 'padding-bottom': 5,
	});
	for (const [pointer, expected] of [
		[{clientX: 22, clientY: 25}, [0, 0]],
		[{clientX: 342, clientY: 245}, [640, 440]],
		[{clientX: 21, clientY: 24}, [-2, -2]],
	]) {
		const {x, y} = canvasPoint(canvas, pointer);
		assert.deepEqual([x, y], expected);
	}
});

test('a borderless canvas keeps fractional dimensions from the viewport', () => {
	const canvas = renderedCanvas({left: 10.25, top: 20.5, width: 320.5, height: 220.25});
	const {x, y} = canvasPoint(canvas, {clientX: 170.5, clientY: 130.625});
	assert.deepEqual([x, y], [320, 220]);
});

test('a high resolution canvas maps to logical drawing units inside the border', () => {
	const canvas = renderedCanvas({left: 12, top: 6, width: 162.5, height: 114}, {
		'border-left-width': 2, 'padding-top': 4,
	});
	for (const [clientX, clientY, expected] of [[14, 10, [0, 0]], [94.25, 65, [160, 110]], [174.5, 120, [320, 220]]]) {
		const {x, y} = canvasPoint(canvas, {clientX, clientY}, 320, 220);
		assert.deepEqual([x, y], expected);
	}
});

test('pointer rotation follows the short arc across the left side in both directions', () => {
	const rotation = vm.runInNewContext(`${source}\nangleChange`);
	const halfTurn = Math.PI;
	for (const [from, to, change] of [[0, 0, 0], [0, halfTurn, halfTurn], [halfTurn, 0, -halfTurn], [3, -3, 2 * halfTurn - 6], [-3, 3, 6 - 2 * halfTurn], [-halfTurn, halfTurn, 0], [1.5, 2, 0.5]]) {
		assert.equal(rotation(from, to), change);
	}
});

test('speech bubbles and subtitles wrap complete words at the measured width', () => {
	const context = {measureText: text => ({width: text.length * 2})};
	assert.deepEqual(canvas.wrapText(context, 'One two three', 14), ['One two', 'three']);
	assert.deepEqual(canvas.wrapText(context, 'One two three', 12), ['One', 'two', 'three']);
	assert.deepEqual(canvas.wrapText(context, 'Unbroken', 6), ['Unbroken']);
	assert.deepEqual(canvas.wrapText(context, '', 6), []);
});

test('a polygon starts a fresh closed path with each vertex in order', () => {
	const calls = [];
	const context = {
		beginPath() { calls.push('begin'); },
		moveTo(x, y) { calls.push(['move', x, y]); },
		lineTo(x, y) { calls.push(['line', x, y]); },
		closePath() { calls.push('close'); },
	};
	canvas.tracePolygon(context, [{x: 1, y: 2}, {x: -3, y: 0}, {x: 2.5, y: 5}]);
	assert.deepEqual(calls, ['begin', ['move', 1, 2], ['line', -3, 0], ['line', 2.5, 5], 'close']);
});

test('six digit colors preserve each channel, including leading zeroes', () => {
	assert.deepEqual(canvas.hexToRgb('#00ff0A'), [0, 255, 10]);
	assert.deepEqual(canvas.hexToRgb('#aBcDeF'), [171, 205, 239]);
	assert.deepEqual(canvas.hexToRgb('#000000'), [0, 0, 0]);
});

test('the quadratic easing curves agree at the endpoints and take distinct paths between them', () => {
	assert.deepEqual([0, 0.25, 0.5, 0.75, 1].map(canvas.easeInOut), [0, 0.125, 0.5, 0.875, 1]);
	assert.deepEqual([0, 0.25, 0.5, 0.75, 1].map(canvas.easeOut), [0, 0.4375, 0.75, 0.9375, 1]);
});

test('pixel text measures the uppercase glyphs it actually draws', () => {
	const columns = [];
	const context = {fillRect(x) { columns.push(x); }};
	canvas.drawPixelText(context, 'ß', 30, 0, 'white', {scale: 2, align: 'right'});
	assert.equal(canvas.pixelTextWidth('ß', 2), 30 - Math.min(...columns));
	assert.equal(canvas.pixelTextWidth(''), 0);
	assert.equal(canvas.pixelTextWidth('🦄1', 2), 14);
	assert.equal(canvas.pixelTextWidth(0), 3);
});

test('sprite width counts palette symbols like the drawing loop', () => {
	const pixels = [];
	const makeSprite = vm.runInNewContext(`${source}\nmakeSprite`, {
		document: {createElement: () => ({getContext: () => ({fillRect(...rectangle) { pixels.push(rectangle); }})})},
	});
	const image = makeSprite(['🟩x', 'x'], {'🟩': 'green', x: 'red'}, 3);
	assert.deepEqual([image.width, image.height], [6, 6]);
	assert.deepEqual(pixels, [[0, 0, 3, 3], [3, 0, 3, 3], [0, 3, 3, 3]]);
});

test('rounded rectangles start a new path that can be filled, outlined or clipped', () => {
	const calls = [];
	const context = {
		beginPath: () => calls.push('begin'),
		roundRect: (...arguments_) => calls.push(arguments_),
	};
	canvas.roundedRectangle(context, 2, 4, 40, 60, 2);
	canvas.roundedRectangle(context, 0, 3, 20, 32, [4, 3]);
	assert.deepEqual(calls, ['begin', [2, 4, 40, 60, 2], 'begin', [0, 3, 20, 32, [4, 3]]]);
});

test('a linear gradient preserves the endpoints and the order of coincident stops', () => {
	const stops = [[0, 'red'], [0.5, 'green'], [0.5, 'blue'], [1, 'black']];
	const added = [];
	const gradient = {addColorStop: (...stop) => added.push(stop)};
	const context = {
		createLinearGradient(...coordinates) {
			assert.deepEqual(coordinates, [10, 2, -4, 5]);
			return gradient;
		},
	};

	assert.equal(canvas.linearGradient(context, 10, 2, -4, 5, stops), gradient);
	assert.deepEqual(added, stops);
});

test('ellipses keep their rotation, fill and minimum radius', () => {
	const arcs = [];
	const context = {
		beginPath() {},
		ellipse(...values) {
			arcs.push([this.fillStyle, ...values]);
		},
		fill() {},
	};
	canvas.fillEllipse(context, 'red', 5, 6, 3, 4, -0.5);
	canvas.fillEllipse(context, 'blue', 1, 2, 0, -2);
	assert.deepEqual(arcs, [['red', 5, 6, 3, 4, -0.5, 0, 2 * Math.PI], ['blue', 1, 2, 0.1, 0.1, 0, 0, 2 * Math.PI]]);
});
