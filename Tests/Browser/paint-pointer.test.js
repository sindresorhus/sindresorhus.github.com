import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities.js', import.meta.url), 'utf8');
const paintSource = source.slice(source.indexOf('// The spray can keeps spraying'), source.indexOf('// The keyboard draws too'));

function openPaint() {
	const paintCanvas = new EventTarget();
	const strokes = [];
	const captures = [];
	paintCanvas.setPointerCapture = id => captures.push(id);
	vm.runInNewContext(`
		let lastPoint;
		const paintAt = point => {
			recordStart(point);
			lastPoint = point;
		};
		${paintSource}
	`, {
		paintCanvas,
		paintCursor: {hidden: true},
		paintTool: 'pencil',
		picturePoint: event => ({x: event.clientX}),
		drawLine: (from, to) => strokes.push([from.x, to.x]),
		recordStart: point => strokes.push([point.x]),
		clearInterval,
	});
	return {paintCanvas, strokes, captures};
}

function pointer(canvas, type, pointerId, clientX, button = 0) {
	canvas.dispatchEvent(Object.assign(new Event(type), {pointerId, clientX, button}));
}

test('a second touch cannot start, move, or end another pointer stroke', () => {
	const {paintCanvas, strokes, captures} = openPaint();
	pointer(paintCanvas, 'pointerdown', 1, 10);
	pointer(paintCanvas, 'pointerdown', 2, 50);
	pointer(paintCanvas, 'pointermove', 2, 60);
	pointer(paintCanvas, 'pointerup', 2, 60);
	pointer(paintCanvas, 'pointermove', 1, 20);
	pointer(paintCanvas, 'pointerup', 1, 20);
	pointer(paintCanvas, 'pointermove', 1, 30);
	assert.deepEqual(captures, [1]);
	assert.deepEqual(strokes, [[10], [10, 20]]);
});

test('only the captured pointer can cancel the stroke, and a new stroke can follow', () => {
	const {paintCanvas, strokes, captures} = openPaint();
	pointer(paintCanvas, 'pointerdown', 1, 10, 2);
	pointer(paintCanvas, 'pointerdown', 3, 30);
	pointer(paintCanvas, 'lostpointercapture', 1, 15);
	pointer(paintCanvas, 'pointermove', 3, 35);
	pointer(paintCanvas, 'lostpointercapture', 3, 30);
	pointer(paintCanvas, 'pointermove', 3, 40);
	pointer(paintCanvas, 'pointerdown', 4, 50);
	pointer(paintCanvas, 'pointercancel', 4, 50);
	pointer(paintCanvas, 'pointermove', 4, 60);
	assert.deepEqual(captures, [3, 4]);
	assert.deepEqual(strokes, [[30], [30, 35], [50]]);
});
