---
title: 'Menu Bar Spacing'
subtitle: 'Customize the gap between menu bar items'
publicationDate: 2024-07-09
platforms: [
	'macOS'
]
gitHubDownload: {
	repository: 'sindresorhus/menu-bar-spacing-meta'
	file: 'Menu.Bar.Spacing.zip'
}
downloadCount: 39000
relatedApps: [
	'spaced'
]
olderVersions: [
	{
		version: '1.1.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/oicszj1rvnivv0wzqtsi0/Menu-Bar-Spacing-1.1.0-macOS-15-1771443121.zip?rlkey=5v0diy5fwpiut9lysc65ij333&raw=1'
	}
	{
		version: '1.0.1'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18203513/Menu.Bar.Spacing.1.0.1.zip'
	}
]
pressQuotes: [
	{
		quote: 'A free application called Menu Bar Spacing by developer Sindre Sorhus avoids all of this by changing the spacing between menu bar icons. […] it changes the spacing at the system level, so you can launch it once and never have to open it again.'
		source: 'Lifehacker'
		url: 'https://au.lifehacker.com/computing/6087/hack/this-app-lets-you-change-the-spacing-in-your-menu-bar'
		year: 2024
	}
]
feedbackNote: 'This no longer works on macOS 27 as Apple rewrote the menu bar and did not include the required hidden settings to adjust spacing. There is nothing I can do about this, unfortunately.'
---

Fit more items in your MacBook’s menu bar by making the gap between them smaller. On a large display, you can make the gap larger instead.

With a single run, the app applies changes permanently, allowing you to fit more apps into the menu bar. Reverting the changes is just as simple, done within the app.

<div>
	<style>@scope {
		:scope {
			margin-block: 1.75em;
			color: var(--primary-text);
			font: 600 .9375rem / 1.5 system-ui;
		}
		div {
			display: flex;
			align-items: center;
			gap: 16px;
			margin-block: .5rem;
			padding: .5rem 1rem;
			border-radius: .75rem;
			background: color-mix(in oklab, var(--accent) 15%, transparent);
		}
		div:first-of-type {
			gap: 8px;
		}
		div:last-of-type {
			gap: 26px;
		}
		span {
			margin-inline-end: auto;
		}
		svg {
			flex: none;
			width: 16px;
			height: 16px;
			fill: none;
			stroke: currentColor;
			stroke-width: 2;
			stroke-linecap: round;
			stroke-linejoin: round;
		}
	}</style>
	<div><span>Smaller</span><svg aria-hidden="true"><use href="/assets/icons.svg#coffee"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#moon"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#sun"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#star"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#mail"/></svg></div>
	<div><span>Default</span><svg aria-hidden="true"><use href="/assets/icons.svg#coffee"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#moon"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#sun"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#star"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#mail"/></svg></div>
	<div><span>Larger</span><svg aria-hidden="true"><use href="/assets/icons.svg#coffee"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#moon"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#sun"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#star"/></svg><svg aria-hidden="true"><use href="/assets/icons.svg#mail"/></svg></div>
</div>

> [!WARNING]
> This no longer works on macOS 27 as Apple rewrote the menu bar and did not include the required hidden settings to adjust spacing. There is nothing I can do about this, unfortunately.

> [!WARNING]
> Because of a [macOS 26 bug](https://github.com/feedback-assistant/reports/issues/679), third-party menu bar apps need to be relaunched before they show the correct spacing.

The app includes a Shortcuts action, enabling automated spacing adjustments for various scenarios.

> [!NOTE]
> The app only needs to run once to set the spacing. Then you can uninstall it, and the settings stay.

This app can potentially replace Bartender/Ice for some users. It also lets you fit more of my [menu bar apps](/apps/menu-bar) in your menu bar.

## Frequently Asked Questions {#faq}

### I can already do this from the command line, why should I use this app? {#i-can-already-do-this-from-the-command-line-why-should-i-use-this-app}

This app makes it simpler and it also makes it possible to see the changes without having to restart your computer first.

### Is it dangerous? {#is-it-dangerous}

No. The changes are easily reversible in the app.

### Do I need to keep the app running? {#do-i-need-to-keep-the-app-running}

No. You only need to run the app once to apply the changes.

### Is this a replacement for Bartender or Ice? {#is-this-a-replacement-for-bartender-or-ice}

It depends on your needs. If you primarily use those apps to fit more items in the menu bar, this app is a good alternative.

### Can it change the spacing of the left side of the menu bar? {#can-it-change-the-spacing-of-the-left-side-of-the-menu-bar}

No, this is not possible.

### iStat Menus disappeared when I moved the slider {#istat-menus-disappeared-when-i-moved-the-slider}

Menu Bar Spacing needs to relaunch all menu bar items for changes to take effect. iStat Menus may take a while to relaunch. If it doesn’t reappear, try moving the slider again. Restarting your computer will definitely fix it.

### Can you add more features? {#can-you-add-more-features}

No. This app is intentionally simple and focused.

### Can it have per-app configurations? {#can-it-have-per-app-configurations}

No. It applies globally only.

### Can I have different spacing for when I’m using the built-in display and when using a connected larger display? {#can-i-have-different-spacing-for-when-im-using-the-built-in-display-and-when-using-a-connected-larger-display}

No, not in the app. However, the app comes with an action for Shortcuts, so you could automate it. Create a shortcut for each display that uses the “Set Menu Bar Spacing” action. Then use Shortcuts automations to run them when a display connects.

> [!NOTE]
> The setting is global. Changing it will interrupt any ongoing screen recording or sharing, as it restarts some system processes to apply changes immediately.

### Why is this not on the App Store? {#why-is-this-not-on-the-app-store}

The app works by changing hidden system settings, which is not allowed on the App Store.
