import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/site.js', import.meta.url), 'utf8');
const lookup = source.slice(source.indexOf('const contentForLink ='), source.indexOf('const show = async request =>'));

test('an external link preview can use the exact authored href before browser normalization', async () => {
	const href = 'HTTPS://ICLOUD.COM:443/shortcuts/41adf21d1bea44499d5034864687d01d?ref=example';
	const url = new URL(href);
	const preview = {name: 'Example Shortcut'};
	const contentForLink = vm.runInNewContext(`let contentsByLink = Promise.resolve(previews);\n${lookup}\ncontentForLink`, {
		location: {origin: 'https://sindresorhus.com'},
		previews: new Map([[href, preview]]),
	});
	const link = {href: url.href, origin: url.origin, getAttribute: name => name === 'href' ? href : null};

	assert.equal(await contentForLink(link), preview);
});

test('the current page only previews a known section, while another page falls back to its card', async () => {
	const location = new URL('https://example.com/dato');
	const previews = new Map([['/dato', 'Dato'], ['/dato#faq', 'Answer'], ['/velja', 'Velja']]);
	const contentForLink = vm.runInNewContext(`let contentsByLink = Promise.resolve(previews);\n${lookup}\ncontentForLink`, {location, previews});
	for (const [href, expected] of [['/dato', undefined], ['?ref=here', undefined], ['#faq', 'Answer'], ['#other', undefined], ['/velja', 'Velja'], ['/velja#other', 'Velja']]) {
		assert.equal(await contentForLink(new URL(href, location)), expected, href);
	}
});
