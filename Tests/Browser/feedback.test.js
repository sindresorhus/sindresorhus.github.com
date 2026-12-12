import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/feedback.js', import.meta.url), 'utf8');

test('the link to send again still works if the browser stops allowing storage', () => {
	const setup = source.slice(source.indexOf('function showSentMessage'), source.indexOf('// The script in the head marks the page after a send'));
	for (const blocked of [true, false]) {
		let click;
		let backs = 0;
		let canceled = false;
		const link = {addEventListener(event, handler) { click = handler; }};
		vm.runInNewContext(setup + '\nshowSentMessage();', {
			document: {querySelector: selector => selector.endsWith('again-link') ? link : {}},
			apps: [], sentAppStorageKey: 'app', sentEmailStorageKey: 'email', sentStorageKey: 'sent',
			sessionStorage: {
				getItem: key => key === 'email' ? 'test@example.org' : undefined,
				removeItem(key) {
					if (blocked && key === 'sent') {
						throw new Error('Storage blocked');
					}
				},
			},
			history: {back() { backs++; }},
		});
		click({button: 0, preventDefault() { canceled = true; }});
		assert.equal(canceled, !blocked);
		assert.equal(backs, blocked ? 0 : 1);
	}
});

test('Chromium browsers without client hints still identify themselves in feedback', async () => {
	const setup = source.slice(source.indexOf('function detectPlatform'), source.indexOf('function addHiddenField'));
	for (const [userAgent, expected] of [
		['Chrome/130.0 Safari/537.36', 'Chrome 130.0'],
		['Chrome/130.0 Safari/537.36 Edg/130.1', 'Edge 130.1'],
		['Version/26.0 Safari/605.1.15', 'Safari 26.0'],
		['Firefox/143.0', 'Firefox 143.0'],
		['CriOS/130.2 Mobile Safari/604.1', 'Chrome 130.2'],
	]) {
		const result = await vm.runInNewContext(setup + '\nenvironmentInfo()', {
			navigator: {userAgent, languages: ['en']}, isMac: true, screen: {}, window: {}, document: {},
		});
		assert.ok(result.includes('Browser: ' + expected + '\n'), result);
	}
});
