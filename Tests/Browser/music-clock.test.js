import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-sound-card.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '').replace(/^export /gm, '');

function setupClock(stepLength) {
	const audio = {currentTime: 0};
	const steps = [];
	const visuals = new Map();
	let nextVisual = 0;
	let tick;
	const Clock = vm.runInNewContext(`${source}\ncontext = audio; Clock`, {
		audio,
		document: new EventTarget(),
		clamp: (value, minimum, maximum) => Math.min(Math.max(value, minimum), maximum),
		setInterval: callback => {
			tick = callback;
			return 1;
		},
		clearInterval() {
			tick = undefined;
		},
		setTimeout(callback, delay) {
			const timer = nextVisual++;
			visuals.set(timer, {callback, time: audio.currentTime + (delay / 1000)});
			return timer;
		},
		clearTimeout(timer) {
			visuals.delete(timer);
		},
	});
	const clock = new Clock({stepLength, onStep: (step, time) => steps.push({step, time})});
	return {
		clock,
		steps,
		advanceTo(time) {
			audio.currentTime = time;
			tick?.();
			for (const [timer, visual] of visuals) {
				if (visual.time <= time) {
					visuals.delete(timer);
					visual.callback();
				}
			}
		},
	};
}

test('music continues the sequence after a stalled main thread without replaying overdue steps', () => {
	const {clock, steps, advanceTo} = setupClock(() => 0.125);
	clock.start();
	assert.deepEqual(steps, [{step: 0, time: 0.08}]);

	advanceTo(30);
	assert.deepEqual(steps.map(({step}) => step), [0, 1, 2]);
	assert.ok(steps[1].time >= 30);
	assert.equal(steps[2].time - steps[1].time, 0.125);

	advanceTo(30.125);
	assert.equal(steps[3].step, 3);
	assert.equal(steps[3].time - steps[2].time, 0.125);
});

test('an ordinary timer delay keeps exact musical timing', () => {
	const {clock, steps, advanceTo} = setupClock(step => step === 0 ? 0.12 : 0.08);
	clock.start();
	advanceTo(0.1);
	assert.deepEqual(steps, [{step: 0, time: 0.08}, {step: 1, time: 0.2}]);
	clock.stop();
	advanceTo(30);
	assert.equal(steps.length, 2);
});

test('finishing the music scheduler keeps the final beat visuals, and stopping cancels them', () => {
	const {clock, steps, advanceTo} = setupClock(() => 0.125);
	const visuals = [];
	clock.start();
	clock.atTime(0.25, () => visuals.push('last beat'));
	clock.finishScheduling();
	advanceTo(0.125);
	assert.deepEqual(visuals, []);
	advanceTo(0.25);
	assert.deepEqual(visuals, ['last beat']);
	assert.equal(steps.length, 1);

	clock.start();
	clock.atTime(0.5, () => visuals.push('canceled beat'));
	clock.stop();
	advanceTo(0.5);
	assert.deepEqual(visuals, ['last beat']);
});
