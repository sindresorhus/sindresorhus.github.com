import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-element.js', import.meta.url), 'utf8')
	.replace(/^(?:import |export \{).*\n/gm, '')
	.replace(/^export (?:default )?/gm, '');
const helpers = vm.createContext({ScriptedElement: class {}});
vm.runInContext(source, helpers);

test('a frame only updates the scoreboard when its text changes', () => {
	const setText = vm.runInContext('setText', helpers);
	const writes = ['Score 0'];
	const score = {
		get textContent() {
			return writes.at(-1);
		},
		set textContent(text) {
			writes.push(text);
		},
	};

	for (const text of ['Score 0', 'Score 1', 'Score 1', '', '', 'Score 0']) {
		setText(score, text);
	}

	assert.deepEqual(writes, ['Score 0', 'Score 1', '', 'Score 0']);
});

test('the room leaves browser zoom and navigation shortcuts alone', () => {
	const room = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/Room.js', import.meta.url), 'utf8');
	const controls = room.slice(room.indexOf('const movementKeys ='), room.indexOf("room.on(view, 'blur'"));
	const state = {zoom: 1};
	const status = {textContent: 'Welcome'};
	const view = new EventTarget();
	vm.runInContext(controls, Object.assign(helpers, {
		view, state, status, update() {}, input: {keys: new Set()}, hotspotAt() {}, loop: {isVisible: true, start() {}},
		room: {on: (target, type, listener) => target.addEventListener(type, listener)},
	}));
	const press = (key, modifiers) => view.dispatchEvent(Object.assign(new Event('keydown', {cancelable: true}), {key}, modifiers));
	for (const key of ['=', '+', '-', 'ArrowRight']) {
		for (const modifier of ['ctrlKey', 'metaKey', 'altKey']) {
			assert.equal(press(key, {[modifier]: true}), true);
			view.dispatchEvent(Object.assign(new Event('keyup'), {key, [modifier]: true}));
		}
	}

	assert.equal(status.textContent, 'Welcome');
	assert.equal(press('ArrowRight'), false);
	status.textContent = 'Turning';
	view.dispatchEvent(Object.assign(new Event('keyup'), {key: 'ArrowRight', ctrlKey: true}));
	assert.equal(status.textContent, 'Use the arrow keys to look around.');
	assert.equal(state.zoom, 1);
	assert.equal(press('+', {shiftKey: true}), false);
	assert.ok(state.zoom > 1);
	assert.equal(press('-'), false);
	assert.equal(state.zoom, 1);
});

test('totals start at zero and include deductions and fractional values', () => {
	const sum = vm.runInContext('sum', helpers);
	assert.equal(sum([]), 0);
	assert.equal(sum([15, 25, -10, -5]), 25);
	assert.equal(sum([1.5, 2.75]), 4.25);
});

test('white noise uses the device sample rate and covers fractional durations', () => {
	const whiteNoise = vm.runInContext('whiteNoise', helpers);
	helpers.Math = {ceil: Math.ceil, random: () => 0.25};
	helpers.AudioBuffer = class {
		constructor({length, sampleRate}) {
			this.samples = new Float32Array(length);
			this.sampleRate = sampleRate;
		}

		getChannelData(channel) {
			assert.equal(channel, 0);
			return this.samples;
		}
	};

	for (const [duration, length] of [[undefined, 16000], [2, 32000], [0.0001, 2]]) {
		const buffer = whiteNoise({sampleRate: 16000}, duration);
		assert.equal(buffer.sampleRate, 16000);
		assert.equal(buffer.samples.length, length);
		assert.ok(buffer.samples.every(sample => sample === -0.5));
	}
});

test('a disabled or unavailable sound creates no oscillator', () => {
	const playTone = vm.runInContext('playTone', helpers);
	for (const sound of [false, undefined]) {
		assert.doesNotThrow(() => playTone(sound, 440, 0, 0.2));
	}
});

test('bandpass noise uses the requested filter and the audio clock', () => {
	const playNoise = vm.runInContext('playNoise', helpers);
	const events = [];
	const connect = target => target;
	const source = {connect, start: time => events.push(time)};
	const filter = {connect, frequency: {}, Q: {}};
	const gain = {connect, gain: {
		setValueAtTime: (...values) => events.push(values),
		exponentialRampToValueAtTime: (...values) => events.push(values),
	}};
	const context = {currentTime: 7, sampleRate: 8000, createBufferSource: () => source, createGain: () => gain, createBiquadFilter: () => filter};
	helpers.AudioBuffer = class {
		constructor({length}) {
			this.length = length;
		}

		getChannelData() {
			return new Float32Array(this.length);
		}
	};
	playNoise(undefined, 0, 1);
	playNoise({context}, -1, 1);
	assert.deepEqual(events, []);
	playNoise({context}, 1, 0.5, {frequency: 450, volume: 0.4, q: 1});
	assert.equal(source.buffer.length, 4000);
	assert.equal(filter.frequency.value, 450);
	assert.equal(filter.type, 'bandpass');
	assert.equal(filter.Q.value, 1);
	assert.deepEqual(events, [[0.4, 8], [0.0001, 8.5], 8]);
});

test('toy tones schedule their slide, attack, fade and stop in the same time frame', () => {
	const playToyTone = vm.runInContext('playToyTone', helpers);
	const events = [];
	helpers.OscillatorNode = class {
		constructor(context, {type, frequency}) {
			events.push([type, frequency]);
		}

		frequency = {
			setValueAtTime: (...values) => events.push(values),
			exponentialRampToValueAtTime: (...values) => events.push(values),
		};
		connect = target => target;
		start = time => events.push(time);
		stop = time => events.push(time);
	};
	helpers.GainNode = class {
		connect = target => events.push(target);
		gain = {
			setValueAtTime: (...values) => events.push(values),
			linearRampToValueAtTime: (...values) => events.push(values),
			exponentialRampToValueAtTime: (...values) => events.push(values),
		};
	};
	playToyTone({context: {currentTime: 2}, output: 'speakers'}, 440, 1, {when: 1, slide: 220});
	assert.deepEqual(events, [['square', 440], [440, 3], [220, 4], [0, 3], [0.06, 3.005], [0.0001, 4], 'speakers', 3, 4.02]);
});

test('a new status supersedes a queued announcement on the same element', () => {
	const frames = [];
	helpers.requestAnimationFrame = callback => frames.push(callback);
	const announce = vm.runInContext('announce', helpers);
	const first = {textContent: 'before'};
	const second = {};
	announce(first, 'old');
	announce(second, 'first');
	announce(second, 'other');
	assert.equal(frames.length, 2);
	first.textContent = 'new';
	for (const frame of frames) {
		frame();
	}

	assert.equal(first.textContent, 'new');
	assert.equal(second.textContent, 'other');
});
