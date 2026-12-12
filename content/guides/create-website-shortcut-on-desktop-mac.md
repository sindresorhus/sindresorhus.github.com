---
title: 'How to Create a Desktop Shortcut to a Website on Mac'
description: 'Drag the address from Safari to the desktop, or make a .url file with the free Actions app, which opens the website on both Mac and Windows.'
publicationDate: 2026-12-20
topic: 'browsers-links-and-email'
isForWindowsUsers: true
apps: [
	'actions'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), click the address field in Safari, and drag the address to the desktop. This makes a `.webloc` file that opens the website. Windows cannot open this file, so for a shortcut that works on both, make a `.url` file with the “Create URL Shortcut File” action of the free [Actions](/actions) app.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the [“Create URL Shortcut File”](/actions#:~:text=Create%20URL%20Shortcut%20File) action.
1. Fill in “URL” and “Name”. To be asked each time, ++Control++-click a field, and choose “Ask Each Time”.
1. Add the “Save File” action, turn off “Ask Where to Save”, and choose the Desktop folder.
1. Run the shortcut. Double-click the new file to open the website in your default browser.
}

The default format, “Internet Shortcut (.url)”, opens on Mac and Windows. An iPhone opens only `.webloc` files, so for an iPhone, choose the other format.

@Tips {
- To use the page that is open now, let the shortcut [get the address from the browser](guide:shortcuts-get-current-tab-url-mac).
- To make many shortcuts from a list of addresses, put both actions in “Repeat with Each”.
}

## Without an app

@Steps {
1. Open the website in Safari, and make the window smaller, so you see the desktop.
1. Click the address field, so the whole address is selected.
1. Drag the address to the desktop.
}

This is all you need when the file stays on your Mac. There are two other ways:

- **Chrome:** Open the “More” menu, and choose “Cast, save, and share › Create shortcut…”. <source:https://support.google.com/chrome/answer/15085120> Chrome puts a `.crwebloc` file with the icon of the website on the desktop. It opens the website in Chrome, also when Chrome is not your default browser.
- **An app in place of a file:** In Safari, choose “File › Add to Dock”. The website gets its own window and an icon in the Dock. <source:https://support.apple.com/104996>
