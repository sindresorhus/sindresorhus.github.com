---
title: 'Actions'
subtitle: 'Additional actions for the Shortcuts app'
publicationDate: 2021-10-28
platforms: [
	'macOS'
	'iOS'
	'visionOS'
]
appStoreID: 1586435171
testFlightURL: 'https://testflight.apple.com/join/fJGUrsZx'
hasSentry: true
categories: [
	'shortcuts'
]
relatedApps: [
	'shortcutie'
	'short-run'
]
nonAppStoreVersion: {
	version: '4.0.1'
	macOS: 26
	url: 'https://www.dropbox.com/scl/fi/7mt9uvbmn589y4qobdpe9/Actions-4.0.1-1774194992.zip?rlkey=7tg0zlun69c19t6m5lmn2ph0q&raw=1'
}
olderVersions: [
	{
		version: '3.8.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/fhfw330g14eh35bwofuyy/Actions-3.8.0-macOS-15-1773919013.zip?rlkey=9l9f3noc5l64j9r0cai9lc5rm&raw=1'
	}
	{
		version: '3.5.1'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18963268/Actions.3.5.1.-.macOS.14.zip'
	}
	{
		version: '2.10.0'
		macOS: '13'
		url: 'https://www.dropbox.com/scl/fi/lzy4po8qfggroxcv9pzdo/Actions-2.10.0-1731826197.zip?rlkey=f37xihlhq45syauygdn5268un&raw=1'
	}
	{
		version: '1.13.1'
		macOS: '12'
		url: 'https://www.dropbox.com/scl/fi/9iqfn8airygpk0la4gv1u/Actions-1.13.1-1731826428.zip?rlkey=y4u5ni2pn28rp3lse08lv96k6&raw=1'
	}
]
pressQuotes: [
	{
		quote: '[…] my shortcut uses an action from the excellent free (and aptly-named) Actions utility by Sindre Sorhus.'
		source: 'Daring Fireball'
		url: 'https://daringfireball.net/2023/09/the_iphones_15_pro'
		year: 2023
	}
	{
		quote: "Apple Shortcuts is a powerful tool for automation, but the number of built-in actions is a little lacking. It's easy while building something to feel stuck when you realize something isn't possible. The free application Actions now helps by adding 141 actions, many of which Apple really should have included in the first place."
		source: 'Lifehacker'
		url: 'https://lifehacker.com/tech/actions-app-adds-new-features-to-apple-shortcuts'
		year: 2024
	}
]
appStoreStory: 'https://apps.apple.com/story/id1583073719'
feedbackNote:
	'''
	**After a major iOS update, it may take some time for iOS to re-index all the Shortcuts actions. Give it some time.**

	**If the actions don’t show up in the Shortcuts app or you get a “com.apple.extensionKit.errorDomain error 2”, [see this](/actions#actions-not-showing-up).**

	Tip: To pass a variable to a file input in Shortcuts, tap-and-hold (iOS) or right-click (macOS) the input and select the variable.

	**Some actions that are not possible: orientation lock status, flashlight status, ambient sensor info, flight mode status, [and more](/actions#impossible-actions).**

	This is not the place to ask general Shortcuts questions. Try [r/shortcuts](https://www.reddit.com/r/shortcuts/) instead.
	'''
---

Adds 200+ free actions to the Shortcuts app on macOS, iOS, and visionOS. They do what the built-in actions cannot, and turn long shortcuts into a few steps.

