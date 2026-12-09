import {cloneTemplate, prefersReducedMotion} from '/scripts/dom.js';

const email = document.querySelector('#contact-email');
const letters = [...email.querySelectorAll('[data-letter]')];

// Letters lift toward the pointer, and the neighbors of a lifted letter follow, like a wave. The styles turn `--strength` into the lift, and the rainbow turns while the pointer is on the page.
if (!prefersReducedMotion) {
	const radius = 155;

	// The centers of the letters at rest, in page coordinates, so scrolling does not move them. They are measured when the fonts and the entrance animation are done, and when the layout changes.
	let centers = [];

	const measure = () => {
		centers = letters.map(letter => {
			const rect = letter.getBoundingClientRect();
			return {x: rect.left + scrollX + (rect.width / 2), y: rect.top + scrollY + (rect.height / 2)};
		});
	};

	document.fonts.ready.then(measure);
	email.closest('section').addEventListener('animationend', measure);
	new ResizeObserver(measure).observe(email);
	// The address is centered in the height of the window, so a change of only the height moves it without changing its size.
	addEventListener('resize', measure);

	const lift = (pointerX, pointerY) => {
		const nearness = centers.map(({x, y}) => {
			const proximity = Math.max(0, 1 - (Math.hypot(pointerX - x, pointerY - y) / radius));
			// Squared for a softer edge.
			return proximity * proximity;
		});

		const strengths = [...nearness];

		for (const [index, value] of nearness.entries()) {
			if (value < 0.01) {
				continue;
			}

			for (const [distance, share] of [[1, 0.55], [2, 0.28], [3, 0.1]]) {
				for (const neighbor of [index - distance, index + distance]) {
					if (neighbor >= 0 && neighbor < letters.length) {
						strengths[neighbor] = Math.max(strengths[neighbor], value * share);
					}
				}
			}
		}

		for (const [index, letter] of letters.entries()) {
			const strength = strengths[index] > 0.005 ? strengths[index] : 0;
			letter.toggleAttribute('data-leaving', strength === 0);
			letter.style.setProperty('--strength', strength);
		}
	};

	// The address tilts toward the pointer, and eases there every frame.
	const tilt = {x: 0, y: 0};
	const targetTilt = {x: 0, y: 0};
	let frame = 0;

	const animateTilt = () => {
		tilt.x += (targetTilt.x - tilt.x) * 0.09;
		tilt.y += (targetTilt.y - tilt.y) * 0.09;
		email.style.setProperty('--tilt-x', tilt.x);
		email.style.setProperty('--tilt-y', tilt.y);

		if (Math.abs(targetTilt.x - tilt.x) >= 0.02 || Math.abs(targetTilt.y - tilt.y) >= 0.02) {
			frame = requestAnimationFrame(animateTilt);
		}
	};

	// One pending frame owns the pointer update. Lift changes once, then tilt can keep easing toward that same target.
	const updateMotion = (pointerX, pointerY, tiltX, tiltY) => {
		targetTilt.x = tiltX;
		targetTilt.y = tiltY;
		cancelAnimationFrame(frame);
		frame = requestAnimationFrame(() => {
			lift(pointerX, pointerY);
			animateTilt();
		});
	};

	// Only for a mouse, as a tap also moves the pointer, but nothing tells when the finger leaves, so the letters would stay lifted.
	document.addEventListener('pointermove', event => {
		if (event.pointerType !== 'mouse') {
			return;
		}

		email.dataset.rainbow = '';

		const rect = email.getBoundingClientRect();
		const horizontal = (event.clientX - rect.left - (rect.width / 2)) / (rect.width * 0.6);
		const vertical = (event.clientY - rect.top - (rect.height / 2)) / (rect.height * 3);
		updateMotion(event.pageX, event.pageY, Math.max(-6, Math.min(6, vertical * -10)), Math.max(-10, Math.min(10, horizontal * 14)));
	});

	document.addEventListener('mouseleave', () => {
		delete email.dataset.rainbow;

		updateMotion(Number.NEGATIVE_INFINITY, Number.NEGATIVE_INFINITY, 0, 0);
	});

	// Sparkles fly out from a click on the address.
	const sparkleTemplate = document.querySelector('#sparkle-template');

	email.addEventListener('click', event => {
		// A click with the keyboard has no pointer position, so the sparkles start from the middle of the address.
		const rect = email.getBoundingClientRect();
		const startX = event.detail === 0 ? rect.left + (rect.width / 2) : event.clientX;
		const startY = event.detail === 0 ? rect.top + (rect.height / 2) : event.clientY;

		for (let index = 0; index < 26; index++) {
			const sparkle = cloneTemplate(sparkleTemplate);
			const angle = ((index / 26) * Math.PI * 2) + (Math.random() * 0.35);
			const distance = 55 + (Math.random() * 110);

			sparkle.style.setProperty('--start-x', `${startX}px`);
			sparkle.style.setProperty('--start-y', `${startY}px`);
			sparkle.style.setProperty('--x', `${Math.cos(angle) * distance}px`);
			sparkle.style.setProperty('--y', `${Math.sin(angle) * distance}px`);
			sparkle.style.setProperty('--size', `${4 + (Math.random() * 8)}px`);
			sparkle.style.setProperty('--mix', `${Math.random() * 100}%`);
			document.body.append(sparkle);

			// When it has flown out (`ContactPage.swift`). The offset and the opacity end at the same time. A transition that the browser cancels sends no `transitionend`, so the sparkle is also removed then.
			for (const type of ['transitionend', 'transitioncancel']) {
				sparkle.addEventListener(type, () => {
					sparkle.remove();
				}, {once: true});
			}
		}
	});
}

// The subject and body in the URL go to the email link, and are removed from the visible URL.
{
	const parameters = new URLSearchParams(location.search);

	// Encoded with `encodeURIComponent`, as mail apps read a `+` in a mailto link as a plus, not a space.
	const keys = ['subject', 'body'];
	const query = keys
		.filter(key => parameters.has(key))
		.map(key => `${key}=${encodeURIComponent(parameters.get(key))}`)
		.join('&');

	const emailQuery = query || history.state?.contactEmailQuery;
	if (emailQuery) {
		email.href = `${email.href.split('?')[0]}?${emailQuery}`;
	}

	if (query) {
		const pageURL = new URL(location.href);
		for (const key of keys) {
			pageURL.searchParams.delete(key);
		}

		// Keep the prefilled email with this history entry so it also works after reload.
		history.replaceState({...history.state, contactEmailQuery: query}, '', pageURL);
	}
}
