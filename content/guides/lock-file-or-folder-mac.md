---
title: 'How to Lock a File or Folder on Mac'
description: 'Turn on “Locked” in the Get Info window, or lock many files from the right-click menu with Supercharge, so nobody changes or deletes them by accident.'
publicationDate: 2026-12-10
topic: 'finder-and-desktop'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	Select the file in Finder, press ++Command+I++, and turn on “Locked” in “General”. [Supercharge](/supercharge) adds “Lock” to the right-click menu in Finder, also for many files at once. A lock stops changes by accident. It is not a password: anyone who uses your Mac account can still open the file, and unlock it.
}

## With Supercharge

@Steps {
1. Open the settings of [Supercharge](/supercharge), click “Tweaks”, and click “Configure…” next to “Context menu items”.
1. In the “Main Menu” tab, turn on “Lock / Unlock”.
1. Select the files or folders in Finder, right-click, and choose “Lock”.
1. To unlock them, right-click again, and choose “Unlock”.
}

The right-click items cannot show in synced folders, like iCloud Drive and Dropbox. There, choose “Services › Lock”.

## Without an app

@Steps {
1. Select the file in Finder, and press ++Command+I++, or choose “File › Get Info”.
1. In “General”, turn on “Locked”. Turn it off to unlock the file. <source:https://support.apple.com/guide/mac-help/mchlp1342/mac>
}

You cannot edit or rename a locked file. You can still move it to the Trash, after a warning.

A locked folder cannot be renamed, and you cannot add or remove items in it. Some apps can still change the files in it. To protect those too, lock the files.

## Protect a folder with a password

To keep other people out, put the folder in an encrypted disk image:

@Steps {
1. Open Disk Utility, and choose “File › New Image › Image from Folder…”.
1. Select the folder, and click “Open”. Choose an encryption in “Encryption”, enter a password, and save the disk image. <source:https://support.apple.com/guide/disk-utility/dskutl11888/mac>
1. Check that the disk image opens with the password. Then delete the original folder.
}

You cannot open the disk image if you forget the password. For a folder that still grows, choose “Blank Image…” in step 1, set “Image Format” to “Sparse Bundle Image (UDSB)”, and copy your files to it.
