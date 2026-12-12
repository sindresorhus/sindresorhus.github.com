---
title: 'How to Use Global Variables in Shortcuts on iPhone and Mac'
description: 'Save a value that all your shortcuts can read, with the Store Content action and its Global Value option on iOS 27 and macOS 27, or with the free Actions app.'
publicationDate: 2026-11-11
updateDate: 2026-12-20
topic: 'shortcuts'
apps: [
	'actions'
]
---

@QuickAnswer {
	A normal variable in Shortcuts is gone when the shortcut ends. The “Global Variable” actions of the free [Actions](/actions) app save a text, a number, or a true or false value under a name, and any shortcut on your devices can read it later. [Without an app](#without-an-app), on iOS 27 and macOS 27 or later, use the “Store Content” action with “Global Value” turned on, and read the value with “Get Stored Content”.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In a shortcut, add the [“Global Variable: Set Text”](/actions#:~:text=Global%20Variable) action.
1. In the action, type a name for the variable, like `lastRun`, and the text to save, or choose a variable of the shortcut.
1. In the shortcut that needs the value, add the “Global Variable: Get Text” action, and type the same name.
}

There are also actions for numbers (“Global Variable: Set Number” and “Global Variable: Get Number”) and for true or false values (“Global Variable: Set Boolean” and “Global Variable: Get Boolean”). “Global Variable: Delete” removes a variable, and “Global Variable: Get All” gives all of them.

@Tips {
- Use a number as a counter, like how many times a shortcut ran today.
- Use a true or false value as a switch that one shortcut sets and an automation reads, like “at home”.
- To save several values under one name, save a dictionary as text, and give the result of “Global Variable: Get Text” to the “Get Dictionary from Input” action.
}

The variables sync with iCloud between your devices. They are for small values: at most 1000 variables and 1 MB in total. For large data, save a file.

## Without an app

On iOS 27, iPadOS 27, and macOS 27 or later, the Shortcuts app can store a value itself: <source:https://support.apple.com/149045>

@Steps {
1. To save the value, add the “Store Content” action, choose what to store, and type a name, like `lastRun`.
1. Turn on “Global Value”. When it is off, only this shortcut can read the value.
1. In the shortcut that needs the value, add the “Get Stored Content” action, and type the same name. If this action also shows “Global Value”, turn it on.
}

To remove the value, use “Delete Stored Content”. These actions can also store files, which the actions of Actions cannot. Actions also works on iOS 26 and macOS 26, has an action for each type of value, and “Global Variable: Get All” gives all the values at once.
