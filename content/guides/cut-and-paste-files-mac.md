---
title: 'How to Cut and Paste Files on Mac'
description: 'Command+X does not cut files in Finder. Copy with Command+C and move with Option+Command+V, or use the Command X app to cut and paste.'
publicationDate: 2026-10-29
topic: 'finder-and-desktop'
isForWindowsUsers: true
apps: [
	'command-x'
]
screenshot: {
	number: 1
	description: 'Files selected in Finder, with the steps to cut and paste them'
}
---

@QuickAnswer {
	Finder has no Cut command for files. Select the files, press ++Command+C++, open the folder to move them to, and press ++Option+Command+V++. To cut and paste with ++Command+X++ and ++Command+V++, like on Windows, use [Command X](/command-x).
}

## With Command X

@Steps {
1. Open [Command X](/command-x), and give it the access that it asks for in [“System & App Protection Override”](/apps/faq#device-control-access). It needs this access to change what the keys do in Finder.
1. Select the files or folders in Finder, and press ++Command+X++.
1. Open the folder to move them to, and press ++Command+V++. The files move.
}

Command X makes Finder copy when you press ++Command+X++ and move when you press ++Command+V++, so Finder itself moves the files. Nothing happens to the files until you paste.

- Open the folder before you paste. Like with copy and paste, a selected folder does not get the files.
- Only the keys work, not the “Paste” command in the menu.
- Command X cannot cut text when you rename a file or type in the search field of Finder. [Supercharge](/supercharge) has the same feature without this limitation.

## Without an app

Finder can move files with a copy and a “Move Item Here”:

@Steps {
1. Select the files or folders in Finder, and press ++Command+C++.
1. Open the folder to move them to.
1. Press ++Option+Command+V++. Or open the Edit menu, hold ++Option++, and choose “Move Item Here”, which replaces “Paste Item”. <source:https://support.apple.com/102650>
}

You can also drag the files to the other folder. On the same disk, Finder moves them. To another disk, Finder copies them, so [hold ++Command++ while you drag](guide:move-files-instead-of-copying-mac#without-an-app) to move them. To move files from the right-click menu, [add your folders to it](guide:move-to-folder-right-click-mac).

The built-in way works well when you remember ++Option+Command+V++. Command X is for when your fingers expect ++Command+X++, like when you also use Windows or Linux.
