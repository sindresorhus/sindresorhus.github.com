---
title: 'How to Print Multiple Files at Once on Mac'
description: 'Select the files in Finder and press Command+P, or print them from the right-click menu with Supercharge.'
publicationDate: 2026-12-10
topic: 'finder-and-desktop'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	Select the files in Finder, and press ++Command+P++, or choose “File › Print”. [Supercharge](/supercharge) adds “Print” to the right-click menu. Both send the files to your default printer.
}

## With Supercharge

@Steps {
1. Open the settings of [Supercharge](/supercharge), click “Tweaks”, and click “Configure…” next to “Context menu items”.
1. In the “Main Menu” tab, turn on “Print”.
1. Select the files in Finder, right-click them, and choose “Print”.
}

The files go to the default printer, without a dialog. Each file is printed by the app that opens it, like Preview for PDFs, so some types of files may not print correctly. “Print” does not show for folders, ZIP files, audio, and videos. The right-click items cannot show in synced folders, like iCloud Drive and Dropbox.

## Without an app

- **Finder:** Select the files, and press ++Command+P++.
- **Preview:** To choose the settings one time for many images, select them in Finder, open them together in Preview, and print them from there. <source:https://support.apple.com/guide/preview/prvw15175/mac>
- **Terminal:** Print all the PDFs in a folder on the default printer:

```console
lp ~/Documents/Invoices/*.pdf
```

Use Preview when you need settings like two-sided or the paper size. Supercharge works like “File › Print” in Finder, so it is only for when you prefer the right-click menu.
