import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities.js', import.meta.url), 'utf8');
const paintSource = source.slice(source.indexOf('const saveUndoStep'), source.indexOf('const stamp ='));

class ImageData {
	constructor(data, width, height) {
		this.data = data;
		this.width = width;
		this.height = height;
	}
}

function paint(rows, paintColor = '#ff0000') {
	const width = rows[0].length;
	const height = rows.length;
	const paintCanvas = {width, height};
	const undoSteps = [];
	const sample = rows.flatMap(row => [...row].flatMap(value => value === '█' ? [0, 0, 0, 255] : [255, 255, 255, 255]));
	let image = new ImageData(Uint8ClampedArray.from(sample), width, height);
	let reads = 0;
	const paintContext = {
		getImageData() {
			reads++;
			return new ImageData(image.data.slice(), width, height);
		},
		putImageData(next) {
			image = next;
		},
	};
	const fill = vm.runInNewContext(`${paintSource}\nfill`, {paintCanvas, paintContext, paintColor, undoSteps, ImageData});
	return {fill, undoSteps, sample, image: () => [...image.data], reads: () => reads};
}

test('filling an area reads the canvas once and keeps the original pixels for Undo', () => {
	const canvas = paint(['  █  ', '  █  ', '  █  ']);
	canvas.fill({x: 1, y: 1});
	assert.equal(canvas.reads(), 1);
	assert.equal(canvas.undoSteps.length, 1);
	assert.deepEqual([...canvas.undoSteps[0].data], canvas.sample);

	const row = [
		255, 0, 0, 255, 255, 0, 0, 255,
		0, 0, 0, 255,
		255, 255, 255, 255, 255, 255, 255, 255,
	];
	assert.deepEqual(canvas.image(), [...row, ...row, ...row]);
});

test('filling with the existing color leaves Undo and pixels alone', () => {
	const canvas = paint(['██', '  '], '#000000');
	canvas.fill({x: 0, y: 0});
	assert.equal(canvas.reads(), 1);
	assert.deepEqual(canvas.undoSteps, []);
	assert.deepEqual(canvas.image(), canvas.sample);
});

test('fill does not reconnect diagonals at a canvas edge', () => {
	const canvas = paint(['█ ', ' █']);
	canvas.fill({x: 1, y: 0});
	assert.deepEqual(canvas.image(), [
		0, 0, 0, 255, 255, 0, 0, 255,
		255, 255, 255, 255, 0, 0, 0, 255,
	]);
});
