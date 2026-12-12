---
title: 'How to Turn Off the Display with a Keyboard Shortcut on Mac'
description: 'Turn off the screen of your Mac, but keep it awake, with Sleep Displays in Supercharge, a hot corner, or Control+Shift+Power on some keyboards.'
publicationDate: 2026-11-10
updateDate: 2026-12-20
topic: 'keyboard-and-trackpad'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	To turn off the display of a Mac but keep the Mac awake, set a keyboard shortcut for “Sleep displays” in [Supercharge](/supercharge). [Without an app](#without-an-app), press ++Control+Shift++ and the power button on a built-in keyboard without Touch ID. On other keyboards, use a hot corner, or a shortcut with the “Put Display to Sleep” action of the Shortcuts app.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge). Its icon is in the menu bar.
1. Click the icon, and choose “Sleep Displays”. The displays turn off. Move the mouse or press a key to turn them on.
1. For a keyboard shortcut, open the Supercharge settings, click “Shortcuts”, and set a shortcut for “Sleep displays”.
}

## Without an app

- **Keyboard:** On a built-in keyboard without Touch ID, press ++Control+Shift++ and the power button.
- **Your own keyboard shortcut:** In the Shortcuts app, make a new shortcut with the “Put Display to Sleep” action. Click the details button in the sidebar, click “Add Keyboard Shortcut”, and press the keys.
- **Hot corner:** In “[System Settings › Desktop & Dock](x-apple.systempreferences:com.apple.Desktop-Settings.extension)”, click “Hot Corners…”, and choose “Put Display to Sleep” for a corner. Then move the pointer into that corner.
- **Terminal:** Run this command:

	```console
	pmset displaysleepnow
	```

[Apple’s keyboard shortcuts.](https://support.apple.com/102650) The Shortcuts app or the hot corner is enough for most people. Supercharge also has “Sleep Displays” in its menu.
