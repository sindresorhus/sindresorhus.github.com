import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-chip.js', import.meta.url), 'utf8')
	.replace(/^import .*\n/gm, '').replace(/^export /gm, '');

function firstRow() {
	const oscillators = [];
	const frequencyOf = note => 440 * (2 ** ((note - 69) / 12));
	const {pattern, playSong} = vm.runInNewContext(`${source}\n({pattern, playSong})`, {midiFrequency: frequencyOf});
	const context = {
		currentTime: 0,
		sampleRate: 8,
		resume() {},
		createBuffer: () => ({getChannelData: () => new Float32Array(8)}),
		createGain() {
			return {
				context,
				gain: {setValueAtTime() {}, exponentialRampToValueAtTime() {}},
				connect: output => output,
			};
		},
		createPeriodicWave: () => ({}),
		createOscillator() {
			const events = [];
			oscillators.push(events);
			return {
				frequency: {setValueAtTime: (value, time) => events.push({value, time})},
				setPeriodicWave() {},
				connect: output => output,
				start() {},
				stop() {},
			};
		},
	};
	const track = note => [note, ...Array(15).fill('---')].join(' ');
	playSong({interval() {}}, {context, output: {}}, {
		bpm: 125,
		patterns: [pattern(track('C-4'), track('C-4'), track('C-3'), track('---'))],
	});
	return {oscillators, frequencyOf};
}

test('an unchanging lead or bass note schedules its frequency once', () => {
	const {oscillators: [lead, , bass], frequencyOf} = firstRow();
	assert.deepEqual(lead, [{value: frequencyOf(60), time: 0.06}]);
	assert.deepEqual(bass, [{value: frequencyOf(48), time: 0.06}]);
});

test('the chord channel still cycles through all four frequencies at 50 Hz', () => {
	const {oscillators: [, arpeggio], frequencyOf} = firstRow();
	assert.deepEqual(arpeggio.slice(0, 5).map(({value}) => value), [60, 64, 67, 72, 60].map(frequencyOf));
	assert.equal(arpeggio.length, 23);
	assert.ok(arpeggio.every(({time}, index) => time === 0.06 + index * 0.02));
});
