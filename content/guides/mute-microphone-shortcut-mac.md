---
title: 'How to Mute the Microphone on Mac with a Keyboard Shortcut'
description: 'Mute and unmute the microphone in all apps with one keyboard shortcut in Supercharge. Without an app, a small script in the Shortcuts app does it too.'
publicationDate: 2026-10-31
updateDate: 2026-12-20
topic: 'keyboard-and-trackpad'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	In the settings of [Supercharge](/supercharge), set a shortcut for “Mute microphone”. Then press it in any app to mute or unmute. [Without an app](#without-an-app), you can make the shortcut yourself in the Shortcuts app, with a one-line AppleScript.
}

Shush of Mizage is a menu bar app for a mute key and push to talk. It is still on the Mac App Store for $4.99, but its last update (1.2.1) is from October 2014.

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, click “Shortcuts”, and set a shortcut for “Mute microphone”.
1. Press the shortcut to mute the microphone, and press it again to unmute it.
}

The shortcut mutes the microphone that macOS uses now, for all apps, also when a call app does not show it. You can also choose “Mute Microphone” in the Supercharge menu.

To always see if the microphone is muted, click the button next to “Mute microphone” in the “Shortcuts” settings, and choose when to show a menu bar icon. There you can also turn on a sound and an indicator on the screen when you mute or unmute.

In the “Tweaks” settings, “Mute microphone while typing” mutes the microphone while you type during a call, so others do not hear the keys.

## Without an app

macOS has no keyboard shortcut to mute the microphone. To mute it:

@Steps {
1. Open “[System Settings › Sound](x-apple.systempreferences:com.apple.Sound-Settings.extension)”.
1. Below “Output & Input”, click “Input”.
1. Drag the “Input volume” slider all the way to the left.
}

Drag it back to unmute. For a keyboard shortcut, use the Shortcuts app:

@Steps {
1. Choose “Shortcuts › Settings”, click “Advanced”, and turn on “Allow Running Scripts”.
1. Make a new shortcut with the “Run AppleScript” action, and use this line as the script. It mutes the microphone, and the next time, it sets the input volume to 75:

	```applescript
	set volume input volume (75 - 75 * ((input volume of (get volume settings) > 0) as integer))
	```

1. Click the details button in the sidebar, click “Add Keyboard Shortcut”, and press the keys.
}

Most call apps also have a mute button and their own shortcut, but it works only in that app.
