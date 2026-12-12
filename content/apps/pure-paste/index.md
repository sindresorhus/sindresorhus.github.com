---
title: 'Pure Paste'
subtitle: 'Paste as plain text by default'
description: 'Copy text from a web page or a document on your Mac, and paste it without the fonts, colors, and links.'
publicationDate: 2022-03-02
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 1611378436
hasNoNetworkAccess: true
sharedQuestions: [
	'backup-settings'
	'tracking-parameters'
	'menu-bar-controlling-other-apps-indicator'
]
olderVersions: [
	{
		version: '1.13.2'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/jn1xiyns80ea9jp4g16zx/Pure-Paste-1.13.2-macOS-15-1771414631.zip?rlkey=ah6wly1apojlb1paes5zi9dh6&raw=1'
	}
	{
		version: '1.11.4'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18969765/Pure.Paste.1.11.4.-.macOS.14.zip'
	}
	{
		version: '1.9.2'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/14350035/Pure.Paste.1.9.2.-.macOS.13.zip'
	}
	{
		version: '1.6.4'
		macOS: '12'
		url: 'https://github.com/sindresorhus/meta/files/10793621/Pure.Paste.1.6.4.-.macOS.12.zip'
	}
]
pressQuotes: [
	{
		quote: 'Now, Pure Paste looks to provide an end to this most annoying headache by pasting plain text by default, hopefully spelling an end to formatting issues across all your files.'
		source: 'TechRadar'
		url: 'https://www.techradar.com/news/your-biggest-copy-and-paste-issue-could-finally-be-fixed'
		year: 2022
	}
	{
		quote: "If you think about it, when's the last time you copied some text and wanted to maintain its original formatting? I honestly can't remember, and it's a bit odd that the default is to carry over formatting when it's so rarely needed. Pure Paste aims to turn things around, making the default action to paste as plain text."
		source: 'Softpedia'
		url: 'https://mac.softpedia.com/get/Word-Processing/Pure-Paste.shtml'
		year: 2022
	}
	{
		quote: 'Works so seamlessly. This app just works in the background, you never need to open it, it just does its thing. It feels just like something Apple would invent and it is done so perfectly I never noticed how much I crutched it until I tried working on one of my friends windows laptops. A must get.'
		source: 'Isaac Majer'
		isStarRating: true
	}
	{
		quote: 'Best app in the world. Probably been using it for 4 years but genuinely haven’t thought about it once since I installed it to today. Works so seamlessly and does what its meant to perfectly.'
		source: '@ek2100'
		isStarRating: true
	}
]
---

Copy text from a web page or a document, and paste it without the fonts, colors, and links.

Pure Paste clears the formatting (fonts, colors, bold, links, tables, etc.) in the background as you copy, and leaves files, images, and passwords from password managers alone.

Beyond basic formatting removal, Pure Paste can also remove invisible characters (including AI watermarks), footnote references (like in text from Wikipedia), and the “mailto:” prefix of email addresses, [normalize quotes](guide:smart-quotes-to-straight-quotes-mac) and lists, trim leading and trailing whitespace, remove tracking parameters from URLs, and much more.

<div>
	<style>@scope {
		:scope {
			display: grid;
			grid-template-columns: repeat(auto-fit, minmax(min(100%, 17rem), 1fr));
			gap: 1.25rem;
			margin-block: 1.75em;
		}
		div {
			padding: 1.25rem 1.5rem;
			border: 1px solid var(--separator);
			border-radius: 1.5rem;
			color: var(--primary-text);
			overflow-wrap: anywhere;
		}
		div:last-child {
			background: var(--card);
		}
		b {
			display: block;
			margin-block-end: .75rem;
			color: var(--secondary-text);
			font: 600 .875rem / 1.5 system-ui;
		}
		span {
			font-family: Georgia, serif;
		}
		strong {
			font-size: 1.2em;
		}
		em, sup {
			color: var(--link);
			font-style: normal;
		}
		i {
			color: light-dark(var(--red-700), var(--red-300));
			font: 1em "Courier New", monospace;
		}
	}</style>
	<div><b>What you copy</b><span>The <strong>Mona Lisa</strong> is a portrait by <em>Leonardo da Vinci</em><sup>[1]</sup>, see <i>https:&#47;&#47;example.com/mona-lisa?utm_source=news</i></span></div>
	<div><b>What you paste</b>The Mona Lisa is a portrait by Leonardo da Vinci, see https:&#47;&#47;example.com/mona-lisa</div>
