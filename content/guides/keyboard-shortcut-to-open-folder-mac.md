---
title: 'How to Open a Folder with a Keyboard Shortcut on Mac'
description: 'Finder has shortcuts for a few folders, like Downloads. Set your own for any folder with Folder Peek, or with a script in the Shortcuts app.'
publicationDate: 2026-12-20
topic: 'keyboard-and-trackpad'
apps: [
	'folder-peek'
]
---

@QuickAnswer {
	In [Folder Peek](/folder-peek), set a shortcut for a folder to open a menu with its files from any app. [Without an app](#without-an-app), Finder has shortcuts for a few folders, like ++Option+Command+L++ for Downloads, and the Shortcuts app can open any other folder.
}

## With Folder Peek

@Steps {
1. Open [Folder Peek](/folder-peek), click its icon in the menu bar, and choose “Add Folder…”.
1. Choose the folder, and click “Add”.
1. Click the folder in the menu bar, open the submenu of the first item (the name of the folder), and choose “Configure Folder…”.
1. In the “Keyboard Shortcuts” section, set a shortcut for “Toggle menu”, like ++Control+Option+P++.
1. Press the shortcut in any app. The files of the folder show in a menu, and the same shortcut closes it.
}

Each folder can have its own shortcut. To open the menu at the pointer and not at the top of the screen, set “Open menu via keyboard shortcut” to “at cursor position” in the settings of Folder Peek.

## Without an app

These shortcuts work when Finder is the active app: <source:https://support.apple.com/102650>

| Folder | Shortcut |
| --- | --- |
| Downloads | ++Option+Command+L++ |
| Documents | ++Shift+Command+O++ |
| Desktop | ++Shift+Command+D++ |
| Home folder | ++Shift+Command+H++ |
| iCloud Drive | ++Shift+Command+I++ |
| Utilities | ++Shift+Command+U++ |
| Any folder, by its path | ++Shift+Command+G++ |

To open your own folder from any app, use the Shortcuts app:

@Steps {
1. In the Shortcuts app, click the add button to make a new shortcut.
1. Add the “Run Shell Script” action, and type `open ~/Projects`, with the path of your folder. If the path has spaces, use quotes and the full path, like `open "/Users/you/My Projects"`.
1. Choose “Shortcuts › Settings”, click “Advanced”, and turn on “Allow Running Scripts”.
1. Click the details button in the sidebar, click “Add Keyboard Shortcut”, and press the keys. <source:https://support.apple.com/guide/shortcuts-mac/apd163eb9f95/mac>
}

The shortcut opens a Finder window, and works well for one or two folders. Folder Peek shows the files without a window. To do the same for apps, see [how to open an app with a keyboard shortcut](guide:keyboard-shortcut-to-open-app-mac).
