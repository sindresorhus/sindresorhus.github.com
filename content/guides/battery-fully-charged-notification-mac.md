---
title: 'How to Get a Notification When Your MacBook Is Charged'
description: 'Get a notification when the MacBook battery is full, or at a level like 80%, with Battery Indicator, or with a Shortcuts automation (macOS 26 or later).'
publicationDate: 2026-11-23
updateDate: 2026-12-20
topic: 'mac'
apps: [
	'battery-indicator'
]
---

@QuickAnswer {
	In the settings of [Battery Indicator](/battery-indicator), turn on “Notify when fully charged”. For a level like 80%, select it in the “Charging” column of “Notify at percentages”. [Without an app](#without-an-app), make a Shortcuts automation with the “Battery Level” trigger on macOS 26 or later.
}

## With Battery Indicator

@Steps {
1. Open the settings of [Battery Indicator](/battery-indicator), and click “General”.
1. Turn on “Notify when fully charged”. The notification is “Fully Charged”.
1. For an earlier notification, click “Choose…” next to “Notify at percentages”, and select the percentage in the “Charging” column, like 80%.
}

To keep the battery below 100%, you do not need a notification: on a Mac with Apple silicon and macOS 26.4 or later, macOS can stop the charge at a level from 80%. In “[System Settings › Battery](x-apple.systempreferences:com.apple.Battery-Settings.extension)”, click the info button next to “Charging”, and choose a “Charge Limit”. <source:https://support.apple.com/102338>

If you get no notification, click “Notification Settings” below the settings, and allow notifications for Battery Indicator.

@Tips {
- The “On battery” column of the same settings gives a warning while the battery runs down. <guide:low-battery-alert-mac>
- When the charge stops before 100%, macOS holds the charge to make the battery last longer.
}

## Without an app

On macOS 26 and later, the Shortcuts app on Mac has automations, also for the battery level. <source:https://support.apple.com/125148>

@Steps {
1. In the Shortcuts app, make a new shortcut, and add the “Show Notification” action with a text, like “Unplug the charger”.
1. Click “Edit”, then “Automation”, and choose the “Battery Level” trigger. <source:https://support.apple.com/guide/shortcuts-mac/add-automations-apdfbdbd7123/mac>
1. Choose “Rises Above” and a level, like 80%.
}

On macOS 26, an automation is not a part of a shortcut: make the automation first, and then add the action to it.

If Shortcuts asks before it runs the automation, turn on “Allow Running When Locked” in the “Privacy” settings of the shortcut.

This works well for one level, and it is free. You need one automation for each level. Battery Indicator has all the levels in one setting.
