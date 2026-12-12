---
title: 'How to Make Focus Follow the Mouse on Mac'
description: 'macOS has no setting for focus follows mouse. Focus a window when you scroll over it with Supercharge, or turn on the hidden setting of Terminal.'
publicationDate: 2026-12-20
topic: 'windows-apps-and-dock'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	macOS has no setting that focuses the window below the pointer. [Supercharge](/supercharge) comes close: with “Focus window on scroll”, you scroll over a window, and it comes to the front, ready to type in. [Without an app](#without-an-app), only the windows of Terminal can follow the pointer, with a hidden setting.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, and click “Tweaks”.
1. In the “Experimental” section, turn on “Focus window on scroll”.
1. Move the pointer over a window of another app, and scroll. The window comes to the front, and you can type in it.
}

This is not the same as focus follows mouse on Linux:

- The pointer alone does nothing. You must scroll, so a window does not get the focus by accident.
- The window also comes to the front. It does not stay behind the others.
- It works for the windows of another app than the active one. To go between the windows of one app, see [how to switch windows of the same app](guide:switch-windows-of-same-app-mac).

Hold a modifier key, like ++Option++, while you scroll to read a window in the background without focus.

## Without an app

Terminal has a hidden setting for its own windows. Run this command, then quit Terminal and open it again:

```console
defaults write com.apple.Terminal FocusFollowsMouse -bool true
```

The Terminal window below the pointer then gets the keys that you type, also when it is behind another Terminal window. To go back, run:

```console
defaults delete com.apple.Terminal FocusFollowsMouse
```

The setting is only for Terminal. In the other apps, macOS scrolls the window below the pointer, but the keys go to the active window until you click.
