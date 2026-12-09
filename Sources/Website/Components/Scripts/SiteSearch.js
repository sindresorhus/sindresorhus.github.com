import {cloneTemplate, isComposingKey, isMac, parts} from '/scripts/dom.js';

/**
The configuration encoded by SiteSearch.Config in Swift. ScriptTypeTests checks the encoded values against this type.
@typedef {Readonly<{indexPath: string, assistantPrompt: string}>} SiteSearchConfig
*/

/**
@typedef {Readonly<{title: string, url: string, words: readonly string[], symbol: string, detail?: string, icon?: string}>} SearchEntry
@typedef {Readonly<{title: string, entries: readonly SearchEntry[]}>} SearchGroup
@typedef {Readonly<{groups: readonly SearchGroup[], effectiveQuery: string, queryWords: readonly string[], fallback?: 'closest' | 'partial'}>} SearchResult
*/

// The most results that a group shows at first, so the results of all the groups fit on about one screen. A group with more ends with a button that shows the others.
const maximumGroupCount = 5;

// The title, query, and visible highlights use the same word separators.
const searchSeparators = /[\s+_./‐‑-]+/g;
// Pasted text can have a Unicode hyphen or a nonbreaking hyphen, like “Wi‑Fi”.
const searchHyphens = /[‐‑-]/g;

// How long the visitor does not type before a search without results is counted, so the words that the visitor is still typing are not counted.
const noResultsDelay = 2000;

/*
How good a match is, from 0 to 1, by where the word is: in the title, in the subtitle of an app, which is written like a title and counts almost as much, so an app is often before a guide that has the same word, in the last part of the URL, which the owner writes with the words that people search for, like `create-symlink-mac`, in the keywords of the entry, in the short answer of a guide, or in the other small text below the title, like the start of an answer. The start of a word, which the visitor may still be typing, and an alias count for less than the word.
*/
const titleWeight = 1;
const subtitleWeight = 0.98;
const pathWeight = 0.85;
const keywordWeight = 0.7;
const summaryWeight = 0.5;
const detailWeight = 0.45;
const aliasWeight = 0.95;
const prefixWeight = 0.6;

// What is added for the kind of the entry, as an app, a page, or a guide answers a short query better than a question about another app that has the same words.
const kindScores = {apps: 0.3, pages: 0.2, guides: 0.2};
const generalQuestionScore = 0.15;

// An entry without all the words of the query shows when it is at least half as good as the best one.
const minimumShare = 0.5;

// The glyphs and the abbreviations of the modifier keys, which visitors type in a keyboard shortcut.
const modifierKeys = {'⌃': 'control', '⌥': 'option', '⇧': 'shift', '⌘': 'command', ctrl: 'control', opt: 'option', alt: 'option', cmd: 'command'};

// The shortcut that the text is, like “command+shift+5” for “cmd shift 5” or “⌘⇧5”, as the index has it for the guides whose short answer uses it (`shortcutWord(of:)` in Swift): the modifier keys and one other key, sorted, so the order that the visitor types does not matter. `undefined` for any other text, like “command shift 5 record”.
function shortcutWord(text) {
	const keys = new Set(text.split(/[\s+-]+/).filter(Boolean).map(key => modifierKeys[key] ?? key));
	const modifiers = new Set(Object.values(modifierKeys));
	const otherKeys = [...keys].filter(key => !modifiers.has(key));
	return keys.size > 1 && otherKeys.length === 1 ? [...keys].sort().join('+') : undefined;
}

