import {cloneTemplate, parts} from '/scripts/dom.js';

// Like “217 kB” or “1.5 MB”, in the language of the visitor. In decimal units, like Finder, so a file has the size that Finder shows, and the size limit means what the visitor expects. Files under 1 kB show as 1 kB, not 0 kB, but an empty file shows as “Empty”, like a log that failed to save, so the visitor does not think it has content.
const kilobytes = new Intl.NumberFormat(undefined, {style: 'unit', unit: 'kilobyte', maximumFractionDigits: 0});
const megabytes = new Intl.NumberFormat(undefined, {style: 'unit', unit: 'megabyte', maximumFractionDigits: 1});
const formatSize = bytes => {
	if (bytes === 0) {
		return 'Empty';
	}

	return bytes < 1_000_000
		? kilobytes.format(Math.max(bytes / 1000, 1))
		: megabytes.format(bytes / 1_000_000);
};

// The name of the app of a crash report, like “Dato”, and its details: the app, its version, and the OS, like “Dato 5.8.1 · macOS 27.2”. The first line of an `.ips` file is JSON with them, like `{"app_name":"Dato","app_version":"5.8.1","os_version":"macOS 27.2 (26B118)",…}`. Nothing for another file, or a report without the name of the app.
async function readCrashReport(file) {
	if (!file.name.toLowerCase().endsWith('.ips')) {
		return;
	}

	try {
		// The first line is short, so only the start of the file is read.
		const [firstLine] = (await file.slice(0, 4096).text()).split('\n');
		const header = JSON.parse(firstLine);
		const field = value => typeof value === 'string' ? value.trim() : '';
		const name = field(header.app_name);

		if (!name) {
			return;
		}

		const app = [name, field(header.app_version)].filter(Boolean).join(' ');
		// The OS without its build, like “macOS 27.2” for “macOS 27.2 (26B118)”.
		const osVersion = field(header.os_version).split('(', 1)[0].trimEnd();
		return {name, details: [app, osVersion].filter(Boolean).join(' · ')};
	} catch {
		// Not a crash report in the JSON format, or a file that cannot be read.
	}
}

class AttachmentPicker extends HTMLElement {
	// Each attachment owns its file, chip, and pending preview. The input is rebuilt from this list, so files can be added in several picks and removed one by one.
	#attachments = [];
	#parts;
	#abortController;

