---
title: 'Short Run'
subtitle: 'Run shortcuts from your menu bar'
description: 'Run your shortcuts from the Mac menu bar, without opening the Shortcuts app. Put them in sections and submenus, and run one with a single key.'
publicationDate: 2025-08-14
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6745427035
hasNoNetworkAccess: true
categories: [
	'shortcuts'
]
sharedQuestions: [
	'sync'
	'menu-bar-icons'
	'backup-settings'
]
olderVersions: [
	{
		version: '1.3.3'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/us3xw21fz9lr973bcxs3w/Short-Run-1.3.3-macOS-15-1774388916.zip?rlkey=4n102lqactolqj678aqtwncm8&raw=1'
	}
]
pressQuotes: [
	{
		quote: 'Sindre Sorhus’s new tool Short Run makes shortcuts reachable from the menu bar and offers better organization and keyboard shortcuts than the built-in options.'
		source: 'Techgedöns'
		translatedFrom: 'German'
		url: 'https://tchgdns.de/short-run-mac-os-kurzbefehle-menueleiste-starten-sindre-sorhus/'
		year: 2025
	}
]
---

Group your [shortcuts](https://support.apple.com/guide/shortcuts-mac/intro-to-shortcuts-apdf22b0444c/mac) in sections and submenus, and show different ones for each app, without opening the Shortcuts app.

Since shortcuts can open URLs, folders, apps, and run shell scripts or AppleScript, you can put virtually any action in your menu bar.

**Features**

- Instant Access
	:: All your favorite shortcuts available from the menu bar
- Smart Organization
	:: Organize shortcuts into sections and submenus
- App-Specific Shortcuts
	:: Show different shortcuts based on the active app
- Linked Folders
	:: Display folders from the Shortcuts app dynamically
- Keyboard Shortcut
	:: Toggle the menu with a customizable hotkey
- Quick Keys
	:: Assign 0–9 and a–z keys to shortcuts for instant triggering when menu is open
- Customizable Menu Bar Icon
	:: Choose between multiple menu bar icons to match your style
- Launch at Login
	:: Always ready when you need it

#### Common use cases

@Cards {
- Essential Folders
	- Instantly jump to Desktop, Downloads, current project, or that deeply nested work directory
- Daily Websites
	- One-click access to X, Gmail, GitHub, or your company dashboard
- File Management
	- Bulk rename photos, compress for email, convert between formats, organize screenshots
- System Shortcuts
	- Empty trash, force-quit apps, toggle Dark Mode
- Developer Workflows
	- Open terminal here, restart local server, run build scripts, push to Git
- Text & Clipboard
	- Create meeting summary, clean text
- Quick Actions
	- Take annotated screenshots, start screen recording, set focus modes, create calendar events
}

#### URL scheme {#url-scheme}

Supports the `shortrun://` URL scheme for running shortcuts silently in the background without opening the Shortcuts app. Works exactly like the standard [Shortcuts URL scheme](https://support.apple.com/guide/shortcuts-mac/apd624386f42/mac) `shortcuts://` but executes silently. Perfect for automation workflows and third-party integrations. <guide:run-shortcut-from-terminal-mac>

Examples:

- `shortrun://run-shortcut?name=My%20Shortcut`
	:: Run the shortcut “My Shortcut”.
- `shortrun://run-shortcut?name=My%20Shortcut&input=text&text=Hello`
	:: Run the shortcut with the text “Hello” as its input.
- `shortrun://run-shortcut?name=My%20Shortcut&input=clipboard`
	:: Run the shortcut with the copied text as its input.

*It does not support `shortcuts://x-callback-url`.*

#### Privacy

Your shortcuts and data never leave your device.

#### Example shortcuts

- [Open a folder](https://www.icloud.com/shortcuts/29925fe3ff684d0699c82e51f6e86e2f)
- [Open a URL](https://www.icloud.com/shortcuts/403bc58451f442e4b94fb4e13043abf1)

## Tips

- ++Option++-click a shortcut in the menu to edit it.
- Use ++Command+Z++ to undo changes in the shortcut organizer.

## Frequently Asked Questions {#faq}

### How is this different from the built-in Shortcuts menu bar item? {#difference-builtin}
<!-- @faq.compares Shortcuts menu bar item -->

The built-in menu bar item shows shortcuts in one long, unorganized list.

Short Run benefits:
- Choose the order of shortcuts
- Organize shortcuts into sections and submenus
- Show some shortcuts only when a specific app is active
- Assign quick keys (0–9, a–z) to shortcuts for instant triggering when menu is open
- Cleaner interface with just the shortcut name
- Menu closes automatically when running a shortcut
- Open the menu with a keyboard shortcut and navigate to shortcuts using arrow keys
- Customizable menu bar icon and menu width
- [URL scheme](#url-scheme) to run shortcuts silently in the background, perfect for automation workflows

### How is this different from running shortcuts in Spotlight? {#spotlight}
<!-- @faq.compares Spotlight -->

In macOS 26 and later, Spotlight can run shortcuts, and you can give a shortcut a quick key, like a few letters, that you type in Spotlight. This works well when you know the name of the shortcut.

Short Run is a menu that you organize and browse: you choose the order, put shortcuts into sections and submenus, show some shortcuts only when a specific app is active, and run a shortcut with one key (0–9, a–z) while the menu is open.

### How do I disable the built-in Shortcuts menu bar item to avoid duplication? {#how-do-i-disable-the-built-in-shortcuts-menu-bar-item-to-avoid-duplication}

Open the Shortcuts app, select “Menu Bar” in the sidebar, select all shortcuts, right-click on them, and select “Remove from Menu Bar”.

### I already own Supercharge. Does this offer any benefits over its similar feature? {#supercharge}
<!-- @faq.compares Supercharge -->

Compared to the similar feature in [Supercharge](/supercharge):

- Group shortcuts into sections and submenus.
- More focused since there are only shortcuts in the menu.
- Global keyboard shortcuts to open the menu, create a new shortcut, and to open the Shortcuts app.
- [URL scheme](#url-scheme) for running shortcuts silently in the background.

### What’s the difference between sections and submenus? {#whats-the-difference-between-sections-and-submenus}

Sections display shortcuts inline with a header (like “Development” followed by your dev shortcuts). Submenus create a separate menu that opens when you hover over the folder name. You can toggle between these modes for each folder.

### How do I make a folder show inline as a section? {#how-do-i-make-a-folder-show-inline-as-a-section}

Right-click a folder when organizing and enable “Show Inline”.

### How can I select Safari web apps for app-specific shortcuts? {#safari-web-apps}

Safari web apps (created via “File › Add to Dock” in Safari) are just normal apps. In the app picker, click the `+` button, navigate to `~/Applications`, and select the web app. They don’t appear by default because Short Run cannot automatically access this folder.

### Will you add icon support for menu items? {#will-you-add-icon-support-for-menu-items}

No. While macOS 26 introduces icons in menu items (similar to iOS), I believe this creates visual noise rather than improving usability. Short Run intentionally maintains a clean, text-only interface to keep the menu focused and distraction-free.

### Can you add search? {#can-you-add-search}

This is not planned. For searching, use Spotlight on macOS 26 or later, or Raycast or Alfred on earlier versions.

### Do I need to recreate my shortcuts? {#do-i-need-to-recreate-my-shortcuts}

No. The app uses your existing shortcuts from the Shortcuts app. You’re just organizing how they appear in the menu bar.

### How do app-specific shortcuts work? {#how-do-app-specific-shortcuts-work}

You can set certain shortcuts to only appear when specific apps are active. For example, show your Git shortcuts only when Xcode is open, or media processing shortcuts only when Final Cut Pro is active.

### Can I use keyboard shortcuts to navigate the menu? {#can-i-use-keyboard-shortcuts-to-navigate-the-menu}

Yes. Set a keyboard shortcut to open the menu, then use arrow keys to navigate and ++Return++ to run shortcuts. Much faster than clicking.

### Can I pass arguments to a shortcut from the menu? {#can-i-pass-arguments-to-a-shortcut-from-the-menu}

No. Menu runs have no input. Design the shortcut to prompt, read the clipboard, or pull context itself.

### Why does running a shortcut sometimes add a “Stop and Output” action to it? {#why-does-running-a-shortcut-sometimes-add-a-stop-and-output-action-to-it}

The Shortcuts app automatically inserts a “Stop and Output” action when a shortcut doesn’t have a clear final output. This ensures the shortcut has something to return when executed, preventing execution errors. The action appears when shortcuts contain actions that don’t naturally produce output, like opening apps. This is not ideal, but it’s out of my control.

This does not happen when running shortcuts from the built-in menu bar item.

I have reported it to Apple: [FB19805797](https://github.com/feedback-assistant/reports/issues/703)\
*(Consider duplicating my report. The more duplicates, the more likely Apple will look into it.)*

### My shortcut fails when it needs “Full Disk Access” {#my-shortcut-fails-when-it-needs-full-disk-access}

Give Short Run “Full Disk Access” too (“[System Settings › Privacy & Security › Full Disk Access](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles)”).

Short Run is what actually executes the shortcut, so it needs the same permission as the Shortcuts app.

### Can I assign hotkeys to individual shortcuts? {#can-i-assign-hotkeys-to-individual-shortcuts}

No. Use Shortcuts’ own keyboard shortcuts (or Raycast/Alfred) if you want per-shortcut bindings.

### Can I add files, folders, or apps to the menu? {#super-menu}

Short Run is only for shortcuts. For one menu that mixes shortcuts with files, folders, apps, and links, see [Super Menu](/super-menu).

### Can you add export/import for the shortcuts organization? {#can-you-add-exportimport-for-the-shortcuts-organization}

Maybe at some point, but I want the app to be mature first, since it commits me to that exact format.

For now, you can [export/import all app data](/apps/faq#export-settings).

### Can you support iOS? {#can-you-support-ios}

No, because there is no way to run shortcuts in the background on iOS.
