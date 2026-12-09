import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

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
