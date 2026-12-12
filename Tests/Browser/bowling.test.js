import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/Christmas.js', import.meta.url), 'utf8');
const scoring = source.slice(source.indexOf('const frameScores ='), source.indexOf('const renderSheet ='));
const helpers = fs.readFileSync(new URL('../../public/scripts/geocities-element.js', import.meta.url), 'utf8');
const sum = vm.runInNewContext(helpers.slice(helpers.indexOf('const sum ='), helpers.indexOf('// A random item')) + 'sum');
const {frameScores, gameState, ballMarks} = vm.runInNewContext(`${scoring}\n({frameScores, gameState, ballMarks})`, {sum});

test('a strike waits for two bonus rolls and a spare waits for one', () => {
	for (const [rolls, totals] of [
		[[], []],
		[[10, 5], [undefined, undefined]],
		[[10, 5, 5], [20, undefined]],
		[[10, 5, 5, 6, 1], [20, 36, 43]],
		[[10, 10, 10], [30, undefined, undefined]],
	]) {
		assert.deepEqual(Array.from(frameScores(rolls), frame => frame.total), totals);
	}
});

test('tenth frame bonus balls finish the score without adding frames', () => {
	for (const [rolls, total] of [
		[Array(12).fill(10), 300],
		[Array(21).fill(5), 150],
		[Array(20).fill(5), undefined],
		[Array(20).fill(0), 0],
		[[...Array(18).fill(0), 10, 4, 6], 20],
	]) {
		const frames = frameScores(rolls);
		assert.equal(frames.length, 10);
		assert.equal(frames.at(-1).total, total);
		assert.equal(gameState(rolls).isOver, total !== undefined);
	}
});

test('the tenth frame resets the pins for a spare or a second strike', () => {
	for (const [balls, isFreshRack, marks] of [
		[[6, 4, 10], true, '6 / X'],
		[[10, 10, 4], true, 'X X 4'],
		[[10, 4, 6], false, 'X 4 /'],
		[[10, 0, 10], false, 'X - /'],
	]) {
		const beforeBonus = gameState([...Array(18).fill(0), ...balls.slice(0, 2)]);
		assert.equal(beforeBonus.isOver, false);
		assert.equal(beforeBonus.isFreshRack, isFreshRack);
		assert.equal(ballMarks(balls, true).join(' '), marks);
	}
});
