---
title: 'Scratchpad'
subtitle: 'Quick notes, always available'
publicationDate: 2024-08-30
platforms: [
	'macOS'
	'iOS'
	'visionOS'
	'watchOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6504040051
categories: [
	'notes'
]
trial: {
	url: 'https://www.dropbox.com/scl/fi/dyvt4xvacip72u17x7gkf/Scratchpad-1.5.2-trial-1796859392.zip?rlkey=irop9t3x4njotv3iaf0ba92tr&raw=1'
}
sharedQuestions: [
	'menu-bar-icons'
]
olderVersions: [
	{
		version: '1.4.4'
		macOS: '26'
		url: 'https://www.dropbox.com/scl/fi/04rzf69wbgl4jb1ubcjwc/Scratchpad-1.4.4-macOS-26-1792018799.zip?rlkey=k9yr2pl4k8l311vb355ceot5q&raw=1'
	}
	{
		version: '1.3.7'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/xw6k068700wg41jjt7ens/Scratchpad-1.3.7-macOS-15-1771197879.zip?rlkey=ruqmud5mrvhscs0i6dgeres16&raw=1'
	}
	{
		version: '1.2.8'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18575785/Scratchpad.1.2.8.-.macOS.14.zip'
	}
]
pressQuotes: [
	{
		quote: 'One of the best indicators of how sticky a cross-device utility will be in my setup is how quickly I install it everywhere. For Sindre Sorhus’ Scratchpad, the answer was “very sticky.”'
		source: 'MacStories'
		url: 'https://www.macstories.net/reviews/scratchpad-the-cross-device-text-utility-that-pairs-perfectly-with-your-clipboard-manager/'
		year: 2025
	}
	{
		quote: 'Scratchpad is exactly what I’ve been looking for and has joined my ‘must-have’ list. It’s easy to use and is made by a trusted developer.'
		source: 'MacSources'
		url: 'https://macsources.com/scratchpad-app-review-quickly-draft-notes-and-ideas/'
		year: 2025
	}
]
feedbackNote:
	'''
	If you are having problems with the scroll jumping on macOS, update to version 1.5.0 or later (requires macOS 27).

	If you are having problems with sync, [read this](/scratchpad#troubleshooting).
	'''
---

One note, always one click or tap away. Write down a thought before it’s gone, and find it there later.

Plain text only. Simple by design.

On macOS, the app sits in your menu bar or Dock, ready whenever inspiration strikes. On iOS, it can be accessed from the Home Screen, Lock Screen, or Control Center.

- One-tap access
- Clean, distraction-free interface
- Lightning-fast and lightweight
- Sync with iCloud, or not
- Word and character count
- Custom hotkey for instant writing ^[macOS](platform: "macOS")
- 30+ menu bar icons to choose from ^[macOS](platform: "macOS")
- Translucent background ^[macOS](platform: "macOS")
- Font settings
- Clickable links (turn on “Linkify URLs” in the settings)
- Support for [Shortcuts](https://support.apple.com/guide/shortcuts/welcome/ios), [share service](https://support.apple.com/guide/mac-help/mh40614/mac), and [macOS Services](https://support.apple.com/guide/mac-help/mchlp1012/mac)

Perfect for brain dumps, quick drafts, and fleeting ideas. Your thoughts are just a click away, without breaking your workflow.

#### Privacy

The app uses iCloud syncing to securely sync your text across devices. This feature is opt-in. Neither the app developer nor Apple can access the text in your scratchpad. The app does not collect any personal data and contains no tracking.

## Tips

### Troubleshoot syncing {#troubleshooting}
<!-- @faq.keywords iphone ipad devices -->

- After enabling sync, try writing some more text on all the devices.
- [More iCloud sync troubleshooting…](/apps/faq#icloud-sync)

### Back up and restore your note {#backup}

The app automatically keeps local backups of your note, so you can recover from accidental edits or deletion. This is enabled by default.

To restore a previous version:

1. Open the “…” menu and choose “Backups”.
1. Select a backup to preview its contents.
1. Tap “Restore” to replace your current note with it. Your current note is backed up first, so you can undo a restore.

Backups are created on changes (about every 10 minutes) and when the app moves to the background. The most recent 100 backups are kept. Backups are stored locally on each device and are not synced. You can turn automatic backups off in the settings.

Scratchpad also makes a backup before “Clear Text”, and before the “Set Text” action of the Shortcuts app replaces the note, so you can get the text back.

### Keyboard shortcuts ^[macOS](platform: "macOS")

| Shortcut | Action |
| --- | --- |
| ++Shift+Command+C++ | Copy text |
| ++Shift+Command+S++ | Share text |
| ++Command+A++ | Select all text |
| ++Command+Plus++ | Increase text size |
| ++Command+-++ | Decrease text size |
| ++Command+0++ | Reset text size |

### Launch app from Lock Screen

Quickly open the app using the built-in Lock Screen widget. <guide:quick-notes-iphone> For more customization options, you can also use my [Quick Launch](/quick-launch) app.

### Quickly add text to the scratchpad

- Tap the share button in any app that deals with text and select “Add to Scratchpad”.
- macOS: Select some text in any app, right-click, and select “Services › Add to Scratchpad” or “Share › Add to Scratchpad”.
- iOS: Select some text in any app, tap “Share › Add to Scratchpad”. <guide:copy-text-from-iphone-to-mac>
- Use the [Shortcuts action](#scripting).
- Use the [custom URL scheme](#scripting).
- Use the [“Add to Scratchpad” shortcut](https://www.icloud.com/shortcuts/caa5fd4f5a7240cf951ef9a4184b0522) directly from a share sheet.

### PopClip integration {#popclip}

Select the below snippet and install it with PopClip:

```yaml
#popclip Add selected text to Scratchpad
name: Scratchpad
icon: iconify:material-symbols:add-notes
javascript: |
  popclip.openUrl(`scratchpad:append?text=${encodeURIComponent(popclip.input.text)}&hide`, {activate: false});
```

You can replace `append` with `prepend`.

And if you want Scratchpad to show when adding text, use this:

```yaml
#popclip Add selected text to Scratchpad
name: Scratchpad
icon: iconify:material-symbols:add-notes
url: scratchpad:append?text={popclip text}
```

## Frequently Asked Questions {#faq}

### The app does not show up in the menu bar {#the-app-does-not-show-up-in-the-menu-bar}

[Try the steps in the general FAQ](/apps/faq#app-not-showing-in-menu-bar)

You may also have disabled the “Show menu bar icon” setting, which hides the menu bar icon. Launch the app again to show the main window.

### Why is my note not syncing between devices? {#why-is-my-note-not-syncing-between-devices}

Refer to the [troubleshooting section](#troubleshooting) above to resolve syncing issues.

### How do I restore a previous version of my note? {#how-do-i-restore-a-previous-version-of-my-note}

The app keeps automatic local backups. Open the “…” menu and choose “Backups”, select one, and tap “Restore”. See [Back up and restore](#backup) for details.

### Why do I get sync conflicts, and which version should I keep? {#sync-conflicts}

A conflict happens when the note changes on two devices before iCloud syncs the change, for example, when you write on your iPhone while your Mac is offline. iCloud then keeps both versions, and the app shows “Resolve Conflicts…”. Compare the current version with the conflict version, and choose “Keep Current”, “Keep Conflict”, or “Keep Both”, which puts the two texts one after the other. If you are not sure, choose “Keep Both”, or use “Copy…” to copy the text you need.

Before it resolves the conflict, the app makes a [backup](#backup) of the current text. The version that you do not keep is not backed up, so “Keep Current” removes the conflict version.

To get fewer conflicts, give the app a moment to sync before you write on another device.

### Why is “Clear Text” tucked inside a menu instead of being directly accessible? {#why-is-clear-text-tucked-inside-a-menu-instead-of-being-directly-accessible}

It clears your entire note in a single action, so it’s placed one step away to prevent accidental deletion. A confirmation dialog would add even more friction every time, so the menu is the simpler middle ground. On macOS, you can also clear instantly with ++Shift+Command+N++. And if you ever clear by mistake, just undo to bring it back (something many people don’t realize you can do here).

### Can you add Markdown syntax highlighting? {#can-you-add-markdown-syntax-highlighting}

I don’t plan to add that as I want to keep the app simple. I do plan to make a proper minimal Markdown editor at some point, but that’s not this app.

### Does the app support text formatting? {#does-the-app-support-text-formatting}

No, it supports plain text only.

### Can I add images to the note? {#can-i-add-images-to-the-note}

No, it supports plain text only.

### Does the app support multiple notes? {#does-the-app-support-multiple-notes}

No, it is designed for a single, persistent note. You could try out my [Plain Text Editor](/plain-text-editor) app for this, which can open multiple files. Also check out [Tot](https://tot.rocks) (not mine, but good).

### Can you add pages that I can swipe between? {#pages}

No. The app is intentionally a single note. See [multiple notes](#does-the-app-support-multiple-notes).

### How can I make the macOS app show up right below the menu bar icon? {#how-can-i-make-the-macos-app-show-up-right-below-the-menu-bar-icon}

Move the window to below the menu bar icon. It remembers its position.

### Can I open and save an external file? {#can-i-open-and-save-an-external-file}

No, see my [Plain Text Editor](/plain-text-editor) app for that.

### Does it support Advanced Data Protection for iCloud? {#does-it-support-advanced-data-protection-for-icloud}

No. The app stores the note in iCloud Drive, which is covered by [Advanced Data Protection](https://support.apple.com/102651). But it also syncs using [`NSUbiquitousKeyValueStore`](https://developer.apple.com/documentation/foundation/nsubiquitouskeyvaluestore) to be able to support watchOS, and this is not covered by Advanced Data Protection. I also don’t want to commit to Advanced Data Protection support because I could potentially change how syncing works in the future.

### Why doesn’t the app appear in my Dock? {#why-doesnt-the-app-appear-in-my-dock}

By default, it only appears in the menu bar. You can enable the Dock icon in the settings.

### Can it show the text in a widget? {#can-it-show-the-text-in-a-widget}

No, but check out my [Any Text](/any-text) app for that.

### Can it show the text in the macOS menu bar? {#can-it-show-the-text-in-the-macos-menu-bar}

No, but check out my [One Thing](/one-thing) app for that.

### How can I toggle “Stay on Top” with a keyboard shortcut in the macOS app? {#how-can-i-toggle-stay-on-top-with-a-keyboard-shortcut-in-the-macos-app}

The keyboard shortcut is listed in the “…” menu. When in menu bar mode, it’s always on top.

### Can you add a color setting? {#can-you-add-a-color-setting}

I don’t plan to add that. It’s not essential and I’m trying to keep the app simple.

### Why is it suddenly showing a scrollbar in the macOS app? {#why-is-it-suddenly-showing-a-scrollbar-in-the-macos-app}

You either have a system setting set to always show scrollbars or you have an external mouse connected. This is simply how macOS works. You can see the behavior in other text editing apps too. See the “Appearance › Show scroll bars” system setting.

### Why is the scrollbar still white even with window translucency enabled? {#why-is-the-scrollbar-still-white-even-with-window-translucency-enabled}

macOS does not let apps style the scrollbar. Its background remains solid regardless of translucency.

### Why is there no way to print? {#why-is-there-no-way-to-print}

The app is made using Apple’s latest technologies (SwiftUI) and they have not added print support there yet. If you need to print, copy-paste the text over to TextEdit instead.

### On iOS, the item in the share sheet opens the app, how can I add text to the app in the background? {#on-ios-the-item-in-the-share-sheet-opens-the-app-how-can-i-add-text-to-the-app-in-the-background}

Add the [“Add to Scratchpad” shortcut](https://www.icloud.com/shortcuts/caa5fd4f5a7240cf951ef9a4184b0522). You can then tap the “Add to Scratchpad” action in a share sheet to add text to Scratchpad in the background.

### What’s the difference between Plain Text Editor and Scratchpad? {#plain-text-editor-comparison}
<!-- @faq.compares Plain Text Editor -->

These two apps serve different purposes. [Plain Text Editor](/plain-text-editor) is a traditional text editor that lives in your Dock and handles multiple documents. It is perfect for working with separate text files and longer writing sessions.

Scratchpad is designed for quick notes. It lives in your menu bar (macOS) or Lock Screen/Control Center (iOS) and maintains just one persistent note that syncs across your devices. Think of it as a digital sticky note that’s always one click away.

Both apps handle plain text only and work on macOS, iOS, and visionOS (Scratchpad also on watchOS). They’re complementary tools: Plain Text Editor for focused writing with multiple files, Scratchpad for quick, always-accessible note-taking.

### How does this compare to Tot? {#tot}
<!-- @faq.compares Tot -->

Scratchpad advantages:

- Simpler, focused design: A single plain text note for minimal distraction.
- iCloud sync is optional. [Tot](https://tot.rocks) does not have a setting to turn off iCloud sync.
- More affordable pricing than the full version of Tot.
- Unlimited note size. Tot is limited to 100,000 characters per dot.
- 30+ customizable menu bar icons.
- visionOS support.

Tot advantages:

- Supports 7 notes.
- Rich-text support.

## Scripting

The app can be automated using the Shortcuts app or with a custom URL scheme.

<!-- More integrations:

- [Command-line tool](https://github.com/sindresorhus/one-thing)
- [Node.js API](https://github.com/sindresorhus/one-thing)
-->

### Shortcuts {#shortcuts-app}

To learn the Shortcuts app, see the [Shortcuts User Guide](https://support.apple.com/guide/shortcuts-mac/welcome/mac).

Made something cool with scripting? [Tell me about it](/feedback?product=Scratchpad&referrer=Website-FAQ).

> [!TIP]
> You can [run shortcuts from the command line](https://support.apple.com/guide/shortcuts-mac/run-shortcuts-from-the-command-line-apd455c82f02/mac).

### URL scheme {#custom-url-scheme}

You can add text to the scratchpad from any tool that can open a URL. This includes a website, Bash, Node.js, Python, Swift, etc.

For example, in your terminal:

```console
open --background 'scratchpad:append?text=Hello'
```

By default, the app window shows when this is run. On macOS, you can tell it to not show with the `hide` search parameter:

```console
open --background 'scratchpad:append?text=Hello&hide'
```

You can also prepend:

```console
open --background 'scratchpad:prepend?text=Hello'
```

*Don’t forget to [URL encode](https://www.urlencoder.org) the value for the `text=` search parameter. For example, using [this Bash function](https://gist.github.com/cdown/1163649).*

You can also use the custom URL scheme on iOS.

There is no way to get the text using the URL scheme, but you can use Shortcuts for that.

I have not included a way to overwrite the text because I don’t want anything to be able to overwrite the scratchpad. If you want this, [tell me your use case](/feedback?product=Scratchpad&referrer=Website-FAQ). I may add this with an opt-in setting. For now, you can do it with Shortcuts.
