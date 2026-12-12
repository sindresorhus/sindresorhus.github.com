---
title: 'How to Change the Default Screenshot Name on Mac'
description: 'Give new screenshots a name that says what is in them with Supercharge, or replace the word “Screenshot” with your own text with one Terminal command.'
publicationDate: 2026-12-20
topic: 'text-and-images'
command: 'defaults write com.apple.screencapture name "Shot"'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	[Supercharge](/supercharge) can name each new screenshot after what is in it, like “Kyoto hotel reservation”. [Without an app](#without-an-app), one Terminal command replaces the word “Screenshot” with your own text, but the date and time stay in the name.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, and click “Tweaks”.
1. In the “Experimental” section, turn on “Name screenshots with AI”. It needs Apple Intelligence.
1. Choose a “Style”: “Kyoto hotel reservation”, “Kyoto Hotel Reservation”, or “kyoto-hotel-reservation”.
1. To keep the date, set “Date in name” to “Start” or “End”.
}

Take a screenshot. A few seconds after macOS saves it, it gets its new name. The AI runs on your Mac, so the screenshot does not leave it.

@Tips {
- Supercharge also adds a description, so Spotlight finds the screenshot by what is in it. <guide:find-screenshots-mac>
- For a screenshot that you already have, right-click it, and use “Rename with AI” from the [context menu items of Supercharge](/supercharge#finder-context-menu).
}

## Without an app

Run this command in the Terminal app, with your own text:

```console
defaults write com.apple.screencapture name "Shot"
```

The next screenshot is then “Shot”, the date, and the time. If it still has the old name, log out and log in again. To go back to “Screenshot”, run:

```console
defaults delete com.apple.screencapture name
```

To rename the screenshots that you already have, select them in Finder, ++Control++-click one, and choose “Rename…”. “Replace Text” changes “Screenshot” to another word in all of them at once.

The command is enough when you want a shorter name or a project name. It cannot tell one screenshot from another: only the date and time do. To change the file type or the folder, see [the screenshot format](guide:change-screenshot-format-mac) and [the screenshot location](guide:change-screenshot-location-mac).
