import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/AppMedia.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');

function mediaPlayer() {
	let plays = 0;
	let pauses = 0;
	const video = Object.assign(new EventTarget(), {
		paused: true,
		parentElement: {dataset: {}},
		async play() {
			plays++;
			this.paused = false;
		},
		pause() {
			pauses++;
			this.paused = true;
		},
	});
	let AppMedia;
	vm.runInNewContext(source, {
		AbortController,
		document: new EventTarget(),
		IntersectionObserver: class {
			observe() {}
		},
		HTMLElement: class {
			querySelectorAll() {
				return [video];
			}
		},
		parts: () => ({scroller: {children: [{}]}}),
		customElements: {define: (_tag, type) => { AppMedia = type; }},
	});
	new AppMedia().connectedCallback();

	return {
		press(key, repeat = false) {
			const event = Object.assign(new Event('keydown', {cancelable: true}), {key, repeat});
			video.dispatchEvent(event);
			return event.defaultPrevented;
		},
		counts: () => ({plays, pauses}),
	};
}

for (const key of ['Enter', ' ']) {
	test(`holding ${key === ' ' ? 'Space' : key} toggles playback once`, () => {
		const {press, counts} = mediaPlayer();
		assert.equal(press(key), true);
		assert.equal(press(key, true), true);
		assert.equal(press(key, true), true);
		assert.deepEqual(counts(), {plays: 1, pauses: 0});

		assert.equal(press(key), true);
		assert.deepEqual(counts(), {plays: 1, pauses: 1});
	});
}

test('other keys retain their browser behavior', () => {
	const {press, counts} = mediaPlayer();
	assert.equal(press('ArrowRight'), false);
	assert.equal(press('Tab'), false);
	assert.deepEqual(counts(), {plays: 0, pauses: 0});
});
