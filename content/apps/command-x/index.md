---
title: 'Command X'
subtitle: 'Cut and paste files in Finder'
description: 'Cut and paste files and folders in Finder on your Mac with Command+X and Command+V, instead of copying (Command+C) and then moving (Option+Command+V).'
publicationDate: 2023-04-30
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6448461551
hasSentry: true
categories: [
	'files'
]
relatedApps: [
	'supercharge'
]
sharedQuestions: [
	'randomly-quits'
	'why-cut-and-paste'
	'menu-bar-controlling-other-apps-indicator'
]
olderVersions: [
	{
		version: '1.6.2'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/90rakqppxdnryctolu9rc/Command-X-1.6.2-macOS-15-1775377612.zip?rlkey=hwh8im5sol3bnc7chqjursf7a&raw=1'
	}
	{
		version: '1.4.7'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/19031153/Command.X.1.4.7.-.macOS.14.zip'
	}
	{
		version: '1.3.1'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/13987707/Command.X.1.3.1.-.macOS.13.zip'
	}
]
pressQuotes: [
	{
		quote: 'If you do a lot of file management and need to move items in Finder, this app will make your work much more straightforward. It’s objectively better than Apple’s standard shortcut, and pretty much everyone can benefit from it.'
		source: 'Softpedia'
		url: 'https://mac.softpedia.com/get/System-Utilities/Command-X.shtml'
		year: 2023
	}
	{
		quote: 'Courtesy of renowned macOS utilities developer Sindre Sorhus, Command X does exactly what it implies. Once installed, the app simply enables a Command + X shortcut on your Mac to move files in Finder. It’s that simple.'
		source: 'The Mac Observer'
		url: 'https://www.macobserver.com/tips/round-ups/weekly-app-finder-cut-and-paste-in-finder-with-command-x/'
		year: 2025
	}
]
feedbackNote:
	'''
	**If you get a “Failed to listen to system events” error or getting continuously re-prompted about permissions after updating to macOS 27, try [resetting privacy permissions](/apps/faq#mac-reset-permissions) and then restart your system. macOS sometimes corrupts these when updating…**

	If the app randomly disappears or quits, see [what to do](/command-x#randomly-quits).
	'''
---

Cut files and folders in Finder with ++Command+X++ and paste them with ++Command+V++.

| | Cut | Paste |
| --- | --- | --- |
| **With Command X** | ++Command+X++ | ++Command+V++ |
| Without the app | ++Command+C++ | ++Option+Command+V++ |

