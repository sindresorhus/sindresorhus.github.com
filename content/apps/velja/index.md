---
title: 'Velja'
subtitle: 'Powerful browser picker'
description: 'A browser picker for Mac. Open Google Meet links in Chrome, Figma links in the Figma app, and work links in your work profile, or pick a browser from a prompt.'
publicationDate: 2022-04-21
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 1607635845
downloadCount: 130000
hasSentry: true
categories: [
	'browsers'
]
relatedApps: [
	'default-browser'
]
trial: {
	url: 'https://www.dropbox.com/scl/fi/4qmbgqvgr5x3oiupm7ekz/Velja-3.2.4-trial-1789044969.zip?rlkey=vwh6ptvawi4sn5oh7sh7lmssg&raw=1'
}
sharedQuestions: [
	'menu-bar-icons'
	'tracking-parameters'
]
olderVersions: [
	{
		version: '3.0.1'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/r29c600toa048kwutn9h1/Velja-3.0.1-macOS-15-1770405022.zip?rlkey=t5vgfdoy5875j4eef74ifew5l&raw=1'
	}
	{
		version: '2.0.14'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18629080/Velja.2.0.14.-.macOS.14.zip'
	}
	{
		version: '1.16.4'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/14577839/Velja.1.16.4.-.macOS.13.zip'
	}
	{
		version: '1.12.4'
		macOS: '12'
		url: 'https://github.com/sindresorhus/meta/files/10895250/Velja.1.12.4.-.macOS.12.zip'
	}
]
pressQuotes: [
	{
		quote: 'If you ever need to use more than one browser on your Mac, you need to try Velja, a utility that lets you control which links open in which browsers.'
		source: 'Lifehacker'
		url: 'https://lifehacker.com/download-this-app-if-you-use-multiple-browsers-on-your-1850083609'
		year: 2023
	}
	{
		quote: 'Velja is a must-have Mac app if you use multiple browsers.'
		source: 'Cult of Mac'
		url: 'https://www.cultofmac.com/reviews/best-mac-utilities'
		year: 2025
	}
	{
		quote: "Velja is a browser and app picker for Mac that lets you open links in your preferred browser or native apps. It works by tricking macOS into believing it's the default browser, which allows it to push the link you click on to a different browser or a site's desktop app."
		source: 'How-To Geek'
		url: 'https://www.howtogeek.com/how-to-open-links-in-a-different-browser-mac/'
		year: 2024
	}
	{
		quote: 'On a recent episode of the Mac Geek Gab, listener John sent in a suggestion to try an app called Velja from open source developer Sindre Sorhus, which was described as a browser picker. I decided to go check it out and I am pleased to say that this app solves some real problems.'
		source: 'Podfeet Podcasts'
		url: 'https://www.podfeet.com/blog/2022/11/velja/'
		year: 2022
	}
	{
		quote: 'Sindre Sorhus offers Velja, a solution that lets you juggle all these browsers.'
		source: 'Compétence Mac'
		translatedFrom: 'French'
		url: 'https://competencemac.com/macos-ouvrez-un-lien-dans-nimporte-quel-navigateur-web-installe/'
		year: 2024
	}
]
feedbackNote:
	'''
	**If you are on macOS 27, to use browser profiles, you need to allow access to browsers in “[System Settings › Privacy & Security › Files & Folders › Velja](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_FilesAndFolders)”.**


	[Can you support Safari profiles?](/velja#safari-profiles)

	[Can you support Dia profiles?](/velja#dia-profiles)

	[Support for opening links directly in Slack is not possible.](/velja#slack)

	**If you’re requesting an addition to the “Apps” list, [please read this](/velja#builtin-apps-requests).**

	If you are missing a browser in the browser prompt, ensure you have enabled it in the “Shown browsers” setting. Also try restarting your computer.
	'''
---

Open each link in the right browser, profile, or app, automatically, or pick one from a prompt when you hold ++Fn++.

Google Meet links can open in Chrome, Figma links in the Figma app, and links from Slack in your work profile.

@Feature(title: "Open each link in the right place", label: "Rules") {
	Make a rule for a website or for the app you click links in, and choose the browser, browser profile, or app that opens them. Some links need no rule at all: Velja can open Google Meet links in Chrome, and Zoom, Microsoft Teams, and Figma links in their desktop apps. <guide:open-links-in-specific-browser-mac>

	| When you click | Velja opens it in |
	| --- | --- |
	| A Google Meet link | Chrome |
	| A Figma link | The Figma app |
	| A link in Slack | Chrome, with your “Work” profile |
	| Any other link | Safari |
}

@Feature(title: "Pick a browser when you click", label: "Browser prompt") {
	Velja can show a prompt with your browsers for all links, only for links from some apps, or only when you hold ++Fn++ while you click. Press a key to pick a browser. ++Command++-click a browser to always open that website there. <guide:browser-picker-mac>

	![The Velja prompt with four browsers, each with a number to press](screenshot2.jpg)
}

