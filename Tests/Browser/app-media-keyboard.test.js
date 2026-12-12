import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/AppMedia.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');

function mediaPlayer(parts = {scroller: {children: [{}]}}, hasVideo = true) {
	let observers = 0;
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
			constructor() {
				observers++;
			}

			observe() {}
		},
		HTMLElement: class {
			querySelectorAll() {
				return hasVideo ? [video] : [];
			}
		},
		parts: () => parts,
		prefersReducedMotion: false,
		isComposingKey: event => event.isComposing || event.keyCode === 229,
		customElements: {define: (_tag, type) => { AppMedia = type; }},
	});
	new AppMedia().connectedCallback();

	return {
		observers,
		press(key, repeat = false, options = {}) {
			const event = Object.assign(new Event('keydown', {cancelable: true}), {key, repeat, ...options});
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

test('taps follow the visible slide before scrollend', () => {
	const scroller = Object.assign(new EventTarget(), {
		children: [0, 1].map(index => ({
			contains: target => target === scroller && index === 1,
			getBoundingClientRect: () => ({left: index * 100 - scroller.scrollLeft, width: 100}),
		})),
		clientWidth: 100,
		scrollWidth: 200,
		getBoundingClientRect: () => ({left: 0}),
		scrollTo({left}) {
			this.scrollLeft = left;
		},
	});
	mediaPlayer({scroller, previous: new EventTarget(), next: new EventTarget(), dots: {children: []}});

	// The swipe has brought the second video into view, but scrollend has not updated the buttons yet.
	scroller.scrollLeft = 99;
	scroller.dispatchEvent(new Event('click'));
	assert.equal(scroller.scrollLeft, 99);

	// With the first slide in view, the same tap scrolls to the second one.
	scroller.scrollLeft = 0;
	scroller.dispatchEvent(new Event('click'));
	assert.equal(scroller.scrollLeft, 100);
});

test('a shortcut or input method confirmation does not toggle a video', () => {
	const {press, counts} = mediaPlayer();
	for (const key of [' ', 'Enter']) {
		for (const options of [{metaKey: true}, {ctrlKey: true}, {altKey: true}, {isComposing: true}, {keyCode: 229}]) {
			assert.equal(press(key, false, options), false);
		}
	}

	assert.deepEqual(counts(), {plays: 0, pauses: 0});
});

test('a screenshot gallery needs no video observer', () => {
	assert.equal(mediaPlayer(undefined, false).observers, 0);
	assert.equal(mediaPlayer().observers, 1);
});
