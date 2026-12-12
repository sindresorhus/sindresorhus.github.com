import {cloneTemplate, finePointer, isMac, isSearchEnter, parts, scriptData} from '/scripts/dom.js';
import {searchKey, filterByWords, wordStarts} from '/scripts/edit-distance.js';
import {intendedDomain} from '/scripts/email-typos.js';

const {apps, sentStorageKey, sentAppStorageKey, sentEmailStorageKey, accentProperty} = scriptData('feedback-data');
const parameters = new URLSearchParams(location.search);
const productParameter = parameters.get('product');

// The app is found by one of its names, in any case, like `supercharge` for “Supercharge”, or the name that the app sends, like “Color Picker” for “System Color Picker”.
const productName = productParameter?.toLowerCase();
const app = apps.find(candidate => candidate.names.some(name => name.toLowerCase() === productName));
const product = app?.title ?? productParameter;

// The details that the app sent, like its version. After the first load, they are only in the state of the history entry (`addHiddenFields`).
const appMetadata = parameters.get('metadata') ?? history.state?.metadata;

// The parameters that stay when the visitor picks another app, like `referrer`, but not the app and the `metadata` of the app that sent it. Limitation: the text that the visitor typed is not kept, so “Change App” loses it.
const keptParameters = new URLSearchParams(parameters);
keptParameters.delete('product');
keptParameters.delete('metadata');

// --- The selected app (icon, title, extra help) ---

function showAccent(selectedApp) {
	if (selectedApp.accent) {
		document.documentElement.style.setProperty(accentProperty, selectedApp.accent);
	}
}

