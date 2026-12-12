---
title: 'Lungo'
subtitle: 'Prevent your Mac from going to sleep'
publicationDate: 2017-07-26
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 1263070803
setappID: 270
sharedQuestions: [
	'backup-settings'
]
olderVersions: [
	{
		version: '2.7.2'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/khm2quv6q3c5wq9gzvlvc/Lungo-2.7.2-macOS-15-1777060779.zip?rlkey=94p4xjljg9c5caxgnhcw21ya0&raw=1'
	}
	{
		version: '2.6.0'
		macOS: '14'
		url: 'https://github.com/sindresorhus/sindresorhus.github.com/releases/download/v1.0.0/Lungo.2.6.0.-.macOS.14.zip'
	}
	{
		version: '2.4.2'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/14276605/Lungo.2.4.2.-.macOS.13.zip'
	}
	{
		version: '2.2.2'
		macOS: '12'
		url: 'https://github.com/sindresorhus/meta/files/11292407/Lungo.2.2.2.-.macOS.12.zip'
	}
	{
		version: '2.0.4'
		macOS: '11'
		url: 'https://github.com/sindresorhus/meta/files/8870132/Lungo.2.0.4.-.macOS.11.zip'
	}
	{
		version: '1.9.0'
		macOS: '10.15'
		url: 'https://github.com/sindresorhus/meta/files/7404362/Lungo.1.9.0.-.macOS.10.15.zip'
	}
	{
		version: '1.7.0'
		macOS: '10.14'
		url: 'https://github.com/sindresorhus/meta/files/5507155/Lungo-1-7-0.zip'
	}
	{
		version: '1.6.0'
		macOS: '10.13'
		url: 'https://github.com/sindresorhus/meta/files/4556911/Lungo-1.6.0-High-Sierra.zip'
	}
]
pressQuotes: [
	{
		quote: '[…] Lungo is the perfect app to have on your Mac if you need a simple and straightforward way to prevent your Mac from going to sleep and its screen from dimming with a couple of mouse clicks.'
		source: 'Softpedia'
		url: 'https://mac.softpedia.com/get/Utilities/Lungo.shtml'
		year: 2020
	}
]
---

Keep your Mac awake and the screen on, for a set time or until you turn it off. Useful for presentations, downloads, and reading without touching the keyboard.

To keep only the Mac awake and let the screen turn off as usual, like for a long download, turn on “Allow Display to Sleep” in the `…` submenu of the menu. The “Set Enabled State” action in Shortcuts has a “Display Sleep” option for one session.

Set a keyboard shortcut in “Settings › Shortcuts” to turn Lungo on and off from any app, like ++Control+Command+L++. Turn on “Launch at login” and “Activate at launch” to keep your Mac awake from the moment you log in.

## Frequently Asked Questions {#faq}

### Lungo did not keep my computer awake {#lungo-did-not-keep-my-computer-awake}