	// The file input, which the label of the picker opens.
	get #input() {
		return this.#parts.input;
	}

	connectedCallback() {
		this.#parts = parts(this);
		// The form can change when the picker moves. Only the current form can clear it.
		this.#abortController = new AbortController();
		const {signal} = this.#abortController;
		this.#input.addEventListener('change', this.#add, {signal});
		this.#input.form?.addEventListener('reset', this.#clear, {signal});
		window.addEventListener('pageshow', this.#addRestoredFiles, {signal});
	}

	disconnectedCallback() {
		this.#abortController.abort();
	}

	// A reset of the form empties the input, so the chips and the list go too.
	#clear = () => {
		for (const attachment of this.#attachments) {
			attachment.releasePreview?.();
		}

		this.#attachments = [];
		this.#parts.fileList.replaceChildren();
		this.#updateInput();
	};

	#add = event => {
		this.#addFiles(event.currentTarget.files);
	};

	// When the page comes back without the back/forward cache, like after Back, the browser puts the files back in the input before the page shows, but not the chips, so the visitor would send files that they cannot see or remove, also one that is too large. The files that already have a chip are skipped.
	#addRestoredFiles = () => {
		if (this.#input.files.length > 0) {
			this.#addFiles(this.#input.files);
		}
	};

	#addFiles(files) {
		const {fileList} = this.#parts;

		// Files that are already attached, by name, size, and date, are skipped, so two different screenshots with the same name and size are both kept. Only the new files get a chip, so the thumbnails of the others are not loaded again.
		for (const file of files) {
			if (!this.#attachments.some(({file: existingFile}) => existingFile.name === file.name && existingFile.size === file.size && existingFile.lastModified === file.lastModified)) {
				const attachment = this.#attachment(file);
				this.#attachments.push(attachment);
				fileList.append(attachment.chip);
			}
		}

		this.#updateInput();
	}

	// The names of the selected app, which the page script sets in the `app-names` attribute, with the title first, like `["System Color Picker","system-color-picker","Color Picker"]`. Empty without a selected app.
	get #appNames() {
		return JSON.parse(this.getAttribute('app-names') ?? '[]');
	}

	// The largest file that the form can send, in bytes.
	get #maximumFileSize() {
		return Number(this.getAttribute('maximum-file-size'));
	}

	// The input gets all the files, as a pick replaces its files. While a file is too large, the form cannot be sent.
	#updateInput() {
		const dataTransfer = new DataTransfer();
		let totalSize = 0;
		for (const {file} of this.#attachments) {
			dataTransfer.items.add(file);
			totalSize += file.size;
		}

		this.#input.files = dataTransfer.files;

		// The invalid state stops the send. The chip shows the notice, and the feedback page hides the bubble of the browser (`feedback.js`), so the text of the message is only a fallback.
		this.#input.setCustomValidity(this.#attachments.find(attachment => attachment.error)?.error ?? '');

		// Like “33 files, 15.1 MB”. One file shows its size in its chip.
		const count = this.#attachments.length;
		this.#parts.summary.textContent = count > 1 ? `${count} files, ${formatSize(totalSize)}` : '';
	}

	#attachment(file) {
		const chip = cloneTemplate(this.#parts.template);
		const {
			thumbnail,
			fileIcon: icon,
			nameStart,
			nameEnd,
			size,
			removeButton,
			crashReportDetails,
			otherAppNotice,
			tooLargeNotice,
		} = parts(chip);

		const attachment = {file, chip, removeButton, releasePreview: undefined};
		const isTooLarge = file.size > this.#maximumFileSize;
		// The type that the browser gives the file from its extension, like `image/png`. Do not decode a file that cannot be sent.
		if (!isTooLarge && file.type.startsWith('image/')) {
			const previewURL = URL.createObjectURL(file);
			const releasePreview = () => {
				URL.revokeObjectURL(previewURL);
				thumbnail.removeEventListener('load', releasePreview);
				thumbnail.removeEventListener('error', showFileIcon);
				attachment.releasePreview = undefined;
			};

			// Some browsers cannot show some image formats, like HEIC in Chrome, so these get the file icon.
			const showFileIcon = () => {
				releasePreview();
				thumbnail.replaceWith(icon);
			};

			attachment.releasePreview = releasePreview;
			thumbnail.addEventListener('load', releasePreview);
			thumbnail.addEventListener('error', showFileIcon);
			thumbnail.src = previewURL;
			icon.remove();
		} else {
			thumbnail.remove();
		}

		// The end of the name is the extension and the 4 characters before it, or the last 4 characters of a name without an extension. It is at most 12 characters, as it does not shrink, so a long extension would overflow the chip. By the characters that people see, so an emoji or a letter with an accent is not cut in two.
		const characters = [...new Intl.Segmenter().segment(file.name)].map(({segment}) => segment);
		const extensionIndex = characters.lastIndexOf('.');
		let endIndex = Math.max(0, (extensionIndex > 0 ? extensionIndex : characters.length) - 4, characters.length - 12);

		// A space at the start of the end goes to the end of the start, where the ellipsis replaces it when the name is cut, so there is no gap after the ellipsis, like “Screen Recordin…bug.mov”, as in Finder.
		if (/^\s$/.test(characters[endIndex] ?? '')) {
			endIndex++;
		}

		nameStart.textContent = characters.slice(0, endIndex).join('');
		nameEnd.textContent = characters.slice(endIndex).join('');
		size.textContent = formatSize(file.size);

		if (isTooLarge) {
			chip.dataset.state = 'too-large';
			// The text of the notice for a file that is too large, which Swift writes with the size limit of the build.
			attachment.error = `“${file.name}”: ${tooLargeNotice.textContent}`;
		} else {
			// The file is read after the chip shows, so the chip does not wait for it.
			readCrashReport(file).then(report => {
				if (!report) {
					return;
				}

				crashReportDetails.textContent = report.details;
				chip.dataset.state = 'crash-report';

				// A report of another app, like Safari, as the folder of the reports has the reports of all apps. It is a note, not an error, so the form can still be sent. A name that starts with a name of the app counts, like the report of an extension of the app.
				const appNames = this.#appNames;
				const [title] = appNames;
				if (title && !appNames.some(appName => report.name.toLowerCase().startsWith(appName.toLowerCase()))) {
					otherAppNotice.textContent = `This report is from ${report.name}, not ${title}. For a crash of ${title}, attach a report whose name starts with “${title}”.`;
					otherAppNotice.hidden = false;
				}
			});
		}

		removeButton.ariaLabel = `Remove ${file.name}`;
		removeButton.addEventListener('click', () => {
			const index = this.#attachments.indexOf(attachment);
			if (index === -1) {
				return;
			}

			this.#attachments.splice(index, 1);
			attachment.releasePreview?.();
			chip.remove();
			this.#updateInput();

			// Setting the files of the input sends no event, so the form hears of the removal with a change event, like for a pick, for the help that follows the attachments.
			this.dispatchEvent(new Event('change', {bubbles: true}));

			// The removed chip had the focus, so it moves to the next remove button, the previous one for the last chip, or the file input.
			const nextAttachment = this.#attachments[index] ?? this.#attachments.at(-1);
			(nextAttachment?.removeButton ?? this.#input).focus();
		});

		return attachment;
	}
}

customElements.define('attachment-picker', AttachmentPicker);
