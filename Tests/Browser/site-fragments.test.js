import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/dom.js', import.meta.url), 'utf8').replace(/^export /gm, '');
const ids = ['café', 'a+b', 'escaped%20space', 'part/one'].map(id => ({id}));
function fragmentLookup(elements) {
	return vm.runInNewContext(`${source}\nelementForFragment`, {
		matchMedia: () => ({matches: false}),
		navigator: {},
		document: {getElementById: id => elements.find(element => element.id === id) ?? null},
	});
}

const elementForFragment = fragmentLookup(ids);

test('site fragments decode UTF-8 and reserved characters without converting plus to space', () => {
	assert.equal(elementForFragment('#caf%C3%A9'), ids[0]);
	assert.equal(elementForFragment('#a+b'), ids[1]);
	assert.equal(elementForFragment('#part%2Fone'), ids[3]);
});

test('site fragments decode once and ignore missing or malformed targets', () => {
	assert.equal(elementForFragment('#escaped%2520space'), ids[2]);
	assert.equal(elementForFragment('#escaped%20space'), ids[2]);
	assert.equal(elementForFragment('#%E0'), undefined);
	assert.equal(elementForFragment('#missing'), undefined);
});

test('a literal fragment ID takes precedence over its decoded spelling', () => {
	const literal = {id: 'part%2Fone'};
	const percent = {id: '100%'};
	const find = fragmentLookup([...ids, literal, percent]);
	assert.equal(find('#part%2Fone'), literal);
	assert.equal(find('#100%'), percent);
	assert.equal(find('#100%25'), percent);
});