- If you have the “Allow display to sleep while keeping computer awake” setting enabled, the computer is still awake even if it looks like it’s sleeping because the screen is off.
- If you close the lid (clamshell mode), Lungo is only able to keep your Mac awake if it’s connected to a charger and an external display. This is a macOS limitation.
- If you have the “Allow sleep while screen is locked” setting enabled, you may have locked the screen before leaving it, which would cause Lungo to not keep your computer awake.
- If you have the “Deactivate when switching to battery” setting enabled and you disconnect the power adapter, Lungo would not keep your computer awake. You might have accidentally unplugged it or there might have been a power failure.
- If your computer has a sleep schedule, it will take priority over Lungo. This is out of Lungo’s control. [See below.](#scheduled-sleep)
- If you have set the computer to log out after a certain amount of time in “[System Settings › Privacy & Security › Advanced](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension)”, it will take priority over Lungo. This is out of Lungo’s control.
- If you see apps open again when you wake up your computer, it means your computer was restarted for some reason. Lungo cannot keep your computer from restarting. Some common reasons it may have restarted are a power outage, macOS crash, or a scheduled shutdown or restart ([see below](#scheduled-sleep)).
	+ You can [check how long your computer has been awake and when it was last rebooted](https://www.macobserver.com/tips/quick-tip/mac-system-uptime-terminal/) to narrow down the problem. You can also check when the computer was last logged in by typing the command `last` in the Terminal app.

Some things you could try:
- Make sure you are on the latest macOS and Lungo versions.
- Restart your Mac.

### Does it work when the lid is closed? {#lid-closed}

No, that’s not allowed for apps on the App Store, for good reasons. Imagine you activate it while your computer is doing a heavy task and then put the laptop in your bag. Your laptop could easily overheat.

The exception to this is if it’s connected to a charger and an external display.

However, if you want this, there are some solutions [on Ask Different](https://apple.stackexchange.com/questions/2389/is-there-any-way-to-set-a-macbook-pro-to-not-sleep-when-you-close-the-lid?rq=1).

### Does Lungo keep my Mac awake even if there is a scheduled sleep? {#scheduled-sleep}

No. A sleep, shutdown, or restart schedule takes priority over Lungo. This is out of Lungo’s control.

macOS no longer shows the schedule in System Settings, but a schedule that you set on an older macOS version, or with the `pmset` command, still works. To see the schedule, run `pmset -g sched` in the Terminal app. To remove a repeating schedule, run `sudo pmset repeat cancel`.

### Can I left-click the icon to toggle it like with Caffeine? {#can-i-left-click-the-icon-to-toggle-it-like-with-caffeine}

Yes, choose “Activate on Left-click” in the settings.

### Can Lungo automatically activate when I open a certain app? {#can-lungo-automatically-activate-when-i-open-a-certain-app}

I don’t plan to support this. It’s a lot of work to implement and only a few people have requested it.

However, you can achieve it using the Shortcuts app. Create a new shortcut with the “Set Enabled State” action provided by Lungo. Use Shortcuts automations to run the shortcut when a certain app opens.

You could also use BetterTouchTool or Keyboard Maestro.

### Can Lungo automatically activate on a set schedule? {#can-lungo-automatically-activate-on-a-set-schedule}

I don’t plan to do this built-in, but you can achieve it with Shortcuts automations.

### Can Lungo automatically activate when I switch to a specific focus mode? {#can-lungo-automatically-activate-when-i-switch-to-a-specific-focus-mode}

I don’t plan to do this built-in, but you can achieve it with Shortcuts automations.

### How can I make Lungo be activated until a specific time? {#how-can-i-make-lungo-be-activated-until-a-specific-time}

This is not supported built-in, but you can use the Shortcuts app to achieve it. Get the [“Enable Lungo until time” shortcut](https://www.icloud.com/shortcuts/9aa69e6db4ba48289e59214d10a405b2) and either pin it to the menu bar or add a global keyboard shortcut to trigger it. You could also use Raycast, BetterTouchTool, or Keyboard Maestro to trigger it.

### Can I use a custom duration? {#custom-duration}

Lungo comes with a set of commonly used durations, which should be enough for most users. People love Lungo for its simplicity. Not having custom times also helps prevent decision fatigue. Lungo has tens of thousands of users and only a few people have requested support for custom durations.

However, power users can take advantage of the Shortcuts app to use custom durations. Drag the “Set Enabled State” Lungo action into the shortcut editor in the Shortcuts app. Click “Show more” and then choose a custom duration. You can pin the shortcut workflow to the menu bar for easy access or set a global keyboard shortcut for it.

### Can it keep my status on Slack, Microsoft Teams, etc, show as active? {#can-it-keep-my-status-on-slack-microsoft-teams-etc-show-as-active}

No, that’s not the purpose of this app. Different apps use different techniques for detecting active status, which could change at any time.

### How can I transfer my settings from the App Store version to the Setapp version? {#how-can-i-transfer-my-settings-from-the-app-store-version-to-the-setapp-version}

Run this command in the Terminal app:

```console
defaults export com.sindresorhus.Lungo - | defaults import com.sindresorhus.Lungo-setapp -
```

And to transfer the other way:

```console
defaults export com.sindresorhus.Lungo-setapp - | defaults import com.sindresorhus.Lungo -
```

### Can macOS do this without an app? {#built-in}

Yes. Run `caffeinate -di` in the Terminal app, and your Mac and the screen stay awake until you press ++Control+C++. Add `-t 3600` to stop after an hour.

To let the screen turn off as usual, use `caffeinate -i`. To keep the Mac awake only while it is connected to power, use `caffeinate -s`.

| | macOS | Lungo |
| --- | --- | --- |
| Keep the Mac and the screen awake | ✓ | ✓ |
| Stop after a set time | ✓ | ✓ |
| Let the screen turn off | ✓ | ✓ |
| Turn on and off from the menu bar or with a keyboard shortcut | × | ✓ |
| Turn off when you unplug the power adapter | ✓ | ✓ |

### How is it different from Amphetamine? {#how-is-it-different-from-amphetamine}
<!-- @faq.compares Amphetamine -->

Amphetamine is free and has many more features, like triggers that keep your Mac awake automatically, and keeping a MacBook awake with the lid closed. If you need those, use Amphetamine. Its last update was in November 2023.

Lungo has a few presets with good defaults, is made for the latest macOS, and supports Shortcuts and a URL scheme. With Lungo, I wanted a focused and simple app with great defaults.

## Scripting

You can control Lungo using anything that supports opening a URL with a custom scheme.

*Lungo also comes with support for Shortcuts. For example, on macOS 27, the “Adjust Time” action adds or subtracts time from the current countdown.*

> [!TIP]
> You can [run shortcuts from the command line](https://support.apple.com/guide/shortcuts-mac/run-shortcuts-from-the-command-line-apd455c82f02/mac).

### Integrations

- [lungo-cli](https://github.com/sindresorhus/lungo-cli): Command-line tool.
- [Raycast commands](https://github.com/raycast/script-commands/tree/master/commands#lungo)
	:: Raycast commands are not the same as plugins. [How to install commands.](https://github.com/raycast/script-commands#install-script-commands-from-this-repository)

### URL scheme {#custom-url-scheme}

For example, to activate Lungo for 10 minutes, run this terminal command:

```console
open --background 'lungo:activate?minutes=10'
```

#### Commands

- `lungo:activate?hours=1&minutes=30`
	:: Activate Lungo. The `hours` and `minutes` parameters are optional, and you can use one or both. Without them, Lungo uses the default duration you set in Lungo.
- `lungo:deactivate`
	:: Deactivate Lungo.
- `lungo:toggle?minutes=10`
	:: Activate or deactivate Lungo. It has the same parameters as `activate`.

*(Use [`lungo-cli`](https://github.com/sindresorhus/lungo-cli) if you need to get the active state)*

#### Examples

##### Shell

```sh
# Deactivate Lungo
open --background 'lungo:deactivate'

# Activate Lungo for 1 hour and 30 minutes
open --background 'lungo:activate?hours=1&minutes=30'

# Activate Lungo for 1 hour and 30 minutes (Alternative)
open --background 'lungo:activate?hours=1.5'

# Toggle Lungo with the default duration
open --background 'lungo:toggle'

# Toggle Lungo for 10 minutes
open --background 'lungo:toggle?minutes=10'
```

@Details(summary: "Node.js, Swift, AppleScript, and Python") {
##### Node.js

```js
import {execFileSync} from 'node:child_process';

execFileSync('open', ['--background', 'lungo:toggle']);
```

##### Swift

```swift
import Cocoa

let command = "lungo:toggle"

let configuration = NSWorkspace.OpenConfiguration()
configuration.activates = false
NSWorkspace.shared.open(URL(string: command)!, configuration: configuration)
```

##### AppleScript

```applescript
do shell script "open --background 'lungo:toggle'"
```

##### Python

```python
import subprocess

subprocess.run(['open', '--background', 'lungo:toggle'])
```
}
