---
title: 'Hyperduck'
subtitle: 'Send links from your iOS and visionOS devices to your Mac'
publicationDate: 2023-01-27
platforms: [
	'macOS'
	'iOS'
	'visionOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6444667067
categories: [
	'browsers'
]
olderVersions: [
	{
		version: '1.4.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/wqls608ta9gjhwobx7aob/Hyperduck-1.4.0-macOS-15-1775553315.zip?rlkey=s148zdqjfhjqki7bcxscvvo1v&raw=1'
	}
	{
		version: '1.2.3'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18591073/Hyperduck.1.2.3.-.macOS.14.zip'
	}
	{
		version: '1.0.7'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/14292936/Hyperduck.1.0.7.-.macOS.13.zip'
	}
]
pressQuotes: [
	{
		quote: 'Overall, I love Hyperduck. […] it does a great job bridging iOS and iPadOS to macOS, which Shortcuts doesn’t do very well yet. […] Hyperduck has become one of my primary tools for controlling my Mac remotely.'
		source: 'MacStories'
		url: 'https://www.macstories.net/reviews/automation-april-hyperduck-leverages-the-power-of-url-schemes-to-control-your-mac-from-an-iphone-or-ipad/'
		year: 2023
	}
	{
		quote: 'We’ve previously covered Hyperduck, which is better than AirDrop for sending links from your iPhone to your Mac.'
		source: 'Lifehacker'
		url: 'https://lifehacker.com/9-apps-that-can-automate-almost-everything-on-your-mac-1850460688'
		year: 2023
	}
]
feedbackNote: 'If you are having problems with sync, [read this](/hyperduck#troubleshooting).'
---

Share a link from Safari on your iPhone, iPad, or Apple Vision, and it opens in the default browser on your Mac moments later.

1. On your iPhone, iPad, or Apple Vision, share a link from any app and tap “Send to Mac”.
2. iCloud keeps the link until your Mac is online.
3. The link opens on your Mac, in the background, in the default browser.

You can send a link even if your iOS/visionOS device and/or Mac is offline. The link will be sent and received the next time the devices are online. The link will never be lost.

My personal use case is that I often discover cool stuff when I check X (Twitter) on the go and I want to dig deeper into it later on my Mac. I have tried Instapaper, Pocket, Safari Reading List, iCloud Tabs, and more. The problem with them all is that I forget to check them.

> [!NOTE] Good to know before you buy
> Sends to one Mac only. Install the macOS app on the single Mac you want to receive links on. If you install it on multiple Macs, iCloud may deliver a link to any of them, unpredictably.

Read [why not AirDrop](#airdrop), or watch the [video review by MacRumors](https://www.youtube.com/watch?v=XiLSieZ5b2c&t=486s).

#### Privacy

The app uses iCloud syncing to securely send links from your iOS/visionOS device to your Mac. The app developer will not see the links you share. The app does not collect any personal data and does not have any tracking.

## Tips

### Troubleshooting {#troubleshooting}

- If the “Send to Mac” button is not showing up in share sheets, you may have to enable it at the bottom of the share sheet with the “Edit Actions” button. You may even have to restart your device for it to show up (iOS bugs…).
- Ensure Hyperduck is running on the Mac.
- Hyperduck opens links in the background. Ensure you didn’t miss it.
- If you enabled the “Pause receiving URLs while computer is locked” setting, links that you send while the Mac is locked open when you unlock it.
- Try opening the Hyperduck iOS app to force a sync. On the Mac, choose “Force Sync” in the menu bar menu.
- In the iOS app, if you triple-tap the text, it will show the most recently shared URLs, which may aid debugging.
- On the Mac, the history is off by default. Enable “History” in the settings, and click “View” to see the last 30 links. It only has the links that come after you enable it. The menu bar menu then also shows the last link that the Mac received, and when.
- For a few users, initial sync took up to 24 hours due to weird iCloud syncing behavior.
  - This is controlled by Apple’s iCloud system and outside the app’s control.
- [More iCloud sync troubleshooting…](/apps/faq#icloud-sync)

### Run shortcuts {#shortcuts}

You can use this app to trigger [shortcuts](https://support.apple.com/guide/shortcuts/welcome/ios) on your Mac from your iOS devices. This enables a lot of powerful use cases. For example, you could make your Mac play a specific song directly from your iPhone.

First, create a shortcut on your Mac with some actions. Let’s call it `Unicorn`.

On your iOS device, make a new shortcut, add the “Run Shortcut on Mac” action, and write `Unicorn` in the shortcut field.

You can now run this shortcut on your iOS device to trigger the `Unicorn` shortcut on your Mac.

By default, the Shortcuts app comes to the front on your Mac when the shortcut runs. To run it in the background, turn on “Open Shortcuts URLs in the background” in the settings.

Learn more in the [Hyperduck review by MacStories](https://www.macstories.net/reviews/automation-april-hyperduck-leverages-the-power-of-url-schemes-to-control-your-mac-from-an-iphone-or-ipad/).

### Shut down Mac

You can use the Shortcuts support mentioned above to shut down your computer remotely from your iOS device. Just follow the above steps and use the “Shut Down” action in the Shortcuts app or the AppleScript action with the following: `tell app "System Events" to shut down`. <guide:shut-down-mac-from-iphone>

To lock the Mac, use the “Lock Screen” action instead. <guide:lock-mac-from-iphone>

### Trigger Raycast deeplinks {#raycast}

Similar to the above, we can use a [Raycast deeplink](https://developers.raycast.com/information/lifecycle/deeplinks).

For example, on your iOS device, make a new shortcut, add the “Send URLs to Mac” action, and in the URL field, write:

```
raycast://confetti
```

You can now trigger confetti to show up on your Mac from your iPhone.

### Send a link to a specific browser profile

Create an [iOS shortcut that triggers a macOS shortcut](#shortcuts) and set it to appear in the share sheet. In the macOS shortcut, use the “Open URLs” action from my [Velja](/velja) app to open the URL in a specific browser profile.

- [Example iOS shortcut](https://www.icloud.com/shortcuts/a00ac5bb31294084936fbd4dd6ca0245)
- [Example macOS shortcut](https://www.icloud.com/shortcuts/d39c57b67ed343d58192a899841d6457)

### Send a link to a specific Mac {#send-to-specific-mac}

Instead of using the “Send to Mac” share sheet button provided by the app, you can make a [shortcut](#shortcuts) for each Mac you want to send to and put those shortcuts in the share sheet.

Add these shortcuts (on any device):

- [iOS shortcut](https://www.icloud.com/shortcuts/f013c4a6da7d4a9eb0694f0a6532f34c)
- [macOS shortcut](https://www.icloud.com/shortcuts/e164558aa759486ca70553f32029fe40) *(requires the [Actions](/actions) app to be installed)*

Then edit the macOS shortcut to match the device name of the device you want this to share to. You can rename the macOS shortcut, but don’t forget to update the name in the iOS shortcut.

To support more Macs, repeat the process for each Mac.

### Download a file on your Mac from your iOS device

You can use Hyperduck to trigger a download from your iOS device and have it downloaded on your Mac.

Add the below [shortcuts](#shortcuts):

- [iOS shortcut](https://www.icloud.com/shortcuts/4819a11f4d0b40228df7ffd737b34c3d)
- [macOS shortcut](https://www.icloud.com/shortcuts/d319976dd4cf441780f6abcb049a3cff)

You can then tap “Download on Mac” in the share sheet on your iOS device, and the item will be downloaded on your Mac to the “Downloads” folder.

## Frequently Asked Questions {#faq}

### How is it better than AirDrop? {#airdrop}
<!-- @faq.compares AirDrop -->

- Works when your Mac is turned off
- Works when you are not near your Mac
- Much faster
- Opens links on your Mac in the background
- AirDrop sometimes refuses to work; this always works

### How is it better than iCloud Tabs? {#icloud-tabs}
<!-- @faq.compares iCloud Tabs -->

- Works in any app with a share sheet, not just Safari
- Links are opened as tabs in your browser so you cannot miss them
- No need to spend time looking for the link in a long list of links
- Supports any browser on your Mac
- You don’t need to keep the tab open on your iOS device for it to be available on your Mac

### How is it better than Safari Tab Groups? {#safari-tab-groups}
<!-- @faq.compares Safari Tab Groups -->

- Works in any app with a share sheet, not just Safari
- Supports any browser on your Mac
- You don’t need to keep the tab open on your iOS device for it to be available on your Mac

### How is it better than Safari Reading List? {#safari-reading-list}
<!-- @faq.compares Safari Reading List -->

- Links are opened right in your browser so you cannot miss them
- No need to spend time looking for the link in a long list of links
- Supports any browser on your Mac

### How is it better than remembering the URL and typing it out on your Mac? {#how-is-it-better-than-remembering-the-url-and-typing-it-out-on-your-mac}

- Works with every human
- Does not strain fingers and brain

### How is it better than Handoff? {#handoff}
<!-- @faq.compares Handoff -->

- Works in any app with a share sheet, not just a browser
- Works when your Mac is turned off
- Works when you are not near your Mac
- Supports any browser on your Mac
- Opens links on your Mac in the background
- The link opens automatically; Handoff requires clicking the Dock icon to open it
- Handoff sometimes refuses to work; this always works

### How is it better than Universal Clipboard? {#universal-clipboard}
<!-- @faq.compares Universal Clipboard -->

Compared to [Universal Clipboard](https://support.apple.com/102430):

- No need to manually paste the link into the browser after copying it on your iOS device
- Works when your Mac is turned off
- Works when you are not near your Mac
- Much faster

### How is it better than sending yourself links with iMessage? {#imessage}
<!-- @faq.compares iMessage -->

- Links are opened right in your browser so you cannot miss them (it’s easy to forget to check iMessage)
- Opens links on your Mac in the background

### How is it better than sending yourself links with email? {#email}
<!-- @faq.compares Email -->

- Links are opened right in your browser so you cannot miss them (it’s easy to forget to check your email)
- Opens links on your Mac in the background
- Does not litter your email inbox with lots of random links

### How is it better than Pushbullet? {#pushbullet}
<!-- @faq.compares Pushbullet -->

- Works in any app with a share sheet
- [Pushbullet](https://www.pushbullet.com) does not have an iOS or macOS app
- Does not require signing up for another account

### How is it better than the Firefox Send Tabs feature? {#how-is-it-better-than-the-firefox-send-tabs-feature}
<!-- @faq.compares Firefox Send Tabs -->

Compared to the Firefox [Send Tabs](https://support.mozilla.org/kb/send-tab-firefox-ios-another-device) feature:

- Works in any app with a share sheet, not just Firefox
- Supports any browser on your Mac
- Requires fewer taps

### How is it better than the Firefox tab sync? {#how-is-it-better-than-the-firefox-tab-sync}
<!-- @faq.compares Firefox tab sync -->

- Works in any app with a share sheet, not just Firefox
- Supports any browser on your Mac
- You don’t need to keep the tab open on your iOS device for it to be available on your Mac

### Can it open links in a specific browser or browser profile on my Mac? {#custom-browser}

You can use my [Velja app](/velja) for this. Create a custom rule where you set Hyperduck as the source app.

[It’s not possible to open in Safari profiles.](/velja#safari-profiles)

### The link did not open on my Mac right away {#the-link-did-not-open-on-my-mac-right-away}

The app works by syncing the link over iCloud from your iOS device to your Mac. This is usually instantaneous, but there can be situations that delay it (iCloud problems, network issues, Low Power Mode, etc). This is unfortunately completely out of my control.

### I don’t see the “Send to Mac” action in the share sheet {#i-dont-see-the-send-to-mac-action-in-the-share-sheet}

Try restarting your device. Because of an iOS bug, it sometimes only appears after a restart.

### The “Send to Mac” button does not appear when viewing a PDF file in Safari {#the-send-to-mac-button-does-not-appear-when-viewing-a-pdf-file-in-safari}

Safari tries to share the PDF file itself, not the URL to the PDF, and Hyperduck can only handle URLs. Instead, go back, long-press the link to the PDF, and tap “Share”.

### I use the Arc browser and I am not receiving all links {#i-use-the-arc-browser-and-i-am-not-receiving-all-links}

The Arc browser does not support opening multiple URLs at a time. There is nothing Hyperduck can do about it.

As a workaround, you could use my [Velja app](/velja) to make such links open in a different browser. Create a custom rule where you set Hyperduck as the source app and set the destination app to a different browser than Arc.

Arc stops working on 22 December 2026, so you may want to move to another browser anyway.

### Can Hyperduck lose a shared link if my internet goes down? {#can-hyperduck-lose-a-shared-link-if-my-internet-goes-down}

No. Hyperduck stores your link in iCloud, ensuring it’s available until successfully opened on your Mac, regardless of your internet connection quality.

### Can you add a history screen to the iOS app? {#can-you-add-a-history-screen-to-the-ios-app}

I don’t plan to add this. I would like to keep the app focused on one thing and do it well. The app is for sending links from iOS to Mac. That’s it.

If you really need to see what URLs were shared, you can triple-tap on the text in the iOS app to get a list of recently shared URLs.

### Can you support multiple Macs? {#can-you-support-multiple-macs}

No. I would like to keep the app simple. However, you could [do it with Shortcuts](#send-to-specific-mac).

### Can you support the reverse (Mac to iOS)? {#reverse}

No. I’m not planning to support it. There is just not enough demand and it would make the app much more complicated. Also, it would not be possible to open the URL directly in the browser like it does on macOS, so the experience would not be great.

### Can I send links from my Apple Watch? {#apple-watch}

No. watchOS does not let apps add their own actions to the share sheet. The share sheet on Apple Watch only has built-in options like Messages and Mail, so there is no way for a “Send to Mac” button to show up there.

### Can you support sending text, images, or files? {#text-files}

No. This is out of scope. The app is for sending links to your Mac, and I would like to keep it focused on doing that well.

### Can you support sending from one Mac to another? {#can-you-support-sending-from-one-mac-to-another}

No. I’m not planning to support it. It would add a lot of complexity for a very niche use case.
