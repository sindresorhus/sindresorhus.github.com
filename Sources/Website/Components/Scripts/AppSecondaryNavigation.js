import {elementForFragment, partList} from '/scripts/dom.js';

class AppSecondaryNavigation extends HTMLElement {
	// Stops the observers and the listeners of the page when the element is removed, so connecting it again does not add them twice.
	#abortController;

	connectedCallback() {
		this.#abortController = new AbortController();
		this.#replaceSiteNavigation();
		this.#markCurrentSection();
	}

	disconnectedCallback() {
		this.#abortController.abort();
	}

	// An intersection observer that stops when the element is removed.
	#observer(callback, options) {
		const observer = new IntersectionObserver(callback, options);

		this.#abortController.signal.addEventListener('abort', () => {
			observer.disconnect();
		});

		return observer;
	}

	// The navigation of the app replaces the site navigation in the header when the app header has almost scrolled away. Scrolling starts the fade, and the transition in the styles then finishes it, also when the scrolling stops.
	#replaceSiteNavigation() {
		const hero = document.getElementById('app-hero');
		// The site header has the styles of both navigations.
		const header = this.closest('site-header');

		if (!hero || !header) {
			return;
		}

		const visibleRatio = 0.1;

		this.#observer(entries => {
			const entry = entries.at(-1);
			// Only when the hero is above the view, not below it, like after opening a link to a section further down.
			const isScrolledAway = entry.intersectionRatio < visibleRatio && entry.boundingClientRect.top < 0;
			header.toggleAttribute('data-app-hero-scrolled-away', isScrolledAway);
		}, {threshold: [0, visibleRatio]}).observe(hero);
	}

	// Scroll spy: marks the link of the section that was last scrolled past the header, so the app navigation underlines it.
	// TODO: Replace this with CSS scroll spy (`scroll-target-group` and `:target-current`) when Safari and Firefox support it.
	#markCurrentSection() {
		const links = partList(this, 'sectionLink');

		// The heading of the section that each link goes to, found once, as the scroll spy updates often.
		const headingOf = new Map(links.map(link => [link, elementForFragment(link.hash)]));

		// In the order of the page, which `findLast` needs.
		const headings = [...new Set(headingOf.values().filter(Boolean))].sort((first, second) => first.compareDocumentPosition(second) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1);

		if (links.length === 0 || headings.length === 0) {
			return;
		}

		// The box to get the app comes after all the sections, so no section is marked while the visitor reads it. No link goes to it.
		const panel = document.getElementById('get-app');

		if (panel) {
			headings.push(panel);
		}

		// The site header menu shows the same section links on phones. Mark the current section in both menus as it changes.
		const header = this.closest('site-header');
		const mobileLinks = header ? partList(header, 'sectionLink') : [];
		const footer = document.getElementById('site-footer');

		// The area above the scroll padding is behind the header. A heading above a line a little below it has been scrolled past, which includes a heading that a section link scrolled to.
		let line;

		const update = () => {
			// Read both boundaries when updating. A jump, like with the Home key, can move headings past the line without an entry, and the footer observer can report its new position after scroll completion.
			const footerBounds = footer?.getBoundingClientRect();
			const isAtEnd = footerBounds && footerBounds.top <= document.documentElement.clientHeight && footerBounds.bottom >= 0;
			// At the end of the page, the last section may be too short to scroll past the header. On a page with the box to get the app, the last boundary is the box, which has no link, so no section is marked there.
			const activeHeading = isAtEnd ? headings.at(-1) : headings.findLast(heading => heading.getBoundingClientRect().top < line);

			const currentLink = activeHeading && links.find(link => headingOf.get(link) === activeHeading);

			for (const link of links) {
				link.ariaCurrent = link === currentLink ? 'location' : null;
			}

			for (const link of mobileLinks) {
				link.ariaCurrent = link.hash === currentLink?.hash ? 'location' : null;
			}
		};

		const {signal} = this.#abortController;
		let headingObserver;
		const observeHeadings = () => {
			// A short screen has no sticky header. A resize can change that, and an observer's root margin cannot be changed in place.
			const newLine = Number.parseFloat(getComputedStyle(document.documentElement).scrollPaddingTop) + 20;

			if (line === newLine) {
				return;
			}

			line = newLine;
			headingObserver?.disconnect();
			// The observer only says when to update. The threshold of 1 also reports a heading when its top passes the line, not only when all of it has. A section link scrolls the heading to the scroll padding, where it can stop with its top above the line and its bottom below it.
			headingObserver = new IntersectionObserver(update, {rootMargin: `-${line}px 0px 0px 0px`, threshold: [0, 1]});

			for (const heading of headings) {
				headingObserver.observe(heading);
			}

			update();
		};

		observeHeadings();
		addEventListener('resize', observeHeadings, {signal});
		signal.addEventListener('abort', () => headingObserver.disconnect(), {once: true});

		// A jump can move every heading without changing whether it is in the area, so there is no observer entry.
		addEventListener('scrollend', update, {signal});

		if (footer) {
			this.#observer(update).observe(footer);
		}
	}
}

customElements.define('app-secondary-navigation', AppSecondaryNavigation);
