---
title: 'How to Remove Empty Lines from Text on Mac'
description: 'Remove all the blank lines of a text, also the ones with only spaces, or keep one between the paragraphs, with the free Actions app or in Terminal.'
publicationDate: 2026-12-14
updateDate: 2026-12-20
topic: 'text-and-images'
apps: [
	'actions'
]
---

@QuickAnswer {
	Make a shortcut with “Get Clipboard”, the “Remove Empty Lines” action of the free [Actions](/actions) app, and “Copy to Clipboard”. Copy the text, run the shortcut, and paste. [Without an app](#without-an-app), run `pbpaste | grep -v '^[[:space:]]*$' | pbcopy` in Terminal.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the “Get Clipboard” action.
1. Add the [“Remove Empty Lines”](/actions#:~:text=Remove%20Empty%20Lines) action below it.
1. Add the “Copy to Clipboard” action below that.
1. Copy the text, run the shortcut, and paste.
}

A line from a web page or an email can look empty but have spaces or tabs in it. The action removes these lines too. It does not change the other lines, so the spaces at the start of a line stay. To also remove the lines that are there more than one time, add the “Remove Duplicate Lines” action. <guide:remove-duplicate-lines-mac>

The shortcut works on iPhone and iPad too.

## Without an app

Copy the text, and run this command in Terminal. It also removes the lines that have only spaces or tabs, which the shorter `grep .` keeps:

```console
pbpaste | grep -v '^[[:space:]]*$' | pbcopy
```

This puts the paragraphs of a text directly below each other. To keep one empty line between them, and remove only the extra ones, use this command. It also removes the spaces at the end of each line:

```console
pbpaste | sed 's/[[:space:]]*$//' | cat -s | pbcopy
```
