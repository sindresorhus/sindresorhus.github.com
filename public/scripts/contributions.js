// The contribution calendars are complete without this script. It shows the day and its contributions in a label at the square below the pointer, like on GitHub. The squares are hidden from screen readers, which read a summary of each calendar instead, and a touch screen has no pointer to follow, so the label is only for a mouse or a trackpad.
import {finePointer, scriptData} from '/scripts/dom.js';

// The days of each calendar, their counts, and how the site writes numbers (`ContributionDayLabel.ScriptData`).
const {calendars, locale, groupingThreshold} = scriptData('contribution-data');

const label = /** @type {HTMLElement} */ (document.getElementById('contribution-day'));
const container = /** @type {HTMLElement} */ (label.parentElement);
const calendarElements = [...container.querySelectorAll('[data-contribution-calendar]')];

const dayFormat = new Intl.DateTimeFormat(locale, {weekday: 'long', month: 'long', day: 'numeric', timeZone: 'UTC'});
const numberFormat = new Intl.NumberFormat(locale);

// Like the other numbers of the site, with a thousands separator only from five digits, and “No” for none, like “No contributions on Sunday, February 8”.
const countText = count => {
	const number = count === 0 ? 'No' : (count < groupingThreshold ? String(count) : numberFormat.format(count));
	return `${number} ${count === 1 ? 'contribution' : 'contributions'}`;
};

/**
@param {Element} square
*/
const show = square => {
	const calendarElement = square.parentElement;
	const calendar = calendars[calendarElements.indexOf(calendarElement)];

	// The squares of a calendar are its `span` children. The blank squares before the first day have no class, and the names of the months are not squares.
	if (!calendarElement || !calendar || square.localName !== 'span' || !square.className) {
		label.hidden = true;
		return;
	}

	const index = [...calendarElement.querySelectorAll(':scope > span[class]')].indexOf(square);
	// A date without a time is in UTC, so each day has 24 hours.
	const date = new Date(calendar.firstDay);
	date.setUTCDate(date.getUTCDate() + calendar.dayOffsets[index]);
	label.textContent = `${countText(calendar.counts[index])} on ${dayFormat.format(date)}`;
	label.hidden = false;

	// Above the square, like on GitHub, so the pointer does not cover it, and centered on it, but inside the container, so the label of a day at an edge does not reach past the page.
	const containerBox = container.getBoundingClientRect();
	const squareBox = square.getBoundingClientRect();
	const center = squareBox.left + (squareBox.width / 2) - containerBox.left;
	const left = Math.min(Math.max(center - (label.offsetWidth / 2), 0), containerBox.width - label.offsetWidth);
	label.style.left = `${left}px`;
	label.style.top = `${squareBox.top - containerBox.top - label.offsetHeight - 6}px`;
};

container.addEventListener('pointerover', event => {
	if (!finePointer.matches || event.pointerType === 'touch') {
		return;
	}

	const target = /** @type {Element} */ (event.target);

	// The gaps between the squares are the calendar itself, so the label stays on the last square there, and does not blink along a row.
	if (target.hasAttribute('data-contribution-calendar')) {
		return;
	}

	show(target);
});

container.addEventListener('pointerleave', () => {
	label.hidden = true;
});