/*
The function that finds the entries of the index that a query is about, with the word forms of `/scripts/words.js` and the closest name of `/scripts/edit-distance.js`.

Each word of the query, without the stopwords when it has other words, finds entries by the word, another form of it, its start, its aliases (`aliases` of the index), and the word together with the one next to it, like “airdrop” for “air drop”. The index has two words that are next to each other as one word too, so “timezone” finds “Time Zones”. A word of 5 or more letters that finds nothing is the closest word of the index, like “calendar” for “calender”, and one that is close to the name of an app is that name, like “shortcutie” for “shortcuty”, but only when the corrected query finds an entry with all the words, so “remind me to drink water” does not show results for “drink later”, and not when the word starts with that word, like “photosh”, which the visitor is still typing.

There is one order, by the score of each entry (`scoreOf`): how well it has the words of the query, where a rare word counts more than a common one, how many of the stopwords of the query it has, how much of its title the query is, whether the title has the words next to each other, its kind, and whether it is a part of the page that is open or of the app that the query names. The results are in the groups of the index, each in this order, after the group of the page that is open (`pagePath`), like the questions of the app on its page. When the best result is not the first one, it is first, as the top hit, so Return opens it.

An app only needs its name in the query, and a question of the general FAQ, which is about all the apps, does not need the name of an app, so “supercharge refund” finds both Supercharge and “How can I get a refund?”. When no entry has all the words, the results are the app with the closest name, like Gifski for “gifksi” (`closest`), or else the entries with the most of the words (`partial`).

The result has the query that the search used (`effectiveQuery`), and the words to mark in the titles (`queryWords`).
*/
function searchMatcher(index, {wordsMatch, closest, searchKey}) {
	const stopwords = new Set(index.stopwords);
	const isKeyword = word => !stopwords.has(word);
	const wordsIn = text => text.normalize('NFD').replaceAll(/[\p{Diacritic}'’]/gu, '').toLowerCase().match(/[a-z\d]+/g) ?? [];
	const joined = words => ` ${words.join(' ')} `;

	// Where each word is: the items that have it, with the weight of the best place.
	/** @type {Map<string, Map<object, number>>} */
	const places = new Map();
	// The words by their first letter, as another form of a word and a longer word start with the same letter.
	/** @type {Map<string, string[]>} */
	const wordsByLetter = new Map();
	// The two words of a joined word, like “time zones” for “timezones”, for the marks in the titles.
	const spellings = new Map();

	const add = (words, item, weight) => {
		for (const word of words) {
			if (!places.has(word)) {
				places.set(word, new Map());

				if (!wordsByLetter.has(word[0])) {
					wordsByLetter.set(word[0], []);
				}

				wordsByLetter.get(word[0]).push(word);
			}

			const items = places.get(word);
			items.set(item, Math.max(items.get(item) ?? 0, weight));
		}
	};

	const addText = (words, item, weight) => {
		add(words, item, weight);

		for (const [position, word] of words.slice(1).entries()) {
			spellings.set(words[position] + word, `${words[position]} ${word}`);
			add([words[position] + word], item, weight);
		}
	};

	const items = index.groups.flatMap(group => group.entries.map(entry => {
		const isApp = group.kind === 'apps';
		const isGuide = group.kind === 'guides';
		const isGeneralQuestion = entry.url.startsWith('/apps/faq#');
		const titleWords = wordsIn(entry.title);
		const detailWords = wordsIn(entry.detail ?? '');
		const pathWords = wordsIn(entry.url.split(/[/#]/).at(-1));

		const item = {
			entry: {...entry, symbol: group.symbol},
			group,
			isApp,
			isGeneralQuestion,
			titleWords,
			name: joined(titleWords),
			// An app is also known by its subtitle, like “World clocks in your menu bar”.
			phrase: joined([...titleWords, ...(isApp ? detailWords : [])].filter(isKeyword)),
			// The last part of the path is a second name of a page, like “faq” for “Frequently Asked Questions”.
			pathName: entry.url.includes('#') ? undefined : joined(pathWords),
			kindScore: isGeneralQuestion ? generalQuestionScore : (kindScores[group.kind] ?? 0),
		};

		addText(titleWords, item, titleWeight);
		addText(pathWords, item, pathWeight);
		addText(detailWords, item, isApp ? subtitleWeight : detailWeight);
		add(entry.words, item, isGuide ? summaryWeight : keywordWeight);
		return item;
	}));

	const apps = items.filter(({isApp}) => isApp);
	const indexWords = [...new Set(items.flatMap(({entry}) => entry.words))];
	const indexWordSet = new Set(indexWords);
	const appNameWords = apps.flatMap(({titleWords}) => titleWords);
	const aliases = Object.entries(index.aliases);

	// The words of the index that a word of the query finds, with how well they match.
	const matchesOf = (word, weight = 1, allowsPrefix = false) => (wordsByLetter.get(word[0]) ?? []).flatMap(candidate => {
		// The word forms need 3 letters, like the words of the related help.
		if (candidate === word || (word.length >= 3 && wordsMatch(word, candidate))) {
			return [[candidate, weight]];
		}

		return allowsPrefix && candidate.startsWith(word) ? [[candidate, weight * prefixWeight]] : [];
	});

	/** @type {(query: string, pagePath: string, correctsWords?: boolean) => SearchResult} */
	const search = (query, pagePath, correctsWords = true) => {
		const typedText = query.trim();
		// A glyph of a modifier key is its name, so “⌘Q” is “command q”.
		// “To do” in “to-do” and “to do list” is one word, as its two words are too common to find anything.
		const text = typedText.toLowerCase()
			.replaceAll(/[⌃⌥⇧⌘]/g, glyph => ` ${modifierKeys[glyph]} `)
			.replaceAll(/\bto(?:-| (?=do (?:app|list|widget)))do/g, 'todo');
		// Pasted text can be long, and its first words are enough.
		const typedWords = wordsIn(text).slice(0, 20);
		const emptyResult = {groups: [], effectiveQuery: typedText, queryWords: []};

		if (typedWords.length === 0) {
			return emptyResult;
		}

		const hasKeywords = typedWords.some(isKeyword);
		const corrections = new Map();

		const terms = [...new Set(typedWords)].map(word => {
			const isNeeded = isKeyword(word) || !hasKeywords;
			const position = typedWords.indexOf(word);
			// The word with the one before or after it, like “airdrop” for “air drop”.
			const pairs = [[typedWords[position - 1], word], [word, typedWords[position + 1]]].filter(pair => pair.every(Boolean)).map(pair => pair.join(''));
			const joinedWords = pairs.filter(pair => indexWordSet.has(pair));
			const aliasTexts = aliases.filter(([alias]) => pairs.includes(alias) || alias === word || (word.length > 3 && wordsMatch(alias, word))).flatMap(([, texts]) => texts);

			let matches = [
				...matchesOf(word, 1, isNeeded),
				...joinedWords.flatMap(joinedWord => matchesOf(joinedWord)),
				...aliasTexts.flatMap(aliasText => matchesOf(aliasText.replace(' ', ''), aliasWeight)),
			];

			// A word that nothing has, or that is only the start of two words, like “shortcuty” of “shortcut your”, can be a typo. The start of one word, like “rando”, is a word that the visitor is still typing.
			if (correctsWords && word.length >= 5 && isNeeded && matches.every(([match, weight]) => weight === prefixWeight && spellings.has(match))) {
				// The name of an app is first, as names are misspelled the most. Another word needs to be closer, as many words that are not on the site are close to one that is, like “speaking” and “spacing”.
				const correction = closest(word, appNameWords) ?? (matches.length === 0 ? closest(word, indexWords, {maximumRatio: 0.2}) : undefined);

				// Only a word that the text has as it is, so the text that the dialog shows has the correction, not a word without its apostrophe.
				if (correction && !word.startsWith(correction) && !correction.startsWith(word) && text.includes(word)) {
					corrections.set(word, correction);
					matches = matchesOf(correction);
				}
			}

			const weights = new Map();
			const found = new Map();

			for (const [match, weight] of matches) {
				weights.set(match, Math.max(weights.get(match) ?? 0, weight));

				for (const [item, placeWeight] of places.get(match)) {
					found.set(item, Math.max(found.get(item) ?? 0, weight * placeWeight));
				}
			}

			return {
				word: corrections.get(word) ?? word,
				isNeeded,
				weights,
				found,
				rarity: Math.log(1 + (items.length / Math.max(found.size, 1))),
				marks: [corrections.get(word) ?? word, ...joinedWords, ...aliasTexts, ...[...weights].filter(([, weight]) => weight > prefixWeight).flatMap(([match]) => spellings.get(match) ?? [])],
			};
		});

		const neededTerms = terms.filter(({isNeeded}) => isNeeded);
		const queryWords = typedWords.map(word => corrections.get(word) ?? word);
		const queryPhrase = joined(hasKeywords ? queryWords.filter(isKeyword) : queryWords);
		const shortcut = shortcutWord(text);
		const isQuestion = /^(?:are|can|could|do|does|is|should|why|will)\s/.test(text);

		// The apps that the query names, like Dato in “dato refund”, and the words that are not their names.
		const namedApps = new Set(apps.filter(({name}) => joined(queryWords).includes(name)));
		const nameWords = new Set([...namedApps].flatMap(({titleWords}) => titleWords));
		const otherTerms = neededTerms.filter(({word}) => !nameWords.has(word));
		const isPartOfNamedApp = item => [...namedApps].some(app => item.entry.url.startsWith(`${app.entry.url}#`));
		const isOnPage = item => item.entry.url.startsWith(`${pagePath}#`);

		const termsOf = item => item.isGeneralQuestion && otherTerms.length > 0 ? otherTerms : neededTerms;
		const hasShortcut = item => shortcut !== undefined && item.entry.words.includes(shortcut);
		const hasAllWords = item => hasShortcut(item) || termsOf(item).every(({found}) => found.has(item));

		// How well the item has the words of the query, from 0 to 1. A part of the page of an app that the query names does not need the name in its text.
		const textScoreOf = item => {
			if (hasShortcut(item)) {
				return 1;
			}

			let score = 0;
			let maximum = 0;

			for (const term of termsOf(item)) {
				maximum += term.rarity;
				score += term.rarity * (isPartOfNamedApp(item) && !otherTerms.includes(term) ? 1 : (term.found.get(item) ?? 0));
			}

			return score / maximum;
		};

		// How much of the title the query is, from 0 to 1, so “Change the Default Browser on Mac” is before “Change the Default Browser Automatically on Mac”.
		const coverageOf = ({titleWords}) => {
			let score = 0;
			let maximum = 0;

			for (const [position, word] of titleWords.entries()) {
				const weight = isKeyword(word) ? 1 : 0.3;
				const joinedWords = [titleWords[position - 1] + word, word + titleWords[position + 1]];
				maximum += weight;
				score += weight * Math.max(...terms.map(({weights}) => Math.max(weights.get(word) ?? 0, ...joinedWords.map(joinedWord => weights.get(joinedWord) ?? 0).filter(joinedWeight => joinedWeight > prefixWeight))));
			}

			return maximum > 0 ? score / maximum : 0;
		};

		const isPathName = ({pathName}) => pathName === joined(queryWords);

		const phraseScoreOf = item => {
			const phrase = hasKeywords ? item.phrase : item.name;
			// The last word can be the start of a word, which the visitor is still typing.
			const start = queryPhrase.trimEnd();

			if (!phrase.includes(start)) {
				return 0;
			}

			return phrase.startsWith(start) ? 0.25 : 0.2;
		};

		// How much of the query is common words that the item has too, like “which” of “which app uses my shortcut”, from 0 to 1.
		const commonScoreOf = item => {
			let score = 0;
			let maximum = 0;

			for (const {isNeeded, found, rarity} of terms) {
				maximum += rarity;
				score += !isNeeded && found.has(item) ? rarity : 0;
			}

			return score / maximum;
		};

		const scoreOf = item => textScoreOf(item)
			+ (isPathName(item) ? 0.45 : (coverageOf(item) * 0.2) + phraseScoreOf(item))
			+ (commonScoreOf(item) * 0.3)
			+ item.kindScore
			+ (isQuestion && item.group.kind === 'questions' ? 0.25 : 0)
			+ (isOnPage(item) || isPartOfNamedApp(item) ? 0.3 : 0);

		const isComplete = items.some(hasAllWords);

		if (!isComplete) {
			if (corrections.size > 0) {
				return search(query, pagePath, false);
			}

			const app = closest(searchKey(typedText), apps, {key: ({entry}) => searchKey(entry.title)});

			if (app) {
				return {...emptyResult, groups: [{title: 'App with the Closest Name', entries: [app.entry]}], fallback: 'closest'};
			}
		}

		const textScores = new Map(items.map(item => [item, textScoreOf(item)]));
		const minimumScore = Math.max(...textScores.values()) * minimumShare;

		const results = items
			.filter(item => hasAllWords(item) || namedApps.has(item) || (textScores.get(item) > 0 && textScores.get(item) >= minimumScore))
			.map(item => ({item, score: scoreOf(item)}))
			// The stable sort keeps items with the same score in index order, like the archived apps after the others.
			.sort((first, second) => second.score - first.score)
			.map(({item}) => item);

		if (results.length === 0) {
			return emptyResult;
		}

		const groups = [
			{title: 'On This Page', items: results.filter(isOnPage)},
			...index.groups.map(group => ({title: group.title, items: results.filter(item => item.group === group && !isOnPage(item))})),
		].filter(group => group.items.length > 0);

		if (groups[0].items[0] !== results[0]) {
			groups.unshift({title: 'Top Hit', items: [results[0]]});
		}

		let effectiveQuery = typedText;

		for (const [word, correction] of corrections) {
			effectiveQuery = effectiveQuery.replaceAll(new RegExp(`(?<![a-z0-9])${word}(?![a-z0-9])`, 'gi'), correction);
		}

		return {
			groups: groups
				// The top hit is not in its group again.
				.map(({title, items}, position) => ({title, entries: items.filter(item => position === 0 || item !== results[0]).map(({entry}) => entry)}))
				.filter(({entries}) => entries.length > 0),
			effectiveQuery,
			queryWords: [...new Set(neededTerms.flatMap(({marks}) => marks))],
			...(isComplete ? {} : {fallback: 'partial'}),
		};
	};

	return search;
}

// The pattern of the parts of a title that the query matches, like “Calendar” in “Open Google Calendar from the Mac Menu Bar” for “calendar”: the whole query, or a word of the query, at the start of a word. The longest first, so a word does not cut the whole query in two. A hyphen is optional between the letters, like the joined words of the search, so “wifi” marks “Wi-Fi”, and “e-mail” marks “Email”. A word of 1 or 2 letters is only marked as a whole word, like the “Q” of “Command+Q” and not of “Quitting”.
function highlightPattern(query, queryWords) {
	const literal = term => [...term].map(character => RegExp.escape(character)).join(`${searchHyphens.source}?`);
	const phrase = text => text.split(searchSeparators).filter(Boolean).map(literal).join(searchSeparators.source);
	const exact = literal(query.trim().replaceAll(searchHyphens, ''));
	const words = queryWords.toSorted((first, second) => second.length - first.length).map(word => word.length < 3 ? `${phrase(word)}(?![a-z0-9])` : phrase(word));
	const terms = [...new Set([exact, phrase(query), ...words])]
		.filter(Boolean)
		.join('|');

	return terms ? new RegExp(`(?<![a-z0-9])(${terms})`, 'i') : undefined;
}

// The text with the parts that the pattern matches in `<strong>`, as text, not as HTML, as the titles and details are content.
function highlightedText(text, highlight) {
	return (highlight ? text.split(highlight) : [text]).map((part, index) => {
		if (index % 2 === 0) {
			return part;
		}

		const strong = document.createElement('strong');
		strong.textContent = part;
		return strong;
	});
}

class SiteSearch extends HTMLElement {
	// The function that finds the results. The index loads when the pointer or the focus gets to the button, or when the dialog opens, as it is large.
	/** @type {((query: string, pagePath: string) => SearchResult) | undefined} */
	#search;
	#loading;

	// The groups that the HTML has before the visitor types: the featured apps, the most read guides, and the lists of the site, last.
	/** @type {Element[] | undefined} */
	#startGroups;

	// The groups whose other results the visitor showed, until the query changes.
	#expandedGroups = new Set();

	// The searches without results that were counted, so a search is counted once.
	#countedQueries = new Set();
	#noResultsTimer;

	connectedCallback() {
		const {button, dialog, field, results} = parts(this);
		// Connecting the element again keeps the first groups, as it can have results then.
		this.#startGroups ??= [...results.children];
		// The same functions, so connecting the element again does not add second listeners.
		button.addEventListener('pointerenter', this.#prepare);
		button.addEventListener('focus', this.#prepare);
		dialog.addEventListener('toggle', this.#toggle);
		results.addEventListener('click', this.#close);
		dialog.addEventListener('keydown', this.#moveFocus);
		field.addEventListener('input', this.#update);
		field.addEventListener('keydown', this.#openFirstResult);
		field.addEventListener('keydown', this.#closeWithEscape);
		document.addEventListener('keydown', this.#handleShortcut);
		document.addEventListener('click', this.#openFromButton);

		// The shortcut, so a visitor with a mouse learns it without more text in the header.
		button.title = isMac ? 'Search (⌘K)' : 'Search (Ctrl+K)';

		// A link with a query, like from the search of a browser (OpenSearch), opens the results. The query leaves the address, so a reload does not open the search again.
		const query = new URLSearchParams(location.search).get('q');

		if (query !== null) {
			const url = new URL(location.href);
			url.searchParams.delete('q');
			history.replaceState(history.state, '', url);
			this.#open(query);
		}

		// The button opens the dialog also before the script runs, and the open dialog sends no more events.
		if (dialog.matches(':popover-open')) {
			this.#toggle({newState: 'open'});
		}
	}

	disconnectedCallback() {
		clearTimeout(this.#noResultsTimer);
		document.removeEventListener('keydown', this.#handleShortcut);
		document.removeEventListener('click', this.#openFromButton);
	}

	// A result can be on the same page, like a question of the app page that is open, where the page does not load again, so the dialog closes, and the page can scroll to it. A result that opens in a new tab keeps the search open.
	#close = event => {
		if (!event.target.closest('a') || event.metaKey || event.ctrlKey || event.shiftKey) {
			return;
		}

		parts(this).dialog.hidePopover();
	};

	#toggle = event => {
		if (event.newState !== 'open') {
			clearTimeout(this.#noResultsTimer);
			return;
		}

		this.#prepare();
		this.#render();
	};

	// Loads the index once, so it is often there before the dialog is open. A failed request is tried again the next time.
	#prepare = () => {
		if (this.#search) {
			return;
		}

		this.#loading ??= this.#loadIndex().catch(() => {
			parts(this).loadError.hidden = false;
		}).finally(() => {
			this.#loading = undefined;

			// The visitor may have typed while the index loaded. The first groups are already there, and one of them can have the focus.
			if (parts(this).field.value.trim()) {
				this.#update();
			}
		});
	};

	async #loadIndex() {
		parts(this).loadError.hidden = true;

		const {indexPath} = /** @type {SiteSearchConfig} */ (JSON.parse(this.dataset.config));

		const [{wordMatcher}, {closest, searchKey}, index] = await Promise.all([
			import('/scripts/words.js'),
			import('/scripts/edit-distance.js'),
			// Revalidate the published index before using it with this version of the script.
			fetch(indexPath, {cache: 'no-cache'}).then(response => {
				if (!response.ok) {
					throw new Error(`The search index did not load: ${response.status}`);
				}

				return response.json();
			}),
		]);

		this.#search = searchMatcher(index, {...wordMatcher(index), closest, searchKey});
	}

	// A new query shows the first results of each group again, from the top.
	#update = () => {
		this.#expandedGroups.clear();
		this.#render();
		parts(this).scroller.scrollTop = 0;
	};

	#render() {
		const {dialog, field, results, loading, partialNote, correctionNote, correctedQuery, empty, emptyQuery, assistants, status} = parts(this);
		const query = field.value.trim();
		// Before the index has loaded, the dialog has no results for a query, not the start groups, which are not about it.
		const {groups, effectiveQuery, queryWords, fallback} = (query && this.#search?.(query, location.pathname)) || {groups: [], effectiveQuery: query, queryWords: []};
		// The results of a corrected query have the words of the correction, not the typed words, and the words that the search used, like “email” for “e-mail”, not “mail”.
		const highlight = query ? highlightPattern(effectiveQuery, queryWords) : undefined;

		const count = groups.flatMap(group => group.entries).length;
		const isClosest = fallback === 'closest';
		const isEmpty = Boolean(query && this.#search && count === 0);

		if (isEmpty) {
			// The lists of the site, so the dialog is not a dead end.
			results.replaceChildren(...this.#startGroups.slice(-1));
		} else if (query) {
			results.replaceChildren(...groups.map(group => this.#groupElement(group, highlight)));

			if (count > 0) {
				this.#resultControls[0].dataset.state = 'best';
			}
		} else {
			results.replaceChildren(...this.#startGroups);
		}

		empty.hidden = !isEmpty;
		emptyQuery.textContent = query;
		loading.hidden = !query || !this.#loading || Boolean(this.#search);
		assistants.hidden = !query || !this.#search;
		partialNote.hidden = fallback !== 'partial';
		correctionNote.hidden = effectiveQuery === query;
		correctedQuery.textContent = effectiveQuery;

		if (!assistants.hidden) {
			this.#updateAssistants(query);
		}

		if (query && !this.#search) {
			status.textContent = '';
			return;
		}

		// Screen readers hear the number, not all the results again for each change, after the notes that the dialog shows.
		const countText = `${count === 0 ? 'No' : count} ${count === 1 ? 'result' : 'results'}`;
		const notes = [correctionNote, partialNote].filter(note => !note.hidden).map(note => note.textContent);
		status.textContent = !query ? '' : (isClosest ? 'No results. This is the app with the closest name.' : [...notes, countText].join(' '));

		clearTimeout(this.#noResultsTimer);

		if ((count === 0 || fallback) && /[\p{L}\p{N}]/u.test(query) && dialog.matches(':popover-open')) {
			this.#noResultsTimer = setTimeout(() => {
				if (dialog.matches(':popover-open')) {
					this.#countNoResults(query);
				}
			}, noResultsDelay);
		}
	}

	// Puts the query in the prompt of the links to the assistants.
	#updateAssistants(query) {
		const {assistantPrompt} = /** @type {SiteSearchConfig} */ (JSON.parse(this.dataset.config));

		for (const link of parts(this).assistants.querySelectorAll('a')) {
			const url = new URL(link.href);
			url.searchParams.set('q', assistantPrompt.replace('{query}', () => query));
			link.href = url.href;
		}
	}

	// The links and Show More buttons in their current keyboard order.
	get #resultControls() {
		return [...parts(this).results.querySelectorAll('a, button')];
	}

	// The list of a group, with the first results, and a button that shows the others.
	#groupElement(group, highlight) {
		const {groupTemplate, resultTemplate, moreTemplate} = parts(this);
		const groupElement = cloneTemplate(groupTemplate);
		const {groupTitle, groupList} = parts(groupElement);
		groupTitle.textContent = group.title;
		groupList.ariaLabel = group.title;

		const entries = this.#expandedGroups.has(group.title) ? group.entries : group.entries.slice(0, maximumGroupCount);

		groupList.replaceChildren(...entries.map(entry => {
			const item = cloneTemplate(resultTemplate);
			const itemParts = parts(item);
			const {link, icon, title, detail, externalSymbol} = itemParts;
			link.href = entry.url;
			detail.replaceChildren(...highlightedText(entry.detail ?? '', highlight));
			detail.hidden = !entry.detail;
			title.replaceChildren(...highlightedText(entry.title, highlight));

			// An entry with an icon, like an app, shows it, and the others the symbol of its group in the index in its place, like a question mark, so the titles line up.
			icon.hidden = !entry.icon;

			if (entry.icon) {
				icon.src = entry.icon;
			} else {
				itemParts[entry.symbol].hidden = false;
			}

			externalSymbol.hidden = new URL(entry.url, location.href).origin === location.origin;

			return item;
		}));

		if (entries.length < group.entries.length) {
			const item = cloneTemplate(moreTemplate);
			const {moreButton, moreLabel} = parts(item);
			moreLabel.textContent = `Show ${group.entries.length - entries.length} More`;

			moreButton.addEventListener('click', () => {
				const index = this.#resultControls.indexOf(moreButton);
				this.#expandedGroups.add(group.title);
				this.#render();
				// The first new result gets the focus, so the keyboard goes on from there.
				this.#resultControls[index]?.focus();
			});

			groupList.append(item);
		}

		return groupElement;
	}

	// Counts a search without results with an event of GoatCounter, which counts the visits of the site, so the owner sees what visitors look for, like a guide that the site does not have. Only the query, short and in lowercase, once for each query.
	#countNoResults(query) {
		const normalizedQuery = query.toLowerCase().slice(0, 50);
		const counter = window.goatcounter;

		if (!counter?.count || this.#countedQueries.has(normalizedQuery)) {
			return;
		}

		this.#countedQueries.add(normalizedQuery);
		counter.count({path: `search: ${normalizedQuery}`, title: 'No search results', event: true});
	}

	// The Down Arrow and Up Arrow keys move the focus from the field through the results and back, and Return opens the result with the focus, like any link.
	#moveFocus = event => {
		if ((event.key !== 'ArrowDown' && event.key !== 'ArrowUp') || isComposingKey(event) || event.defaultPrevented || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) {
			return;
		}

		const items = [parts(this).field, ...this.#resultControls];
		const next = items[items.indexOf(document.activeElement) + (event.key === 'ArrowDown' ? 1 : -1)];

		if (next) {
			event.preventDefault();
			next.focus();
		}
	};

	// Return in the field opens the first result, as it is the best one.
	#openFirstResult = event => {
		if (event.key !== 'Enter' || isComposingKey(event)) {
			return;
		}

		const [firstResult] = this.#resultControls;

		const {field, empty} = parts(this);

		// The start groups and the links below “No results” are links too, but not results of the query.
		if (
			firstResult
			&& field.value.trim()
			&& empty.hidden
		) {
			event.preventDefault();
			firstResult.click();
		}
	};

	// Escape closes the dialog also with text in the field, where it would only clear the text of a search field first, as the hint says “Esc to close”. The text stays for the next open.
	#closeWithEscape = event => {
		if (event.key !== 'Escape' || isComposingKey(event)) {
			return;
		}

		event.preventDefault();
		parts(this).dialog.hidePopover();
	};

	// Opens the dialog with the focus in the field. A query replaces the text of the field, with the caret at its end, so the visitor types the rest. Without one (or with an empty one, like the button of the footer), the text of the last search is selected, so typing replaces it.
	#open(query) {
		const {dialog, field} = parts(this);

		if (query) {
			field.value = query;
			this.#update();
		}

		if (!dialog.matches(':popover-open')) {
			dialog.showPopover();
		}

		field.focus();

		if (!query) {
			field.select();
		} else {
			field.setSelectionRange(query.length, query.length);
		}
	}

	// A button outside the header that opens the search, like in the footer, or with the name of an app below the FAQ heading of its page.
	#openFromButton = event => {
		const button = event.target.closest?.('[data-search-query]');

		if (!button) {
			return;
		}

		event.preventDefault();
		this.#open(button.dataset.searchQuery);
	};

	// Command+K and Control+K toggle the search, and `/` opens it. The platform shortcut also closes the search from its field, preserving Control+K as a text editing shortcut on a Mac.
	#handleShortcut = event => {
		const isCommandK = event.key?.toLowerCase() === 'k' && (event.metaKey || event.ctrlKey) && !event.altKey && !event.shiftKey;
		const isSlash = event.key === '/' && !event.metaKey && !event.ctrlKey && !event.altKey;

		if ((!isCommandK && !isSlash) || event.defaultPrevented || isComposingKey(event)) {
			return;
		}

		const {dialog, field} = parts(this);
		const closesSearch = isCommandK && dialog.matches(':popover-open');
		const closesFromSearchField = closesSearch && event.target === field && (!isMac || event.metaKey);

		if (!closesFromSearchField && event.target.closest?.('input, textarea, select, [contenteditable]')) {
			return;
		}

		event.preventDefault();

		if (event.repeat) {
			return;
		}

		if (closesSearch) {
			dialog.hidePopover();
		} else {
			this.#open();
		}
	};
}

customElements.define('site-search', SiteSearch);
