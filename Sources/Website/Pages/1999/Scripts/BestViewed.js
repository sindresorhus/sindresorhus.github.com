// The “Best viewed with…” buttons on the 1999 page: each sets its view on the panel of the page, which the styles of the panel show. Lynx shows the text of each image in brackets instead of the image, like Lynx did, and [INLINE] for an image without text.
import GeoCitiesElement, {cloneTemplate} from '/scripts/geocities-element.js';

const viewMessages = {
	eyes: 'Back to normal. Best viewed with eyes, and yours work fine.',
	lynx: 'Welcome, Lynx user! No images, no colors, no problem.',
	monitor: 'Now in glorious green, like the monitor in the computer room at school.',
	'16-bit': '16-bit color! That is 65,536 colors, and my page uses all of them.',
	'3d': 'Put on your 3D glasses! The red and blue ones from the cereal box.',
	shades: 'Dark mode, 20 years early. Cool shades not included.',
	australia: 'G’day, mate! The page is now the right way up for visitors in Australia.',
};

class GeoCitiesBestViewed extends GeoCitiesElement {
	connected() {
		const {lynxTemplate} = this.parts;
		const panel = document.querySelector('#geocities-panel');
		const viewButtons = [...this.querySelectorAll('[data-best-viewed]')];
		let lynxLabels = [];
		let pendingTurn;

		const showLynxLabels = isShown => {
			for (const label of lynxLabels) {
				label.remove();
			}

			lynxLabels = [];

			if (!isShown) {
				return;
			}

			for (const image of panel.querySelectorAll('img[src^="/1999/"]')) {
				const label = cloneTemplate(lynxTemplate);
				label.textContent = `[${image.alt || 'INLINE'}]`;
				(image.closest('picture') ?? image).after(label);
				lynxLabels.push(label);
			}
		};

		const showView = async (view, button) => {
			if (button.ariaPressed === 'true') {
				return;
			}

			const isTurning = view === 'australia' || panel.dataset.bestViewedView === 'australia';
			showLynxLabels(view === 'lynx');

			if (view === 'eyes') {
				delete panel.dataset.bestViewedView;
			} else {
				panel.dataset.bestViewedView = view;
			}

			for (const item of viewButtons) {
				item.setAttribute('aria-pressed', String(item === button));
			}

			this.toast(viewMessages[view]);

			// The page turns around its middle, so all of it stays where the page can scroll, and then the buttons come back into view, so the visitor can turn it back.
			if (isTurning || pendingTurn) {
				// Reading the style starts the turn, so its transition is there to wait for.
				getComputedStyle(panel).rotate;
				const turn = Promise.allSettled(panel.getAnimations().filter(animation => animation instanceof CSSTransition).map(animation => animation.finished));
				pendingTurn = turn;
				await turn;

				if (pendingTurn !== turn) {
					return;
				}

				pendingTurn = undefined;
				button.scrollIntoView({behavior: 'instant', block: 'center'});
				button.focus({preventScroll: true});
			}
		};

		for (const button of viewButtons) {
			this.on(button, 'click', () => {
				showView(button.dataset.bestViewed, button);
			});
		}
	}
}

customElements.define('geo-cities-best-viewed', GeoCitiesBestViewed);
