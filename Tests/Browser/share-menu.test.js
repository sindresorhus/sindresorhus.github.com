import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const dom = fs.readFileSync(new URL('../../public/scripts/dom.js', import.meta.url), 'utf8').replace(/^export /gm, '');
const menu = fs.readFileSync(new URL('../../Sources/Website/Components/Scripts/OverflowMenu.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');

async function chooseShare(errorName) {
	const destination = '#share-popover';
	const page = {title: 'Dato', url: 'https://sindresorhus.com/dato'};
	const actions = [];
	const option = {dataset: {part: 'share'}, hasAttribute: () => true, hidden: true, disabled: true};
	const select = {value: destination, selectedOptions: [option], focus() {}};
	const popover = {
		popover: 'auto',
		showPopover({source}) {
			assert.equal(source, select);
			actions.push('fallback');
		},
		focus() {},
	};
	let Menu;
	const navigator = {
		canShare: () => true,
		async share(value) {
			assert.equal(value.title, page.title);
			assert.equal(value.url, page.url);
			actions.push('native');
			if (errorName) {
				throw new DOMException('Share response', errorName);
			}
		},
	};
	vm.runInNewContext(`${dom}\n${menu}`, {
		navigator,
		matchMedia: () => ({matches: false}),
		document: {getElementById: id => id === destination.slice(1) ? popover : undefined},
		console: {error() {}},
		HTMLElement: class {
			localName = 'overflow-menu';

			getAttribute(attribute) {
				return page[attribute.slice('share-'.length)];
			}

			querySelectorAll() {
				return [{getAttribute: () => 'share', parentElement: this, ...option}];
			}

			closest() {
				return {hidePopover: () => actions.push('close')};
			}

			addEventListener(_type, listener) {
				this.choose = listener;
			}
		},
		customElements: {define(_tag, constructor) { Menu = constructor; }},
	});
	const element = new Menu();
	element.connectedCallback();
	await element.choose({target: select});
	return actions;
}

test('a failed native share opens the share popover as a fallback', async () => {
	for (const error of ['DataError', 'NotAllowedError']) {
		assert.deepEqual(await chooseShare(error), ['native', 'close', 'fallback'], error);
	}
});

test('finishing or canceling a native share closes the menu without a fallback', async () => {
	assert.deepEqual(await chooseShare(), ['native', 'close']);
	assert.deepEqual(await chooseShare('AbortError'), ['native', 'close']);
});
