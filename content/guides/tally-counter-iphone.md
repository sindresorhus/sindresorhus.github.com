---
title: 'How to Make a Tally Counter on iPhone'
description: 'Make a tally counter shortcut on iPhone that adds 1 with each tap and remembers the count, with the Counter action of the free Actions app.'
publicationDate: 2026-11-13
updateDate: 2026-12-20
topic: 'iphone'
apps: [
	'actions'
]
---

@QuickAnswer {
	Make a shortcut with the “Counter” action of the free [Actions](/actions) app, which adds 1 and remembers the count, and put the shortcut on the Home Screen, so each tap counts one more. [Without an app](#without-an-app), on iOS 27 or later, the “Get Stored Content”, “Calculate”, and “Store Content” actions of Shortcuts can do the same together.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the [“Counter”](/actions#:~:text=Counter) action. Keep “Increment”, and type a name for the counter, like `coffee`. With no number, it adds 1.
1. Add the “Show Notification” action, and put the result of the counter in its text.
1. Tap the Details button, tap “Add to Home Screen”, and tap “Add”.
1. Tap the icon to count. The notification shows the new count.
}

To count down, make a second shortcut with “Decrement”. The count never goes below 0. To start again, use “Set” with 0, and to only see the count, use “Get”. Use another name for each thing that you count.

The counters are only on this device. They do not sync to your other devices with iCloud.

## Without an app

On iOS 27 or later, a shortcut can store a number and read it the next time that it runs: <source:https://support.apple.com/149045>

@Steps {
1. Make a new shortcut with the “Number” action, set to 0, and the “Store Content” action, with a name like `count`. Run it once, and remove the two actions.
1. In the same shortcut, add “Get Stored Content” with the name `count`.
1. Add “Calculate”, and add 1 to the stored content.
1. Add “Store Content” with the result and the name `count`, which replaces the old count.
1. Add “Show Notification” with the result.
}

The “Counter” action does all of this in one action, and also works on iOS 26.

To count with no shortcut, type a mark for each count in a note in the Notes app. This is fine for a few counts.