@Feature(title: "Keep work and personal browsing apart", label: "Profiles") {
	Choose a browser profile anywhere you choose a browser: [as the default](guide:open-links-in-chrome-profile-mac), in the prompt, or in a rule. Send work links to your work profile and everything else to your personal one. Private windows work the same way, so you can open external links privately in Firefox or Chrome.

	See which browsers support [profiles](#supported-browsers-for-profiles) and [private windows](#supported-browsers-for-private-browsing). <guide:open-links-in-chrome-profile-mac>
}

### Get started

@Steps {
1. Open Velja and click “Get Started”. Velja works by being the default browser, so it asks to become it.
1. Choose the browser that opens your links in “Primary Browser” in the menu bar menu.
1. Optionally, add a rule in “Settings › Rules”, like Google Meet links in Chrome.
}

### Example use cases

- Use Safari as your primary browser but open Google Meet links in Chrome
- Open links to figma.com directly in the Figma desktop app
- Open links to the internal company website in Firefox
- Open Zoom meeting invitations directly in the desktop Zoom app
- Open all links clicked in the Slack app in your Chrome work profile

### Supported browsers

Any browser.

### Supported browsers for profiles {#supported-browsers-for-profiles}

- Chrome *(and Beta, Canary, Dev)*
- Edge *(and Beta, Canary, Dev)*
- Brave *(and Beta, Nightly)*
- Brave Origin *(and Beta, Nightly)*
- Vivaldi *(and Snapshot)*
- Chromium
- [Comet](https://comet.perplexity.ai)
- [Helium](https://helium.computer)
- Thorium
- Wavebox
- Firefox *(and Firefox Nightly, Firefox Developer Edition)*
	:: Only [new-style profiles](https://support.mozilla.org/en-US/kb/profile-management), not ones created with `about:profiles`. [How to migrate.](#firefox-migrate-profiles)
- Zen
	:: Only [new-style profiles](https://support.mozilla.org/en-US/kb/profile-management), not ones created with `about:profiles`. [How to migrate.](#firefox-migrate-profiles)

Not supported: [Safari](#safari-profiles), [Dia](#dia-profiles), Arc, and Opera.

### Supported browsers for private browsing {#supported-browsers-for-private-browsing}

- Chrome *(and Beta, Canary, Dev)*
- Edge *(and Beta, Canary, Dev)*
- Brave *(and Beta, Nightly)*
- Brave Origin *(and Beta, Nightly)*
- Vivaldi *(and Snapshot)*
- Chromium
- Opera *(and Beta, Developer, GX)*
- Firefox *(and Firefox Nightly, Firefox Developer Edition)*
- Zen
- LibreWolf

Safari is not supported built-in, but can be supported with [Safari-Private](https://github.com/sindresorhus/Safari-Private).

## Tips

@Chips(label: "Tips") {
- [Prompt](#prompt)
- [Prompt shortcuts](#prompt-shortcuts)
- [Copy URL](#copy-url)
- [Alternative browser](#alternative-browser-rules)
- [Links from an app](#app-rule)
- [Run a shortcut](#shortcut-rule)
- [Transform URLs](#global-url-transformation)
- [Extension to another browser](#extension-to-browser)
- [Private window](#private-window)
- [Multiple URLs](#open-multiple-urls)
- [Website-wrapper apps](#website-wrapper-app)
- [Default browser](#open-default-browser)
- [System services](#macos-services)
- [Browser extensions](#browser-extensions)
- [Current website](#current-website)
- [Links from a browser](#browser-links)
- [Launch browsers](#launch-browsers)
- [Browser profiles](#profile-rule)
- [Switch by time or place](#automatic-switch)
- [Miscellaneous](#miscellaneous)
}

### Prompt {#prompt}

Instead of showing the browser prompt by default, you could set it as the alternative browser, which would make it show when you hold the ++Fn++ key while clicking a link.

You could also create a custom rule and select “Prompt” as the browser. For example, you could only show the prompt when clicking links in the Slack app.

If you want to open a link in the background, press ++Control++ when selecting a browser in the prompt. [Known issue.](#chrome-background-bug)

### Prompt shortcuts {#prompt-shortcuts}

While showing the browser prompt, you can press ++Option++ to show buttons to copy or share the link. Or press ++Shift++ or ++Command+C++ to quickly copy the link.

Assign a custom letter to each browser in the “Shown Browsers” list to pick it directly by key while the prompt is open.

Press ++Control+Tab++ / ++Control+Shift+Tab++ or arrow keys to cycle through browsers. Press ++Return++ or ++Space++ to select one.

++Command++-click a browser to create a rule that always opens the current domain in that browser. You can also right-click a browser for more options, including creating a rule and opening in a new window (if supported by the browser).

### Copy URL {#copy-url}

Select “Copy” as the browser to copy links to the clipboard instead of opening them. You can use it as your primary browser, as your alternative browser, or in a custom rule. For example, a rule could copy links clicked in Slack instead of opening them.

In the browser prompt, see the above tip.

You can also have “copy URL” as a browser choice in the prompt by installing [this app](https://github.com/sindresorhus/Copy-URL).

### Apply rules when using the alternative browser {#alternative-browser-rules}

By default, holding the alternative browser modifier while clicking a link skips your rules and opens the link in the alternative browser. If you would rather have your rules still apply, enable “Apply rules to alternative browser” below the alternative browser setting in the “Browsers” pane. Links matching one of your rules then open according to the rule, and only the remaining links open in the alternative browser. Rules set to open in the “Default” browser open in the alternative browser instead. The “Apps” settings are not applied, as you asked for a browser.

### Open links clicked in a specific app in a specific browser {#app-rule}

For example, to open all links you click in Slack in Chrome:

1. Open the Velja settings and go to the “Rules” pane.
2. Create a new rule and give it a name.
3. Select the browser to open. You can even choose a specific Chrome profile.
4. Create a new “Source Apps” matcher and select the app you want. For example, Slack.
5. Click “Save”.

### Run a shortcut for a link {#shortcut-rule}

A rule can run a shortcut instead of opening a browser, for example to save the link to a reading list. In the rule, choose “Shortcut” in “Open in”, and then choose the shortcut.

The shortcut gets the link and details about it, like the app that the link was clicked in. Use the “Parse Velja Shortcut Context” action in the shortcut to get them.

### Transform URLs before matching rules {#global-url-transformation}

In the “Advanced” settings, enable “Transform all URLs before matching rules” to run JavaScript on every link before custom rules are matched. Velja first resolves known redirect wrappers and applies enabled short URL expansion and tracking parameter removal. It then runs your script, and rules match against the resulting URL.

This is useful when an app wraps the destination in a redirect or link guard that Velja does not already recognize. The script can extract the actual destination so Velja can choose a browser based on it.

This differs from the “Transform URL” option inside a rule. A rule’s transformation runs only after that rule has matched, so it cannot affect which rule is selected.

Keep the [log window](#debug) open while testing. It records whether the global script changed the URL, made no changes, or failed. Failures include the transformation error and input URL. If the script fails, Velja continues matching rules with the URL from before the script ran.

### Using the Velja browser extension to open links directly in another browser {#extension-to-browser}

To open links from one browser to another when clicking the Velja browser extension icon without seeing a prompt:

1. Go to Velja’s Advanced settings and disable “Force show prompt when opening from browser extension”
2. Create a new rule:
	- Choose your target browser in “Open in”
	- Add your source browser in “Source Apps”

For example, clicking the Velja extension icon in Safari should now open the link directly in Firefox.

### Open links in a private/incognito window {#private-window}

Select a destination such as **Firefox (Private)** or **Chrome (Private)** in Velja’s browser picker. You can use it as your primary browser to open external links privately, as your alternative browser, or in a custom rule for specific websites or source apps. <guide:open-links-in-private-window-mac>

To show private destinations in the browser prompt and menu, enable them in “Settings › Browsers › Shown Browsers”. For occasional use, right-click a supported browser in the prompt and choose “Open in Private Window”.

[See supported browsers.](#supported-browsers-for-private-browsing) The browser chooses which profile to use; selecting a specific profile and forcing a new window are not supported. The browser may reuse an existing private window.

For Safari, use [Safari Private](https://github.com/sindresorhus/Safari-Private).

### Open multiple URLs {#open-multiple-urls}

If you have a document with many URLs you want to open, select them, right-click, go to “Services”, and click “Open URLs with Velja”. [More about the system services.](#macos-services)

### Open links in a website-wrapper app {#website-wrapper-app}

Let’s say you have generated a website wrapper app for facebook.com using an app like [Unite](https://www.bzgapps.com/unite) or [Coherence](https://www.bzgapps.com/coherence), and you want all links to Facebook to go to this app instead of your browser:

1. Open the Velja settings and go to the “Rules” pane.
2. Create a new rule and give it a name.
3. Select the website wrapper app in the “Open in” field.
4. Create a new “URL Matchers” matcher and write “facebook.com” in the “Match” field.
5. Click “Save”.

### Open default browser {#open-default-browser}

You can use the [“Open Default Browser” shortcut](https://www.icloud.com/shortcuts/c0104150c4054ff2a577237056aad083) to open the default browser.

### System services {#macos-services}

The app comes with [system services](https://macreports.com/what-is-the-services-menu-in-macos/) to open URLs with Velja. This lets you open URLs with Velja from anywhere.

For example, select some text with URLs, right-click, go to “Services”, and click “Open URLs with Velja”.

When you right-click a link in Chrome, the service gets only the title of the link, not the URL. Please star [the Chrome issue about links sent to services](https://issues.chromium.org/issues/40839891).

If you want to force the browser prompt, you can either press ++Option++ when activating the service or use the “Open URLs with Velja Prompt” service.

If you want to force the link to open in the background, press ++Shift++ when activating the service. [Known issue.](#chrome-background-bug)

*You may have to enable the service in “[System Settings › Keyboard › Keyboard Shortcuts… › Services](x-apple.systempreferences:com.apple.Keyboard-Settings.extension)”.*

### Browser extensions {#browser-extensions}

- Safari
	:: Built-in. Turn it on in the Safari settings.
- [Chrome](https://chrome.google.com/webstore/detail/velja/gpipdgcamiclkcomcnogmlfpalggmcmk)
	:: Also works in Edge, Brave, and other Chromium-based browsers.
- [Firefox](https://addons.mozilla.org/firefox/addon/velja/)

### Open the current website in a different browser {#current-website}

For example, you are surfing a website in Safari and want to open it in Chrome.

You could enable the Velja browser extension and then click the toolbar icon in your browser to show the Velja browser prompt.

You could also show the browser prompt when pressing a keyboard shortcut:
- Add the [“Open Safari URL in other browser” shortcut](https://www.icloud.com/shortcuts/6c2d3793f101447dad449e83bde8d967).
	:: If your browser is not Safari, change the app name in the shortcut.
- Add a keyboard shortcut to the shortcut config.
- Pressing the configured keyboard shortcut will now show the browser prompt.

If you want to open the website in a specific browser directly instead of showing the browser prompt, add the [“Open Safari URL in Arc” shortcut](https://www.icloud.com/shortcuts/d3f833d1a1334d169ccefe26fa0ec240) instead, and change Arc to your browser in the shortcut. Arc stops working on 22 December 2026.

### Open links clicked in a browser or PWA in a specific browser {#browser-links}

Velja generally cannot handle links clicked in a browser because browsers don’t notify the system about it. However, there is a workaround. Install the [Redirector browser extension](https://rxliuli.com/project/redirector/) and make a rule in that extension to open links in Velja. Here’s an [example rule](https://www.dropbox.com/scl/fi/nlfz76zbfd2fy0sg2ebz1/rules-1750189056.json?rlkey=32vbyznt3051ibd1lhbafbhtb&raw=1) (import it into the Redirector extension) that opens certain URLs clicked in a browser in Velja.

<!-- Velja generally cannot handle links clicked in a browser because browsers don't notify the system about it. However, there is a workaround. Install the [Redirector browser extension](https://rxliuli.com/project/redirector/) and make a rule in that extension to open links in Velja. Here's an [example rule](https://www.dropbox.com/scl/fi/s99bdxvbypar0nj2v8pj5/Redirector-1702989917.json?rlkey=fey4cs3wxuln528wkb5ai75u5&raw=1) (import it into the Redirector extension) that opens all links clicked in a browser in Velja. This could be useful if you need to open all links from a browser PWA in a specific browser. -->

For Chrome, you can run the following commands in the Terminal app to ensure that these types of links always open in the associated app:

```console
defaults write com.google.Chrome URLAllowlist -array-add 'velja:*'
defaults write com.google.Chrome ExternalProtocolDialogShowAlwaysOpenCheckbox -bool true
```

And for Edge:

```console
defaults write com.microsoft.Edge URLAllowlist -array-add 'velja:*'
defaults write com.microsoft.Edge ExternalProtocolDialogShowAlwaysOpenCheckbox -bool true
```

For other Chrome-based browsers, replace `com.google.Chrome` with their bundle identifier in the above commands.

### Launch browsers from Velja menu {#launch-browsers}

Hold the ++Option++ key when clicking a browser in the Velja menu to launch it instead of setting it as the current browser. You can also press ++Option+1++ through ++Option+9++ to quickly open a browser by its position in the list. This even works with browser profiles.

### Open certain URLs in a specific browser profile {#profile-rule}

1. Open the Velja settings.
2. Go to the “Browsers” tab and grant access to browser profiles.
3. Go to the “Rules” tab.
4. Click “+”.
5. Choose a browser profile in “Open in”.
6. Click “+” for the “URL Matchers”.
7. Define a pattern that matches the URLs you want to match.
8. Click “Save”.

Chrome’s AppleScript support does not know about profiles. Please star [the Chrome issue about AppleScript and profiles](https://issues.chromium.org/issues/40962200), as a fix would help Velja users.

### Automatically switch browser or browser profile based on time, location, or Focus mode {#automatic-switch}

Say you use different browser profiles for work and home and want them to switch automatically. This is a good use for the Shortcuts app. Create a shortcut with the “Set Default Browser” action that sets the browser profile to the one you want at home and another for work. Then use Shortcuts automations to run these shortcuts at specific times, or based on your Focus mode if you have one for work. You could even run the shortcuts based on Wi-Fi name, which may be easier than defining work times if you work from an office.

### Miscellaneous {#miscellaneous}

- In the Velja menu, you can click “History” to directly open the history window.
- In “Settings › Advanced”, set a keyboard shortcut to open the copied link in your primary browser, and one for your alternative browser.
- In “Settings › Extras”, turn on “Force opened links to be HTTPS” to open `http://` links that no rule handles with HTTPS, except local addresses. You can also turn on “Remove leading ‘mailto:’ when copying email addresses”.

## Frequently Asked Questions {#faq}

### The app does not show up in the menu bar {#the-app-does-not-show-up-in-the-menu-bar}

[Try the steps in the general FAQ](/apps/faq#app-not-showing-in-menu-bar)

You may also have disabled the “Show menu bar icon” setting, which hides the menu bar icon. Launch the app again to reveal the menu bar item for 5 seconds.

### Can I assign single-letter shortcuts to browsers in the prompt? {#can-i-assign-single-letter-shortcuts-to-browsers-in-the-prompt}

Yes. In “Settings › Browsers”, open “Shown Browsers” and assign a **Prompt Shortcut** (`a`–`z`) to each browser. This enables one-key selection, for example `s` for Safari, `c` for Chrome. When the prompt is shown, press the key to open instantly.

If no shortcut is set, browsers are selected by their number in the list.

### Why is the app suddenly paid? It used to be free. {#why-is-the-app-suddenly-paid-it-used-to-be-free}

While I love making free apps that are available to anyone, the high volume of support requests became unsustainable. After providing Velja for free for 3 years with 130K downloads, I made the decision to make it paid. This isn’t about revenue. It’s about managing my time more effectively by reducing the support burden to a sustainable level.

### Can this app be available on Setapp? {#setapp}

Setapp curates apps based on demand, so if you’d like to see this app on Setapp, [email them](https://support.setapp.com/hc/articles/4950254561052-How-to-contact-Setapp-team#:~:text=to%20your%20issue.-,Send%20an%20email,%3A%20support%40setapp.com.) and request its inclusion.

### Can Velja route mailto links to a specific email app? {#mailto}

No. Velja handles browser links (URLs). For routing mailto links to different email apps or webmail services, check out my [Mailway](/mailway) app.

### Velja does not work {#velja-does-not-work}

First, make sure that the problem is Velja. Go to “[System Settings › Desktop & Dock](x-apple.systempreferences:com.apple.Desktop-Settings.extension)” and change the “Default web browser” setting to Safari. Then try clicking the link again. If the problem persists, it’s not caused by Velja.

**I clicked a link in a browser**

Velja is not able to handle links clicked inside a browser. However, Velja comes with a Safari extension which you can enable in the Safari settings. You can then click the toolbar icon to open the current page with Velja or right-click a link to open it with Velja. There are also [extensions for other browsers](#browser-extensions).

If you use a browser where Velja does not have a browser extension, you could also right-click the link and use the share extension \* or copy the link and then click “Open URL from Clipboard” in the Velja menu, or press its keyboard shortcut (set it in “Settings › Advanced”).

\* *Chrome (and Edge, Brave, etc.) does not have a “Share” item in its context menu. Please [star this issue](https://bugs.chromium.org/p/chromium/issues/detail?id=916291).*

Velja also comes with a [system service](#macos-services), but it only works with selected text. Neither Safari ([issue](https://github.com/feedback-assistant/reports/issues/304)) nor Chrome ([issue](https://bugs.chromium.org/p/chromium/issues/detail?id=1325557)) sends a right-clicked link to a system service.

**The prompt does not show**

Make sure you didn’t click the link in a browser. See above.

**I clicked a link in VS Code**

VS Code may be set to not use the system default browser. Because of this, Velja is not used. Delete the `workbench.externalBrowser` setting in VS Code if it’s set.

**I clicked a short URL**

If the link is a [short URL](https://en.wikipedia.org/wiki/URL_shortening), make sure the “Expand redirect and short URLs” setting is enabled and the URL shortening service is either in the built-in list or added by you. Velja is only able to do its matching when it receives the resolved URL.

**I clicked a button in the Dropbox app**

This is either a macOS or Dropbox bug. Velja simply opens what it receives, but what it receives has incorrect permissions. When you click a button in Dropbox to open it on the web, it doesn’t actually open the URL directly, but instead writes an HTML file (which redirects to the final URL) to a temporary directory. I’m not sure why it does this, but it’s likely the cause of the issue.

**It did not respect my rule that uses a “source app” condition**

Ensure Velja correctly identifies the source app where the link was clicked. To check, enable the history setting (in the “Advanced” settings tab), click a link, and confirm the correct source app appears in the history screen.

If the URL was opened using the `open` command-line tool, it may not work as expected because `open` closes before Velja can capture the app name. To work around this, use the following command:

```console
timeout 0.5 open --wait-apps "https://sindresorhus.com/velja"
```

Some apps use the `open` command-line tool internally, and they will unfortunately also not be detected.

In short, if the source app does not show up in the history, there isn’t anything Velja can do about it.

Known apps where Velja cannot reliably identify the source:
- Terminal apps
- AWS VPN Client

### The browser opens, but not the link {#browser-opens-without-link}

The browser most likely opened the link in a window you cannot see. Browsers open links from other apps in their most recently used window, which could be a private window, a minimized window, a window on another desktop or in full screen, or a window that belongs to another profile. Check the browser’s “Window” menu, close the windows you don’t need, and try again. The [log](#debug) shows which browser Velja opened the link in.

### Why is my custom rule not matching? {#custom-rule-problem}

Make sure you have added a “Sample URL” to the rule to confirm your match pattern is correct.

Open the log (in the menu bar “More” menu) to see which rules matched and how URLs were transformed. This is the easiest way to understand what Velja did with a URL. See also [how to see what URL Velja received](#debug) for more debug info.

When an enabled global URL transformation script runs, the log records whether the script changed the URL, made no changes, or failed. When rule matching runs after a change, rules match against the URL on the right side of the “Global URL transformation changed the URL” entry, not the URL on the left. [Learn more about global URL transformation.](#global-url-transformation)

If your rule uses a “source app” condition, make sure Velja correctly identifies the source app (see the FAQ entry on that). If the link is a short URL, make sure the “Expand redirect and short URLs” setting is enabled.

Some apps use a redirect URL for tracking purposes. Velja has built-in support for a lot of redirect services and it also tries to resolve URLs to their final destination. However, some redirects cannot be resolved by Velja. This is the case with some links clicked in Slack as they require the login token to be able to redirect. There is unfortunately nothing I can do about that.

If the redirect URL contains the destination URL (usually in a search parameter), contact me and I will add support for it.

### Tracking parameters are not removed {#tracking-parameters-not-removed}

First, make sure the setting to remove tracking parameters is enabled.

If the clicked/copied link is a short URL, Velja is only able to remove the tracking parameters if the “Expand redirect and short URLs” setting is enabled and it’s a known short URL service or you added the short URL service in the “Advanced” settings pane.

The app contains a list of tracking parameters to remove, but there may be site-specific tracking parameters it doesn’t know about. If you encounter any tracking parameters not being removed, [let me know](/feedback?product=Velja&referrer=Website-FAQ) and I’ll add support for them.

### Can you add support for this browser? {#add-browser}

Velja automatically retrieves all browsers on your computer. There is no manual list of browsers. If some browser is not showing up, make sure it’s in the `/Applications` folder and not in the `~/Applications` folder.

### Can you add another app to the “Apps” settings? {#builtin-apps-requests}
<!-- @faq.pinned 5 -->

**I’m not currently accepting more apps.**\
However, if the app supports a custom URL scheme to open links in the app, you could create a custom rule in Velja and use the “transform URL” feature to rewrite the URL to the custom URL format the app accepts. You could ask AI for help with this.

I’m happy to consider requests (but read the below first). [Submit here.](/feedback?product=Velja&referrer=Website-FAQ) *(Include a link to the app and what behavior you expected)*

> [!NOTE]
> This is about opening a link in a specific app. If you want to open a link **from** a specific app, just use the rules feature in the settings (it supports any app).

*If this is about opening a specific website (for example, Google Sheets) in a specific browser, you should use the rules feature instead (the “Rules” tab in the settings). You can easily make a rule for any website.*

*If this is about opening a specific website like Facebook in an app-wrapped website generated with something like Unite or Coherence, it’s better to just add support yourself. You can use the rules feature for this. For example, write “facebook.com” as the domain and select the website wrapper app you generated.*

However, some apps are not feasible:
- Slack
	+ [Explanation.](#slack)
- Cisco Webex
	+ *[Comment here](https://github.com/johnste/finicky/discussions/228) if you know how to do this.*
- [MURAL](https://mural.co)
	+ The app has no support for opening URLs from the web version.
- [GitHub Desktop](https://github.com/desktop/desktop)
	+ The app only accepts a link to a repo to clone. This is not very useful in practice.
- Monday.com
	+ The app does not accept any links.
- Todoist
	+ Only supports opening links to a todo item and it only works when the app is already running.
- Craft.do
	+ The app does not accept any links. It does accept [custom URL scheme](https://support.craft.do/hc/articles/360020168838-Using-URL-Scheme) links, but I’m not interested in having to maintain more code to transform URLs in Velja when the services should just handle it themselves in their desktop apps.
- [Indigo](https://apps.apple.com/app/id6763755310) (Mastodon and Bluesky client)
	+ The app does not accept Mastodon links.

And some apps do not need special support because they already support [universal links](https://developer.apple.com/ios/universal-links/):
- ChatGPT
- [Quip](https://quip.com)
- Maps (the built-in app)
- Overcast

*Universal links also prevent Velja from letting you open a link in the browser instead of the app. [Possible workaround.](https://lapcatsoftware.com/articles/universal-links2.html)*

If your favorite service is in the above list, I would recommend contacting them and asking them to support opening a link directly in their app. That means being able to run the command `open -a AppName https://foo.com/link-to-project-or-meeting`.

### ClickUp with a custom workspace subdomain {#clickup-custom-subdomain}

ClickUp Enterprise workspaces can have a custom subdomain (like `acme.clickup.com`). If your workspace uses one, [let me know](/feedback?product=Velja&referrer=Website-FAQ) and I’ll add built-in support for it.

In the meantime, you can use a custom rule with the “Transform URL” feature to rewrite the URL. Set the URL matcher to your subdomain and use this script:

```js
$.url.href = 'clickup://' + $.url.pathname.slice(1) + $.url.search;
```

Then set “Open in” to your default browser. macOS will route the `clickup://` URL to the ClickUp desktop app.

### Can Velja override Universal Links? {#can-velja-override-universal-links}

No. There is a way to do it, but it requires a special entitlement from Apple. I applied for it years ago and haven’t heard anything.

There are some ways to [disable Universal Links](https://mjtsai.com/blog/2022/04/19/disabling-universal-links/).

### How can I add a browser profile to the prompt? {#how-can-i-add-a-browser-profile-to-the-prompt}

First, make sure you grant access to profiles in the settings and then enable them in the “Shown Browsers” setting.

### Browser profiles are not working {#profiles-not-working}
<!-- @faq.keywords permission access unticked disabled files folders -->

On macOS 27, the browser can untick itself in “[System Settings › Privacy & Security › Files & Folders › Velja](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_FilesAndFolders)”, and browser profiles then stop working. To fix it, select Velja in that list and press “-” to remove it. Then go back to Velja and open the System Settings again from there. Velja is added again and the access works.

### Why don’t Brave profiles show avatars in Velja? {#brave-profile-avatars}
<!-- @faq.keywords icon image custom -->

Brave exposes its built-in avatars as Chromium theme resources such as `brave://theme/IDR_PROFILE_AVATAR_*`, rather than standalone profile-image files. Velja currently doesn’t read those resources, so it falls back to the profile name and initials. Brave also doesn’t currently allow custom profile images. See [this Brave community discussion](https://community.brave.app/t/cannot-set-custom-profile-avatar-in-brave-inconsistent-with-other-chromium-based-browsers/651521) for more information.

### How can I open specific URLs in a Safari PWA (website added to the Dock)? {#safari-dock-app}

Websites added to the Dock from Safari are just normal apps located in `~/Applications`. You could create a custom rule to match certain URLs and have them open in one of these web-wrapper apps.

### Why do some links from a Safari web app open in another browser? {#safari-web-app-links}

Safari web apps may send links outside their website, including some download links, to the default browser. Velja avoids automatically sending them back to the same app to prevent a loop.

For these links, set your Velja rule’s “Open in” field to Safari, Chrome, or another regular browser instead of the web app.

### How can I open specific URLs in a Chromium browser PWA? {#chromium-pwa}

Velja supports opening specific URLs in Chromium PWAs (Chrome, Edge, Brave, etc.). This requires the “open.sh” helper script to be set up (“Settings › Advanced”). Velja launches the parent browser with the correct flags to open the PWA at the specific URL.

### Can you support Firefox Multi-Account Containers? {#firefox-containers}

It’s not feasible to support [Firefox Multi-Account Containers](https://github.com/mozilla/multi-account-containers) built-in because of missing features:

- <https://bugzilla.mozilla.org/show_bug.cgi?id=1774127>
- <https://bugzilla.mozilla.org/show_bug.cgi?id=1774128>
- <https://github.com/honsiorovskyi/open-url-in-container/issues/109>

*(Vote them up)*

However, you can achieve it yourself using Velja’s URL transform feature.

**Setup**

1. Install [Firefox Multi-Account Containers](https://addons.mozilla.org/firefox/addon/multi-account-containers/)
2. Install [Open URL in Container](https://addons.mozilla.org/firefox/addon/open-url-in-container/)
3. Create your containers in Firefox (like “Work”, “Personal”)
4. Get the signature from the Open URL in Container extension settings (External Protocol section)

**Creating a rule**

1. Open “Settings › Rules” in Velja, and click “+”
2. Set **Open in:** Firefox
3. Add **URL Matchers** for domains you want in this container
4. Enable “Transform URL” and add this script:

	```js
	const containerName = 'Work'; // Your container name
	const signature = 'YOUR_SIGNATURE'; // From extension settings

	const originalURL = $.url.href;
	const containerURL = `ext+container:name=${encodeURIComponent(containerName)}&url=${encodeURIComponent(originalURL)}&signature=${signature}`;

	$.url = new URL(containerURL);
	```

5. Click “Run” to test. The output should be `ext+container:name=Work&url=https%3A%2F%2F...`
6. Save the rule

Repeat for each container you want to use.

**Notes**

- Container names are case-sensitive.
- The signature is the same for all containers.
- If the signature changes (like after reinstalling the extension), update all rules.

### Can you support Firefox profiles? {#firefox-profiles}

Firefox profiles are now supported. Make sure you grant access to profiles in the Browsers settings tab, then enable Firefox profiles in the “Shown Browsers” setting.

> [!NOTE]
> Only profiles created using Firefox’s [new profile system](https://www.reddit.com/r/firefox/comments/1mi38vp/firefox_has_a_profile_switcher_now_heres_how_to/) (Firefox 138+) are supported (not profiles created using `about:profiles`). See below on how to migrate.

### How do I migrate legacy Firefox profiles to the new profile system? {#firefox-migrate-profiles}

The legacy profiles (created with `about:profiles`) and the new profile groups are separate, and unfortunately, Firefox has not provided any automatic migration.

How to migrate:

- Create a new profile with the [new profile manager](https://support.mozilla.org/kb/profile-management), then quit Firefox.
- Open the old profile’s root directory using the [old profile manager](https://support.mozilla.org/kb/profile-manager-create-remove-switch-firefox-profiles), then go up one level to find the new profile folder (ends with “Profile 1”, like VqlLK6hB.Profile 1).
- Delete all files inside that new profile folder.
- [Copy the contents from an old profile](https://support.mozilla.org/kb/profiles-where-firefox-stores-user-data#w_finding-your-profile-without-opening-firefox) into that folder.
- Launch it using the [new profile manager](https://support.mozilla.org/kb/profile-management).
- If extensions misbehave, start Firefox in [Troubleshoot Mode](https://support.mozilla.org/kb/diagnose-firefox-issues-using-troubleshoot-mode), then restart.

### I opened a link in the background but it brought Chrome to the foreground {#chrome-background-bug}

Chrome (and Chrome-based browsers) does not properly respect opening URLs in the background (it generally does not respect platform conventions). This can be reproduced even without Velja by setting Chrome as the system default browser in the System Settings and then running the following in the Terminal:

```console
open --background 'https://sindresorhus.com'
```

Please star [the Chrome issue about opening links in the background](https://issues.chromium.org/issues/41182587) and [the Chrome issue about Chrome coming to the front when asked not to](https://issues.chromium.org/issues/40246767).

### The link takes a long time to open {#the-link-takes-a-long-time-to-open}

If the link is from a known short URL service, Velja asks the service for the full URL first, and it can wait up to 5 seconds for each redirect. The log (“More › Log” in the menu) shows “URL Expanded” for these links. If this is too slow for you, disable the “Expand redirect and short URLs” setting in the “Advanced” settings.

Otherwise, this is most likely not caused by Velja. Some users reported it was a problem with Microsoft Office and happened without Velja too.

To confirm Velja is not the problem: Go to “[System Settings › Desktop & Dock](x-apple.systempreferences:com.apple.Desktop-Settings.extension)” and change the “Default web browser” setting to Safari. Then try clicking the link again. If the problem persists, it’s not caused by Velja.

### Can you add support for opening Slack links in the Slack desktop app? {#slack}

This is currently not possible. The Slack app does not accept a normal deep link (example: `https://team-name.slack.com/archives/CKPE4C/p161643063559`). It only accepts a special Slack-specific URL. To be able to convert a normal Slack link to one that the desktop app accepts, we would need to get the team ID from the Slack API and that requires authentication. It’s simply not feasible to do this. **Please do send feedback to Slack asking them to accept a normal link, like most other apps support.**

You can actually solve this yourself by [creating a rule in Velja](https://gist.github.com/tim775/bbcf473460fbe786e927d8d961b23988).

### Can the default browser change based on the active focus mode? {#focus-mode}

You can use the [Focus Filter](https://support.apple.com/guide/mac-help/change-focus-settings-mchlff5da36d/mac) that comes with the app. Focus Filters are [broken on macOS 26.5 and later](https://developer.apple.com/forums/thread/826766) because of a macOS bug.

Alternatively, you can use the Shortcuts app for this. Make a shortcut for each [focus mode](https://support.apple.com/guide/mac-help/set-up-a-focus-to-stay-on-task-mchl613dc43f/mac) you want to handle, where you use the “Set Default Browser” action that Velja provides. Then use Shortcuts automations to run these shortcuts when the focus mode changes.

### Can the default browser change depending on whether I’m at work or not? {#can-the-default-browser-change-depending-on-whether-im-at-work-or-not}

See the above answer. You just create a work focus mode.

### Can the default browser change depending on whether the computer is on battery? {#can-the-default-browser-change-depending-on-whether-the-computer-is-on-battery}

See the above answer. Use a Shortcuts automation that runs when the charger is connected or disconnected.

### Can you support Focus Filters? {#focus-filters}

It is supported. [Focus Filters](https://support.apple.com/guide/mac-help/change-focus-settings-mchlff5da36d/mac) are [broken on macOS 26.5 and later](https://developer.apple.com/forums/thread/826766) because of a macOS bug.

### Can you add iCloud syncing for the rules? {#icloud}

No. iCloud syncing is unreliable, opaque, and significantly increases my support burden. Very few users request it, and for such a niche feature, the effort and ongoing cost are not worth it.

You can already export and import rules manually.

### Can you add a vertical or circular browser prompt? {#can-you-add-a-vertical-or-circular-browser-prompt}

I don’t plan to add this. I recommend giving the horizontal prompt a try. A lot of users found it to work better than vertical/circular.

### Does it support Handoff? {#handoff-support}

Yes. It will open the handoff in the chosen primary browser.

Note that it shows the Velja app icon for [Handoff](https://support.apple.com/102426), not the chosen primary browser. There is no way to work around this.

### How can I set the last active browser as the default browser? {#how-can-i-set-the-last-active-browser-as-the-default-browser}

You can use the [Shortery](https://apps.apple.com/app/id1594183810) and Shortcuts apps for this. Create a shortcut ([example](https://www.icloud.com/shortcuts/cca638ad5d8548dca7f2cbc8e7eb967b)) for each browser you use. The shortcut should use the “Set Default Browser” action to set the default browser in Velja. In Shortery, create an “Application” trigger for each browser, where you choose the corresponding shortcut and app in the “Application” field ([screenshot of the trigger](https://www.dropbox.com/scl/fi/pjbimgvq3wtuvp0265vk6/Screenshot-2024-06-30-at-17.41.45-1719762112.png?rlkey=7qgwyxq2woz4zaeib1cs2r5w0&raw=1)). The default browser in Velja will now change when you focus one of those browsers.

### How can I see what URL Velja received? {#debug}

Open the log (in the menu bar “More” menu) to see exactly what Velja did: which URL was received, what transformations were applied, which rules matched, and which browser was opened. The log is only active while the log window is open.

Keep the log window open, click the problematic link, and read the entries in order. Global URL transformation entries show whether the script changed the URL, made no changes, or failed. When it changes the URL, the detail shows the URL before and after transformation. When rule matching runs, rules receive the URL on the right.

You can also enable the link history in the advanced settings to keep a persistent record of opened URLs.

To see more detailed debug info: Quit Velja if it’s open. Press ++Control+Shift++ while launching Velja, click the menu bar icon, click “Debug”, and then go to “Logs”.

If a rule with a “source app” condition isn’t working, check the history to verify the source app matches what you expect. Some apps launch URLs through helper processes, causing a different app to appear.

### How can I open a URL in a specific Safari Tab Group? {#safari-tab-group}

Safari does not provide any way to achieve this. You will have to send a [feature request to Apple](https://feedbackassistant.apple.com). Tell them they need to add support for opening a URL in a specific Safari Tab Group from AppleScript and Shortcuts.

### Some browsers are missing {#some-browsers-are-missing}

If the browsers are in the “~/Applications” folder or are browser profiles, see below.

### Velja does not show browsers from the user “~/Applications” folder {#velja-does-not-show-browsers-from-the-user-applications-folder}

Apple generally recommends putting apps in the global “/Applications” folder. Third-party apps like Velja get automatic access to this one, but not to the user “~/Applications” folder.

Try clicking the “More › Reset Access” button in the Velja menu.

### I have Mastodon links set to open in a specific browser, but it opens in the Ivory app {#ivory-mastodon}

Ivory supports [Universal Links](https://developer.apple.com/ios/universal-links/) for some Mastodon instances and Velja cannot override Universal Links. Universal Links is an annoying feature as it gives users (and other developers) no control over how it works.

As of Ivory 1.0.0 (2023), it supports [these Mastodon instances](https://github.com/sindresorhus/meta/assets/170270/e256c5e1-5048-4cbc-8df2-aa09c969b639).

### How can I export, import, sync, transfer, or back up the settings? {#how-can-i-export-import-sync-transfer-or-back-up-the-settings}

You can export and import rules in the settings. See the bottom of the “Rules” settings tab.

For all settings, [see this](/apps/faq#export-settings).

### Can you support Safari profiles? {#safari-profiles}

Safari does not expose any way to open URLs in a specific profile. I recommend [sending feedback](https://feedbackassistant.apple.com) to Apple that they should add Shortcuts and AppleScript support for this. More feedback increases the chances of it happening.

*This is still the case on macOS 27.*

Feel free to duplicate my feedback reports:

- [FB12320822](https://github.com/feedback-assistant/reports/issues/398)
- [FB12320895](https://github.com/feedback-assistant/reports/issues/399)

You can submit it in [Feedback Assistant](https://feedbackassistant.apple.com).

<!-- Remove this question when the Velja app no longer links to `/velja#arc` (the “Can you support Arc spaces and profiles?” link in the Browsers settings). -->
### Can you support spaces for the Arc browser? {#arc}

No. Arc stops working on 22 December 2026, and The Browser Company no longer develops it. Arc also never had a way to get its spaces when no Arc window is open, which Velja needs to show the spaces in its settings.

### Can you support browser profiles for the Dia browser? {#dia-profiles}

The [Dia](https://www.diabrowser.com) browser is based on Chrome, so you may think that it should just work with browser profiles in Velja. However, Dia doesn’t support the `--profile-directory` command-line flag. So while Velja can fetch the profiles, it’s not able to actually use them.

### Can it open a specific browser when I double-click a file in the Google Drive folder in Finder? {#can-it-open-a-specific-browser-when-i-double-click-a-file-in-the-google-drive-folder-in-finder}

You can use the rules feature in the settings for this.
1. Create a rule with the source app set to `Finder` and the “URL Prefix” set to `google.com/open`.
2. Create a second rule with the source app set to `Google Drive` and the “URL Prefix” set to `docs.google.com/open`.

### Can the default browser change based on the macOS desktop Space I’m in? {#macos-spaces}

No. macOS does not expose the active [Space](https://support.apple.com/guide/mac-help/work-in-multiple-spaces-mh14112/mac) to apps, so Velja cannot detect or react to it. Use per-app rules, or automate switching with Focus Filters or Shortcuts (see [Focus mode](#focus-mode)) and triggers like time, Wi-Fi, or location.

### How can I open a website from Spotlight results in a specific browser? {#spotlight}

Create a custom rule where you set the Spotlight app as “Source Apps”. The app is located at `/System/Library/CoreServices/Spotlight.app`.

### How can I open Google Meet links in a desktop app? {#how-can-i-open-google-meet-links-in-a-desktop-app}

You can choose an app to open Google Meet links in the “Apps” tab in the settings. The app must support these URLs. For example, create a Safari PWA from `https://meet.google.com/` using “Add to Dock”, then select the generated app in `~/Applications/Google Meet` in Velja. Chromium PWAs also work if you have the “open.sh” helper script set up (“Settings › Advanced”).

### I have both Firefox and Firefox Beta installed, but only one of them is showing up in Velja {#i-have-both-firefox-and-firefox-beta-installed-but-only-one-of-them-is-showing-up-in-velja}

Firefox and Firefox Beta use the same [identifier](https://cocoacasts.com/what-are-app-ids-and-bundle-identifiers/). Velja uses the identifier to uniquely identify different apps. This means there cannot be multiple apps with the same identifier in Velja. This is not a problem with Velja. It’s just how macOS works.

### How do I disable Velja? {#how-do-i-disable-velja}

[Change the system default browser back to Safari.](https://support.apple.com/102362)

### Why do I sometimes see a cog icon in the menu bar when opening a link? {#url-support-infoplist}

Some apps support opening a URL but they don’t declare support for it. Velja must then use an alternative method to open the URL, which causes the cog icon to appear.

If you notice the cog icon when opening a URL with an app, I recommend sending feedback to the developer of the app. Right-click and copy [the link to this answer](#url-support-infoplist) to send to them.

To the developer: you must include this in the Info.plist of your app:

```xml
<key>CFBundleURLTypes</key>
<array>
	<dict>
		<key>CFBundleTypeRole</key>
		<string>Viewer</string>
		<key>CFBundleURLSchemes</key>
		<array>
			<string>https</string>
			<string>http</string>
		</array>
	</dict>
</array>
```

*You can optionally drop the `http` item if your app does not need to support that.*

### The Fn/Globe modifier key is not detected on my external keyboard {#fn-key-not-detected}
<!-- @faq.keywords clicking prompt trigger alternative function -->
<!-- @faq.pinned 4 -->

Some third-party keyboards (like Nuphy Air75) have a firmware issue where the Fn/Globe key-down event is only sent to macOS when the key is released, not when pressed. This means macOS cannot see the key as held down, so Velja cannot detect it.

You can verify this with the [Key Codes](https://apps.apple.com/app/id414568915) app: enable “log key up events and modifier changes”, then press and hold the Globe key. On an affected keyboard, nothing appears until you release the key.

This is a keyboard firmware problem. Contact the keyboard manufacturer about it. As a workaround, use a different modifier key (like Option) for the alternative browser trigger. Click the `(?)` button in the Velja settings.

### What does “Velja” mean? {#what-does-velja-mean}

It means [“to choose”](https://en.wiktionary.org/wiki/velja) in [Old Norse](https://www.discovermagazine.com/planet-earth/what-language-did-the-vikings-speak) (also Icelandic and Faroese). Hence the Viking hat.

### Can you support iOS? {#ios}

No:

- **Not allowed:** Velja works by being the default browser, but iOS only [allows full browsers](https://developer.apple.com/documentation/xcode/preparing-your-app-to-be-the-default-browser) (like Safari or Chrome) to be set as default.
- **Too slow:** Each link would first open Velja, then the actual browser. This is fast on macOS because Velja runs in the background, but not on iOS.

### How does it compare to Choosy? {#choosy}
<!-- @faq.compares Choosy -->

Velja benefits:

- It can open Google Meet links in Chrome without any manual setup
- It can open Mastodon links directly in a native Mastodon app
- It can [open links to certain services](#builtin-apps-requests) in their desktop app (Zoom, Microsoft Teams, Figma, etc.) without any manual setup and without those apps supporting such links directly
- Can [transform URLs before matching custom rules](#global-url-transformation), so wrapped links can be routed based on their actual destination
- Can show the icon of the active default browser in the menu bar
- Removes tracking parameters on clicked and copied links
- Open links in a private Safari window
- Available in the App Store
- Sandboxed (more secure)
- Shortcuts support
- Services support
- Can choose menu bar icon
- Convert copied links to [Songlink](https://odesli.co) for easy sharing

[Choosy](https://choosy.app) benefits:

- More options for custom rules

### How does it compare to Bumpr? {#bumpr}
<!-- @faq.compares Bumpr -->

Velja benefits:

- It can open Google Meet links in Chrome without any manual setup
- It can open Mastodon links directly in a native Mastodon app
- It can [open links to certain services](#builtin-apps-requests) in their desktop app (Zoom, Microsoft Teams, Figma, etc.) without any manual setup and without those apps supporting such links directly
- Browser profile support
- More advanced custom rules, like the ability to open a certain link based on what app the link was clicked in
- Expands [short URLs](https://en.wikipedia.org/wiki/URL_shortening) for better matching
- Can [transform URLs before matching custom rules](#global-url-transformation), so wrapped links can be routed based on their actual destination
- Can show the icon of the active default browser in the menu bar
- Removes tracking parameters on clicked and copied links
- macOS-like user interface (Bumpr has a custom non-macOS-like user interface)
- You can open copied links from the menu bar menu
- You can quickly switch the primary browser
- You can press a keyboard shortcut to use an alternative browser for a specific link
- Setting to hide the menu bar icon
- Open links in a private Safari window
- Shortcuts support
- Handoff support
- Services support
- Share extension
- Can choose menu bar icon
- Convert copied links to [Songlink](https://odesli.co) for easy sharing

[Bumpr](https://www.getbumpr.com) benefits:

- Supports configuring the primary email app

For email links, use my [Mailway](/mailway) app together with Velja.

### How does it compare to OpenIn? {#openin}
<!-- @faq.compares OpenIn -->

Velja benefits:

- It can open Google Meet links in Chrome without any manual setup
- It can open Mastodon links directly in a native Mastodon app
- It can [open links to certain services](#builtin-apps-requests) in their desktop app (Zoom, Microsoft Teams, Figma, etc.) without any manual setup and without those apps supporting such links directly
- Can show the icon of the active default browser in the menu bar
- Better user interface for browser profiles (OpenIn requires you to manually find the browser profile ID)
- The user interface is more macOS-like and better follows the [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos)
- You can open copied links from the menu bar menu
- You can quickly switch the primary browser
- Services support
- Can choose menu bar icon
- Convert copied links to [Songlink](https://odesli.co) for easy sharing

[OpenIn](https://loshadki.app/openin/) benefits:

- Supports configuring the primary app for more types, like email clients

For email links, use my [Mailway](/mailway) app together with Velja.

### How does it compare to Finicky? {#finicky}
<!-- @faq.compares Finicky -->

Velja benefits:

- Settings window instead of a JavaScript config file
- Browser prompt to pick a browser when you click a link
- It can open Google Meet links in Chrome without any manual setup
- It can [open links to certain services](#builtin-apps-requests) in their desktop app (Zoom, Microsoft Teams, Figma, etc.) without any manual setup and without those apps supporting such links directly
- Safari browser extension
- Shortcuts support
- Available in the App Store
- Sandboxed (more secure)

[Finicky](https://github.com/johnste/finicky) benefits:

- Free and open source
- Rules are JavaScript or TypeScript, so they can do anything you can write in code

*[Browserosaurus](https://github.com/will-stone/browserosaurus) is no longer maintained.*

## Scripting {#scripting}

The app can be automated using the Shortcuts app or with a custom URL scheme.

Its Shortcuts actions include “Open URLs”, “Open Browser Profile”, “Set Default Browser”, “Set Alternative Browser”, and “Remove Tracking Parameters from URLs”. A rule can also [run a shortcut](#shortcut-rule) with the link.

### URL scheme {#custom-url-scheme}

You can open a URL using Velja from any tool that supports opening a URL. This includes a website, Bash, Node.js, Python, Swift, etc.

For example, in your terminal:

```console
open 'velja:open?url=https%3A%2F%2Fsindresorhus.com&prompt'
```

Leave out `&prompt` to not show the browser prompt.

*Don’t forget to [URL encode](https://www.urlencoder.org) the value for the `url=` parameter. For example, using [this Bash function](https://gist.github.com/cdown/1163649).*

> [!TIP]
> You can specify the `url` parameter multiple times to open multiple URLs.

You can force the use of a specific browser by specifying an `app` parameter:

```console
open 'velja:open?url=https%3A%2F%2Fsindresorhus.com&app=org.mozilla.firefox'
```

It expects the [bundle identifier](/apps/faq#find-bundle-identifier) of an app. Rules will be ignored when this is specified.

You can also specify a browser profile by adding the `profile` parameter (Velja 2.1.0 and later):

```console
open 'velja:open?url=https%3A%2F%2Fsindresorhus.com&app=com.google.Chrome&profile=Work'
```

The `profile` parameter must be used together with the `app` parameter and expects the profile name (not ID). See the Velja settings for supported browsers.

To open in a [supported browser’s private mode](#supported-browsers-for-private-browsing), prefix its bundle identifier with `privateBrowser:`:

```console
open 'velja:open?url=https%3A%2F%2Fsindresorhus.com&app=privateBrowser:org.mozilla.firefox'
```

Private browser targets cannot be combined with the `profile` parameter.

### Command line {#change-default-browser-in-velja-from-the-command-line}

Run this command:

```console
defaults write com.sindresorhus.Velja defaultBrowser com.apple.Safari
```

Replace `com.apple.Safari` with the [bundle identifier](/apps/faq#find-bundle-identifier) of the browser you want.

You can also use this trick to change the alternative browser by using `alternativeBrowser` instead of `defaultBrowser`.

Use the special bundle identifier `com.sindresorhus.Velja.promptMarker` to set the prompt as the browser.
