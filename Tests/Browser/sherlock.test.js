import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../public/scripts/geocities-mac.js', import.meta.url), 'utf8');

test('the search terms in result titles are literal, including dollar signs', async () => {
	const code = source.slice(source.indexOf('const searchInternet ='), source.indexOf('// The files of the disk'));
	const titles = [];
	const search = vm.runInNewContext(`${code}\nsearchInternet`, {
		isExtensionActive: () => true,
		sherlock: {querySelectorAll: () => [{value: 'Excite'}]}, sherlockSummary: {},
		runMeter() {}, finishMeter: () => true, specialResults: {}, siteTemplates: {},
		resultTemplates: ['Find {q} online'], randomItem: items => items[0], randomInteger: minimum => minimum,
		addResult: result => titles.push(result.title),
	});
	for (const query of ['$&', '$$', '$\'', '$`', 'normal']) {
		await search(query);
		assert.equal(titles.at(-1), `Find ${query} online`);
	}
});

test('Find by Content scans each note in lowercase once and ignores repeated search terms', async () => {
	const code = source.slice(source.indexOf('const searchContent ='), source.indexOf('onOpen.sherlock ='));
	const results = [];
	let reads = 0;
	const search = vm.runInNewContext(`${code}\nsearchContent`, {
		isIndexed: true, sherlockSummary: {}, runMeter() {}, finishMeter: () => true,
		searchableFiles: () => [
			{title: 'A', text: {toLowerCase() { reads++; return 'one one'; }}},
			{title: 'B', text: 'Two two TWO'},
		],
		addResult: ({title, relevance}) => results.push([title, relevance]),
	});
	await search('One TWO one');
	assert.deepEqual(results, [['B', 100], ['A', 67]]);
	assert.equal(reads, 1);
});
