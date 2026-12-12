---
title: 'How to Shut Down Your Mac from iPhone'
description: 'Shut down, restart, or sleep your Mac with a shortcut on your iPhone: from anywhere with Hyperduck, or on the same network with SSH.'
publicationDate: 2026-11-11
updateDate: 2026-12-20
topic: 'iphone'
apps: [
	'hyperduck'
]
---

@QuickAnswer {
	With [Hyperduck](/hyperduck) on your iPhone and your Mac, a shortcut on the iPhone runs a shortcut on the Mac that has the “Shut Down” action. It works from anywhere, as it uses iCloud. [Without an app](#without-an-app), the “Run Script Over SSH” action of Shortcuts on the iPhone can run a shutdown command on the Mac, when the two are on the same network.
}

## With Hyperduck

@Steps {
1. Install [Hyperduck](/hyperduck) on your iPhone and on your Mac. Both must use the same Apple Account. Open it on the Mac, and keep it running.
1. On the Mac, open the Shortcuts app, and make a shortcut with the “Shut Down” action. Name it “Shut Down Mac”.
1. On the iPhone, open the Shortcuts app, make a new shortcut, and add the “Run Shortcut on Mac” action of Hyperduck.
1. In the shortcut field of the action, type the name of the Mac shortcut: “Shut Down Mac”.
1. Run the iPhone shortcut. The Mac shuts down.
}

@Tips {
- Add the iPhone shortcut to the Home Screen, or say its name to Siri.
- By default, the Shortcuts app comes to the front on the Mac when the shortcut runs. To prevent this, turn on “Open Shortcuts URLs in the background” in the settings of Hyperduck on the Mac.
- The same way works for any Mac shortcut, like one that puts the Mac to sleep, restarts it, or plays music.
}

The Mac must be awake and online to get the command. Hyperduck cannot turn the Mac on again. Apps with unsaved changes can stop the shutdown, like when you shut down at the Mac.

## Without an app

iPhone has no button for this, but there are other ways:

- **Sleep by itself:** In “[System Settings › Lock Screen](x-apple.systempreferences:com.apple.Lock-Screen-Settings.extension)” on the Mac, set the time before the display turns off. The Mac then sleeps when nothing keeps it awake, and a Mac that sleeps uses very little power.
- **SSH:** If you know the Terminal, turn on “Remote Login” in “[System Settings › General › Sharing](x-apple.systempreferences:com.apple.Sharing-Settings.extension)” on the Mac, and use the “Run Script Over SSH” action of Shortcuts on the iPhone to run a shutdown command. It works only when the iPhone can reach the Mac, like on the same network.
- **Shut down at a time:** On the Mac, run this command in the Terminal app, with the date as month, day, and year. The Mac shuts down at that time:

	```console
	sudo pmset schedule shutdown "12/31/26 23:00:00"
	```

Hyperduck is the easy way to shut the Mac down now, from where you are, without a setup of the network.
