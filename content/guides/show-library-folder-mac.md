---
title: 'How to Show the Library Folder on Mac'
description: 'Open the hidden Library folder of your Mac account from the Go menu, show it for good with one checkbox, or keep it in the menu bar with Folder Peek.'
publicationDate: 2026-12-20
topic: 'finder-and-desktop'
apps: [
	'folder-peek'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), hold ++Option++ while the “Go” menu of Finder is open, and choose “Library”. To show it for good, open your home folder, press ++Command+J++, and turn on “Show Library Folder”. To always have the folder one click away, add it to the menu bar with [Folder Peek](/folder-peek).
}

## With Folder Peek

@Steps {
1. Open [Folder Peek](/folder-peek), click its icon in the menu bar, and choose “Add Folder…”.
1. Press ++Shift+Command+G++, type `~/Library`, and press ++Return++.
1. Click “Add”. The Library folder is now in the menu bar.
1. Click it to open its files and subfolders, like “Application Support” and “Preferences”.
}

The folder stays hidden in Finder, so you do not change or delete a file there by accident. If you only need one part of it, like `~/Library/Application Support`, add that folder instead, as its menu is shorter.

## Without an app

**Open it once:** Click the desktop, open the “Go” menu, hold ++Option++, and choose “Library”. <source:https://support.apple.com/guide/mac-help/mchlp1236/mac> Or press ++Shift+Command+G++, type `~/Library`, and press ++Return++.

**Show it for good**

@Steps {
1. In Finder, choose “Go › Home”.
1. Choose “View › Show View Options”, or press ++Command+J++.
1. Turn on “Show Library Folder”.
}

The checkbox is there only when the window shows your home folder. If you do not see it, click the window of the home folder, and change it to the icon or list view.

A Mac has more than one Library folder. The hidden one, `~/Library`, has the settings and data of your apps for your account only. The one at the top of the disk, `/Library`, is for all the accounts, and is not hidden. When instructions say “Library”, look for the `~`.

For all the other hidden files, see [how to show hidden files](guide:show-hidden-files-mac).
