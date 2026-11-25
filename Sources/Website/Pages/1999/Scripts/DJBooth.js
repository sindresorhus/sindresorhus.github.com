// The turntable of the DJ booth in the Music Room on the 1999 page. The record is two bars of a breakbeat, rendered once into a buffer. Scratching plays small pieces of it, forward or from a reversed copy, as fast as the record moves under the pointer. A record turns at 33⅓ RPM, so one turn is 1.8 seconds of music. It plays through the sound card of the Music Room, `geocities-sound-card.js`.
import GeoCitiesElement, {randomItem, clamp, hasModifier, midiFrequency} from '/scripts/geocities-element.js';
import {context, connectVolume, startAudio, tone, pluck, voice, drums, startPlaying, stopPlaying, makeBus, addStopHandler} from '/scripts/geocities-sound-card.js';

class Turntable extends GeoCitiesElement {
	connected() {
		const {record, play: playButton, airHorn, rewind} = this.parts;
		const {signal} = this;
		connectVolume(this.querySelectorAll('[data-music-volume]'), signal);
		const secondsPerTurn = 1.8;
		const tempo = 95;
		const loopLength = (8 * 60) / tempo;
		let renderedRecord;
		let rendering;
		let deckBus;
		let playingBeat;
		let position = 0;
		let angle = 0;
		let drag;

		// Renders the record: a breakbeat, a bass line, and a voice that shouts “Ahh!” at the start of each bar, which is what DJs scratch.
		const renderRecord = () => {
			// A render that failed is tried again on the next press.
			rendering ??= (async () => {
				const offline = new OfflineAudioContext({numberOfChannels: 1, length: Math.ceil(loopLength * 44_100), sampleRate: 44_100});
				const destination = offline.destination;
				const sixteenth = 60 / tempo / 4;

				for (let step = 0; step < 32; step++) {
					const time = step * sixteenth;
					const barStep = step % 16;

					if ([0, 10].includes(barStep)) {
						drums.kick(time, destination);
					}

					if (barStep === 4 || barStep === 12) {
						drums.snare(time, destination, 0.5);
					}

					if (step % 2 === 0) {
						drums.hat(time, destination, 0.12);
					}

					if ([0, 3, 6, 8, 11].includes(barStep)) {
						pluck({frequency: midiFrequency(step < 16 ? 40 : 43), time, duration: sixteenth * 2, destination, type: 'sawtooth', volume: 0.25, filter: {type: 'lowpass', frequency: 500}});
					}
				}

				for (const bar of [0, 1]) {
					voice({frequency: bar === 0 ? 220 : 196, slideTo: bar === 0 ? 180 : 160, time: bar * 16 * sixteenth, duration: 0.45, destination, from: 'a', to: 'uh', volume: 0.6});
				}

				const forward = await offline.startRendering();
				const reverse = new AudioBuffer({length: forward.length, sampleRate: forward.sampleRate});
				reverse.getChannelData(0).set(Float32Array.from(forward.getChannelData(0)).reverse());
				renderedRecord = {forward, reverse};
			})().catch(error => {
				rendering = undefined;
				throw error;
			});

			return rendering;
		};

		const wrap = seconds => ((seconds % loopLength) + loopLength) % loopLength;

		const currentPosition = () => (playingBeat ? wrap(position + (context.currentTime - playingBeat.startTime)) : position);

		const turnTo = degrees => {
			angle = degrees;
			record.style.rotate = `${angle}deg`;
		};

		// While the beat plays, the record turns with it, unless the visitor prefers reduced motion. It only turns while the record is on the screen and the tab is visible.
		const spinning = this.loop(() => {
			if (playingBeat && !drag) {
				turnTo((currentPosition() / secondsPerTurn) * 360);
			}
		}, {while: () => isBeatOn && !this.reducedMotion, target: record});

		const startBeat = () => {
			// A rewind can finish after Play has already started a beat. The deck owns only one loop.
			playingBeat?.source.stop();
			const source = new AudioBufferSourceNode(context, {buffer: renderedRecord.forward, loop: true});
			const startTime = context.currentTime + 0.02;
			source.connect(deckBus);
			source.start(startTime, position);
			playingBeat = {source, startTime};
		};

		const pauseBeat = () => {
			position = currentPosition();
			playingBeat?.source.stop();
			playingBeat = undefined;
		};

		let isBeatOn = false;
		let audioSession = {};
		let rewinding;

		const cancelRewind = () => {
			rewinding?.timer.cancel();
			rewinding?.source.stop();
			rewinding = undefined;
		};

		const cancelPendingAudio = () => {
			audioSession = {};
			cancelRewind();
		};

		const player = {
			stop() {
				cancelPendingAudio();

				if (!isBeatOn) {
					return;
				}

				pauseBeat();
				isBeatOn = false;
				spinning.stop();
				stopPlaying(player);
				playButton.setAttribute('aria-pressed', 'false');
				playButton.textContent = '▶ Play the beat';
			},
		};

		const prepare = async () => {
			if (!startAudio()) {
				return;
			}

			const session = audioSession;
			// The record is quiet, as it was rendered without any limit, so the deck turns it up.
			if (!deckBus) {
				deckBus = makeBus();
				deckBus.gain.value = 2;
			}
			await renderRecord();

			// A stop retires the commands waiting for the render, while a later command can use its result.
			return session;
		};

		this.on(playButton, 'click', async () => {
			if (isBeatOn) {
				player.stop();
				this.say('The beat stopped. You can still scratch.');
				return;
			}

			// The record renders the first time, and a second press in the meantime must not start a second beat.
			if (await prepare() !== audioSession || isBeatOn) {
				return;
			}

			startPlaying(player);
			isBeatOn = true;
			startBeat();
			spinning.start();
			playButton.setAttribute('aria-pressed', 'true');
			playButton.textContent = '■ Stop the beat';
			this.say('The beat is on! Now drag the record back and forth.');
		});

		// A piece of the record, from a position, moved by a number of seconds in a time. Moving back plays the reversed copy.
		const scratch = (start, change, duration) => {
			if (!renderedRecord || Math.abs(change) < 0.0005) {
				return;
			}

			const isForward = change > 0;
			const length = Math.max(duration, 0.03);
			const source = new AudioBufferSourceNode(context, {buffer: isForward ? renderedRecord.forward : renderedRecord.reverse, loop: true, playbackRate: clamp(Math.abs(change) / length, 0.1, 6)});
			const envelope = new GainNode(context, {gain: 0});
			const time = context.currentTime;
			envelope.gain.setValueAtTime(0, time);
			envelope.gain.linearRampToValueAtTime(1, time + 0.005);
			envelope.gain.setValueAtTime(1, time + length - 0.005);
			envelope.gain.linearRampToValueAtTime(0, time + length);
			source.connect(envelope).connect(deckBus);
			source.start(time, isForward ? start : wrap(loopLength - start));
			source.stop(time + length + 0.01);
		};

		const pointerAngle = event => {
			const bounds = record.getBoundingClientRect();
			return Math.atan2(event.clientY - (bounds.top + (bounds.height / 2)), event.clientX - (bounds.left + (bounds.width / 2)));
		};
		this.on(record, 'pointerdown', async event => {
			if (event.pointerType === 'mouse' && event.button !== 0) {
				return;
			}

			event.preventDefault();
			record.focus({preventScroll: true});
			record.setPointerCapture(event.pointerId);
			const currentDrag = {pointerId: event.pointerId, lastAngle: pointerAngle(event), lastTime: performance.now()};
			drag = currentDrag;

			if (!renderedRecord) {
				this.say('Putting the needle on the record…');

				if (await prepare() !== audioSession || drag !== currentDrag) {
					return;
				}

				this.say('The needle is on. Wikka wikka! Press Play the beat to scratch over it.');
			}

			// The hand stops the record.
			if (playingBeat) {
				pauseBeat();
			}
		});

		this.on(record, 'pointermove', event => {
			if (!drag || event.pointerId !== drag.pointerId || !renderedRecord) {
				return;
			}

			const newAngle = pointerAngle(event);
			let change = newAngle - drag.lastAngle;

			// The angle jumps by a whole turn where it goes past the left side.
			if (change > Math.PI) {
				change -= Math.PI * 2;
			} else if (change < -Math.PI) {
				change += Math.PI * 2;
			}

			const now = performance.now();
			const seconds = (change / (Math.PI * 2)) * secondsPerTurn;
			scratch(position, seconds, (now - drag.lastTime) / 1000);
			position = wrap(position + seconds);
			turnTo(angle + ((change * 180) / Math.PI));
			drag.lastAngle = newAngle;
			drag.lastTime = now;
		});

		const letGo = event => {
			if (!drag || event.pointerId !== drag.pointerId) {
				return;
			}

			drag = undefined;

			if (isBeatOn && renderedRecord) {
				startBeat();
			}
		};

		this.on(record, 'pointerup', letGo);
		this.on(record, 'pointercancel', letGo);

		// The arrow keys scratch a quick “wikka” back or forth.
		this.on(record, 'keydown', async event => {
			if ((event.key !== 'ArrowLeft' && event.key !== 'ArrowRight') || hasModifier(event)) {
				return;
			}

			event.preventDefault();

			const session = await prepare();

			if (session !== audioSession) {
				return;
			}

			const wasPlaying = Boolean(playingBeat);
			pauseBeat();
			const change = event.key === 'ArrowRight' ? 0.18 : -0.18;
			scratch(position, change, 0.09);
			position = wrap(position + change);
			turnTo(angle + ((change / secondsPerTurn) * 360));

			if (wasPlaying) {
				this.timeout(100, () => {
					if (session === audioSession && isBeatOn && !playingBeat) {
						startBeat();
					}
				});
			}
		});

		this.on(airHorn, 'click', () => {
			if (!startAudio()) {
				return;
			}

			// The air horn: three blasts of brassy sawtooths, short, short, long.
			const time = context.currentTime + 0.02;

			for (const [start, length] of [[0, 0.16], [0.22, 0.16], [0.44, 0.7]]) {
				for (const [frequency, detune] of [[466, -10], [466, 10], [698, 0]]) {
					tone({frequency, slideTo: frequency * 0.96, time: time + start, duration: length, type: 'sawtooth', volume: 0.1, attack: 0.01, release: 0.05, detune, filter: {type: 'lowpass', frequency: 3200}});
				}
			}

			this.say(randomItem(['BWAAP BWAAP BWAAAAAP!', 'Big up the massive! BWAAAP!', 'Air horn! The crowd goes wild!']));
		});

		// The rewind: the record spins back fast, and the tune starts again from the top.
		this.on(rewind, 'click', async () => {
			if (await prepare() !== audioSession) {
				return;
			}

			cancelRewind();
			const start = currentPosition();
			pauseBeat();
			const source = new AudioBufferSourceNode(context, {buffer: renderedRecord.reverse, loop: true, playbackRate: 4});
			const time = context.currentTime;
			source.playbackRate.setValueAtTime(4, time);
			source.playbackRate.linearRampToValueAtTime(0.3, time + 0.8);
			const envelope = new GainNode(context, {gain: 1});
			envelope.gain.setValueAtTime(1, time + 0.6);
			envelope.gain.linearRampToValueAtTime(0, time + 0.8);
			source.connect(envelope).connect(deckBus);
			source.start(time, wrap(loopLength - start));
			source.stop(time + 0.85);

			if (!this.reducedMotion) {
				record.animate([{rotate: `${angle}deg`}, {rotate: `${angle - 1080}deg`}], {duration: 800, easing: 'ease-out'});
			}

			this.say('Pull up! Wheel it up, selecta! From the top!');
			const timer = this.timeout(850, () => {
				rewinding = undefined;
				position = 0;
				turnTo(0);

				if (!isBeatOn) {
					startPlaying(player);
					isBeatOn = true;
					playButton.setAttribute('aria-pressed', 'true');
					playButton.textContent = '■ Stop the beat';
					spinning.start();
				}

				if (!drag) {
					startBeat();
				}
			});
			rewinding = {source, timer};
		});

		// A rewind that started while the beat was off is not playing yet, so leaving the tab cancels it too.
		addStopHandler(cancelPendingAudio, signal);
		// A turntable can be removed while the record renders or plays. That connection must stop, even if it comes back.
		signal.addEventListener('abort', () => {
			player.stop();
		}, {once: true});
	}
}

customElements.define('geo-cities-dj-booth-turntable', Turntable);
