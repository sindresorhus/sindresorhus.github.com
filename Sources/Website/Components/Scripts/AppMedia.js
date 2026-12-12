import {isComposingKey, parts, prefersReducedMotion} from '/scripts/dom.js';

class AppMedia extends HTMLElement {
	// The videos that the visitor paused, which stay paused when they come back into view.
	#pausedByVisitor = new WeakSet();

	// Stops the observer and the listeners when the element is removed, so connecting it again does not add them twice.
	#abortController;

	connectedCallback() {
		this.#abortController = new AbortController();
		this.#playVideosInView();
		this.#setUpButtons();
	}

	disconnectedCallback() {
		this.#abortController.abort();
	}

	// Demo videos play while they are visible in the active tab, unless the visitor prefers reduced motion. A click, or Enter or Space, pauses and plays a video, so it can always be stopped (WCAG 2.2.2).
	#playVideosInView() {
		const {signal} = this.#abortController;
		const videos = this.querySelectorAll('video');
		if (videos.length === 0) {
			return;
		}

		const videosInView = new WeakSet();

		const toggle = video => {
			if (video.paused) {
				this.#pausedByVisitor.delete(video);
				video.play().catch(() => {});
			} else {
				this.#pausedByVisitor.add(video);
				video.pause();
			}
		};

		const updatePlayback = video => {
			if (document.hidden || !videosInView.has(video)) {
				video.pause();
			} else if (!prefersReducedMotion && !this.#pausedByVisitor.has(video)) {
				video.play().catch(() => {});
			}
		};

		const observer = new IntersectionObserver(entries => {
			// A batch can report several changes for one video. Only its last ratio controls playback.
			const latestRatios = new Map(entries.map(({target, intersectionRatio}) => [target, intersectionRatio]));
			// By the ratio, as the observer also reports when a video starts to show, like the next item that peeks in on phones.
			for (const [video, intersectionRatio] of latestRatios) {
				if (intersectionRatio >= 0.5) {
					videosInView.add(video);
				} else {
					videosInView.delete(video);
				}

				updatePlayback(video);
			}
		}, {threshold: 0.5});

		document.addEventListener('visibilitychange', () => {
			for (const video of videos) {
				updatePlayback(video);
			}
		}, {signal});

		signal.addEventListener('abort', () => {
			observer.disconnect();
			// Disconnect stops new observations, but a queued report can still reach the old callback.
			observer.takeRecords();

			for (const video of videos) {
				if (!video.paused) {
					video.pause();
				}
			}
		});

		for (const video of videos) {
			observer.observe(video);

			// The item shows a play icon while its video is paused.
			const slide = video.parentElement;
			const updateIcon = () => {
				if (video.paused) {
					slide.dataset.state = 'paused';
				} else {
					delete slide.dataset.state;
				}
			};
			updateIcon();
			video.addEventListener('play', updateIcon, {signal});
			video.addEventListener('pause', updateIcon, {signal});

			video.addEventListener('click', () => toggle(video), {signal});
			video.addEventListener('keydown', event => {
				if (event.defaultPrevented || event.metaKey || event.ctrlKey || event.altKey || isComposingKey(event)) {
					return;
				}

				if (event.key === 'Enter' || event.key === ' ') {
					event.preventDefault();

					if (!event.repeat) {
						toggle(video);
					}
				}
			}, {signal});
		}
	}

	// The buttons of the media carousel. A button is disabled at the end it points to, and the styles hide it.
	// TODO: Replace this with CSS carousels (`::scroll-button` and `::scroll-marker`) when Safari and Firefox support them.
	#setUpButtons() {
		const {signal} = this.#abortController;
		const {scroller: carousel} = parts(this);
		const items = [...carousel.children];

		// One item has no buttons.
		if (items.length < 2) {
			return;
		}

		const {previous: previousButton, next: nextButton, dots: dotList} = parts(this);
		const dots = [...dotList.children];

		// Shows the first item, instead of the scroll position that the browser restores.
		carousel.scrollLeft = 0;

		let currentIndex = 0;

		const visibleIndex = () => {
			// The browser clamps unreachable snap positions to the ends, where the endpoint item can be off-center.
			const end = carousel.scrollWidth - carousel.clientWidth;
			if (end > 0) {
				if (carousel.scrollLeft <= 0) {
					return 0;
				}

				if (carousel.scrollLeft >= end - 1) {
					return items.length - 1;
				}
			}

			const center = carousel.getBoundingClientRect().left + (carousel.offsetWidth / 2);
			let closestIndex = 0;
			let closestDistance = Number.POSITIVE_INFINITY;

			for (const [index, item] of items.entries()) {
				const {left, width} = item.getBoundingClientRect();
				const distance = Math.abs(left + (width / 2) - center);

				if (distance < closestDistance) {
					closestDistance = distance;
					closestIndex = index;
				}
			}

			return closestIndex;
		};

		const updateButtons = () => {
			const focusedElement = document.activeElement;

			previousButton.disabled = currentIndex === 0;
			nextButton.disabled = currentIndex === items.length - 1;

			// A disabled button loses the focus, like “Next screenshot” at the last item, so the focus goes to the other button instead of the start of the page.
			if (focusedElement === previousButton && previousButton.disabled) {
				nextButton.focus();
			} else if (focusedElement === nextButton && nextButton.disabled) {
				previousButton.focus();
			}

			for (const [index, dot] of dots.entries()) {
				dot.ariaCurrent = index === currentIndex ? 'true' : null;
			}
		};

		const scrollTo = index => {
			currentIndex = Math.max(0, Math.min(items.length - 1, index));
			// Only the carousel scrolls, not the page, as `scrollIntoView()` would, so the buttons stay under the pointer or the finger. The item is centered, like its snap position.
			const item = items[currentIndex].getBoundingClientRect();
			const scroller = carousel.getBoundingClientRect();
			carousel.scrollTo({
				left: carousel.scrollLeft + item.left - scroller.left - ((carousel.clientWidth - item.width) / 2),
				behavior: prefersReducedMotion ? 'instant' : 'smooth',
			});
			updateButtons();
		};

		previousButton.addEventListener('click', () => {
			scrollTo(currentIndex - 1);
		}, {signal});

		nextButton.addEventListener('click', () => {
			scrollTo(currentIndex + 1);
		}, {signal});

		for (const [index, dot] of dots.entries()) {
			dot.addEventListener('click', () => {
				scrollTo(index);
			}, {signal});
		}

		// A tap on the item that peeks in at the side, like on phones, scrolls to it. In the capture phase, so the tap does not also play or pause a video in that item. A tap on the item in view does what it did before.
		carousel.addEventListener('click', event => {
			const index = items.findIndex(item => item.contains(event.target));
			if (index === -1 || index === visibleIndex()) {
				return;
			}

			event.stopPropagation();
			scrollTo(index);
		}, {signal, capture: true});

		dotList.hidden = false;

		// Keeps the buttons right after the visitor swipes.
		carousel.addEventListener('scrollend', () => {
			currentIndex = visibleIndex();
			updateButtons();
		}, {signal});

		updateButtons();
	}
}

customElements.define('app-media', AppMedia);
