import assert from 'node:assert/strict';
import test from 'node:test';
import * as time from '../../public/scripts/geocities-time.js';

test('track and game timers show complete seconds and do not reset after an hour', () => {
	for (const [seconds, expected] of [[0, '0:00'], [5, '0:05'], [59.999, '0:59'], [60, '1:00'], [605, '10:05'], [4440, '74:00'], [6000, '100:00']]) {
		assert.equal(time.minutesAndSeconds(seconds), expected);
	}
});

test('clocks wrap at midnight and ignore fractional minutes', () => {
	for (const [minutes, expected] of [[0, '00:00'], [495, '08:15'], [1439.9, '23:59'], [1440, '00:00'], [1621, '03:01']]) {
		assert.equal(time.timeOfDay(minutes), expected);
	}
});

test('the tape counter and transfer time roll over minutes but keep total hours', () => {
	for (const [seconds, expected] of [[0, '0:00:00'], [59, '0:00:59'], [60, '0:01:00'], [3599, '0:59:59'], [3600, '1:00:00'], [90061, '25:01:01']]) {
		assert.equal(time.hoursMinutesAndSeconds(seconds), expected);
	}
});
