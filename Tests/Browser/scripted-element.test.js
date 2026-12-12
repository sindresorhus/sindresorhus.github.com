import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/scripted-element.js', import.meta.url), 'utf8')
	.replace(/^(?:import |export \{).*\n/gm, '')
	.replace('export default class', 'class');

async function connect(localStorage) {
	const frames = [];
	let report;
	const document = new EventTarget();
	document.body = {};
	document.visibilityState = 'visible';
	document.activeElement = document.body;
	const Element = vm.runInNewContext(`${source}\nScriptedElement`, {
		AbortController, AbortSignal, document, localStorage, prerendered: Promise.resolve(),
		HTMLElement: class extends EventTarget {isConnected = true;},
		IntersectionObserver: class {
			constructor(handler) {
				report = handler;
			}

			observe() {}
			disconnect() {}
		},
		matchMedia: () => new EventTarget(),
		requestAnimationFrame: callback => frames.push(callback),
	});
	const element = new Element();
	await element.connectedCallback();
	return {
		element,
		show() {
			report([{target: element, isIntersecting: true}]);
		},
		frame() {
			for (const callback of frames.splice(0)) {
				callback();
			}
		},
	};
}

test('a focus recovery queued before a move cannot steal focus after reconnecting', async () => {
	const {element, frame} = await connect();
	let focuses = 0;
	element.focusReplacement = () => ({focus() {focuses++;}});
	element.disabled = true;
	element.dispatchEvent(new Event('focusout'));
	element.disconnectedCallback();
	await element.connectedCallback();
	frame();
	assert.equal(focuses, 0);
	element.dispatchEvent(new Event('focusout'));
	frame();
	assert.equal(focuses, 1);
});

test('queued status messages cannot leak across connections or join a new announcement', async () => {
	const {element, frame} = await connect();
	const status = {};
	const other = {};
	element.say('stale', status);
	element.say('detached', other);
	element.disconnectedCallback();
	await element.connectedCallback();
	element.say('new', status, {join: true});
	element.say('message', status, {join: true});
	frame();
	assert.equal(status.textContent, 'new message');
	assert.equal(other.textContent, '');
});

test('a stored JSON null is missing even without a typed fallback', async () => {
	const {element} = await connect({getItem: () => 'null'});
	assert.equal(element.stored('selection'), undefined);
	assert.equal(element.stored('selection', 'first'), 'first');
});

test('element and page storage use the same keys, type checks and removal behavior', async () => {
	const values = new Map();
	const storage = {
		getItem: key => values.get(key) ?? null,
		setItem: (key, value) => values.set(key, String(value)),
		removeItem: key => values.delete(key),
	};
	const page = fs.readFileSync(new URL('../../public/scripts/geocities-element.js', import.meta.url), 'utf8')
		.replace(/^(?:import |export \{).*\n/gm, '')
		.replace(/^export (?:default )?/gm, '');
	const {load, save} = vm.runInNewContext(`${source}\n${page}\n({load, save})`, {localStorage: storage, HTMLElement: class {}, matchMedia: () => ({})});
	const {element} = await connect(storage);
	element.localName = 'pets';
	element.store('settings', false);
	assert.equal(load('pets-settings', true), false);
	assert.deepEqual(load('pets-settings', {}), {});
	save('pets-settings', {sheepCount: 4});
	assert.equal(element.stored('settings', {}).sheepCount, 4);
	assert.deepEqual(load('pets-settings', []), []);
	save('pets-settings', undefined);
	assert.equal(values.size, 0);
});

test('a delayed action waits for visibility and cannot resume on a new connection', async () => {
	const {element, show} = await connect();
	element.timeout = (_milliseconds, callback) => callback();
	const actions = [];
	element.waitUntilVisible(50).then(() => actions.push('old'));
	await Promise.resolve();
	element.disconnectedCallback();
	await element.connectedCallback();
	const ready = element.waitUntilVisible(50).then(() => actions.push('new'));
	await Promise.resolve();
	assert.deepEqual(actions, []);
	show();
	await ready;
	await element.waitUntilVisible(50);
	assert.deepEqual(actions, ['new']);
});
