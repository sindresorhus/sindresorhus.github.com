---
title: 'How to Open an App from an Unidentified Developer on Mac'
description: 'When macOS blocks an app that you trust, click “Open Anyway” in Privacy & Security, or remove the block from the right-click menu with Supercharge.'
publicationDate: 2026-12-10
topic: 'windows-apps-and-dock'
isForWindowsUsers: true
apps: [
	'supercharge'
]
---

@QuickAnswer {
	Try to open the app one time. Then open “[System Settings › Privacy & Security](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension)”, scroll down, and click “Open Anyway”. [Supercharge](/supercharge) adds “Unquarantine” to the right-click menu in Finder, which removes the block without System Settings.
}

> [!WARNING]
> macOS blocks an app when Apple did not check it. Apple says that opening such an app is the most common way that a Mac gets malware. Only do it for an app that you trust, from the website of its developer.

## With Supercharge

@Steps {
1. Open the settings of [Supercharge](/supercharge), click “Tweaks”, and click “Configure…” next to “Context menu items”.
1. In the “Main Menu” tab, turn on “Unquarantine”.
1. Right-click the app in Finder, and choose “Unquarantine”.
1. Open the app.
}

macOS puts a quarantine flag on files that you download, and checks a flagged app when you open it. “Unquarantine” removes the flag, and only shows for items that have it. It also works for installer packages and other files, and for many items at once.

The right-click items cannot show in synced folders, like iCloud Drive and Dropbox. There, choose “Services › Unquarantine”.

## Without an app

@Steps {
1. Double-click the app, and close the alert.
1. Open “[System Settings › Privacy & Security](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension)”, and scroll down to “Security”.
1. Click “Open Anyway”. The button is there for about an hour after you tried to open the app. <source:https://support.apple.com/guide/mac-help/mh40616/mac>
1. Confirm, and enter your password.
}

You do this one time for each app. To remove the flag in Terminal, use the path of your app:

```console
xattr -d -r com.apple.quarantine "/Applications/App.app"
```

If macOS says that the app is damaged or will damage your computer, delete it, and download it again from its developer. The app can be changed or broken, or have malware. <source:https://support.apple.com/102445>

“Open Anyway” is enough for an app now and then. Supercharge is for when you often download apps that Apple did not check, like open-source apps.
