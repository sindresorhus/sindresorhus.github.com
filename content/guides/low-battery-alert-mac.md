---
title: 'How to Get a Low Battery Alert at the Percentage You Choose on MacBook'
description: 'Get a notification when the battery of your MacBook is at the percentages that you choose, like 20%, with Battery Indicator, or with a Shortcuts automation.'
publicationDate: 2026-11-11
updateDate: 2026-12-20
topic: 'menu-bar'
apps: [
	'battery-indicator'
]
---

@QuickAnswer {
	In the settings of [Battery Indicator](/battery-indicator), click “Choose…” next to “Notify at percentages”, and select the percentages, like 20%. You then get a notification with a sound at each one. [Without an app](#without-an-app), make a Shortcuts automation with the “Battery Level” trigger on macOS 26 or later.
}

## With Battery Indicator

@Steps {
1. Open the settings of [Battery Indicator](/battery-indicator), and click “General”.
1. Next to “Notify at percentages”, click “Choose…”.
1. In the “On battery” column, select the percentages for the alert, like 20% and 10%.
}

The notification has the percentage as its title, like “20%”, and plays a sound. This is good when your battery is bad and you need an earlier warning than the one of macOS.

@Tips {
- The “Charging” column is for the other direction, like 80%, to disconnect the charger before the battery is full.
- “Notify when fully charged” tells you when the battery is full. <guide:battery-fully-charged-notification-mac>
- The percentages are 1% to 10%, 12%, 15%, 20%, 25%, 30%, 35%, 40%, 50%, 60%, 70%, 75%, 77%, 80%, 90%, 95%, and 97%.
- If you get no notification, click “Notification Settings” below the settings, and allow notifications for Battery Indicator.
}

## Without an app

When the battery is almost empty, macOS shows a “Low Battery” notification: “Your Mac will sleep soon unless plugged into a power outlet.” For an alert at your own percentage, make an automation in the Shortcuts app on macOS 26 or later: <source:https://support.apple.com/125148>

@Steps {
1. In the Shortcuts app, make a new shortcut, and add the “Show Notification” action with a text, like “Connect the charger”.
1. Click “Edit”, then “Automation”, and choose the “Battery Level” trigger. <source:https://support.apple.com/guide/shortcuts-mac/add-automations-apdfbdbd7123/mac>
1. Choose “Falls Below” and a level, like 20%.
}

On macOS 26, an automation is not a part of a shortcut: make the automation first, and then add the action to it.

If Shortcuts asks before it runs the automation, turn on “Allow Running When Locked” in the “Privacy” settings of the shortcut.

This is free, and it is enough for one level. You need one automation for each level, while Battery Indicator has all the levels in one setting.

macOS shows the battery level and battery alerts at the top of “[System Settings › Battery](x-apple.systempreferences:com.apple.Battery-Settings.extension)”, and the same settings have “Low Power Mode”, which makes the battery last longer. <source:https://support.apple.com/guide/mac-help/mchlfc3b7879/mac>

To see the level all the time, [show the battery percentage in the menu bar](guide:show-battery-time-remaining-mac).
