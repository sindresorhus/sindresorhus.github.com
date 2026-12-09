---
title: 'Text Lens'
subtitle: 'Copy unselectable text on screen'
description: 'Copy the text you cannot select on your Mac, in images, videos, PDFs, presentations, or anywhere on your screen. Select an area, and get text you can paste.'
publicationDate: 2025-03-29
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6743369285
hasNoNetworkAccess: true
sharedQuestions: [
	'menu-bar-icons'
]
olderVersions: [
	{
		version: '1.2.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/fl9johm8g2xpnkwb2476z/Text-Lens-1.2.0-macOS-15-1774364288.zip?rlkey=mz0uyd26aimispnl21uqaix32&raw=1'
	}
]
pressQuotes: [
	{
		quote: 'There are many ways to copy text that can’t be easily selected, but few that are as simple and fast as Text Lens […]'
		source: 'Lifehacker'
		url: 'https://lifehacker.com/tech/text-lens-can-copy-any-text-from-mac-screen'
		year: 2025
	}
	{
		quote: 'Developer Sindre Sorhus’s new app extracts text from any area where it cannot be selected. […] Text Lens brings this feature to your Mac and much more.'
		source: 'Compétence Mac'
		translatedFrom: 'French'
		url: 'https://competencemac.com/macos-extraire-du-texte-depuis-nimporte-quelle-source-avec-text-lens/'
		year: 2025
	}
]
feedbackNote: '[It made a mistake or the detection quality could be improved.](/text-lens#quality)'
---

Copy the text you cannot select, in images, videos, PDFs, presentations, or anywhere on your screen. Select an area, and get text you can paste and edit.

**Features**

- Extract text from anywhere on your screen with OCR, also from a paused video <guide:copy-text-from-video-mac> or a scanned PDF <guide:copy-text-from-pdf-mac>
- Scan QR codes and barcodes
- Capture by simply clicking the menu bar icon
- Works completely offline
- Global keyboard shortcuts to capture text, and to extract text from an image on the clipboard or in a file
- Shortcuts action to capture text and use it in a shortcut
- Extract text from images on clipboard or files
- Extract text directly from photo taken with iPhone/iPad camera
- Drag and drop images onto menu bar icon to extract text
- Preserves tables (as tab-separated values) <guide:copy-table-from-image-mac>
- Optionally shows captured text in a window with the ability to edit
	:: Enables doing multiple captures and copy as a single text.
- Privacy focused <section:privacy>

#### Supported languages {#supported-languages}

@Columns {
- English
- French
- Italian
- German
- Spanish
- Portuguese
- Chinese, Simplified
- Chinese, Traditional
- Cantonese, Simplified
- Cantonese, Traditional
- Korean
- Japanese
- Russian
- Ukrainian
- Thai
- Vietnamese
- Arabic
- Arabic, Najdi
- Turkish
- Indonesian
- Czech
- Danish
- Dutch
- Norwegian Nynorsk
- Norwegian Bokmål
- Malay
- Polish
- Romanian
- Swedish
}

#### Privacy

Everything is done locally on your device. Nothing leaves your device.

## Tips

### General

- When in capturing mode, simply click again to exit. You could also press ++Esc++.
- Right-click menu bar icon to capture.
- Select an image file in Finder, or an image in another app, right-click, and choose “Services › Capture via Text Lens” to get the text, QR codes, and barcodes in the image.

### Capture and search the web

You can set up a keyboard shortcut that captures text and immediately searches Google (or any service) with it:

