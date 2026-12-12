---
title: 'How to Use the Selected Text in a Shortcut on Mac'
description: 'Get the text that is selected in an app into a shortcut on Mac: with the Get Selected Text action of macOS 27 or of Shortcutie, or from the Services menu.'
publicationDate: 2026-11-13
updateDate: 2026-12-20
topic: 'shortcuts'
apps: [
	'shortcutie'
]
---

@QuickAnswer {
	Add a “Get Selected Text” action to your shortcut. [Without an app](#without-an-app), use the one that the Shortcuts app has on macOS 27 or later, or run the shortcut from the Services menu, which gives it the selected text as its input. [Shortcutie](/shortcutie) adds a “Get Selected Text” action that also works on macOS 26.
}

## With Shortcutie

@Steps {
1. Install [Shortcutie](/shortcutie), and open it once. It asks for “System & App Protection Override” access, which it needs to read the selected text.
1. In the Shortcuts app, click the add button to make a new shortcut, and add the “Get Selected Text” action of Shortcutie.
1. Add the actions that use the “Selected Text” variable, like “Translate Text” or “Copy to Clipboard”.
1. Click the details button in the sidebar, click “Add Keyboard Shortcut”, and press the keys.
1. Select text in an app, and press the keyboard shortcut.
}

The action gets nothing when no text is selected, when the window with the text is not in front, when the text is in a password field, or when the app does not support Accessibility.

## Without an app

On macOS 27 or later, the Shortcuts app has its own “Get Selected Text” action, so try it first. <source:https://support.apple.com/149045>

On all versions, a shortcut can be a service, which gets the selected text as its input:

@Steps {
1. In the Shortcuts app, open the shortcut, click the details button in the sidebar, and select “Services Menu”.
1. In the actions, use the “Shortcut Input” variable for the selected text.
1. Select text in an app, choose the menu with the name of the app, choose “Services”, and choose the shortcut.
}

To run the service with a keyboard shortcut, open “[System Settings › Keyboard](x-apple.systempreferences:com.apple.Keyboard-Settings.extension)”, click “Keyboard Shortcuts…”, click “Services”, and give the shortcut a keyboard shortcut. <source:https://support.apple.com/guide/shortcuts-mac/apd163eb9f95/mac>

A service is free, and it is enough for most shortcuts. But a shortcut that you run from the Dock or the menu bar gets no input from the app, so it needs a “Get Selected Text” action.
