import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/SudokuBoard.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');
const fullGrid = '_____________4BIOSFleWc0WCElGHZJNUgTKXZylWQTgTZ5gkU3JolRSBQlN2lpVBc4IAU';
const emptyGrid = 'AAAAAAAAAAAAAAAA';

function inspectDecoding() {
	const attempted = [];
	const decode = vm.runInNewContext(`${source}\ndecode`, {
		HTMLElement: class {},
		customElements: {define() {}},
		Uint8Array: class extends Uint8Array {
			static fromBase64(text, options) {
				attempted.push(text);
				return Uint8Array.fromBase64(text, options);
			}
		},
	});

	return {decode, attempted};
}

test('a shared Sudoku link skips decoding text longer than a full board code', () => {
	const {decode, attempted} = inspectDecoding();
	for (const text of [fullGrid + 'A', 'A'.repeat(4096)]) {
		assert.equal(decode(text), undefined);
	}

	assert.equal(attempted.length, 0);
});

test('the empty and full shared Sudoku board codes still decode', () => {
	const {decode, attempted} = inspectDecoding();
	assert.equal(decode(emptyGrid).join(''), '0'.repeat(81));
	assert.equal(decode(fullGrid).join(''), '483921657967345821251876493548132976729564138136798245372689514814253769695417382');
	assert.deepEqual(attempted, [emptyGrid, fullGrid]);
});