function showProduct() {
	document.title = `Feedback & Support for ${product} — Sindre Sorhus`;
	const productNameElement = document.querySelector('#product-name');
	productNameElement.textContent = product;
	productNameElement.hidden = false;

	const changeAppLink = document.querySelector('#change-app-link');
	changeAppLink.search = keptParameters;
	changeAppLink.hidden = false;
	document.querySelector('#app-picker').hidden = true;
	const form = document.querySelector('#feedback-form');

	// The notes and the form show now, together with the app and its notes, which this script adds above the form, so the message field does not move after it shows. The browser does not draw before this function ends.
	document.documentElement.setAttribute('data-product-shown', '');

	// The form is hidden until the script in the head marks the page, so `autofocus` is not reliable. Like `autofocus`, it leaves the focus where the visitor already put it. The page does not scroll to the message, so the app and the notes above it stay in view.
	if (document.activeElement === document.body) {
		form.elements.message.focus({preventScroll: true});
	}

	if (!app) {
		return;
	}

	// The page has the accent of the app, like its app page, so the button and the links say that the form is for the app. “Change App” loads the page again, without it.
	showAccent(app);

	// The suggestions include the questions of the app.
	document.querySelector('#faq-suggestions').setAttribute('app', app.title);
	// A crash report of another app gets a note. The title is the first name.
	document.querySelector('#attachment-picker').setAttribute('app-names', JSON.stringify(app.names));

	// The general notes are for the platforms of the app, so an Apple Watch app gets no notes about macOS.
	document.querySelector('#newest-os-versions').textContent = app.newestOSVersions;

	for (const note of document.querySelectorAll('[data-macos-note]')) {
		note.hidden = !app.isOnMac;
	}

	const iconTemplate = document.querySelector('#app-icon-template');
	const icon = cloneTemplate(iconTemplate);
	icon.src = app.iconURL;
	iconTemplate.replaceWith(icon);
	// The browser tab shows the icon of the app.
	document.querySelector('link[rel="icon"]')?.setAttribute('href', app.iconURL);

	// The notes of the app, before the general notes of the list.
	const notes = [];

	// A visitor on a macOS version that the current version of the app does not run on cannot update, so the last version for that macOS version comes first. The app sends its macOS version, like `OS: macOS 15.6 (24G84)`. An older version is for a major version, or for a minor version of macOS 10, like 10.15.
	const macOSVersion = appMetadata?.match(/^OS: macOS (10\.\d+|\d+)/m)?.[1];
	const olderVersion = app.olderVersions.find(({macOS}) => macOS === macOSVersion);
	// Not for a visitor who already has that version or a newer one, like the current version on a newer minor version of that macOS. The app sends its version and build, like `App: Dato 5.7.2 (1234)`.
	const appVersion = appMetadata?.match(/^App: .* (\S+) \(/m)?.[1];
	if (olderVersion && (!appVersion || appVersion.localeCompare(olderVersion.version, undefined, {numeric: true}) < 0)) {
		const note = cloneTemplate(document.querySelector('#older-version-template'));
		const {olderVersionText, olderVersionLink: link} = parts(note, 'the older version');
		olderVersionText.textContent = `You are on macOS ${macOSVersion}. ${app.title} ${olderVersion.version} is the last version for it.`;
		link.textContent = `Download ${olderVersion.version}`;
		link.href = olderVersion.url;
		notes.push(note);
	}

	if (app.repositoryURL) {
		const searchParameters = new URLSearchParams({
			body: `<!--\nProvide your feedback below. Include as many details as possible.\n-->\n\n\n\n---\n${appMetadata ?? ''}`.trim(),
		});

		const note = cloneTemplate(document.querySelector('#repository-template'));
		parts(note, 'the repository note').repositoryLink.href = `${app.repositoryURL}/issues/new?${searchParameters}`;
		notes.push(note);
	}

	if (app.faqURL) {
		const note = cloneTemplate(document.querySelector('#app-faq-template'));
		const link = parts(note, 'the FAQ note').appFAQLink;
		link.textContent = `FAQ of ${app.title}`;
		link.href = app.faqURL;
		notes.push(note);
	}

	// The note of the app, from its `feedbackNote`, with one item for each paragraph.
	const noteTemplate = [...document.querySelectorAll('[data-feedback-note]')].find(template => template.dataset.feedbackNote === app.title);
	if (noteTemplate) {
		notes.push(noteTemplate.content.cloneNode(true));
	}

	document.querySelector('#feedback-notes').prepend(...notes);
}

// --- The app picker ---

// The links to the form of each app keep the parameters of the page, like the ones that the “Change App” link keeps, so a `referrer` of the page wins over the one of the picker.
function keepParametersInAppPicker() {
	for (const link of document.querySelectorAll('#app-picker a[href^="/feedback?"]')) {
		const url = new URL(link.href);

		for (const [key, value] of keptParameters) {
			url.searchParams.set(key, value);
		}

		link.href = url;
	}
}

// --- Hidden fields: the URL parameters and the environment of the visitor ---

// Safari and Firefox do not have `userAgentData`, so the platform comes from `navigator.platform`.
function detectPlatform() {
	const platform = navigator.platform ?? '';

	if (isMac) {
		return 'macOS';
	}

	// An iPad asks for desktop sites by default, so it says it is a Mac (`isMac`).
	if (/iPhone|iPad|iPod|Mac/.test(platform) || /iPhone|iPad/.test(navigator.userAgent)) {
		return 'iOS';
	}

	if (/Win/.test(platform)) {
		return 'Windows';
	}

	if (/Android/.test(navigator.userAgent)) {
		return 'Android';
	}

	if (/Linux/.test(platform)) {
		return 'Linux';
	}

	return 'Unknown';
}

// The referrer path for pages of this site, and the full URL for other sites.
function referrerText() {
	const url = URL.parse(document.referrer);
	if (url?.origin === location.origin) {
		return url.pathname + url.search + url.hash;
	}

	return document.referrer;
}

// The browser and OS details that help diagnose a report.
async function environmentInfo() {
	// Chromium only. Safari and Firefox fall back to the user agent string.
	const highEntropy = await navigator.userAgentData?.getHighEntropyValues(['platformVersion']).catch(() => undefined);

	// The OS name in the user agent string is frozen in modern browsers, so `userAgentData.platform` comes first.
	const platform = navigator.userAgentData?.platform ?? detectPlatform();

	// On iOS, Safari 26 and later has the version of the OS. Not on macOS, as Safari 26 also comes for macOS 14 and 15. WebKitGTK fakes a high version to pass browser checks, so other platforms are left out.
	const safari = navigator.userAgent.match(/Version\/([\d.]+).*Safari/);
	const safariOSVersion = platform === 'iOS' && safari && Number.parseInt(safari[1], 10) >= 26 ? safari[1] : undefined;

	// Windows reports the version of `Windows.Foundation.UniversalApiContract` instead of the OS version, and Linux reports nothing.
	const platformVersion = ['macOS', 'iOS', 'Android', 'Chrome OS'].includes(platform) ? highEntropy?.platformVersion : undefined;

	// Browsers based on Chromium list their own brand next to Chromium, but some, like Chromium itself, only list Chromium.
	const brands = navigator.userAgentData?.brands?.filter(item => !item.brand.startsWith('Not')) ?? [];
	const brand = brands.find(item => item.brand !== 'Chromium') ?? brands[0];
	const firefox = navigator.userAgent.match(/Firefox\/([\d.]+)/);

	// Browsers on iOS use WebKit and look like Safari, but name themselves with their own token.
	// Without client hints, Edge includes the Chrome token as well as its own.
	const browserToken = navigator.userAgent.match(/(Edg|EdgA|EdgiOS)\/([\d.]+)/) ?? navigator.userAgent.match(/(CriOS|FxiOS|Chrome)\/([\d.]+)/);
	const browserNames = {CriOS: 'Chrome', FxiOS: 'Firefox', EdgiOS: 'Edge', Edg: 'Edge', EdgA: 'Edge', Chrome: 'Chrome'};

	let browser = 'Unknown';
	if (brand) {
		browser = `${brand.brand} ${brand.version}`;
	} else if (browserToken) {
		browser = `${browserNames[browserToken[1]]} ${browserToken[2]}`;
	} else if (safariOSVersion) {
		browser = 'Safari';
	} else if (safari) {
		browser = `Safari ${safari[1]}`;
	} else if (firefox) {
		browser = `Firefox ${firefox[1]}`;
	}

	return [
		`OS: ${[platform, platformVersion ?? safariOSVersion].filter(Boolean).join(' ')}`,
		`Browser: ${browser}`,
		`Screen: ${screen.width}×${screen.height} @${window.devicePixelRatio}x`,
		`Timezone: ${Intl.DateTimeFormat().resolvedOptions().timeZone}`,
		`Locale: ${navigator.language}`,
		`Languages: ${navigator.languages.join(', ')}`,
		navigator.deviceMemory && `Device memory: ${navigator.deviceMemory} GB`,
		document.referrer && `Referrer: ${referrerText()}`,
	].filter(Boolean).join('\n');
}

function addHiddenField(form, name, value) {
	const input = document.createElement('input');
	input.type = 'hidden';
	input.name = name;
	input.value = value;
	form.append(input);
}

async function addHiddenFields(form) {
	// The time is set when the form is sent.
	addHiddenField(form, 'timestamp', '');
	// The real title of the app, also when the link has its slug, another case, or more than one product parameter.
	if (parameters.has('product')) {
		addHiddenField(form, 'product', product);
	}

	// URL parameters are sent along when their names are available, and some fill in the form.
	for (const [key, value] of parameters) {
		if (key === 'emailField') {
			// The default value, so the address of the link comes back when the form empties itself after Back from the sent message.
			form.elements.email.defaultValue = value;
		} else if (key === 'messageField') {
			form.elements.message.value = value;
			form.elements.message.setSelectionRange(0, 0);
			// Setting the value fires no `input` event, so the related help and the crash warning would wait for the visitor to type.
			form.elements.message.dispatchEvent(new Event('input'));
		} else if (key !== 'metadata' && !(key in form) && !form.elements.namedItem(key)) {
			// A second field with a name like `email` would turn `form.elements.email` into a list. A field named `reset` would hide the method on the form itself.
			addHiddenField(form, key, value);
		}
	}

	if (appMetadata) {
		addHiddenField(form, 'metadata', appMetadata);

		// The metadata is in the form now, so it is removed from the visible URL. It stays in the state of the history entry, so a reload, or a tab that the browser loads again, still sends it.
		if (parameters.has('metadata')) {
			const url = new URL(location.href);
			url.searchParams.delete('metadata');
			history.replaceState({...history.state, metadata: appMetadata}, '', url);
		}
	} else {
		// Apps send their own metadata. Otherwise, the environment of the browser is sent. It is added last, as it waits for the browser, so the fields above are filled before the visitor starts typing. If a detail fails, the user agent is still sent, as it has most of the details.
		const metadata = await environmentInfo().catch(error => {
			console.error('Could not get the environment details:', error);
			return `User agent: ${navigator.userAgent}`;
		});

		addHiddenField(form, 'metadata', metadata);
	}
}

// --- Email typos ---

function setUpEmailTypoDetection(emailInput) {
	// While the visitor types, an address can look incorrect only because it is not complete yet, like `anna@fastm`, so it is judged incorrect only when the field is done (`isDone`). A likely typo, like `gmial.com`, shows at once.
	const warningFor = (email, {isDone}) => {
		const atIndex = email.lastIndexOf('@');
		if (atIndex === -1) {
			return;
		}

		const incorrectWarning = isDone ? 'Your email address looks incorrect.' : undefined;
		const localPart = email.slice(0, atIndex);
		if (localPart.startsWith('.') || localPart.endsWith('.') || localPart.includes('..')) {
			return incorrectWarning;
		}

		const domain = email.slice(atIndex + 1).toLowerCase();
		const intended = intendedDomain(domain);

		if (!intended) {
			return incorrectWarning;
		}

		if (intended !== domain) {
			return suggestion(`${email.slice(0, atIndex + 1)}${intended}`);
		}
	};

	const emailWarning = document.querySelector('#email-warning');
	let timer;

	// “Did you mean …?” with the corrected address as a button, which puts it in the field.
	const suggestion = address => {
		const element = cloneTemplate(document.querySelector('#email-suggestion-template'));
		const button = parts(element, 'the email suggestion').suggestedEmail;
		button.textContent = address;
		button.addEventListener('click', () => {
			clearTimeout(timer);
			emailInput.value = address;
			emailWarning.replaceChildren();
			// The button is gone, so the focus goes back to the field.
			emailInput.focus();
		});

		return element;
	};

	const showWarning = ({isDone}) => {
		clearTimeout(timer);
		emailWarning.replaceChildren(warningFor(emailInput.value.trim(), {isDone}) ?? '');
	};

	emailInput.addEventListener('input', () => {
		emailWarning.replaceChildren();
		clearTimeout(timer);

		timer = setTimeout(() => {
			showWarning({isDone: false});
		}, 600);
	});

	// When the visitor leaves the field. A suggestion that already shows stays, as the focus can leave the field for its button, which would be gone before the click.
	emailInput.addEventListener('change', () => {
		if (!emailWarning.textContent) {
			showWarning({isDone: true});
		}
	});
}

// --- The filter of the app picker ---

function setUpAppFilter() {
	const filter = document.querySelector('#app-filter');
	const status = document.querySelector('#app-filter-status');
	const list = document.querySelector('[data-app-filter-text]').parentElement;

	// The text is the name and the subtitle of the app. The item only shows the name. In the alphabetical order of the page. A word of the filter matches only at the start of a word, so “ai” shows the AI apps, and not the apps with “remaining” or “available” in the subtitle.
	const items = [...document.querySelectorAll('[data-app-filter-text]')].map(item => ({
		item,
		textKey: searchKey(item.dataset.appFilterText),
		nameKey: searchKey(item.textContent),
		wordStarts: wordStarts(item.dataset.appFilterText),
	}));
	let shownItems = items;

	/*
	An app matches when its name or its subtitle has each word at the start of a word, like “menu cal” for “Menu Bar Calendar”, also without spaces, like “menubar”, and the apps whose name has the words come first (`filterByWords`).

	When no app matches, the app whose name is closest shows instead, like “Gifski” for “gifksi”.
	*/
	const update = () => {
		shownItems = filterByWords(filter.value, items).matches;

		const shown = new Set(shownItems);

		for (const entry of items) {
			const hidden = !shown.has(entry);
			if (entry.item.hidden !== hidden) {
				entry.item.hidden = hidden;
			}
		}

		// The shown apps in their order, and the hidden ones after them, so screen readers and the keyboard follow the order too.
		const rows = Array.from(new Set([...shownItems, ...items]), ({item}) => item);
		if (rows.some((row, index) => row !== list.children[index])) {
			list.append(...rows);
		}

		status.textContent = shownItems.length > 0 ? '' : 'No app matches. Check the spelling, or try another word.';
	};

	filter.addEventListener('input', update);

	// Enter opens the first app that shows, like a search. Not while an input method composes a word, or without a filter.
	filter.addEventListener('keydown', event => {
		if (isSearchEnter(event) && searchKey(filter.value)) {
			shownItems[0]?.item.querySelector('a').click();
		}
	});

	// Firefox restores the text of the field when the visitor comes back to the page.
	update();

	// On a computer, the visitor can type the name of the app and press Enter at once, like the message field of the form of an app gets the focus (`showProduct`). Not on a touch screen, where the keyboard would cover the apps.
	if (finePointer.matches && document.activeElement === document.body) {
		filter.focus({preventScroll: true});
	}
}

// --- The message after a send ---

// The message shows the app that the message was about, which the form saved when it sent (`sentAppStorageKey`): its icon with a check, in place of the check, and a button to its page, in its accent. It also shows the email address that the reply goes to (`sentEmailStorageKey`), so the visitor finds a typo in it. Without storage, the message stays as in the HTML.
function showSentMessage() {
	let title;
	let emailAddress;
	try {
		title = sessionStorage.getItem(sentAppStorageKey);
		emailAddress = sessionStorage.getItem(sentEmailStorageKey);
		// The address is only for this message.
		sessionStorage.removeItem(sentEmailStorageKey);
	} catch {}

	const sentApp = apps.find(candidate => candidate.title === title);
	const sendAgainLink = document.querySelector('#feedback-success-send-again-link');

	if (emailAddress) {
		document.querySelector('#feedback-success-reply-address').textContent = emailAddress;
		document.querySelector('#feedback-success-reply-note').hidden = false;

		// Go back so the browser can restore the message the visitor typed.
		sendAgainLink.addEventListener('click', event => {
			if (event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) {
				return;
			}

			// Keep the pageshow handler from resetting the restored form.
			try {
				sessionStorage.removeItem(sentStorageKey);
			} catch {
				// Follow the link to a fresh form.
				return;
			}

			event.preventDefault();
			history.back();
		});
	}

	if (!sentApp) {
		return;
	}

	sendAgainLink.search = new URLSearchParams({product: sentApp.title});
	showAccent(sentApp);

	const icon = cloneTemplate(document.querySelector('#feedback-success-app-icon-template'));
	parts(icon, 'the icon of the app').appIcon.src = sentApp.iconURL;
	document.querySelector('#feedback-success-icon').replaceWith(icon);

	const backLink = document.querySelector('#feedback-success-back-link');
	backLink.href = sentApp.url;
	backLink.textContent = `Back to ${sentApp.title}`;
}

// The script in the head marks the page after a send, and the page shows the message from the HTML.
if (document.documentElement.hasAttribute('data-sent')) {
	showSentMessage();
} else {
	const form = document.querySelector('#feedback-form');

	if (product) {
		showProduct();
	} else {
		keepParametersInAppPicker();
		setUpAppFilter();
	}

	// It fills the fields from the link at once, like the email address, which the check below needs, and adds the environment of the browser when the browser has it.
	const hiddenFieldsAdded = addHiddenFields(form).catch(error => {
		console.error('Could not add the hidden fields:', error);
	});
	setUpEmailTypoDetection(form.elements.email);

	// An address from the link, like from an app, is checked too, as setting the value fires no `change` event.
	if (parameters.has('emailField')) {
		form.elements.email.dispatchEvent(new Event('change'));
	}

	// The button shows “Sending…” while the form sends.
	const submitButton = document.querySelector('#submit-button');
	const enableSubmitButton = () => {
		submitButton.disabled = false;
		delete submitButton.dataset.state;
	};

	// Limitation: when the visitor stops the send, like with the Stop button of the browser, the button stays disabled with “Sending…” until the page loads again, as no event says that the navigation stopped.
	form.addEventListener('submit', () => {
		// The time of the send, not of the page load, as the visitor can write for a long time, and the page can come back from the back/forward cache hours later. In seconds, like the feedback form of the apps, which sends to the same form.
		form.elements.timestamp.value = Math.floor(Date.now() / 1000);

		// The message after the send shows the app and the email address.
		try {
			sessionStorage.setItem(sentEmailStorageKey, form.elements.email.value);

			if (app) {
				sessionStorage.setItem(sentAppStorageKey, app.title);
			} else {
				sessionStorage.removeItem(sentAppStorageKey);
			}
		} catch {
			// Without storage, the message after the send shows no app and no address.
		}

		submitButton.disabled = true;
		submitButton.dataset.state = 'sending';
	});

	// An invalid field shows its own message after a send (`FormField`), and a file that is too large shows its notice in its chip, so the bubble of the browser, which covers the message of the field and says something else, does not show. The first invalid field gets the focus, like with the bubble.
	form.addEventListener('invalid', event => {
		event.preventDefault();

		if (event.target === form.querySelector(':invalid')) {
			event.target.focus();
		}
	}, true);

	// The button is disabled in the HTML until this script has added the hidden fields, like the app and the environment of the browser, which waits for the browser. The page can also come back with it disabled from the back/forward cache. The first `pageshow` is left out, as it can come after a submit when the page loads slowly.
	hiddenFieldsAdded.then(enableSubmitButton);

	// The script in the head sets the key of a sent message (`sentStorageKey`) when the message was sent. A page that the browser loads again, like after Back without the back/forward cache, starts without it. Limitation: a browser that puts the text of the fields back in a page that it loads again keeps the sent text there.
	try {
		sessionStorage.removeItem(sentStorageKey);
	} catch {
		// Without storage, like with blocked site data, the form keeps its text after Back.
	}

	window.addEventListener('pageshow', event => {
		if (!event.persisted || submitButton.dataset.state !== 'sending') {
			return;
		}

		// Back from a send clears its state. Pending browser details still own the initial disabled state.
		enableSubmitButton();

		// After Back from the sent message, the form is emptied, so the visitor does not send the same message again. A send that failed, like when the browser is offline, keeps the text.
		let isSent = false;
		try {
			isSent = sessionStorage.getItem(sentStorageKey) !== null;
			sessionStorage.removeItem(sentStorageKey);
		} catch {
			// Without storage, the form keeps its text.
		}

		if (isSent) {
			form.reset();
			// Like a change of the visitor, so the related help and the email warning go away.
			form.elements.message.dispatchEvent(new Event('input'));
			form.elements.email.dispatchEvent(new Event('input'));
		}
	});
}