> [!IMPORTANT]
> Restart your device if the actions do not show up in the Shortcuts app. [What to do when the actions do not show up ›](#actions-not-showing-up)

If you have any questions about how to use the different actions or for what, try asking the [Actions GPT bot](https://chatgpt.com/g/g-6746353a017881918cceb0761aea3bfe-actions-app-companion). And if you want to feed your own AI, [here is the source data](https://gist.githubusercontent.com/sindresorhus/fbba65a774fb9da915e624807a02a6d2/raw/actions.md).

On macOS, also check out [Shortcutie](/shortcutie) for advanced actions and [Short Run](/short-run) for running shortcuts from the menu bar.

## Included Actions {#included-actions}

- Add to List
- Apply Capture Date
- Ask for Duration
- Ask for Input with Dialog
	:: Show a dialog with a text field and multiple buttons. Returns both the entered text and which button was tapped, with support for timeout, custom icon (macOS), image, and destructive button styling. You can disable the text field to just have a confirmation dialog.
- Ask for Text with Timeout
- Authenticate
- Blur Images <guide:blur-photo-iphone>
- Boolean
- Calculate Bearing
	:: Get the compass direction between two coordinates.
- Calculate Distance
- Calculate String Distance
	:: [Damerau-Levenshtein distance](https://en.wikipedia.org/wiki/Damerau–Levenshtein_distance) for fuzzy search, typo detection, deduping, and matching names or identifiers.
- Calculate with Soulver
- Choose from List (Extended)
- Clamp Number
- Clean Zip
	:: Removes .DS_Store files and __MACOSX directories from a ZIP archive. Useful when sharing ZIP files with non-Mac users.
- Color
- Combine Audio Files
- Combine Lists
- Combine Videos
- Convert Coordinates to Location
- Convert Date to Reference Timestamp
- Convert Date to Unix Timestamp
- Convert Location to Geo URI
- Convert Number Base
	:: Convert between binary, octal, decimal, and hexadecimal.
- Convert Reference Timestamp to Date
- Convert Text File Encoding <guide:convert-text-file-to-utf-8-mac>
	:: Convert text files between character encodings (UTF-8, Shift-JIS, Windows-1252, etc.) with automatic source detection.
- Convert Unix Timestamp to Date
- Counter
	:: Atomic counter. Use cases: avoid races in concurrent automations, rate-limit runs, store progress (“step-3”), track daily counts.
- Create Color Image
- Create Duration
- Create Gradient Color Image
- Create Menu Item
- Create Temporary Folder
	:: Creates a unique temporary folder.
- Create URL
- Create URL Shortcut File <guide:create-website-shortcut-on-desktop-mac>
	:: Create [`.url` or `.webloc`](https://en.wikipedia.org/wiki/Shortcut_(computing)) files that open websites when double-clicked. Primarily for macOS.
- Delete Empty Contacts
	:: Deletes contacts that have no name, phone number, email, or any other data.
- Download File
- Edit URL
- Encode Property List
	:: Convert a Shortcuts dictionary or JSON file into an XML or binary property list file.
- Encrypt File
- Encrypt Text
- Filter List
- Filter List of Dictionaries
- Find Music Playlist ^[iOS only](platform: "iOS")
- Find Wi-Fi Network ^[macOS only](platform: "macOS")
- Find Workout ^[iOS only](platform: "iOS")
	:: Returns workouts from the Health app, including workout type, duration, source details, and metrics like active calories, heart rate, etc.
- Find Points of Interest
	:: Find nearby places matching a query around a location.
- Flash Screen ^[macOS only](platform: "macOS")
- Format Currency
- Format Date Difference
- Format Duration
- Format Number as Ordinal
- Format Number — Compact
- Format Person Name
- Format Text List
	:: `["A", "B", "C"]` → `A, B, and C`
- Format URL
	:: Formats a URL into text with customizations of what to show.
- Generate CSV
- Generate Emojis
- Generate Haptic Feedback ^[iOS only](platform: "iOS")
- Generate Random Data
- Generate Random Text
- Generate UUID
- Get All System Colors
- Get Audio Playback Destination ^[iOS only](platform: "iOS")
- Get Average Color
- Get Average Color of Image
- Get Battery State
- Get Bluetooth Device
- Get Bluetooth Devices
- Get Boolean from Input
- Get Compass Heading ^[iOS only](platform: "iOS")
- Get Contents of URL (Extended)
	:: Enhanced HTTP requests with complete response details (status codes, headers, all methods) instead of just the response body like the built-in action, and also timeout.
- Get Date Added of File
	:: Returns the date when a file was added to its parent folder.
- Get Dates in Range
	:: Returns all dates between two dates filtered by type. For example, get all Mondays between two dates, or list every weekend in a month.
- Get Default Browser ^[macOS only](platform: "macOS")
- Get Default Gateway IP Address <guide:router-ip-address-iphone>
	:: Returns the default gateway IP address for the current network, usually the router address on Wi-Fi or Ethernet.
- Get Device Details (Extended)
	- Uptime (not including sleep)
	- Uptime (including sleep)
	- Active processor count
	- Physical memory <guide:check-iphone-ram>
	- Time zone
	- Hostname
	- Thermal state <guide:check-iphone-temperature>
	- Total storage capacity
	- Available storage capacity
	- Battery condition ^[macOS only](platform: "macOS")
	- Battery health ^[macOS only](platform: "macOS")
	- Serial number ^[macOS only](platform: "macOS")
- Get Device Motion Activity
	:: (stationary, walking, running, cycling, automotive, etc.)
- Get Device Motion Data ^[iOS only](platform: "iOS")
- Get Dominant Colors of Image
- Get Barometric Pressure ^[iOS only](platform: "iOS")
	:: Returns the current barometric pressure from the device’s built-in barometer.
- Get Elevation ^[iOS only](platform: "iOS") <guide:elevation-iphone>
- Get Emojis
- Get/Set Extended Attribute
	:: Returns or sets an [extended attribute](https://en.wikipedia.org/wiki/Extended_file_attributes) for a file.
- Get Extended Attribute Names
	:: Returns the names of the extended attributes on a file or folder.
- Get File Path
- Get Folder Size
	:: Returns the size of a folder, including files in subfolders. Use “Format File Size” to format the result.
- Get High-Resolution Timestamp
- Get Image URLs from Web Page
	:: Extracts image URLs from a web page and returns them without downloading.
- Get Images from Web Page <guide:save-images-from-website-iphone>
	:: Extracts images from a web page and returns them as files.
- Get Index of List Item
- Get Map Image of Location
- Get Media Metadata
- Get Meta Tags of URL
	:: Extract meta tags (title, description, Open Graph, etc.) from a webpage.
- Get Modifier Key State ^[macOS only](platform: "macOS")
- Get Paragraphs from Text
- Get Printers ^[macOS only](platform: "macOS")
- Get Query Item Value from URL
- Get Query Items from URL
- Get Query Items from URL as Dictionary
- Get Random Boolean
- Get Random Color
- Get Random Date and Time
- Get Random Emoticon
- Get Random Floating-Point Number
- Get Random Number from Seed
- Get Raw Media Metadata
- Get Related Words
- Get Running Apps ^[macOS only](platform: "macOS")
- Get Sentences from Text
- Get SF Symbol Image
- Get System Color
- Get Title of URL
- Get User Details
	- Username ^[macOS only](platform: "macOS")
	- Full Name
	- Given Name
	- Family Name
	- Initials
	- Shell
	- Language Code
	- Idle Time ^[macOS only](platform: "macOS")
	- Administrator Status ^[macOS only](platform: "macOS")
- Get Values Using [JSONPath](https://en.wikipedia.org/wiki/JSONPath)
- Get/Set Default Printer ^[macOS only](platform: "macOS")
- Get/Set File Extension Visibility ^[macOS only](platform: "macOS")
	:: Check and control whether file extensions are shown in Finder for specific files. Only works if the “Show all filename extensions” Finder setting is disabled.
- Get/Set File Icon ^[macOS only](platform: "macOS") <guide:change-folder-icon-mac>
	:: Get the icon of files and folders or set custom icons for them.
- Get/Set File Tags
- Get/Set Image/Video Capture Date <guide:change-date-of-multiple-photos-iphone>
- Get/Set Image/Video Location <guide:photo-gps-coordinates-iphone>
- Get/Set Uniform Type Identifier
- Global Variable
- Hex Encode
- Hide Shortcuts App
- Invert Dictionary
	:: `{"en": "Hello", "es": "Hola"}` → `{"Hello": "en", "Hola": "es"}`
- Invert Images
- Is 24-Hour Time Format
- Is Accessibility Feature On
- Is Audio Playing ^[iOS only](platform: "iOS") <guide:check-audio-playing-shortcuts-iphone>
- Is Bluetooth Device Connected
- Is Bluetooth On <guide:shortcuts-check-bluetooth-on>
- Is Call Active ^[iOS only](platform: "iOS")
- Is Camera On ^[macOS only](platform: "macOS")
- Is Cellular Data On
- Is Cellular Low Data Mode On
- Is Conforming to Uniform Type Identifier
- Is Connected to VPN ^[iOS only](platform: "iOS")
- Is Dark Mode On
- Is Day
- Is Device Locked
- Is Device Moving
- Is Device Orientation
- Is Host Reachable
- Is Location Services Enabled
- Is Low Power Mode On
- Is Microphone On ^[macOS only](platform: "macOS")
- Is Online <guide:shortcuts-check-internet-connection-iphone>
- Is Screen Locked ^[macOS only](platform: "macOS") <guide:shortcuts-check-screen-locked-mac>
- Is Screen Saver Active
- Is Shaking Device
- Is Silent Mode On ^[iOS only](platform: "iOS") <guide:check-silent-mode-shortcuts-iphone>
- Is Time
- Is Time In Range <guide:shortcuts-check-time-range>
- Is True
	:: Check if boolean values satisfy a logical condition: all true (AND), all false (NOR), any true (OR), any false (NAND), or exactly one true (XOR). Supports up to 10 values.
- Is Web Server Reachable
- Is Wi-Fi On ^[macOS only](platform: "macOS")
- Join Wi-Fi ^[iOS only](platform: "iOS") <guide:join-wi-fi-network-shortcuts>
- Keychain
	:: Securely stores a value in the device [keychain](https://developer.apple.com/documentation/security/keychain-services). Useful for sensitive data like API keys, tokens, and passwords. Can be synced.
- Make Live Photo from Video
- Make Markdown Table
- Manage Shortcut Lock
	:: Prevents multiple instances of a shortcut from running simultaneously
- Merge Dictionaries
- Named Clipboard ^[macOS only](platform: "macOS")
- Normalize URL
	:: Clean up URLs by lowercasing scheme and host, removing default ports, optional query/fragment removal, text-fragment cleanup, etc.
- Open URLs in Safari
- Open URLs with App ^[macOS only](platform: "macOS")
	:: For example, open URLs in a specific browser.
- Overwrite File
- Overlay Image (Extended)
	:: Overlay an image on top of another one with blend modes, opacity, rotation, flipping, and precise positioning.
- Parse CSV
- Parse JSON5
- Parse Markdown Table
- Pick Color
	:: Pick a color using the system color picker, optionally from a reference image.
- Ping
	:: Ping a host using ICMP, similar to the `ping` command-line tool, and get statistics including average/min/max round-trip time and packet loss.
- Play Alert Sound ^[macOS only](platform: "macOS")
- Play Media with Controls
	:: Play media from a URL or file with in-app playback controls, and optionally wait until playback ends.
- Pretty Print Dictionaries
- Read/Write NFC Tag ^[iOS only](platform: "iOS")
	:: Read the identifier and content of an NFC tag, or write text or a URL to it.
- Remove Dictionary Values
- Remove Duplicate Lines <guide:remove-duplicate-lines-mac>
- Remove Duplicates from List
- Remove Emojis
- Remove Empty Lines <guide:remove-empty-lines-mac>
- Remove from List
- Remove Non-Printable Characters
- Reverse Lines
- Reverse List
- Round Number to Decimal Places
	:: `3.14159` → `3.14`
- Round Number to Multiple
- Run cURL Command <guide:run-curl-iphone>
	:: Execute an HTTP request from a cURL command string. Simply paste a cURL command from Postman, Swagger, or browser dev tools. Supports common options like headers, body data, authentication, redirects, and more.
- Sample Color from Screen ^[macOS only](platform: "macOS")
- Scan Barcodes in Image
- Scan Documents ^[iOS only](platform: "iOS")
- Scan QR Codes in Image <guide:scan-qr-code-from-photo-iphone>
- Send Distributed Notification ^[macOS only](platform: "macOS")
	- [What are distributed notifications?](/apps/faq#distributed-notifications)
- Set Creation and Modification Date of File
- Set Dictionary Value Using [JSONPath](https://en.wikipedia.org/wiki/JSONPath)
- Show Black Screen ^[iOS only](platform: "iOS")
- Show Notification
- Show Overlay
	:: Display large centered text on a fullscreen overlay. Supports plain text with custom colors and HTML mode for custom styling. The overlay stays until tapped or an optional duration expires.
- Shuffle List <guide:shortcuts-shuffle-list>
- Sign JSON Web Token
	:: Signs a JSON payload as a JWT using HS256.
- Sort List
- Sort List of Dictionaries
- Sort Months
- Spell Out Number
- Toggle Boolean
- Transform Lists
- Transform Text
	- Camel case
	- Pascal case
	- Snake case
	- Constant case
	- Dash case
	- Slugify
	- Strip punctuation
	- Strip quotation marks
	- Strip HTML
	- Strip diacritics
	- JSON Escape
	- Transliterate to Latin
	- Transliterate Latin to Arabic
	- Transliterate Latin to Cyrillic
	- Transliterate Latin to Greek
	- Transliterate Latin to Hebrew
	- Transliterate Latin to Hangul
	- Transliterate Latin to Hiragana
	- Transliterate Latin to Thai
	- Transliterate Hiragana to Katakana
	- Transliterate Mandarin to Latin
- Transform Text with JavaScript
- Trim Text
	:: Keep or drop a number of lines or characters from the start or end of text.
- Trim Whitespace
- Truncate List
- Truncate Number
- Truncate Text
- Use System Font in Rich Text
	- [Example shortcut](https://www.icloud.com/shortcuts/03aecdb46eca496aaf996ebc625a0c54)
- Wake on LAN ^[macOS only](platform: "macOS")
	:: Wake a sleeping computer or network device by sending a [Wake on LAN](https://en.wikipedia.org/wiki/Wake-on-LAN) magic packet.
- Wait for Distributed Notification ^[macOS only](platform: "macOS")
	- [What are distributed notifications?](/apps/faq#distributed-notifications)
- Wait Milliseconds
- Write or Edit Text

### Want more shortcut actions? {#more-actions}

- [Short Run](/short-run)
	:: Run shortcuts from the menu bar or silently in the background via URL scheme
- [Aiko](/aiko)
	:: High-quality transcription (speech to text) in 100 languages
- [Hyperduck](/hyperduck#shortcuts)
	:: Trigger shortcuts on your Mac from your iOS device
- [Supercharge](/supercharge) and [Default Browser](/default-browser)
	:: Set default browser
- [AI Actions](/ai-actions)
	:: Use the ChatGPT API, Ollama, Groq
- [One Thing](/one-thing)
	:: Show text in menu bar
- [Velja](/velja)
	:: Open URLs in a specific browser
- [Velja](/velja) and [Pure Paste](/pure-paste)
	:: Remove tracking parameters from URLs
- [Online Check](/online-check)
	:: Check if online
- [Imago](/imago)
	:: Generate images from text with AI locally
- [Pure Paste](/pure-paste)
	:: Clear clipboard formatting
- [Speediness](/speediness)
	:: Get internet speed
- [Dato](/dato)
	:: Join video calls
- [Any Text](/any-text)
	:: Put text on the iOS Lock Screen
- [Icon Preview](/icon-preview)
	:: Preview app icons
- [Pasteboard Viewer](/pasteboard-viewer)
	:: Get clipboard items
<!-- - Get random animated GIF → [Jiffy](/jiffy) -->

#### Impossible actions {#impossible-actions}

Some common action requests that are not possible:

- Reading what’s on the screen
- Current text selection
- Orientation lock status
- Flashlight status
- Ambient sensor info
- Flight mode status
- Hotspot status
- Hotspot connect/disconnect
- All audio playback destinations
- CarPlay connection status
- Notifications in CarPlay
- Media volume
- More accessibility checks (like reduce white point)
- If charging wirelessly
- Get multiple representation from an item

Anything related to changing system features/settings or interacting with other apps is generally not possible.

For these, I recommend sending a [feature request to Apple](https://feedbackassistant.apple.com).

#### Already exists {#exists}

- Is Wi-Fi On (iOS): Already possible with the built-in “Get Network Details” action.
- Wi-Fi Strength: Already possible with the built-in “Get Network Details” action.

#### Declined actions {#declined-actions}

- Imgur: I generally don’t want to integrate with services. They cause a huge support burden, either by being unreliable, breaking the API, shutting down, and other things.

## Frequently Asked Questions {#faq}

### The actions don’t show up in the Shortcuts app {#actions-not-showing-up}

This is caused by an iOS/macOS bug.

Some things you could try:

1. Restart your device.
1. Change the device language to something else and back.
1. Add [a shortcut that opens the app](https://www.icloud.com/shortcuts/14315b9af3774a0c8cb439718a67fb2f), run it once, relaunch Shortcuts, and see if the actions show up in the Shortcuts app after that.
1. Add [a shortcut with an action of the app](https://www.icloud.com/shortcuts/e3b39e37d8d6439db9119ebbff626958), copy the action, paste it into a new shortcut, and relaunch Shortcuts.
1. Remove the app, install it again, and restart your device.

*Please don’t contact me about this issue. This is a problem with iOS/macOS and out of my control.*

### I get a “errorDomain error 2” error when running an action {#i-get-a-errordomain-error-2-error-when-running-an-action}

Try the [steps for actions that do not show up](#actions-not-showing-up).

### I get “The action could not run because an unknown error occurred” {#unknown-error}
<!-- @faq.keywords large file video memory crash encrypt decrypt -->

Shortcuts shows this message when iOS stopped the action before it could finish. The usual cause is a large file, like a video. iOS limits how much memory and time an action gets when it runs in the background, and some actions must load the whole file into memory. The same file can work on a Mac or in another app, because those do not have these limits.

Things to try:

1. Run the shortcut from the Shortcuts app, not from an automation, a widget, or the share sheet.
1. Restart your device.
1. Run the shortcut on a Mac.

### Why does the Actions app open when my shortcut runs? {#app-opens}

Some actions show something on the screen or need the app in front, like “Show Overlay”, “Scan Documents”, “Pick Color”, and “Ask for Text with Timeout”. iOS opens the Actions app while they run. All other actions run in the background. An app cannot return you to the previous app by itself.

### How can I prevent the app from being offloaded when I have “app offloading” enabled on iOS? {#how-can-i-prevent-the-app-from-being-offloaded-when-i-have-app-offloading-enabled-on-ios}

iOS does not have a way to prevent individual apps from being offloaded (even though it should!) and there is no way for apps to tell iOS not to offload them. I recommend [sending feedback to Apple](https://feedbackassistant.apple.com) about this. You could try [this workaround](https://www.reddit.com/r/ios/comments/85k8b5/disable_offloading_for_specific_apps/).

### How can the Action button do different things depending on how I hold the iPhone? {#action-button}
<!-- @faq.keywords orientation tilt landscape portrait sideways -->

Make a shortcut with an “If” block that checks the result of the “Is Device Orientation” action, and choose the shortcut for the Action button in the Settings app. For example, the button can open the camera when you hold the iPhone sideways, and record a voice memo when you hold it upright. <guide:action-button-multiple-actions-iphone>

### Can the “Show Notification” action send critical alerts? {#can-the-show-notification-action-send-critical-alerts}

No. I applied for Apple’s [Critical Alerts entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.usernotifications.critical-alerts), but it was declined.

Critical Alerts are reserved for very limited use cases such as medical, health, home security, and public safety notifications. General-purpose automation apps like Actions are not eligible.

## Scripting

### URL scheme {#url-scheme}

The app supports the `actions://` URL scheme that can be used to open the app.
