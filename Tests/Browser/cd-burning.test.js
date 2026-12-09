import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/Napster.js', import.meta.url), 'utf8');
const burner = source.slice(source.indexOf('const burn = async'), source.indexOf("napster.on(burnButton, 'click'"));

function startBurn() {
	let now = 0;
	let pendingFrame;
	const document = new EventTarget();
	const discLabel = {};
	const disc = {dataset: {}, setAttribute() {}};
	const storage = new Map();
	const burn = vm.runInNewContext(`let isBurning; let coasters = 0; ${burner}\nburn`, {
		document, AbortController, disc, discLabel,
		performance: {now: () => now},
		requestAnimationFrame: callback => { pendingFrame = callback; },
		selectedSongs: () => [{seconds: 240}],
		sum: ([value]) => value,
		plural: count => `${count} song`,
		labelInput: {value: 'The Mix'},
		renderLibrary() {}, renderCoasters() {},
		burner: {focus() {}}, burnButton: {focus() {}}, burnStatus: {},
		bufferFill: {style: {}, dataset: {}}, writtenFill: {style: {}},
		napster: {
			on: (target, type, listener, options) => target.addEventListener(type, listener, options),
			say() {}, toast() {}, cheer() {},
			store: (key, value) => storage.set(key, value),
		},
	});
	return {
		disc, discLabel, storage,
		finished: burn(),
		frame(time) {
			now = time;
			const frame = pendingFrame;
			pendingFrame = undefined;
			frame?.(now);
		},
		move(clientX) {
			document.dispatchEvent(Object.assign(new Event('pointermove'), {clientX, clientY: 0}));
		},
	};
}

test('a completely depleted burner buffer makes a coaster before the next refill', async () => {
	const burn = startBurn();
	burn.frame(1000);
	burn.move(0);
	burn.move(500);
	burn.frame(1017);
	burn.frame(8000);
	await burn.finished;
	assert.equal(burn.disc.dataset.state, 'coaster');
	assert.equal(burn.discLabel.textContent, 'COASTER');
	assert.equal(burn.storage.get('coasters'), 1);
});

test('a partial drain and input during the starting grace period still allow a burn', async () => {
	const burn = startBurn();
	burn.frame(700);
	burn.move(0);
	burn.move(600);
	burn.frame(1000);
	burn.move(200);
	burn.frame(1017);
	burn.frame(8000);
	await burn.finished;
	assert.equal(burn.discLabel.textContent, 'The Mix');
	assert.equal(burn.storage.has('coasters'), false);
});