It also works in [ForkLift](https://binarynights.com).

> [!NOTE] Good to know before you buy
> - ++Command+X++ does not cut text while you edit a filename in Finder or type in its search field. There, right-click the selected text and choose “Cut”, or choose “Edit › Cut” in the menu bar. <section:textfield-limitation>
> - Only the keyboard shortcuts move files, not the “Paste” menu item. <section:can-i-move-files-by-clicking-the-paste-menu-item>
> - Finder does not show the cut files faded. <section:can-it-make-the-cut-files-in-finder-have-less-opacity>

### Mentions

- [10 Mac Apps That Will Change How You Use macOS in 2026](https://www.youtube.com/watch?v=LtuUwACZdsQ&t=426s)

My [Supercharge](/supercharge) app has an [improved implementation](#textfield-limitation) of this.

## Frequently Asked Questions {#faq}

### The app does not work {#not-working}

First try relaunching the app. If that doesn’t help, try restarting your computer.

Then, make sure you pressed ++Command+X++ and not ++Command+C++.

To make sure you used the app correctly, try this: Select a file in Finder, press ++Command+X++, change to a different folder, press ++Command+V++. The file should have been moved to this new folder.

**Note:** You cannot cut, highlight a folder, and then paste. You have to actually go into the folder to paste to it. That’s just how Finder works. Same with copy-pasting.

It could also be that certain apps (password managers and browsers) are [interfering with the app](/apps/faq#secure-input-problem).

If still not working, try closing down all apps and menu bar items, just to rule out some other app interfering.

Then try toggling the setting “Use more reliable way of handling ++Command+X++”, and try the above steps again. If it works then, please report it to me.

If it’s still not working, try this: Select a file in Finder, press ++Command+C++, change to a different folder, press ++Option+Command+V++. The file should have been moved to this new folder. If this did not work, the problem is not this app, as those are the keyboard shortcuts it simulates.

If it’s a work computer, your company may have something installed that prevents the app from working.

Try uninstalling and reinstalling the app, and restart your computer.

If it’s still not working, try re-granting access:
1. Open “[System Settings › Privacy & Security › System & App Protection Override](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility)”
2. Remove Command X from the list
3. Quit and reopen Command X
4. Give it the access. On macOS 27.3 and later, macOS does not ask for it, so [follow these steps](/apps/faq#device-control-access). Command X restarts by itself when done.

*Note: “System & App Protection Override” is “Device Control and Data Access” on macOS 27.0 to 27.2, and “Accessibility” on macOS 26 and earlier. [More about this access.](/apps/faq#device-control-access)*

The last thing you could try is to reset the permissions. Either use [App Buddy](/app-buddy), or quit the app, and run this in the Terminal app:

```console
tccutil reset All com.sindresorhus.Command-X
```

To help me figure out the issue, make sure the “Use more reliable way of handling ++Command+X++” setting is enabled, press ++Command+X++ and ++Command+V++ in Finder, choose “More › Copy Debug Info” in the Command X menu bar menu, and then [send the debug info to me](/feedback?product=Command%20X&referrer=Website-FAQ), including a short explanation of what didn’t work.

### The app says it needs “System & App Protection Override” access {#system-access}

Command X needs this access to change ++Command+X++ and ++Command+V++ in Finder into copy and move. On macOS 27.3 and later, macOS no longer asks for this access, so you must add the app yourself. [Follow these steps](/apps/faq#device-control-access), and choose “Override System Protections”, not specific apps.

### How does the app work? {#how-does-the-app-work}

The app works by overriding the normal cut ++Command+X++ keyboard shortcut when Finder is active and executes a copy ++Command+C++ instead. When you then paste ++Command+V++, it executes the native move ++Option+Command+V++ keyboard shortcut. So really, it’s Finder moving the files. This app just makes the keyboard shortcuts more intuitive.

### Is there any risk of data loss if I forget to paste? {#is-there-any-risk-of-data-loss-if-i-forget-to-paste}

No. The files are not touched until you paste. If you don’t paste, the files just stay in place.

### Can I move files by clicking the “Paste” menu item? {#can-i-move-files-by-clicking-the-paste-menu-item}

No, you can only use the keyboard shortcuts. The app works by overriding the original keyboard shortcuts. There is no way to override the Finder menu items.

### Can it make the cut files in Finder have less opacity? {#can-it-make-the-cut-files-in-finder-have-less-opacity}

This is not possible. The app works by overriding some key combinations. It doesn’t and cannot modify Finder in any way.

### Can I change the volume of the cutting sound? {#can-i-change-the-volume-of-the-cutting-sound}

The cutting sound is a macOS system sound effect, so its volume follows the alert volume in “[System Settings › Sound](x-apple.systempreferences:com.apple.Sound-Settings.extension)”. The sound also requires “Play user interface sound effects” to be enabled there. To turn off the sound, disable “Play sound effect when cutting” in the settings of the app.

### It does not work when I try to paste directly to an expanded subfolder shown in its parent folder {#it-does-not-work-when-i-try-to-paste-directly-to-an-expanded-subfolder-shown-in-its-parent-folder}

This is a Finder bug. You can reproduce it even without Command X by selecting the file to move, pressing ++Command+C++, selecting the destination folder, and then pressing ++Option+Command+V++.

### It does not work when I try to paste into a folder in column view where the parent is a tag {#it-does-not-work-when-i-try-to-paste-into-a-folder-in-column-view-where-the-parent-is-a-tag}

Same as the above.

### I am not able to cut text when editing a filename in Finder {#textfield-limitation}

This is a known issue that is unfortunately not fixable. As a workaround, right-click the selected text and choose “Cut”, or choose “Edit › Cut” in the menu bar: the app only changes the keyboard shortcut, not the menu items. The app works by overriding the normal cut keyboard shortcut when Finder is active, which also affects cutting text in a filename. There is no way to differentiate between cutting a file and cutting text in a filename in Finder. The main reason this is not possible is because of restrictions ([sandboxing](/apps/faq#macos-sandbox)) imposed on apps on the App Store. My [Supercharge](/supercharge) app has the Command X feature without this rename limitation because it’s not on the App Store.

### I am not able to cut text in the search field in Finder {#i-am-not-able-to-cut-text-in-the-search-field-in-finder}

Same as the above.
