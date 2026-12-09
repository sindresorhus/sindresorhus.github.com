import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/contact.js', import.meta.url), 'utf8').replace(/^import .*\n/gm, '');

function loadContact(address, state) {
	const email = {href: 'mailto:sindre@example.com', querySelectorAll: () => []};
	let pageURL = new URL(address, 'https://example.com');
	let pageState = state;
	let replacements = 0;
	vm.runInNewContext(source, {
		prefersReducedMotion: true,
		document: {querySelector: () => email},
		location: pageURL,
		URL,
		URLSearchParams,
		history: {
			state,
			replaceState(nextState, _title, nextURL) {
				pageState = nextState;
				pageURL = nextURL;
				replacements++;
			},
		},
	});
	return {email: email.href, address: pageURL.href, state: pageState, replacements};
}

test('prefilled email survives reload after its parameters leave the address', () => {
	const original = loadContact('/contact?subject=C%2B%2B+help&body=First%0D%0ASecond&source=app#email', {unrelated: true});
	assert.equal(original.email, 'mailto:sindre@example.com?subject=C%2B%2B%20help&body=First%0D%0ASecond');
	assert.equal(original.address, 'https://example.com/contact?source=app#email');
	assert.equal(original.state.unrelated, true);
	assert.equal(original.replacements, 1);

	const reloaded = loadContact(original.address, original.state);
	assert.equal(reloaded.email, original.email);
	assert.equal(reloaded.replacements, 0);
});

test('a new contact link replaces the whole previous prefill', () => {
	const original = loadContact('/contact?subject=First&body=Original');
	const next = loadContact('/contact?subject=', original.state);
	assert.equal(next.email, 'mailto:sindre@example.com?subject=');
	assert.equal(loadContact(next.address, next.state).email, next.email);
	assert.equal(loadContact('/contact').email, 'mailto:sindre@example.com');
});
