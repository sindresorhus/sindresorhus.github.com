import {partList} from '/scripts/dom.js';

class AppDownloadCard extends HTMLElement {
	connectedCallback() {
		// Only the link to a zip file has the part. A link to TestFlight starts no download.
		// The same function, so connecting the element again does not add a second listener.
		partList(this, 'download')[0]?.addEventListener('click', this.#showStarted);
	}

	// The browser downloads the file, and the page cannot know when it is done.
	#showStarted = () => {
		this.dataset.state = 'started';
	};
}

customElements.define('app-download-card', AppDownloadCard);
