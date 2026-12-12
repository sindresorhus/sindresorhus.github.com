---
title: 'Online Check'
subtitle: 'Online status in your menu bar'
description: 'Check if you are online directly from the Mac menu bar. The menu bar icon turns red when you are offline, and the app shows a notification.'
publicationDate: 2024-06-23
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6504709660
olderVersions: [
	{
		version: '1.5.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/jj4d0jqg9vjvxi75ojigb/Online-Check-1.5.0-macOS-15-1772136482.zip?rlkey=vty9ff9bcz2usxsrurls6tczf&raw=1'
	}
	{
		version: '1.3.0'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/19074059/Online.Check.1.3.0.-.macOS.14.zip'
	}
]
pressQuotes: [
	{
		quote: 'The Online Check mini-app offers a simple way to monitor online status. […] The app aims to indicate a lost connection quickly and reliably by regularly checking the availability of Apple’s and Cloudflare’s servers with ping requests.'
		source: 'ifun.de'
		translatedFrom: 'German'
		url: 'https://www.ifun.de/online-check-mini-app-wacht-ueber-eure-online-anbindung-234967/'
		year: 2024
	}
]
privacyNote: 'To check the connection, the app sends a small request to Apple or Cloudflare servers. No data is collected.'
---

Check if you are online directly from the menu bar. The menu bar icon turns red when you are offline, and the app shows a notification.

Unlike just checking if Wi-Fi is connected, the app verifies actual internet connectivity through network tests.

The app can also show a red border around the screen while you are offline, keep a history of the status changes that you can export as CSV, and run a shortcut when the status changes. In the Shortcuts app, it has the actions “Is Online”, “Get Enabled State”, and “Set Enabled State”.

> [!NOTE] Good to know before you buy
> The history is lost when the app quits. To keep it, export it as CSV first. <section:can-you-make-the-history-persistent>

## Tips

### Connect to other Wi-Fi when status is offline

You can have the app connect to a different Wi-Fi if the current one becomes offline. Add the [shortcut that connects to another Wi-Fi](https://www.icloud.com/shortcuts/bf64ec8fd3d24f80b2af845464306614) to the Shortcuts app and edit the required information. Then select this shortcut in the “Run shortcut on status change” setting of Online Check.

### Restart Wi-Fi when status is offline

You could also restart the Wi-Fi when it becomes offline. Add the [shortcut that restarts the Wi-Fi](https://www.icloud.com/shortcuts/8bbe914b13ff4f3ab9f063e835c92747), and select it in the “Run shortcut on status change” setting.

### Make your own shortcut

The shortcut gets the new status as its input: the text `true` when you are online again, and `false` when you go offline. Use an “If” action on the “Shortcut Input” to do something only for one of them.

## Frequently Asked Questions {#faq}

### How is it different from just checking whether the Wi-Fi is connected? {#how-is-it-different-from-just-checking-whether-the-wi-fi-is-connected}

A Wi-Fi connection only means you are connected to a network. The app verifies internet access by connecting to “captive.apple.com”, “apple.com”, or “cloudflare.com”, ensuring you’re truly online.

### The app shows that I’m offline even though I’m not {#the-app-shows-that-im-offline-even-though-im-not}

- Ensure network requests from the app to “captive.apple.com”, “apple.com”, and “cloudflare.com” are not blocked. These domains are used to verify your online status.

### How can I run this only when not connected to certain networks? {#how-can-i-run-this-only-when-not-connected-to-certain-networks}

Use the “Set Enabled State” action of Online Check in two Shortcuts automations with the “Wi-Fi” trigger: one that turns the app off when your Mac joins the network, and one that turns it on when your Mac leaves it. While it is off, the app does not check, but stays in the menu bar. You can also turn it off and on with the “Enabled” toggle in the menu.

### How does it work? {#how-does-it-work}

Anytime the network changes, and every 10 seconds while online (2 seconds while offline), it loads “captive.apple.com”, the page that macOS also uses to detect Wi-Fi login pages. If that fails, it sends a HEAD request to “apple.com”, and then to “cloudflare.com”. If all the requests fail, it considers the internet to be offline. You can change the check intervals in the settings.

### Can you make the history persistent? {#can-you-make-the-history-persistent}

Not yet. The history is lost when the app quits. To keep it, export it as CSV from the history window before you quit or restart.

### Can you make the menu bar icon green when online? {#green-icon}

No. Menu bar icons are intended to be mostly monotone, changing color only to indicate critical states. For example, the battery icon turns red when low but stays monochrome when full. Showing green also isn’t that useful as you can assume it’s connected when not red, and having a constant green color there could be distracting.

If you only want to see the icon when something is wrong, set “Show icon” to “when offline” in the “Menu Bar” settings. While the icon is hidden, launch the app again to open its settings.
