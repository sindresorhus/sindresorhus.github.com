import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import {setImmediate} from 'node:timers/promises';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/HandheldCamera.js', import.meta.url), 'utf8');
const webcamState = source.slice(source.indexOf('const webcam = {'), source.indexOf('const storedAlbum'));
const webcamSetup = source.slice(source.indexOf('// The webcam, only after'), source.indexOf("this.on(window, 'pagehide'"));

function camera() {
	const messages = [];
	const requests = [];
	const video = {
		play() {
			const playback = Promise.withResolvers();
			requests.at(-1).playback = playback;
			return playback.promise;
		},
	};
	const button = {pressed: false, setAttribute(_name, value) { this.pressed = value === 'true'; }};
	let choose;
	const stop = vm.runInNewContext(`${webcamState}\n${webcamSetup}\nstopWebcam`, {
		on(_target, _type, callback) {
			choose = callback;
		},
		say: message => messages.push(message),
		isVisible: true,
		webcamButton: button,
		sceneButtons: [],
		state: {isOn: true},
		setMode() {},
		refresh() {},
		document: {createElement: () => video},
		navigator: {mediaDevices: {
			async getUserMedia() {
				const track = Object.assign(new EventTarget(), {
					stopped: false,
					stop() {
						this.stopped = true;
					},
				});
				const stream = {getTracks: () => [track]};
				requests.push({track, stream});
				return stream;
			},
		}},
	});
	return {
		button, messages, stop, video,
		async start() {
			const ready = choose();
			await setImmediate();
			return {...requests.at(-1), ready};
		},
	};
}

test('a rejected webcam preview turns off the camera and returns to the pictures', async () => {
	const {start, button, messages, video} = camera();
	const {track, playback, ready} = await start();
	playback.reject(new DOMException('Playback has been blocked', 'NotAllowedError'));
	await ready;
	assert.equal(track.stopped, true);
	assert.equal(video.srcObject, undefined);
	assert.equal(button.pressed, false);
	assert.match(messages.at(-1), /looks at my drawings/);
});

test('a late webcam playback result cannot change the next preview', async () => {
	const {start, stop, button, messages, video} = camera();
	const old = await start();
	stop();
	const current = await start();
	assert.equal(old.track.stopped, true);
	assert.equal(button.pressed, false);

	old.playback.reject(new DOMException('The source was changed', 'AbortError'));
	await old.ready;
	assert.equal(video.srcObject, current.stream);
	assert.equal(current.track.stopped, false);

	current.playback.resolve();
	await current.ready;
	assert.equal(button.pressed, true);
	assert.match(messages.at(-1), /camera cartridge/);

	current.track.dispatchEvent(new Event('ended'));
	assert.equal(button.pressed, false);
	assert.equal(video.srcObject, undefined);
});
