---
title: 'How to Check the Version of an App on Mac'
description: 'See which version of a Mac app you have without opening it, list the versions of all your apps, or copy the version from the right-click menu with Supercharge.'
publicationDate: 2026-12-20
topic: 'windows-apps-and-dock'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), select the app in Finder, and press ++Command+I++. The version is in the “General” section. [Supercharge](/supercharge) shows the version in the right-click menu of the app, and a click copies it.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, click “Tweaks”, and click “Configure…” next to “Context menu items”.
1. In the “Main Menu” tab, turn on “App: Version”.
1. In Finder, right-click one app. The menu shows “Version:” and the number.
1. Click the item to copy the number, like for a bug report.
}

The same list has an item for [the bundle ID of the app](guide:find-app-bundle-id-mac).

## Without an app

- **Of one app:** Select the app in the Applications folder, and choose “File › Get Info”, or press ++Command+I++. <source:https://support.apple.com/guide/mac-help/mh24615/mac>
- **Of the app that is open:** Click its name in the menu bar, and choose “About”. Many apps also show the build number there, in parentheses.
- **Of all your apps:** Open the System Information app, and click “Applications” in the “Software” section. The list has a version for each app.
- **In a script:** Read the number from the app in Terminal:

```console
$ defaults read /System/Applications/Calendar.app/Contents/Info CFBundleShortVersionString
27.0
```

Use `CFBundleVersion` in place of `CFBundleShortVersionString` for the build number, which developers sometimes ask for.

Get Info is fine for one app now and then. Supercharge is faster when you often send versions to a developer or a support team.
