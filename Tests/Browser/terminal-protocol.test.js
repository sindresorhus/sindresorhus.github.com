import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';
import {hoursMinutesAndSeconds} from '../../public/scripts/geocities-time.js';

const source = fs.readFileSync(new URL('../../Sources/Website/Pages/1999/Scripts/WindowsTerminal.js', import.meta.url), 'utf8');
const downloads = source.slice(source.indexOf('function pickProtocol(file)'), source.indexOf('function whoIsOnline()'));

for (const [key, name] of [['Z', 'Zmodem'], ['X', 'Xmodem'], ['K', 'Kermit']]) {
	test(`the BBS uses ${name} when chosen from its transfer menu`, () => {
		const lines = [];
		let menu;
		let progress;
		const pickProtocol = vm.runInNewContext(`let mode; let liveTimer; ${downloads}\npickProtocol`, {
			hoursMinutesAndSeconds,
			println: line => lines.push(line),
			printLive: () => (progress = {}),
			scrollToEnd() {},
			input: {},
			showKeys() {},
			keyButton() {},
			menu: items => { menu = items; },
			formatNumber: number => String(number),
			terminal: {interval() {}},
			callRun: 1,
			Date: {now: () => 1000},
		});
		pickProtocol({name: 'WAFFLES.TXT', size: 2400});
		const choice = menu.find(item => item.key === key);
		assert.equal(choice.label, name);
		choice.action();
		assert.ok(lines.includes(`|11${name.toUpperCase()}: sending |15WAFFLES.TXT|11 (2400 bytes)`));
		assert.match(progress.textContent, /0\.0%/);
		assert.match(progress.textContent, /ETA 0:00:11$/);
	});
}
