---
title: 'How to Make a Link to a File or Folder on Mac'
description: 'Copy a file:// link to a file or folder on your Mac with Supercharge, and paste it in a note or a document, or make the link yourself from the path.'
publicationDate: 2026-12-20
topic: 'finder-and-desktop'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	Right-click the file or folder in Finder, and choose “Copy File URL” from [Supercharge](/supercharge) to get a link, like `file:///Users/you/Report.pdf`. [Without an app](#without-an-app), copy the path in Finder, put `file://` before it, and write `%20` for each space.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, click “Tweaks”, and click “Configure…” next to “Context menu items”.
1. In the “Main Menu” tab, turn on “Copy File URL”. For an app like Obsidian, turn on “Copy Markdown Link” too.
1. In Finder, right-click the file or folder, and choose the item.
1. Paste the link in your document.
}

“Copy Markdown Link” gives the name and the link together, like `[Report.pdf](file:///Users/you/Report.pdf)`. With many files selected, each link is on a line of its own.

The right-click items cannot show in synced folders, like iCloud Drive and Dropbox. There, use the same items in “Services”.

## Without an app

@Steps {
1. Select the file or folder in Finder, and press ++Option+Command+C++ to copy its path.
1. Paste the path in your document, and write `file://` before it. The path starts with a slash, so the link has three.
1. First, replace each `%` in the path with `%25`. Then replace each space with `%20`, each `#` with `%23`, and each `?` with `%3F`.
}

So `/Users/you/My File #1.pdf` becomes:

```
file:///Users/you/My%20File%20%231.pdf
```

In a rich text document of TextEdit, select a word, press ++Command+K++, and paste the link, so the reader sees the word and not the path.

Know the limits of these links, however you make them:

- They work only on your Mac. For another person, share the file with iCloud Drive or a similar service.
- They break when you move or rename the file. An alias does not: to make one, select the file, and choose “File › Make Alias”. <source:https://support.apple.com/guide/mac-help/mchlp1046/mac>
- Browsers do not open them from a web page, so they do not work in most web apps.

To only copy the path, see [how to copy a file path](guide:copy-file-path-mac).
