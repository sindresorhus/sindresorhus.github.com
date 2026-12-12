---
title: 'How to Start the Screen Saver with a Keyboard Shortcut on Mac'
description: 'macOS has no keyboard shortcut for the screen saver by default. Set one in Supercharge or in the Shortcuts app, or start the screen saver with a hot corner.'
publicationDate: 2026-11-10
updateDate: 2026-12-20
topic: 'keyboard-and-trackpad'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	macOS has no keyboard shortcut to start the screen saver by default. In the “Shortcuts” settings of [Supercharge](/supercharge), set one for “Start screen saver”. [Without an app](#without-an-app), make a shortcut with the “Start Screen Saver” action in the Shortcuts app and give it a keyboard shortcut, or use a hot corner.
}

## With Supercharge

@Steps {
1. Open the settings of [Supercharge](/supercharge), and click “Shortcuts”.
1. Click the field next to “Start screen saver”, and press the keyboard shortcut that you want.
1. Press the shortcut. The screen saver of macOS starts.
}

Supercharge starts the screen saver that you chose in System Settings.

## Without an app

- **Keyboard:** In the Shortcuts app, make a new shortcut with the “Start Screen Saver” action. Click the details button in the sidebar, click “Add Keyboard Shortcut”, and press the keys.
- **Hot corner:** In “[System Settings › Desktop & Dock](x-apple.systempreferences:com.apple.Desktop-Settings.extension)”, click “Hot Corners…”, and choose “Start Screen Saver” for a corner. Then move the pointer into that corner.
- **Terminal:** Run this command:

	```console
	open -a ScreenSaverEngine
	```

The Shortcuts app is enough for this one keyboard shortcut. Supercharge is simpler when you already use it, as you only press the keys in its settings.
