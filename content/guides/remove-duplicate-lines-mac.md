---
title: 'How to Remove Duplicate Lines from Text on Mac'
description: 'Remove the repeated lines of a text, like a list of email addresses, with a shortcut and the free Actions app, or with one command in Terminal.'
publicationDate: 2026-12-14
updateDate: 2026-12-20
topic: 'text-and-images'
apps: [
	'actions'
]
---

@QuickAnswer {
	Make a shortcut with “Get Clipboard”, the “Remove Duplicate Lines” action of the free [Actions](/actions) app, and “Copy to Clipboard”. Copy the text, run the shortcut, and paste. [Without an app](#without-an-app), run `pbpaste | awk '!NF || !seen[$0]++' | pbcopy` in Terminal.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the “Get Clipboard” action.
1. Add the [“Remove Duplicate Lines”](/actions#:~:text=Remove%20Duplicate%20Lines) action below it.
1. Add the “Copy to Clipboard” action below that.
1. Copy the text, run the shortcut, and paste. The first of the equal lines stays, so the order does not change.
}

To treat “Apple” and “apple” as the same line, click the arrow in the action, and turn on “Case Insensitive”. A space at the end of a line also makes it different. Empty lines stay. To also remove them, add the “Remove Empty Lines” action. <guide:remove-empty-lines-mac>

The shortcut works on iPhone and iPad too. On macOS 27, you can use “Get Selected Text” in place of “Get Clipboard”, so you do not need to copy the text first. <guide:selected-text-shortcut-mac>

## Without an app

Copy the text, and run this command in Terminal. It keeps the order of the lines:

```console
pbpaste | awk '!NF || !seen[$0]++' | pbcopy
```

The `uniq` command alone is not enough, as it only removes equal lines that are directly below each other. For other results, change the command:

- **Ignore the case:** `pbpaste | awk '!NF || !seen[tolower($0)]++' | pbcopy`
- **Sort the lines too:** Use `sort -u` in the place of the `awk` command.
- **See only the lines that repeat:** `pbpaste | sort | uniq -d`
