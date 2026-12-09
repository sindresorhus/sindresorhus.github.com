---
title: 'How to Make Your iPhone Vibrate in Shortcuts'
description: 'Add the “Vibrate Device” action to a shortcut, or choose one of nine kinds of vibration, like success or error, with the free Actions app.'
publicationDate: 2026-12-10
topic: 'shortcuts'
apps: [
	'actions'
]
---

@QuickAnswer {
	Add the “Vibrate Device” action to your shortcut. For another kind of vibration, like a soft tap or the one for an error, use “Generate Haptic Feedback” of the free [Actions](/actions) app.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In your shortcut, add the [“Generate Haptic Feedback”](/actions#:~:text=Generate%20Haptic%20Feedback) action of Actions where you want the vibration.
1. Tap the type, and choose one, like “success”, “warning”, “error”, “soft”, or “heavy”.
1. Run the shortcut.
}

The Actions app opens for a moment, as iOS needs an open app for these vibrations, and then the Shortcuts app opens again. So use it in a shortcut that you start yourself, not in an automation that runs in the background.

@Tips {
- Use “success” at the end of a long shortcut and “error” when something fails, so you feel the result without looking.
}

## Without an app

@Steps {
1. In your shortcut, tap the search field, and find “Vibrate Device”.
1. Add it where you want the vibration.
1. For a longer vibration, put it in a “Repeat” action.
}

It does not open another app, so it is the best choice for most shortcuts. Neither action works on iPad.
