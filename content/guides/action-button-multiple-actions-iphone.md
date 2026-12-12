---
title: 'How to Make the iPhone Action Button Do Multiple Things'
description: 'Give the Action button one shortcut that does different things when you hold the iPhone upright, sideways, or face down, or that shows a menu.'
publicationDate: 2026-12-20
topic: 'iphone'
apps: [
	'actions'
]
---

@QuickAnswer {
	The Action button runs one shortcut, but the shortcut can choose what to do. With the “Is Device Orientation” action of the free [Actions](/actions) app, it can open the camera when you hold the iPhone sideways, and start a note when you hold it upright. [Without an app](#without-an-app), let the shortcut show a menu, or check one direction with “Get Orientation”.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the [“Is Device Orientation”](/actions#:~:text=Is%20Device%20Orientation) action. Choose “Any Landscape”, which is both ways to hold the iPhone sideways.
1. Add an “If” action that checks the result. Put the action for sideways in it, like “Open Camera”, and the action for upright below “Otherwise”.
1. Open “Settings › Action Button”, swipe to “Shortcut”, tap the button below it, and choose your shortcut.
1. Hold the iPhone sideways, and press and hold the Action button.
}

The action reads the motion sensor, not the direction of the screen, so it also works when the orientation lock is on.

@Tips {
- “Face Down” is good for something that you do when the iPhone lies on a table, like a timer or a Focus.
- For three or more directions, add one “Is Device Orientation” and one “If” for each. Put “Stop This Shortcut” at the end of each “If”, so only one of them runs.
}

## Without an app

A menu needs one more tap, but it has space for many actions, and you see what each one does:

@Steps {
1. In the Shortcuts app, make a new shortcut, and add the “Choose from Menu” action.
1. Type a name for each item, like “Camera” and “New Note”, and put actions below each one.
1. Open “Settings › Action Button”, swipe to “Shortcut”, tap the button below it, and choose the shortcut. <source:https://support.apple.com/guide/iphone/iphe89d61d66/ios>
}

Shortcuts also has its own “Get Orientation” action, which gives a direction like “Landscape Left”. It is enough when you check one direction at a time. Both actions know if the iPhone lies face up or face down, but only the one of Actions has one choice for both landscape directions, so you need one “If” and not two.

Models without an Action button have a Ring/Silent switch in its place. On all models, you can [run a shortcut from the Lock Screen](guide:run-shortcut-from-iphone-lock-screen).
