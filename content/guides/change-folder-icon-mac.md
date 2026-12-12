---
title: 'How to Change a Folder Icon on Mac'
description: 'Use your own image as the icon of a folder or a file: paste it in the Info window of Finder, or set it for many folders at once with the free Actions app.'
publicationDate: 2026-12-20
topic: 'finder-and-desktop'
apps: [
	'actions'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), open an image in Preview and copy it, select the folder in Finder, press ++Command+I++, click the small icon at the top of the Info window, and press ++Command+V++. To give many folders or files the same icon, use the “Set File Icon” action of the free [Actions](/actions) app in the Shortcuts app.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the [“Set File Icon”](/actions#:~:text=File%20Icon) action.
1. Click “Icon”, and choose the image. A square PNG with a transparent background looks best.
1. Click “Files”, and choose all the folders and files that get the icon.
1. Expand the action, and turn on “Modify Original”. Without it, only the copies in the shortcut get the icon.
1. Run the shortcut.
}

“Modify Original” works only for files that you choose in the action itself, not for files from another action. The folders must be on the disk of the Mac, not only in the cloud.

To get the standard icons back, clear “Icon”, and run the shortcut again.

## Without an app

@Steps {
1. Open the image in Preview, and choose “Edit › Select All”, and then “Edit › Copy”.
1. Select the folder in Finder, and choose “File › Get Info” (++Command+I++).
1. Click the small icon at the top of the window, so it has a border. The large icon below “Preview” does not take an image.
1. Choose “Edit › Paste”. To remove the image later, click the icon again, and choose “Edit › Cut”. <source:https://support.apple.com/guide/mac-help/mchlp2313/mac>
}

This is the fastest way for one folder. For only another color, a symbol, or an emoji, you need no image at all: use “Customize Folder…” on macOS 26 or later. <guide:change-folder-color-mac>
