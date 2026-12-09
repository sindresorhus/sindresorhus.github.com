import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-windows.js', import.meta.url), 'utf8');
const columnStart = source.indexOf('function undoFreecell()');
const columnEnd = source.indexOf('for (const [index, button] of freecellCells.entries())', columnStart);
const columnSource = source.slice(columnStart, columnEnd);

function startFreeCell() {
	const column = new EventTarget();
	const freecell = {columns: [[12, 9, 5]], cells: [undefined, undefined]};
	let now = 0;
	vm.runInNewContext(columnSource, {
		freecell,
		freecellColumns: [column],
		performance: {now: () => now},
		pickedCard: () => freecell.columns[0].at(-1),
		canGoHome: () => false,
		moveToCell(index) {
			freecell.cells[index] = freecell.columns[0].pop();
			freecell.selection = undefined;
		},
		renderFreecell() {},
	});
	return {
		freecell,
		click(detail, milliseconds = 50) {
			now += milliseconds;
			column.dispatchEvent(Object.assign(new Event('click'), {detail}));
		},
	};
}

test('pressing Enter twice selects and deselects a column', () => {
	const {freecell, click} = startFreeCell();
	click(0);
	assert.equal(freecell.selection.index, 0);
	click(0);
	assert.equal(freecell.selection, undefined);
	assert.deepEqual(freecell.columns, [[12, 9, 5]]);
	assert.deepEqual(freecell.cells, [undefined, undefined]);
});

test('FreeCell honors the double-click interval configured in the browser', () => {
	const {freecell, click} = startFreeCell();
	click(1);
	click(2, 600);
	assert.deepEqual(freecell.columns, [[12, 9]]);
	assert.deepEqual(freecell.cells, [5, undefined]);
});

test('the third click does not send a second card home or to a free cell', () => {
	const {freecell, click} = startFreeCell();
	click(1);
	click(2);
	click(3);
	assert.deepEqual(freecell.columns, [[12, 9]]);
	assert.deepEqual(freecell.cells, [5, undefined]);
});
