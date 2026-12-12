import {partList} from '/scripts/dom.js';

class TinyAppCard extends HTMLElement {
	connectedCallback() {
		// Only the link to a zip file has the part.
		// The same function, so connecting the element again does not add a second listener.
		partList(this, 'download')[0]?.addEventListener('click', this.#showStarted);
	}

	// The browser downloads the file, and the page cannot know when it is done.
	#showStarted = () => {
		this.dataset.state = 'started';
	};
}

customElements.define('tiny-app-card', TinyAppCard);
