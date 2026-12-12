---
title: 'Default Browser'
subtitle: 'Switch default browser from your menu bar'
publicationDate: 2025-01-13
platforms: [
	'macOS'
]
isMenuBarApp: true
gumroad: {
	id: 'default-browser'
	price: 6
}
releasesRepository: 'sindresorhus/default-browser-meta'
categories: [
	'browsers'
]
relatedApps: [
	'supercharge'
]
announcement: {
	text: 'Save 30% with the Power User Bundle: Default Browser, Shortcutie, and Supercharge'
	link: {
		url: 'https://sindresorhus.gumroad.com/l/power-user'
		text: 'Get the Bundle'
	}
}
sharedQuestions: [
	'not-in-app-store'
	'menu-bar-icons'
	'menu-bar-controlling-other-apps-indicator'
]
olderVersions: [
	{
		version: '1.1.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/u9c9gzh7l8jseuga9v2eg/Default-Browser-1.1.0-macOS-15-1771002988.zip?rlkey=37e8ck6g0x3pc3z132olqc8n9&raw=1'
	}
]
pressQuotes: [
	{
		quote: '[…] it makes it easy to quickly switch between browsers whether you’re testing them like me, you’re a developer testing code in different browsers, or you simply prefer certain browsers for certain tasks.'
		source: 'MacStories'
		url: 'https://www.macstories.net/reviews/default-browser-a-mac-menu-bar-utility-for-quickly-switching-browsers/'
		year: 2025
	}
	{
		quote: 'Sindre Sorhus is a serial indie app developer that specializes in creating niche apps that solve a particularly nagging problem in an often seamless way. Default Browser is one of my favorites […]'
		source: 'Lifehacker'
		url: 'https://lifehacker.com/tech/finally-an-easier-way-to-change-your-default-browser-on-mac'
		year: 2025
	}
]
feedbackNote: '[Focus Filters are broken on macOS 26.5 and later.](https://developer.apple.com/forums/thread/826766) Only Apple can fix this.'
---

Change the default browser of your Mac from your menu bar or with a keyboard shortcut, or let your Focus mode or the Shortcuts app change it for you.

Useful if you use one browser for work and another for everything else.

Unlike similar apps, this one actually changes the system default browser (and without a prompt).

**Features**

- Set the system default browser
- Choose which browsers are shown in the menu
- Hide menu bar icon
- Show the default browser’s icon in the menu bar
- Keyboard shortcut to show the menu
- Shortcuts app integration <section:shortcuts>
- [Focus Filter](#focus-filter) to automatically switch browser based on [Focus mode](https://support.apple.com/guide/mac-help/mchl613dc43f/mac#mchl49b73d04)

Switching the default browser is also a feature of my [Supercharge](/supercharge) app.

## Tips

### Browser selector

Set a keyboard shortcut to open the menu. Once open, select a browser by pressing its number key or navigate using the arrow keys.

### Launch browser

Hold the Option key and click a browser in the menu to open it, rather than setting it as the default.

### Switch to specific browser with keyboard shortcut {#keyboard-shortcut-set-browser}

Create a [shortcut in the Shortcuts app](https://support.apple.com/guide/shortcuts-mac/intro-to-shortcuts-apdf22b0444c/mac) for each browser using the “Set Default Browser” action, then assign a keyboard shortcut to the shortcut.

### Automatically switch browser based on a trigger {#auto-switch-browser}

The triggers could be: time of day, Wi-Fi network, Focus mode, etc.

For example, set up automatic browser switching between work and personal use through the Shortcuts app. Create two shortcuts using the “Set Default Browser” action, one for each browser. Then use Shortcuts automations to run these shortcuts based on time of day or Wi-Fi network. The Wi-Fi trigger is particularly useful for office workers, as it switches browsers automatically when you connect to your work network.

Use the [Focus Filter](#focus-filter) to switch browser based on the active Focus mode.

## Frequently Asked Questions {#faq}

### The app does not show up in the menu bar {#the-app-does-not-show-up-in-the-menu-bar}

[Try the steps in the general FAQ](/apps/faq#app-not-showing-in-menu-bar)

You may also have disabled the “Show menu bar icon” setting, which hides the menu bar icon. Launch the app again to show the menu bar icon.

### The app says it needs “System & App Protection Override” access {#system-access}

Default Browser needs this access to confirm the macOS dialog that asks whether to change the default browser. On macOS 27.3 and later, macOS no longer asks for this access, so you must add the app yourself. [Follow these steps](/apps/faq#device-control-access), and choose “Override System Protections”, not specific apps.

### Can it support rules for which browser to use for certain URLs? {#rules-support}

Features like rules require the app to intercept and forward URLs by acting as the default browser. This app simply changes the default browser. Check out my [Velja](/velja) app for rules and more.

### Can it support browser profiles? {#browser-profiles}

No, this app simply changes the default browser. Check out my [Velja](/velja) app for browser profiles.

With the exception of Orion, which implements profiles as separate apps.

### Can macOS do this without an app? {#built-in}

Yes. Go to “[System Settings › Desktop & Dock](x-apple.systempreferences:com.apple.Desktop-Settings.extension)”, and change “Default web browser”.

| | macOS | Default Browser |
| --- | --- | --- |
| Change the default browser | ✓ | ✓ |
| Change it from the menu bar or with a keyboard shortcut | × | ✓ |
| Change it without a confirmation prompt | × | ✓ |
| Change it automatically with the Shortcuts app | × | ✓ |

### How is it different from your Velja app? {#how-is-it-different-from-your-velja-app}
<!-- @faq.compares Velja -->

[Velja](/velja) works by acting as a browser and forwarding URLs to other browsers, enabling features like rules, interactive browser prompt, desktop app handling, and URL tracking parameter cleaning. This app is simpler: it just changes the system default browser directly.

### I already own Supercharge. Does this offer any benefits over its browser switcher feature? {#supercharge}
<!-- @faq.compares Supercharge -->

Compared to the browser switcher in [Supercharge](/supercharge):

- Default browser app icon in the menu bar.
- Larger app icons in the menu.
- Keyboard shortcut to show the menu.
- Number key selection for browsers in the menu.

### Can the default browser change based on the macOS desktop Space I’m in? {#macos-spaces}

No. macOS does not expose the active [Space](https://support.apple.com/guide/mac-help/work-in-multiple-spaces-mh14112/mac) to apps, so the app cannot detect or react to it. You can instead automate switching with Focus Filters or Shortcuts (see [tips](#tips)).

## Scripting

### Shortcuts

The app comes with support for the Shortcuts app. It provides these actions:

@ShortcutsActions {
- Set default browser to `Browser`
- Get the default browser
}

For example, you could use Shortcuts automations to switch to a certain browser at a [specific time of the day](#auto-switch-browser), or maybe when joining a specific Wi-Fi network.

### Focus Filter

The app includes a [Focus Filter](https://support.apple.com/guide/mac-help/mchl613dc43f/mac#mchl49b73d04) to automatically switch the default browser based on the Focus mode. Enable it in “[System Settings › Focus](x-apple.systempreferences:com.apple.Focus-Settings.extension)”.

Focus Filters are [broken on macOS 26.5 and later](https://developer.apple.com/forums/thread/826766) because of a macOS bug.

### Events

The [distributed notification](/apps/faq#distributed-notifications) `com.sindresorhus.defaultBrowserDidChange` is emitted when the default browser is changed from the app or the Shortcuts action.