Add the [“Capture & Search” shortcut](https://www.icloud.com/shortcuts/8075578b214e48f9aa3c9b271c8084ae) to the Shortcuts app and then assign a keyboard shortcut to it in the Shortcuts app.

You can adapt this to search any service (DuckDuckGo, Wikipedia, translate, etc.) by changing the URL.

### Captured text window

When you set the “After Capture” setting to “Show in Window” (or “Copy and Show in Window”), captured text is shown in a floating window where you can view and edit it. This is also useful for consolidating multiple captures into a single text.

- If you start a new capture while the window is visible (the window is temporarily hidden while you capture), the new text will be appended to the existing one.
- Copy the whole text with ++Shift+Command+C++.
- Clicking the close button or pressing ++Esc++ will discard the text.

## Frequently Asked Questions {#faq}

### Why does the app require screen recording permission? {#why-does-the-app-require-screen-recording-permission}

macOS requires screen recording permission for any app that reads pixels from the screen. The app needs this to extract text from the areas you manually select. It only captures those specific regions — never your entire screen, never continuously. Nothing ever leaves your device. The app has no network access and cannot connect to the internet.

### Why do I keep seeing screen recording permission reminders? {#screen-recording-reminders}

This is a bug in macOS 15.3 and later, so it only affects the [older version of Text Lens](#older-versions) for macOS 15. Apple added a system that occasionally reminds you which apps have screen recording access. It’s supposed to appear every 90 days, but because of the bug, some users see it constantly. This affects many apps, not just this app.

Workaround:
- Open the Terminal app.
- Run this command:
```console
defaults write ~/Library/Group\ Containers/group.com.apple.replayd/ScreenCaptureApprovals.plist com.sindresorhus.Text-Lens -dict-add kScreenCapturePrivacyHintPolicy 7776000 kScreenCapturePrivacyHintDate -date 2035-12-31; /usr/bin/killall -HUP replayd
```

### Why does capturing from some apps give me nothing? {#capture-protection}

Some apps block screen capture at the system level, for example DRM-protected video and Citrix Workspace. macOS then returns a blank image instead of their content, so there is no text to extract. This affects everything on macOS, including the built-in screenshot tool, and cannot be worked around by any app.

### How is this different from macOS built-in Live Text? {#how-is-this-different-from-macos-built-in-live-text}
<!-- @faq.compares Live Text -->

While macOS Live Text works well for images and photos in supported apps, Text Lens works everywhere on your screen. You can capture text from videos, webpages, presentations, or any app, even when Live Text is not available. Text Lens also works with non-image content like UI elements and rendered text that Live Text can’t detect.

### Can I use the app offline? {#can-i-use-the-app-offline}

Yes. Text recognition runs locally on your Mac. No internet connection is required.

### Can I capture text in multiple languages at once? {#can-i-capture-text-in-multiple-languages-at-once}

Yes. The app can extract text in different languages simultaneously from the same capture. For example, you can capture a region containing both English and Chinese text, and both will be recognized correctly. The language setting is simply a hint to improve the recognition.

### Does the app preserve text formatting when copying? {#does-the-app-preserve-text-formatting-when-copying}

No, only plain text is captured. Formatting like italics, bold, or underlines is not preserved when copying text.

### Can you add support for more languages? {#add-language}

The app uses macOS’s text recognition system, so language support is determined by your operating system.

### Can you improve the text detection quality? {#quality}

The app uses macOS’s text recognition engine, so detection quality is determined by your operating system. Since this is handled by macOS, I cannot modify or improve it.

You can help it in two ways:

- To help it read names, brands, or technical terms, add them in “Settings › Advanced › Custom words” (one word on each line).
- In “Settings › General”, set the “Primary language” to the language of the text.

### I already own Supercharge. Does this offer any benefits over its similar feature? {#supercharge}
<!-- @faq.compares Supercharge -->

Compared to the similar feature in [Supercharge](/supercharge):

- Capture with one click on the menu bar icon
- Extract text from images on clipboard or files
- Extract text directly from photo taken with iPhone/iPad camera
- Drag and drop images onto menu bar icon to extract text
- Optionally shows captured text in a window with the ability to edit
	:: Enables doing multiple captures and copy as a single text.

### How does this compare to TextSniper? {#textsniper}
<!-- @faq.compares TextSniper -->

This app’s advantages:
- Universal capture: Extract text, QR codes, and barcodes with a single action
- Capture with one click on the menu bar icon
- Extract text from clipboard and files
- Drag and drop images onto the menu bar icon to extract text
- Can show captured text in a window with the ability to edit
	:: Enables doing multiple captures and copy as a single text.
- Choice of menu bar icon
- Cheaper

TextSniper advantages:
- Text-to-speech
- More keyboard shortcuts