</div>

*To remove footnote references and tracking parameters, turn on their settings. They are off by default.*

You can also choose to manually clear formatting whenever needed instead of automatically.

> [!NOTE] Good to know before you buy
> Rich text copied from a different device will not have its formatting cleared because of a bug in Universal Clipboard.

## Tips

- Right-click the menu bar icon to toggle the “Automatically clear formatting” setting. To clear the formatting of the clipboard instead, set “Right-click menu bar icon to” to “clear formatting” in the settings.
- Hold ++Option++ while you click the menu bar icon to see which app the last copied item came from. Choose “Exclude App” to stop clearing the formatting of what you copy in that app.
- When “Automatically clear formatting” is off, set the “Copy and clear formatting” keyboard shortcut in the settings to copy and clear formatting in one step.
- When “Automatically clear formatting” is off, set the “Clear formatting” keyboard shortcut in the settings to clear the formatting of the text on the clipboard without pasting it.
- In the Shortcuts app, “Clear Clipboard Formatting” clears the formatting of the text on the clipboard, and “Remove Tracking Parameters from URLs” removes the tracking parameters from the links that you give it, without the clipboard. “Get Pure Paste Settings” and “Change Pure Paste Settings” get and change a setting.

## Frequently Asked Questions {#faq}

### Why not just use the “Paste and Match Style” menu item or ++Option+Shift+Command+V++? {#why-not-just-use-the-paste-and-match-style-menu-item-or-v}

- This app can make it the default behavior.
- That menu item is not available in all apps.
- The keyboard shortcut is hard to remember and type.
- In some apps, like Chrome, the keyboard shortcut is different.
- This app can exclude certain apps, preserve links, normalize (quotes, newlines, lists, etc.) and also remove tracking parameters from URLs.
- The app has workarounds (9000+ lines of code) for lots of apps to make the experience *just work*.

### Why not just remap the “Paste and Match Style” keyboard shortcut to ++Command+V++? {#why-not-just-remap-the-paste-and-match-style-keyboard-shortcut-to-v}

Same as the above except the first two list items.

### The app does not show up in the menu bar {#the-app-does-not-show-up-in-the-menu-bar}

