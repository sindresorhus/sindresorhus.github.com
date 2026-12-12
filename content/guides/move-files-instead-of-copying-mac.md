---
title: 'How to Move Files Instead of Copying Them on Mac'
description: 'Finder copies files that you drag to another disk. Hold Command to move them, press Option+Command+V, or use Supercharge.'
publicationDate: 2026-12-20
topic: 'finder-and-desktop'
isForWindowsUsers: true
apps: [
	'supercharge'
]
---

@QuickAnswer {
	Finder moves files on the same disk, but copies them when you drag them to another disk. [Without an app](#without-an-app), hold ++Command++ while you drag to move them. [Supercharge](/supercharge) has a “Move to…” shortcut that moves the files, also to another disk.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, and click “Tweaks”.
1. In the “Finder” section, choose a shortcut for “Move to…”, like ++Shift+Command+M++.
1. Select the files in Finder, and press the shortcut.
1. Choose the folder in the dialog, also on another disk.
}

You do not need two windows or a long drag. To another disk, Supercharge copies the files, and then moves the originals to the Trash, so the space is free only after you empty it. “Copy to…” in the same section keeps the original files in their place. To have your own folders in a menu, see [how to move files from the right-click menu](guide:move-to-folder-right-click-mac).

## Without an app

What a drag does depends on the disk and on the key that you hold:

| You drag | Finder |
| --- | --- |
| To a folder on the same disk | Moves the files |
| To another disk | Copies the files |
| To another disk with ++Command++ | Moves the files |
| To any folder with ++Option++ | Copies the files |
| To any folder with ++Option+Command++ | Makes an alias |

Press the key before you let go of the files. <source:https://support.apple.com/102650> A green badge with a plus on the pointer means that Finder will copy.

With the keyboard, press ++Command+C++, open the other folder, and press ++Option+Command+V++. This moves the files on any disk. To use ++Command+X++ like on Windows, see [how to cut and paste files](guide:cut-and-paste-files-mac).

If the files still do not move to an external drive, look at its format: a Mac can only read an NTFS drive, not write to it. <source:https://support.apple.com/guide/mac-help/mchlp1770/mac>

The keys are enough for most people. Supercharge is for those who forget which key to hold.
