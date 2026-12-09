import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import {setImmediate} from 'node:timers/promises';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-effects.js', import.meta.url), 'utf8');
const searchSource = source.slice(source.indexOf('// Search jumps'), source.indexOf('// Print prints'));
const toolbarSource = source.slice(source.indexOf('const toolbarActions'), source.indexOf('// Sparkles twinkle'));

function openNavigator() {
	const toolbar = new EventTarget();
	const scrolls = [];
	const toasts = [];
	const waits = [];
	const title = textContent => ({
		textContent,
		checkVisibility: () => true,
		scrollIntoView: options => scrolls.push([textContent, options.behavior]),
		animate() {},
		focus() {},
	});
	const headings = [title('First'), title('Second')];
	vm.runInNewContext(`${searchSource}\n${toolbarSource}`, {
		toolbar,
		panel: {querySelectorAll: () => headings},
		welcome: title('Home'),
		randomItem: items => items[waits.length],
		reducedMotion: {matches: true},
		showToast: text => toasts.push(text),
		whileBusy: task => task(),
		withTaskStatus: (_message, task) => task(),
		wait() {
			const {promise, resolve} = Promise.withResolvers();
			waits.push(resolve);
			return promise;
		},
		reload() {},
	});
	return {
		scrolls, toasts, waits,
		click(name) {
			const event = new Event('click');
			const button = {dataset: {navigatorButton: name}};
			Object.defineProperty(event, 'target', {value: {closest: () => button}});
			toolbar.dispatchEvent(event);
		},
	};
}

test('the older Navigator search cannot scroll over the newer one', async () => {
	const {click, scrolls, toasts, waits} = openNavigator();
	click('search');
	click('search');
	waits[1]();
	await setImmediate();
	waits[0]();
	await setImmediate();

	assert.deepEqual(scrolls, [['Second', 'instant']]);
	assert.equal(toasts.length, 1);
	assert.match(toasts[0], /Second/);
});

test('the Home button takes over while Navigator is searching', async () => {
	const {click, scrolls, toasts, waits} = openNavigator();
	click('search');
	click('home');
	waits[0]();
	await setImmediate();

	assert.deepEqual(scrolls, [['Home', 'instant']]);
	assert.deepEqual(toasts, []);
});