[Try the steps in the general FAQ](/apps/faq#app-not-showing-in-menu-bar)

You may also have disabled the “Show menu bar icon” setting, which hides the menu bar icon. Launch the app again to reveal the menu bar item for 5 seconds.

### The app does not work {#the-app-does-not-work}

- Ensure automatic clearing is enabled or you have set a keyboard shortcut for clearing.
- Ensure you have not excluded (in the settings) the app you want to use it with.
- Try copy-pasting to/from a different app to ensure the problem is with Pure Paste.
- If you are using a custom keyboard shortcut for clearing, try [resetting privacy permissions](/apps/faq#mac-reset-permissions).
- If you have “Preserve links” enabled, try disabling it. When links are preserved, all styling is cleared but the clipboard remains rich text. Some apps restyle rich text anyway.
- Verify that Pure Paste actually cleared formatting by using my [Pasteboard Viewer](/pasteboard-viewer). If you see the item `com.sindresorhus.Pure-Paste.hasRun` in the sidebar, Pure Paste worked. Any remaining formatting is added by the app you paste into. Some apps do this even for plain text.
- [More troubleshooting steps…](/apps/faq#app-problem)

### The app says it needs “System & App Protection Override” access {#system-access}

Pure Paste needs this access to paste for you when you use a keyboard shortcut to clear formatting and paste. On macOS 27.3 and later, macOS no longer asks for this access, so you must add the app yourself. [Follow these steps](/apps/faq#device-control-access), and choose “Override System Protections”, not specific apps.

### How is it different from Maccy? {#maccy}
<!-- @faq.compares Maccy -->

Maccy is an open-source clipboard history app. It can paste an item from its history without formatting. Pure Paste keeps no history. It clears the formatting as you copy, so ++Command+V++ pastes plain text in all apps. It can also keep links and remove tracking parameters. You can use both, but [read this first](#pure-paste-conflicts-with-my-clipboard-manager).

### Pure Paste conflicts with my clipboard manager {#pure-paste-conflicts-with-my-clipboard-manager}

This is a known issue. It’s just a flaw in how the clipboard works. If your clipboard manager reads the clipboard first, it will get it. If Pure Paste then reads the clipboard, it will do its thing, but also tell clipboard managers not to fetch the new contents as otherwise, they might end up with duplicates. This is required as otherwise certain features like “fast-append” don’t work in Alfred and other clipboard managers.

For now, I suggest setting a keyboard shortcut for “Clear formatting and paste” and then turning off “Automatically clear formatting”.

### The app clears formatting when it shouldn’t or doesn’t clear formatting when it should {#clear-formatting-problem}

[Let me know.](/feedback?product=Pure%20Paste&referrer=Website-FAQ) I will fix it quickly, if possible.

There are some cases I cannot fix though:
- **The Pages and Keynote apps paste text as a table.**
	These apps paste any text with multiple lines as a table. This is not a problem with Pure Paste and is also not something I can fix. You can [complain to Apple about the behavior](https://www.apple.com/feedback/pages.html).
- [**Tables in Word are not preserved.**](#word-tables)
- Formatting is not cleared when copying and pasting inside LibreOffice.
	This is a LibreOffice bug. Pure Paste correctly clears the formatting of the clipboard contents, but LibreOffice does not read the new clipboard contents until you first focus a different window. Try copying some styled text in LibreOffice, focus a different window, focus LibreOffice again, and then paste. It now correctly pastes the text without formatting.
- Mail app: Formatting is cleared but does not match the style used for emails. Pure Paste correctly clears the formatting, but the Mail app does not correctly make text without formatting match the existing style.

### The copy/paste custom keyboard shortcut does not work {#the-copypaste-custom-keyboard-shortcut-does-not-work}

Try [resetting privacy permissions](/apps/faq#mac-reset-permissions) for the app. macOS can sometimes corrupt these permissions, causing the shortcut to fail.

### Tracking parameters are not removed {#tracking-parameters-not-removed}

First, make sure the setting to remove tracking parameters is enabled.

Tracking parameters are not removed if the “Automatically clear formatting” setting is disabled or you did not manually trigger format clearing.

The app contains a list of tracking parameters to remove, but there may be site-specific tracking parameters it doesn’t know about. If you encounter any tracking parameters not being removed, [let me know](/feedback?product=Pure%20Paste&referrer=Website-FAQ) and I’ll add support for them.

### Can you add a setting to preserve bold and italic? {#can-you-add-a-setting-to-preserve-bold-and-italic}

In short, no. To preserve bold and italic, the app has to preserve the font too, and by preserving the font, it has to set a font name and size. This means the text will not match the destination formatting. Instead, for example, in Word, you can copy with formatting and select “Paste and Match Formatting”, which correctly preserves bold and italic while clearing color and sizes.

### I have “Preserve links” enabled, and when I paste into an app (for example, Mimestream), it ends up with the “Times New Roman” font instead of the system font {#i-have-preserve-links-enabled-and-when-i-paste-into-an-app-for-example-mimestream-it-ends-up-with-the-times-new-roman-font-instead-of-the-system-font}

When “Preserve links” is enabled, Pure Paste removes formatting but keeps the text as rich text instead of plain text. Some apps don’t handle this properly and default to “Times New Roman”. The only workaround is to disable “Preserve links”.

### I have “Preserve links” enabled, and when I paste into Word, it ends up with the “Times New Roman” font instead of the existing font {#word-bug}

This is a bug in Word. ~~Please upvote [this report](https://feedbackportal.microsoft.com/feedback/idea/614f1602-cdd8-ec11-a81b-000d3a03dba2).~~ (Update: They removed the bug report and blocked me there 🤷‍♂️)

As a workaround, you can either disable the “Preserve links” setting or use “Paste and Match Formatting” in the “Edit” menu in Word.

### I have “Preserve links” enabled, and when I paste into an app, it ends up with the “Helvetica” font instead of the existing font {#helvetica-bug}

This is a bug in macOS.

As a workaround, you can either disable the “Preserve links” setting or use “Paste and Match Style” in the “Edit” menu of the app.

If you work for Apple or want to help out by duplicating my reports, see:

- [FB10023436](https://github.com/feedback-assistant/reports/issues/307)
- [FB10023420](https://github.com/feedback-assistant/reports/issues/306)
- [FB10023393](https://github.com/feedback-assistant/reports/issues/305)

### Excel, Word, and PowerPoint are missing some actions in “Paste Options” {#office-apps}

Pure Paste works by modifying the clipboard. Office hides most of the “Paste Options” actions if the clipboard is modified.

The solution is to do one of these:
- Exclude the Office apps in the Pure Paste settings.
- Turn off “Automatically clear formatting” and instead set a keyboard shortcut in the settings. That way the clipboard stays unmodified until you use the keyboard shortcut to clear & paste.

### Tables are not preserved when I copy-paste in Word {#word-tables}

There is no way to preserve tables while clearing formatting of their cell contents. Different apps have different ways to represent tables on the clipboard. When you need to preserve a table, skip clearing formatting once: press and release ++Option++, and then press ++Command+C++. Or hold ++Option++ while you click “Copy” in the menu. You can also right-click the menu bar icon to enable/disable automatic format clearing. Or set a global keyboard shortcut.

### Why doesn’t cutting work in Excel when Pure Paste is active? {#why-doesnt-cutting-work-in-excel-when-pure-paste-is-active}

Excel has unique (incorrect) interactions with the clipboard, which is incompatible with Pure Paste. When you cut text in Excel, the app puts metadata on the clipboard that a cut operation is being performed. Pure Paste, designed to remove formatting from copied text, inadvertently clears this info when it cleans the clipboard. The result is that Excel thinks it’s a copy operation instead.

You can either add Excel to the exclude list in the Pure Paste settings or turn off automatic format clearing and set a “clear formatting and paste” keyboard shortcut instead.

### The app does not clear formatting when copy-pasting an image inside Google Docs {#the-app-does-not-clear-formatting-when-copy-pasting-an-image-inside-google-docs}

Web apps do not follow the standard clipboard conventions that native desktop apps do. When you copy an image in Google Docs, it just puts a bunch of HTML code on the clipboard. Pure Paste cannot easily know it’s an image you copied.

### The app does not clear formatting when copy-pasting rich text inside Figma {#figma}

Web apps do not follow the standard clipboard conventions that native desktop apps do. When you copy some rich text in Figma, it just puts a bunch of HTML code on the clipboard. Pure Paste cannot easily know it’s rich text you copied.

### The app does not preserve links when pasting into Google Docs even with the “Preserve links” setting enabled {#the-app-does-not-preserve-links-when-pasting-into-google-docs-even-with-the-preserve-links-setting-enabled}

There is a [problem with Google Docs](https://webapps.stackexchange.com/questions/69248/is-there-a-way-to-paste-rtf-text-into-google-document) where it strips links from rich text content. It happens even without Pure Paste. Web apps are generally bad at following platform conventions.

### Copying a cell with a formula in Numbers or Excel loses the formula {#numbers-formula}

Pure Paste clears formatting by replacing the clipboard with a plain text version (this is the only reliable way to clear formatting). However, some apps store metadata on the clipboard, and in this specific case, these apps store the formula as metadata in the clipboard, which is then lost. There is no reliable way to detect this.

The solution is to do one of these:
- Skip clearing formatting for just this copy: press and release ++Option++, and then press ++Command+C++.
- Exclude the app in the Pure Paste settings.

### The exclude setting does not work {#the-exclude-setting-does-not-work}

Copy something from the app you have excluded, press the ++Option++ key while clicking the Pure Paste menu bar item, and then make sure the app shown in the menu is the same as the one you excluded.

### How can I exclude certain websites? {#how-can-i-exclude-certain-websites}

This will not be supported. A workaround would be to [turn the website into an app in Safari](https://support.apple.com/guide/safari/add-to-dock-ibrw9e991864/mac). You could then exclude that app.

The need for such a setting only arises because many web apps do not adhere to platform clipboard standards, unlike native apps.

### Can it support pasting with formatting when pressing ++Shift+Command+V++? {#can-it-support-pasting-with-formatting-when-pressing-shiftcommandv}

The app technically clears formatting when something is copied not pasted, so the formatting is already cleared when that shortcut is pressed.

### Can I quickly toggle “Preserve links” or some other setting? {#toggle-setting}

Yes, with the Shortcuts app. Create a shortcut with the “Change Pure Paste Settings” action in Shortcuts. Pin it to the Shortcuts menu bar or assign a global keyboard shortcut in Shortcuts.

### Formatting is not cleared when I copy text from a PDF {#pdf-formatting}

This is expected. Text in a PDF is almost always plain text already, so there is no rich text formatting (fonts, colors, bold, links, etc.) for Pure Paste to clear.

What you are most likely seeing instead are line breaks in the middle of sentences, words split with hyphens across lines, or uneven spacing. These are not formatting; they are part of the PDF’s page layout and are baked into the text as real characters. Clearing formatting cannot remove them, because there is no formatting involved.

If you want to clean up the line breaks, see [removing newlines/linebreaks](#removing-newlines) below.

### Can you add support for removing newlines/linebreaks? {#removing-newlines}

The app is designed to *just work*, but removing newlines is not suitable for all use cases. For instance, you may want to remove newlines when copying text from a PDF, but not from Word. If you still want this feature, add the following to the “JavaScript” setting:

```js
return $.text.replace(/(\r?\n)/gm, ' ');
```

And if you want to preserve paragraphs, use:

```js
return $.text.replace(/([^\r\n])(?:\r?\n)(?!\r?\n)/g, '$1 ');
```

### Can I temporarily pause “Automatically clear formatting”? {#can-i-temporarily-pause-automatically-clear-formatting}

Yes. Set a keyboard shortcut to toggle “Automatically clear formatting” in the “Shortcuts” settings, or right-click the menu bar icon.

For a timed pause, run the [“Turn clear formatting off for 5 minutes” shortcut](https://www.icloud.com/shortcuts/38ed17936c784768a36b6220700260cc) from Spotlight. It disables “Automatically clear formatting”, waits 5 minutes, then re-enables it.

### Does it respect nspasteboard.org conventions? {#does-it-respect-nspasteboardorg-conventions}

Yes, it follows the [nspasteboard.org](https://nspasteboard.org) conventions, so it ignores concealed (passwords), transient, and auto-generated content.

<!-- It also adds the `org.nspasteboard.AutoGeneratedType` identifier when putting the plain text content on the clipboard. -->

<!-- #### Why is this free without ads?

I just enjoy making Mac apps. Consider leaving a nice review on the App Store. -->
