---
title: 'Supercharge'
subtitle: 'Elevate your Mac experience'
description: 'More than 200 fixes for macOS: cut and paste files in Finder, close apps in Mission Control, make the green button fill the window, and more. Each is opt-in.'
publicationDate: 2024-09-29
platforms: [
	'macOS'
]
isMenuBarApp: true
setappID: 742
gumroad: {
	id: 'supercharge'
	price: 20
}
releasesRepository: 'sindresorhus/supercharge-meta'
downloadCount: 13000
hasSentry: true
categories: [
	'files'
]
relatedApps: [
	'shareful'
	'menu-bar-spacing'
	'pure-paste'
]
trial: {
	url: 'https://www.dropbox.com/scl/fi/d8f4e0u5u3gzbqkuyzz2e/Supercharge-1.32.0-trial-1796946970.zip?rlkey=lqbb2w6qiotvuq9ts5x654d2p&raw=1'
	limitations: 'The keyboard shortcut inspector and the export and import of app settings work 4 times each'
}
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
	'why-cut-and-paste'
]
olderVersions: [
	{
		version: '1.30.1'
		macOS: '26'
		url: 'https://www.dropbox.com/scl/fi/tdutisvk0tmhkvmwigzud/Supercharge-1.30.1-macOS-26-1794857233.zip?rlkey=ak50uelrt5kb2ref1rxlqil1z&raw=1'
	}
	{
		version: '1.26.0'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/ih52hpepe7ksavzdtsjvl/Supercharge-1.26-0-macOS-15-1777112330.zip?rlkey=1oslvlblu593qi23hs35hpusb&raw=1'
	}
]
pressQuotes: [
	{
		quote: 'Ultimately, though, Supercharge’s utility isn’t any one of its features; it’s the collection itself that brings disparate functionality together under one easily accessible roof.'
		source: 'MacStories'
		url: 'https://www.macstories.net/stories/macstories-selects-2025-recognizing-the-best-apps-of-the-year/#best-mac-app-runner-up'
		year: 2025
		award: 'Best Mac App Runner-Up'
	}
	{
		quote: 'The Finder is where Supercharge shines, fixing legacy behaviors that have frustrated Windows switchers for years.'
		source: 'Lifehacker'
		url: 'https://lifehacker.com/tech/this-app-brings-some-of-my-favorite-windows-features-to-mac'
		year: 2026
	}
	{
		quote: 'It’s almost as if Sindre Sorhus heard every gripe you’ve ever muttered about macOS and turned them into a to-do list of app features.'
		source: 'Today on Mac'
		url: 'https://todayonmac.com/supercharge/'
		year: 2024
	}
	{
		quote: 'Every once in a while, you come across an app that fundamentally changes how you use your Mac. Over the past year, Supercharge has been that app for me. It packs hundreds of tweaks and features that solve macOS’s several annoyances and add improvements that upgrade the experience.'
		source: 'Digital Trends'
		url: 'https://www.digitaltrends.com/computing/this-one-app-has-single-handedly-improved-my-mac-experience/'
		year: 2026
	}
	{
		quote: 'Supercharge by developer Sindre Sorhus, is a Mac app that promises to “elevate your Mac experience.” That’s quite a claim, and one that I have put to the test over the past few weeks. Supercharge is a collection of tools, tweaks and shortcuts that aims to improve your overall macOS experience.'
		source: 'OWC Rocket Yard'
		url: 'https://eshop.macsales.com/blog/97215-supercharge-refines-your-macos-experience-with-more-options-in-more-places/'
		year: 2025
	}
	{
		quote: 'Supercharge for Mac is a robust tool that enhances the macOS experience by unlocking advanced features and offering deep system customizations. Its sleek interface and thoughtful design make it easy to use, while the price offers great value for the level of customization and performance it delivers.'
		source: 'MacSources'
		url: 'https://macsources.com/supercharge-macos-app-review/'
		year: 2025
	}
	{
		quote: 'Once you try the app, you’ll see it was created by a developer using macOS to solve those minor yet never truly minor annoyances. It packs a lot of functionality into one app. It’s a really great app.'
		source: 'MJay Le'
	}
	{
		quote: 'If I am allowed to buy only one app to run on my Mac, this would be the one. I simply can’t live without it. It adds so many useful features, which are absolutely necessary, and keeps adding new, useful features.'
		source: 'Saksham Bind'
	}
]
feedbackNote:
	'''
	**macOS 27.3: macOS no longer asks for access. If Supercharge says that it needs “System & App Protection Override” access, follow [these steps](/apps/faq#device-control-access). Do not choose specific apps.**

	“Dim icons of hidden apps in the Dock” tweak no longer works on macOS 27.2 or later because Apple removed the hidden setting.

	**If you get a “Failed to listen to system events” error or getting continuously re-prompted about permissions after updating to macOS 27, try [resetting privacy permissions](/apps/faq#mac-reset-permissions) and then restart your system. macOS sometimes corrupts these when updating… On macOS 27.3 or later, you must then give access again.**

	If you have moved to a new Mac and need to download the app again, you can download it from your [Gumroad receipt email or Gumroad account](https://gumroad.com/help/article/199-how-do-i-access-my-purchase).

	When reporting bugs, try quitting Supercharge, and if the issue disappears, it is likely not an issue with Supercharge. If the issue is still there, try turning off things in the “Tweaks” settings tab until it does not happen anymore, to narrow down which feature is causing the issue, and let me know.

	If the issue is that a keyboard shortcut is not working, it could be [the secure input problem](/apps/faq#secure-input-problem).

	If you are seeing the Supercharge icon showing up for drives in the Finder sidebar, see [why the icon shows in the sidebar](/supercharge#finder-extension-sidebar-icon).

	The Finder context menu items will not show up in any [sync folder like iCloud, Dropbox, OneDrive, etc](/supercharge#finder-context-menu-icloud)
	'''
---

Cut and paste files in Finder, close apps in Mission Control, and make the green button fill the window. More than 200 small fixes, each off until you want it.

Supercharge has fixes like these for Finder, the Dock, windows, and more.

@Feature(title: "Cut and paste files in Finder") {
	Press ++Command+X++ and then ++Command+V++ to move files, like on Windows. Open files with ++Return++, reopen a closed tab with ++Shift+Command+T++, and create a new text file with ++Option+N++. The right-click menu gets [actions like Copy Path, New From Template, and Open in Terminal](#finder-context-menu).
}

@Feature(title: "Close windows from Mission Control") {
	Right-click a window in Mission Control to close it or quit its app, or press ++Command+W++, ++Command+Q++, ++Command+H++, or ++Command+M++ on the window you point at. You do not have to leave Mission Control first. [More about Mission Control.](#mission-control-improvements)

	The green window button can [fill the screen](#green-traffic-light-button-fill) instead of going fullscreen (when “Displays have separate Spaces” is on), and the yellow one can [hide the app](#yellow-traffic-light-button-hide). <guide:close-window-mission-control-mac>
}

@Feature(title: "Click the Dock to hide apps") {
	Clicking the Dock icon of the active app does nothing by default. Make it [hide the app, minimize its windows, or cycle through them](#dock-icon-click-behavior). Middle-click any running app to do the same, or to quit it.

	The Dock can show without a delay, and you can add [spacers](#dock-spacers) to group your apps. <guide:click-dock-icon-to-minimize-mac>
}

**Features**

- [Finder power-ups](#finder-context-menu): Cut/paste files, new file, templates, open in terminal, inline share services, etc.
- [Better window buttons](#green-traffic-light-button-fill): Green fills instead of fullscreen, [yellow hides app](#yellow-traffic-light-button-hide).
- Notifications: Clear all or click with a shortcut.
- Stop Music app from launching when you press Play/Pause.
- [Auto-quit or hide inactive apps](#auto-quit-apps): Keep focused by automatically managing distraction apps.
- [Keyboard Shortcut Inspector](#keyboard-shortcut-inspector): See which app owns a global hotkey.
- Utility: [Keep Awake](#keep-awake), Cleaning Mode, Cat Mode, auto-select AirDrop target.
- [Capture text](#capture-text) + [Translate anywhere](#capture-translate-text): OCR and instant translate from any screen region.
- [Scan QR & barcodes](#scan-qr-codes): From screen or clipboard, multi-code aware.
- [Isolate Window](#isolate-window): One window, zero distractions.
- Spotlight keyboard shortcuts: Open clipboard history directly.
- Toggles: Dark Mode, Night Shift, etc.
- Extras: Add Dock & Finder sidebar spacers, change default browser without prompts.
<!-- - [Remap dedicated function keys](#remap-dedicated-function-keys) — Make the dedicated Mission Control, Spotlight, Dictation, and Do Not Disturb keys keyboard shortcuts, Supercharge actions, or run shortcuts. -->
<!-- - [Double-tap modifier keys (Fn, Shift, Control, Option, Command) to trigger keyboard shortcuts, Supercharge actions, or run shortcuts](#double-tap-modifier) -->

### All Features

@Chips(label: "Feature groups") {
- [Finder](#finder)
- [Windows](#windows)
- [Dock](#dock)
- [Apps](#apps)
- [Keyboard](#keyboard)
- [Screen capture](#screen-capture)
- [Screenshots](#screenshots)
- [Audio](#audio)
- [Clipboard](#clipboard)
- [Utilities](#utilities)
- [Mouse and trackpad](#mouse-and-trackpad)
- [Menu bar](#menu-bar)
- [Notifications](#notifications)
- [AirDrop and sharing](#airdrop)
- [Files](#files)
- [Toggles](#toggles)
- [Apple apps](#apple-apps)
- [System](#system)
}

#### Finder {#finder}

- Move files by ^[cutting](note: "Without this feature, you have to first copy (++Command+C++) and then remember to move (++Option+Command+V++). The feature works by overriding the normal cut ++Command+X++ keyboard shortcut when Finder is active and executes a copy ++Command+C++ instead. When you then paste ++Command+V++, it executes the native move ++Option+Command+V++ keyboard shortcut. So really, it’s Finder moving the files. This app just makes the keyboard shortcuts more intuitive. If you don’t paste, the files just stay in place. This feature also works with the Forklift app.") (++Command+X++) and pasting (++Command+V++)
- Open files with ++Return++ (you can then rename with ++Shift+Return++ or ++F2++) <guide:open-files-with-enter-finder-mac>
- Reopen last closed tab with ++Shift+Command+T++ <guide:reopen-closed-tab-finder-mac>
	:: Works for tabs closed with ++Command+W++. Similar to “Reopen Closed Tab” in browsers.
- Create new text file with ++Option+N++ *([video](https://github.com/user-attachments/assets/cb2c4606-12eb-4915-a64c-9b8ac3e123cf))* or from the [context menu](#finder-context-menu) <guide:create-text-file-mac>
	:: Set default extension, auto-open after naming, and choose app.
- Move files to the trash with ++⌫++ instead of ++Command+⌫++ <guide:delete-files-delete-key-mac>
- Go back to the previous folder with ++⌫++
	:: This has a bonus feature of highlighting the folder you came from.
- Adds many useful actions to the context menu <section:finder-context-menu>
	:: Copy path, move to, open folder with, AirDrop, folder colors, and more.
- Paste image or plain text as file with ++Command+V++ <guide:save-clipboard-image-as-file-mac>
	:: When the clipboard contains an image or plain text, pressing ++Command+V++ in Finder/Desktop creates a file in the current folder. Normally, this would do nothing as Finder can only paste files. macOS has this built-in for images, but it pastes images as TIFF, which is generally not desirable. Supercharge pastes as PNG. Text can be saved as a plain text or Markdown file.
- Go to the enclosing folder with ++Esc++ <guide:go-up-folder-finder-mac>
	:: Same as ++Command+▲++. ++Esc++ still closes Quick Look and cancels renaming, searching, and dragging.
- Middle-click sidebar items to open in a new tab
- Auto-adjust column widths to filenames in column view, or do it once with a keyboard shortcut <guide:finder-column-width-mac>
	- Known (unfixable) issues:
		- Columns may not adjust correctly in synced folders due to sync status icons.
		- Columns may not expand fully if the Finder window is narrow. A workaround is to make the Finder window very wide.
	- **If you buy Supercharge only for this feature, try the [trial](#trial) first.**
- Invert selection (deselects what’s currently selected and selects everything that wasn’t selected) <guide:invert-selection-finder-mac>
- Move or copy selected files with a keyboard shortcut
	:: Shows a system file dialog to choose where to move files.
- Open new window when activating without windows
	:: By default, when you ++Command+Tab++ to Finder without any windows open, nothing happens. This ensures a new window opens automatically.
- Make ++Command+Q++ close all windows
	:: By default, ++Command+Q++ does nothing in Finder.
- Customize clicking Finder icon in Dock
	:: Choose what happens when you click the Finder icon in the Dock: System default behavior, open new window when already focused (first click focuses, subsequent clicks open new windows), or always open new window.<!-- - [Remap dedicated function keys to custom keyboard shortcuts](#remap-dedicated-function-keys)
	:: Make the dedicated Mission Control (F3), Spotlight (F4), Dictation (F5), and Do Not Disturb (F6) keys trigger any keyboard shortcut, action, or run a Shortcuts app shortcut instead. -->
- Adds many useful services to “Services” in context menus, like in Finder <section:macos-services>
	:: Copy path, move to, AirDrop, and more.
- Toggle Finder with a keyboard shortcut (aka. [visor mode](https://totalfinder.binaryage.com/visor)) <guide:open-finder-shortcut-mac>
- Add [Finder sidebar spacers](#finder-sidebar-spacers)

#### Windows {#windows}

- Focus window on scroll <guide:focus-follows-mouse-mac>
	:: Scroll over a regular window in another app to bring it forward and type there. Scroll without holding a modifier key.
- Close & minimize windows and hide & quit apps directly from Mission Control <section:mission-control-improvements> <guide:close-window-mission-control-mac>
- Unminimizes an app’s windows (all or one) when activated, for example via ++Command+Tab++ <guide:command-tab-minimized-windows-mac>
	:: Finder stays minimized when it becomes active because another app quits or hides.
- Hide all windows (aka. boss mode)
- Isolate window <section:isolate-window> <guide:hide-all-windows-except-current-mac>
- Prevent accidental ++Command+W++ window closes <guide:prevent-accidental-command-w-mac>
	:: Adds a safety layer to ++Command+W++ so you don’t nuke the wrong window (perfect for Safari web apps and standalone sites). Pick your gesture: ++Shift+Command+W++, press ++W++ twice while holding ++Command++, or press-and-hold ++Command+W++ with a visual timer. Works per-app with an inclusion filter, so you can guard only the apps that matter.
- Clicking green traffic light button fills window instead of entering fullscreen <section:green-traffic-light-button-fill> <guide:maximize-window-mac>
- Clicking yellow traffic light button hides app instead of minimizing window <section:yellow-traffic-light-button-hide>
- Quit an app when closing its last window (experimental, similar to Swift Quit and RedQuits) <guide:close-button-quits-app-mac>
	:: Works only when you close the window with the red traffic light button or ++Command+W++. Menu bar apps are ignored.
- Prevent accidental window closing for certain apps <section:prevent-accidental-window-closing>
- Clicking red traffic light button hides app instead of closing its last window for certain apps <section:red-traffic-light-button-hide>
- Minimize all windows or just all except frontmost with keyboard shortcuts and from the menu <guide:minimize-all-windows-mac>
- Minimize all windows of the active app except frontmost with keyboard shortcuts and from the menu
- Unminimize all windows across all apps, or all/first window of active app, with keyboard shortcut and from the menu <guide:unminimize-all-windows-mac>
- Show desktop (menu action)
- Switch to next or previous Space without animation (keyboard shortcut)
	:: Instantly jumps to an adjacent Space without the macOS slide animation.
- Show [poof animation](https://substack.techreflect.org/p/origin-on-macos-cloud-poof-animation) when closing a window by clicking the red traffic light button

#### Dock {#dock}

- Clicking an active app’s Dock icon hides the app, [minimizes its windows](guide:click-dock-icon-to-minimize-mac), or [cycles through its windows](guide:switch-windows-of-same-app-mac) <section:dock-icon-click-behavior>
	:: You can also middle-click any running app for the same actions, plus quit.
- Swipe down on an app’s Dock icon to show its windows in App Exposé, not only the frontmost app’s <guide:show-all-windows-of-app-mac>
- Prevent Dock from showing when moving the mouse pointer to screen edge <guide:hide-dock-completely-mac>
	:: Useful if you want to hide the Dock entirely or only show it with a keyboard shortcut. Does not apply to fullscreen.
- Open new window by Shift+clicking a running app in the Dock <guide:open-new-window-from-dock-mac>
	:: Makes it easy to open a new window for an app, similar to Windows. Works by simulating ++Command+N++ in the app, so it may not work correctly in all apps.
- Launch alternative app when clicking Finder icon in the Dock (like Bloom, QSpace, Path Finder) <guide:change-default-file-manager-mac>
- Disable delay when showing Dock <guide:remove-dock-delay-mac>
	:: Does not apply to fullscreen.
- Clicking a Dock folder reveals it in Finder instead of showing its contents <section:dock-folder-click> <guide:dock-folder-open-in-finder-mac>
- Add [Dock spacers](#dock-spacers) <guide:add-space-to-dock-mac>
<!-- - [Show seconds hand in the Clock app's Dock icon](https://github.com/user-attachments/assets/b1d025dc-0465-4d0f-adf8-48bc079ad438) -->

#### Apps {#apps}

- Automatically quit or hide apps after inactivity <section:auto-quit-apps> <guide:quit-apps-automatically-mac>
- Prevent ^[accidental app quits](note: "The ++Q++ key is next to ++W++, making it easy to accidentally hit ++Command+Q++ (quit) when reaching for ++Command+W++ (close window).") by instead using ++Shift+Command+Q++, pressing ++Q++ twice while holding ++Command++, or [press and hold ++Command+Q++](https://github.com/user-attachments/assets/0515e50f-2a93-4369-836e-085ad462fdf8) (like QBlocker)
- [Launch any app with a customizable global keyboard shortcut](https://github.com/user-attachments/assets/22bf135a-cc39-45ef-82ef-bf23176f0746) <guide:keyboard-shortcut-to-open-app-mac>
	:: Pressing the shortcut again hides the app and activates the previous app, so it works as a quick toggle.
- Export/import (backup) settings for any apps <section:export-import-app-settings>
- Toggle Terminal with a keyboard shortcut <guide:open-terminal-shortcut-mac>
- [Offers to install apps from mounted DMG files](https://github.com/user-attachments/assets/5ecb9b0b-5719-4382-98a0-c3316bd20a6b)
- Automatically accept license agreements shown before mounting DMG files (experimental)
	:: Optional and disabled by default. Applies only to the DMG opening dialog, not agreements inside installers or apps. Works independently of the app installation offer.
- Quit all apps (menu action and keyboard shortcut) <guide:quit-all-apps-mac>
	:: Optionally exclude specific apps.
- Quit all apps except frontmost (menu action and keyboard shortcut)
	:: Optionally exclude specific apps.
- Reset [privacy permissions](https://support.apple.com/guide/mac-help/mchl211c911f/mac) for any apps <guide:reset-app-permissions-mac>

#### Keyboard {#keyboard}

- Hyper key <section:hyper-key> <guide:hyper-key-mac>
	<!-- - [Remap dedicated function keys](#remap-dedicated-function-keys) — Make the dedicated Mission Control, Spotlight, Dictation, and Do Not Disturb keys keyboard shortcuts, Supercharge actions, or run shortcuts. -->
	<!-- - [Double-tap modifier keys (Fn, Shift, Control, Option, Command) to trigger keyboard shortcuts, actions, or run shortcuts](#double-tap-modifier) -->
- Trigger specific Spotlight tabs directly with keyboard shortcuts
	:: Jump straight to Apps, Files, Actions, or Clipboard in Spotlight with customizable keyboard shortcuts.
- Play a sound when a specified keyboard shortcut is triggered
	:: Works for keyboard shortcuts handled by other apps, without changing how that shortcut behaves. Preview sounds in settings, with a button to play and stop each sound. Useful to add some fun sounds to your favorite keyboard shortcuts.
- [Make brightness and volume key adjustments more precise with half and quarter-step increments](https://github.com/user-attachments/assets/e994755b-94ca-4e3c-8f70-5d3bffc3aed1) <guide:volume-smaller-steps-mac>
- Control keyboard brightness with customizable keyboard shortcuts <guide:keyboard-brightness-shortcut-mac>
	:: Only supported for the built-in MacBook keyboard.
- Keyboard shortcut inspector <section:keyboard-shortcut-inspector> <guide:find-which-app-uses-keyboard-shortcut-mac>
- Disable ++Command+Tab++ app switcher <guide:disable-command-tab-mac>
	:: Useful to prevent accidental activation if you don’t use the app switcher.
- Remove Caps Lock activation delay <guide:remove-caps-lock-delay-mac>
	:: Makes Caps Lock respond instantly.

#### Screen capture {#screen-capture}

- Capture text from anywhere on screen <section:capture-text>
- Capture and translate text from anywhere on screen <section:capture-translate-text> <guide:translate-text-on-screen-mac>
- Scan QR codes and barcodes from anywhere on screen <section:scan-qr-codes>
- Pick color on screen and copy (menu action and keyboard shortcut) (Hex, RGB, OKLCH)

#### Screenshots {#screenshots}

- Name screenshots with AI <section:name-screenshots-with-ai> <guide:change-screenshot-name-mac>
	:: Gives new screenshots a descriptive name, like “Kyoto hotel reservation”, using Apple Intelligence on your Mac.
- Auto-copy screenshots to clipboard <guide:screenshot-save-and-copy-mac>
	:: Useful if you want screenshots saved and also instantly available to paste. Renaming an older screenshot does not copy it again. Works with the built-in screenshot tool, and with CleanShot X when it saves to the same folder, including with custom filenames.
- [Show markup tools by default in screenshot preview](https://github.com/user-attachments/assets/20b0cfe8-d588-4329-9132-9120b32da7ff)
	:: Opens drawing and annotation tools automatically in the built-in screenshot preview.
- Auto-open screenshot preview after capturing <guide:edit-screenshot-automatically-mac>
- Open the latest screenshot with a keyboard shortcut, from the menu, or using Shortcuts
	:: Opens your most recent screenshot for markup, Quick Look, or in the app of your choice. Also includes a Shortcuts action to get the latest screenshots.
- Show or hide mouse pointer in screenshots <guide:show-mouse-pointer-in-screenshot-mac>
- Archive old screenshots automatically <guide:clean-up-old-screenshots-mac>
	:: Keeps your screenshots folder tidy by moving old screenshots to a separate location. Works with third-party screenshot apps too.

#### Audio {#audio}

- Prevent the Music app from auto-opening when you don’t want to <guide:stop-music-opening-mac>
	:: For example, when pressing Play/Pause on your keyboard or AirPods. You can also have it launch another app like Spotify instead. Similar to apps like noTunes and Overkill.
- Send media keys to app <guide:media-keys-control-spotify-mac>
	:: Routes play/pause and next/previous track to Music, Podcasts, or Spotify. Useful when macOS keeps sending media keys to the wrong app.
- Mute Quick Look video previews
	:: Automatically mutes videos previewed from Finder with Space while keeping the rest of your Mac audio unchanged.
	<!-- - Pause Music, Podcasts, and Spotify when Safari starts playing video
		:: Automatically pauses Music, Podcasts, and Spotify when Safari or Safari Technology Preview starts playing video. It does not resume playback when the video stops. -->
- Limit output volume after waking and unlocking
	:: Automatically lowers your Mac’s volume to a chosen maximum if it’s louder when you return. Never unmutes or raises volume. Prevents accidental loud audio after leaving your Mac idle.
- [Show input devices in the Sound menu bar item menu](https://github.com/user-attachments/assets/e6015206-c927-4c97-8f66-7408231d4f23) <guide:change-microphone-mac>
	:: By default, it only shows output devices.
- Toggle mute sound
	:: Mute or unmute your Mac sound with a keyboard shortcut, from the menu, or using Shortcuts.
- Toggle mute microphone (like Shush)
	:: Mute or unmute your microphone with a keyboard shortcut, from the menu, or using Shortcuts. A new action replaces any pending mute change. Can show a menu bar icon for the current state. [Video of muting the microphone.](https://www.dropbox.com/scl/fi/dh8qprcekcjftnjc1hy2l/Mute-microphone-Screen-Shot-2025-07-31-at-19.16.08-1753983397.mp4?rlkey=i9c1ehd348v07g72t2ahpqcsz&raw=1)
- Mute microphone while typing
	:: Automatically mutes the microphone input while you’re typing and unmutes shortly after you stop. Only activates when the microphone is in use. Useful for video calls with loud keyboards. Similar to the discontinued Unclack app.
- Cycle audio output and input devices <guide:switch-audio-output-shortcut-mac>
	:: Switch the default sound output or input device to the next one with a keyboard shortcut or using Shortcuts, cycling back to the first at the end. Useful for quickly jumping between speakers, headphones, and microphones. Similar to the SoundSwitch app on Windows.
- [Only show sound menu bar icon when either muted or unmuted](https://github.com/user-attachments/assets/10447e39-f288-406b-a504-6ab7b8fcf261)

#### Clipboard {#clipboard}

- Automatically clear clipboard for improved privacy <section:automatic-clipboard-clearing>
- Clear clipboard *(menu action and keyboard shortcut)* <guide:clear-clipboard-mac>
- Disable [Universal Clipboard](https://support.apple.com/102430) without disabling [Handoff](https://support.apple.com/102426) <guide:turn-off-universal-clipboard-mac>
	:: Useful if clipboard syncing feels slow or annoying.

#### Utilities {#utilities}

- Cleaning Mode <guide:lock-keyboard-cleaning-mac>
	:: Makes your screen black and disables keyboard and mouse to let you safely clean your device. [Video of Cleaning Mode.](https://www.dropbox.com/scl/fi/6vm94elcusix6oqe5su78/434266737-572f4e43-d42a-49c2-925f-4db90ebbfd06-1748011610.mp4?rlkey=r538vzwv0k9ba5rjqhw4goaa7&raw=1)
- Cat Mode
	:: Disables keyboard and mouse to prevent cats and other cute creatures from interfering with your computer. Similar to Cleaning Mode but without blacking out the screen. [Video of Cat Mode.](https://www.dropbox.com/scl/fi/tpxsx5i9r1vkjlf2recad/Cat-Mode-1756829427.mp4?rlkey=wfyu7192971mnu19p3i2mmqs4&raw=1)
- Run shortcuts from the menu <section:run-shortcuts>
	:: Show your favorite shortcuts from the Shortcuts app in the menu. Also available in [Short Run](/short-run) and [Super Menu](/super-menu).
- Keep computer awake <section:keep-awake>
- [Change default browser](https://github.com/user-attachments/assets/b58a04da-2bdc-4bd0-bed4-ba62ba456491) (without a prompt)
	:: Also available as an [independent app](/default-browser).
- Shortcuts actions

#### Mouse and trackpad {#mouse-and-trackpad}

- Simulate middle-click with a trackpad gesture <guide:middle-click-trackpad-mac>
	:: Detects a multi-finger tap or physical click (3, 4, or 5 fingers) on the trackpad and synthesizes a middle-click, making all middle-click features work without a physical middle mouse button. The click variant is handy if you have “Tap to click” disabled or want a more deliberate gesture. Lift all fingers to reset recognition before the next gesture.
- Adjust volume and display brightness with trackpad gestures
	:: Slide along the left or right side of the trackpad, or use a 3, 4, or 5-finger swipe. Adjust the sensitivity to make changes more or less precise, and optionally require holding ++Shift++ for side slides to prevent accidental triggering while typing.
- Center mouse pointer on primary display when waking and unlocking <guide:find-mouse-pointer-mac>
	:: Helps you quickly locate the mouse pointer after returning to your Mac. Also available via keyboard shortcut.
- Hide mouse pointer automatically after a period of inactivity or with keyboard shortcut (like Cursorcerer) <guide:hide-mouse-pointer-mac>
	:: After the pointer hides from inactivity, it reappears when you move the mouse, including while dragging, or release a mouse button. If you hide it with the shortcut, move the mouse or press the shortcut again.

#### Menu bar {#menu-bar}

- Show the [menu bar window](https://github.com/user-attachments/assets/1b8e2e12-187a-4d32-8ba3-c13f154de9e0) for the Passwords app with a keyboard shortcut
- Show the [menu bar window](https://github.com/user-attachments/assets/567bbbf5-12a1-45be-8ffa-93712574d4a0) for the Weather app with a keyboard shortcut <guide:weather-menu-bar-mac>
- Show the window for the “Now Playing” menu bar item with a keyboard shortcut
<!-- - Replace the Apple logo in the menu bar with the classic six-color Apple logo
	:: Shows the original rainbow-striped Apple logo from the classic Mac era across all connected displays. -->

#### Notifications {#notifications}

- Clear notifications with a keyboard shortcut or from the menu <guide:clear-all-notifications-mac>
	:: Clear All Notifications briefly opens Notification Center to clear older notifications as well as visible banners.
- Click top visible notification with a keyboard shortcut
- Auto-dismiss Shortcuts “Running your automation” notifications
	:: Automatically dismisses the “Running your automation” notifications that appear when running Shortcuts automations.

#### AirDrop and sharing {#airdrop}

- Automatically select AirDrop target
	:: Enter a device name to automatically select it when the AirDrop dialog appears.
- Move files received through AirDrop to a specified folder <guide:change-airdrop-folder-mac>
	:: Automatically move files from the Downloads folder as soon as they are received.
- Prevent Finder window from opening when receiving through AirDrop
	:: Stops Finder from opening a new window and stealing focus when you receive AirDropped files.
- Exclude AirDrop, Mail, and Messages from the system Share menu <guide:remove-airdrop-from-share-menu-mac>
	:: macOS usually shows these items by default. Each checkbox is briefly unavailable while Supercharge checks or saves its setting.

#### Files {#files}

- Archive old items in the Downloads folder automatically <guide:clean-up-downloads-folder-mac>
	:: Keeps your Downloads folder tidy by moving older items to a separate location based on when they were added.
- Auto-open downloaded calendar event (`.ics`) files and move them to trash after import
	:: Optionally remove alarms from events.
- Lowercase file extension of files in Downloads folders
	:: For example, images from iPhone, which usually have `.JPG` or `.HEIC` extensions. Applies to both the local Downloads folder and the Downloads folder in iCloud Drive.
- Eject all disks (menu action and keyboard shortcut) (optionally exclude some) <guide:eject-all-drives-mac>
- Empty trash *(menu action and keyboard shortcut)* <guide:empty-trash-shortcut-mac>

#### Toggles {#toggles}

- Toggle dark mode <guide:dark-mode-keyboard-shortcut-mac>
- Toggle [Night Shift](https://support.apple.com/102191) <guide:night-shift-keyboard-shortcut-mac>
- Toggle [True Tone](https://support.apple.com/102147)
- Toggle low power mode
- Toggle ^[grayscale mode](note: "Grayscale mode on macOS can be a useful tool for various purposes. It can help reduce eye strain during long work sessions, especially in low-light environments. For designers and developers, it’s valuable for checking contrast and readability of user interfaces without the influence of color. Content creators may use it to evaluate the tonal balance of images or videos. Additionally, some users find that grayscale helps minimize distractions and improve focus by reducing the visual appeal of non-work-related apps and websites. While initially an adjustment, many users report increased productivity and a more mindful approach to computer usage when employing grayscale mode periodically.") <guide:grayscale-keyboard-shortcut-mac>
- Toggle [desktop icons](guide:hide-desktop-icons-mac) and [widgets](guide:hide-desktop-widgets-mac) visibility
- Toggle [hot corners](https://support.apple.com/guide/mac-help/mchlp3000/mac) <guide:turn-off-hot-corners-mac>
- Toggle menu bar auto-hide <guide:hide-menu-bar-mac>
- Toggle function keys (switch between using F1, F2, etc., as standard function keys or media keys) <guide:toggle-function-keys-shortcut-mac>
	:: Only supported for the built-in MacBook keyboard and Magic Keyboard.
- Toggle iOS notifications <guide:turn-off-iphone-notifications-mac>
	:: Only works if your Mac supports notifications from iOS.

#### Apple apps {#apple-apps}

- Mail: Copy message link <section:mail-copy-message-link> <guide:copy-link-to-email-mac>
- Notes: Copy note link <section:notes-copy-note-link> <guide:copy-link-to-note-mac>
- Safari: Use ++⌫++ and ++Shift+⌫++ to navigate back and forward
- TextEdit: Open a blank document instead of file picker on launch <guide:textedit-new-document-mac>
- Override Maps app language <guide:change-apple-maps-language-mac>
	:: macOS doesn’t allow changing the Maps app language in System Settings. This fixes that. Useful when search doesn’t work well with your system language.

#### System {#system}

- Sleep displays (menu action and keyboard shortcut) <guide:turn-off-display-shortcut-mac>
	:: Puts all your Mac’s screens to sleep.
- Start screen saver (menu action and keyboard shortcut) <guide:start-screen-saver-shortcut-mac>
	:: Starts your configured macOS screen saver. Enable it under “Shown menu items”.
- Open system settings directly (usually requires a lot of clicks):
	- Hide My Email
	- Private Relay
	- VPN & Filters
- Access hidden iMac and MacBook Neo accent colors
	:: Apply the special accent colors from iMac and MacBook Neo models on any Mac. These colors are normally only available on their respective models. Note: iMac computers have a fixed model accent color that cannot be modified through this feature. [Screenshot of the accent colors.](https://www.dropbox.com/scl/fi/oq8v03kvqj8kq4tnipqsz/Screen-Shot-2025-10-06-at-20.40.35-1759751136.png?rlkey=756uo6hmfepec095ibzcbw1pb&raw=1)
- Prevent text clippings by disabling text dragging <guide:stop-text-clippings-mac>
- Flush DNS cache <guide:flush-dns-cache-mac>

### Mentions

- [Video review](https://www.youtube.com/watch?v=hp-WMYZQ75U)
	- [Follow-up](https://www.youtube.com/watch?v=srZH0eTjylU)
- [11 Mac Apps I (Almost) Can’t Live Without (FromSergio)](https://www.youtube.com/watch?v=ozVkroyqVGU&t=122s)
- [Tiny macOS utility apps I love – Part 6](https://creativerly.com/tiny-macos-utility-apps-part-6/#supercharge)
- [Video walkthrough (Spanish)](https://www.youtube.com/watch?v=jvwbDM4cfC8)

### Features explained

#### Run shortcuts {#run-shortcuts}

Add shortcuts from the [Shortcuts](https://support.apple.com/guide/shortcuts-mac/intro-to-shortcuts-apdf22b0444c/mac) app to the menu for quick access. Show them in the main menu or a submenu. This is especially powerful as shortcuts can run AppleScript and shell scripts.

You can even configure shortcuts to only show up when specific apps are active.

Launch apps, run scripts, automate tasks — anything Shortcuts can do, now just one click away.

[Screenshot of shortcuts in the menu](https://www.dropbox.com/scl/fi/ny886w93chpav0b325ioi/441329057-67290c47-4d78-490f-b0b8-f263ebc1022d-1748012141.png?rlkey=kf2ha9ygkvd4iu3zme8a0wo07&raw=1)

Example shortcuts:
- [Presentation Mode](https://www.icloud.com/shortcuts/c559563486a74b1dafb6ca2cb05e2cb5): Turns on “Do Not Disturb”, keeps screen awake, and hides desktop icons.
- [Toggle Do Not Disturb](https://www.icloud.com/shortcuts/17a79c58e70446c5a0f1c1c89653a4aa)
- [Flush DNS cache](https://www.icloud.com/shortcuts/a91b36f037d74cd7a647284e8c376f3d)
- [Keep computer awake for 1 hour](https://www.icloud.com/shortcuts/b5a51cb8ef664377a0536de34711a641)

**How is this better than the built-in Shortcuts menu bar item?**

- One less menu bar item.
- Closes the menu when running a shortcut.
- Shortcuts can be configured to only show up for specific apps.
- Shortcuts can be shown in a submenu.
- Visually less noisy.

#### Keep awake {#keep-awake}

Prevent your Mac from sleeping and optionally prevent your screen from dimming.

Hold ++Option++ while choosing “Keep Awake” in the Supercharge menu to temporarily use the opposite screen behavior without changing the setting.

While active, the menu item shows whether the current session keeps the display on or allows it to sleep.

A menu bar icon can be shown when active for visual indication.

For advanced features like timing, check out [Lungo](/lungo).

> [!IMPORTANT]
> It will not prevent your computer from sleeping if you close the lid (except when connected to power and an external display). This is a macOS safety precaution and out of my control.
>
> Imagine you activate it while your computer is doing a heavy task and then put the laptop in your bag. Your laptop could easily overheat.

> [!NOTE]
> This will not prevent you from appearing idle in apps like Slack, Teams, or Discord, which track mouse movement to determine activity.

#### Dock icon click behavior {#dock-icon-click-behavior}

By default, clicking an app’s Dock icon when the app is active does nothing. With Supercharge, you can make it either hide the app, minimize all its windows, or cycle through the app’s windows. This can be particularly useful for quickly clearing your workspace or navigating between windows.

You can also choose to unminimize all windows instead of just one when clicking a Dock icon of an app with minimized windows.

#### Clicking green traffic light button fills window instead of entering fullscreen {#green-traffic-light-button-fill}

Makes clicking the green traffic light button fill the window to fit the screen instead of entering fullscreen mode. Hold ++Option++ while clicking for the default fullscreen behavior. Click again to restore the previous window size.

[Screenshot of the green traffic light button setting](https://github.com/user-attachments/assets/41dd0f46-05f7-46f2-b9a5-a5ae441da8a9)

*It requires the “Displays have separate Spaces” system setting to be enabled because it relies on the window tile functionality, which is only available then.*

#### Clicking yellow traffic light button hides app instead of minimizing window {#yellow-traffic-light-button-hide}

Makes clicking the yellow traffic light button hide the app instead of minimizing the window. Hold ++Option++ while clicking for the default minimize behavior.

#### Prevent accidental window closing for certain apps {#prevent-accidental-window-closing}

Disables the red traffic light button for selected apps to prevent accidentally closing windows. This is particularly useful for apps where you want to be extra careful about not losing your work.

You can hold ++Option++ while clicking the red traffic light button to close the window.

#### Clicking red traffic light button hides app instead of closing its last window {#red-traffic-light-button-hide}

For selected apps, clicking the red traffic light button on the app’s last window hides the app instead of closing the window. The app keeps running, and the window is there when you return. Useful for chat and music apps, and for apps that quit when you close their window. When the app has other windows open, the window closes as usual.

You can hold ++Option++ while clicking the red traffic light button to close the window.

#### Keyboard shortcut inspector {#keyboard-shortcut-inspector}

Detects which apps are listening to or have registered a certain global keyboard shortcut, and which enabled macOS system shortcuts use it, including Space navigation, zoom, contrast, customized combinations, and shortcuts without modifiers, such as F11 for Show Desktop. Only enabled system actions are named, even when several actions share a combination. This is useful for troubleshooting keyboard shortcut conflicts between apps. Simply press a keyboard shortcut combination to see matching system shortcuts and possible app listeners. When several inspected apps share a registered hotkey, it lists each detected owner. Some system shortcuts are shown with a generic label when their name is unknown. The inspector also shows the combination it received, and tells you when no inspected app received it, which may mean a system shortcut, a global hotkey, or another app’s event tap took it first. It also inspects shortcuts sent directly to an app by utilities such as SteerMouse.

It does the same job as ShortcutDetective, the free app of Irradiated Software that is no longer maintained, and it works on Apple silicon without Rosetta.

It is able to detect most shortcuts, but not all. Shortcuts consumed by another app before the inspector can observe them cannot be detected. Modifier-only double-tap shortcuts, like double Command or double Option, cannot be detected because macOS does not expose those registrations. App-registered hotkeys must include Command, Control, Option, or Shift. Their owners can only be detected after the inspector observes the key press, and attribution may have false positives. Pause briefly between shortcuts, as presses less than 200 ms apart can mix results. Apps launched after you click “Detect” are not included. Click “Stop” and then “Detect” again to include them.

[Screenshot of the keyboard shortcut inspector](https://github.com/user-attachments/assets/0f3ddfaa-caf5-471d-a880-93c97952dada)

#### Automatic clipboard clearing {#automatic-clipboard-clearing}

The clipboard is a common privacy risk as it can retain sensitive content (passwords, credit card numbers, private messages) long after you’ve copied it. Any app on your Mac can silently read the clipboard at any time.

When enabled, it automatically clears the clipboard:
- About one minute after copying. Copying again restarts the timer, so an earlier copy’s timer does not clear the new content.
- When your Mac sleeps or locks
<!-- - 10 seconds after pasting with Command+V -->

This ensures sensitive data doesn’t linger in your clipboard longer than needed, protecting you from both accidental exposure and malicious apps.

<!-- #### Double-tap modifier key {#double-tap-modifier}

Trigger actions by quickly double-tapping modifier keys (Fn, Shift, Control, Option, Command). Configure each key independently — left and right variants can have different actions.

For each modifier, choose to:
- Trigger a keyboard shortcut
- Run a built-in action (toggle dark mode, show desktop, etc.)
- Run a shortcut from the Shortcuts app

Great for quickly launching apps (through a shortcut), toggling settings, or triggering automations without memorizing complex key combinations.

**Notes:**
- The <kbd>Fn</kbd> key will not work if you have configured a “Press 🌐 key to” action in “System Settings → Keyboard”.
- macOS uses double-tap <kbd>Control</kbd> for Dictation by default. You may want to disable that in “System Settings → Keyboard → Dictation” if using <kbd>Control</kbd> here. -->

#### Isolate window {#isolate-window}

Hides all other apps and minimizes all other windows of the current app, leaving only the frontmost window visible. It’s like a turbocharged “Hide Others”, but also minimizes your extra windows in the current app, so you see just the one you care about.

Perfect for quickly clearing away distractions when you have many windows open (for example, multiple Safari windows across profiles).

Available as a menu action, a customizable keyboard shortcut, and as a Shortcuts action for automations.

#### Hyper key {#hyper-key}

Remaps ++Caps Lock++ to function as a Hyper key — a single key that simultaneously activates all standard modifiers (Control + Option + Shift + Command). This enables the creation of highly unique shortcuts that are unlikely to conflict with existing ones, making them both easy to remember and quick to use.

#### Automatically quit or hide inactive apps {#auto-quit-apps}

Automatically quits or hides apps when you’re not using them, to maintain focus and free system resources. Like [Quitter](https://marco.org/apps#quitter) or Raycast’s [Auto Quit](https://manual.raycast.com/auto-quit), but built into Supercharge.

Set up rules per app: quit or hide after a certain amount of inactivity. You might hide Slack after 3 minutes but quit X (Twitter) after 5 minutes, depending on how you work.

Pauses a rule while that app is using the microphone, while any camera is in use, or while the screen is being captured. You can opt a rule into quitting or hiding even during calls or recording. Won’t affect the active app. Menu bar-only apps won’t be affected since they never become active or inactive.

[Screenshot of the auto quit rules](https://www.dropbox.com/scl/fi/am443hh5uuglk8fiwmdqk/Auto-quit-feature-Screen-Shot-2025-11-06-at-15.45.16-1762418767.png?rlkey=fbbdi22wsdclq1cxeiwiijlam&raw=1)

> [!TIP]
> To enable only during specific times, places, or Focus modes, you can automate it with the Shortcuts app.

**Why use auto-quit instead of just closing apps manually?**

Apps don’t close themselves. You check Slack once, then switch to other work and it sits there all day using 3GB of memory, spiking CPU on animated GIFs, draining battery. Same with Discord, Teams, Twitter. They accumulate. You could manually quit them each time, but you won’t. Nobody does consistently. Even when backgrounded, these Electron apps consume resources that macOS App Nap can’t fully reclaim. Auto-quit handles it automatically: apps only run when you’re actually using them, not because you forgot to close them hours ago. Removes both the resource drain and the notification temptation that breaks your flow state.

**Why not apply to all apps automatically?**

Safety and control. You don’t want your code editor or music player suddenly quitting. Each app needs different timing: hide Slack after 3 minutes, quit Mail after 10. Manual selection ensures only resource-heavy, distraction-prone apps get auto-quit—not your productivity tools or background utilities.

#### Add spacers to the Finder sidebar {#finder-sidebar-spacers}

Creates visual separators in the Finder sidebar to help organize your folders into groups. Simply drag the spacer between two folders in the sidebar. The spacer appears as an invisible folder.

> [!NOTE]
> The spacer still shows a folder icon. It’s not possible to hide this.

[Screenshot of spacers in the Finder sidebar](https://www.dropbox.com/scl/fi/7ndp0sdiocgf0n7xdbolz/441615369-d929e3fe-6605-46f6-a99f-6f0f3486a88e-1748012169.png?rlkey=xr7716dr9xiyim0pu80qv6n5x&raw=1)

#### Finder context menu additions {#finder-context-menu}

Adds the following actions (can be customized) directly in the right-click menu in Finder:

- New Text File
	:: Shown only when right-clicking an empty area in Finder.
- New From Template <guide:file-templates-finder-mac>
	:: Creates new files from templates. For example, a Markdown or Excel file. Templates can be organized in subfolders. Click a folder to copy its entire structure, or navigate into it to select individual files. Shown only when right-clicking an empty area in Finder, not a file. Supports dynamic placeholders in filenames (like `Diary {datetime-fixed}` → `Diary 2025-02-14 15.30`). And you can even have the file automatically open after naming it. [Screenshot of New From Template.](https://github.com/user-attachments/assets/cb401a0e-2e40-4714-9493-b91563a7b387)
- Open in New Window <guide:open-folder-in-new-window-mac>
	:: Opens the folder in a new window instead of a tab, even if you have set new windows to open as tabs. This action also shows up in the context menu for sidebar items. Useful when you want to view multiple folders side by side or drag items between locations.
- Image/Video Dimensions
- File Size
- Date Created
	:: Shows the file’s creation date. Click to copy.
- Date Modified
	:: Shows when the file was last modified. Click to copy.
- Date Added
	:: Shows when the file was added to the current folder. Click to copy.
- Copy Path
- Copy Filename <guide:copy-file-names-mac>
- Copy File URL <guide:link-to-file-or-folder-mac>
	:: Useful for deep links. Clicking such link reveals it in Finder.
- Copy Markdown Link
	:: Useful for deep links. Clicking such link reveals it in Finder.
- Copy Contents <guide:copy-file-contents-mac>
	:: Copies the contents of text files to the clipboard.
- Open Folder With
	:: [Missing apps?](/supercharge#add-app-open-folder-with)
- Make Symlink <guide:create-symlink-mac>
- Cut & Paste
	:: Adds Windows-style “Cut” and “Paste” to move files: right-click files and choose “Cut”, then right-click the destination folder and choose “Paste”.
- Paste Here
	:: No empty space to click in a full Finder window? Right-click a file and choose “Paste Here” to paste copied items into its folder. This works on its own. If you used “Cut” in Supercharge’s context menu, it moves the items instead.
- Move To… <guide:move-files-instead-of-copying-mac>
	:: Moves files and folders to a destination you choose each time.
- Move To <guide:move-to-folder-right-click-mac>
	:: Moves files and folders to a saved destination folder or a direct child folder nested under a saved destination.
- Move To — Inline
	:: Shows move destinations directly in the context menu, for example “Move to Sorteras”. Destinations can have source folder limits and optional folder icons.
- Copy To…
	:: Copies files and folders to a destination you choose each time.
- Copy To
	:: Copies files and folders to a saved destination folder or a direct child folder nested under a saved destination.
- Copy To — Inline
	:: Shows copy destinations directly in the context menu, for example “Copy to Sorteras”. Destinations can have source folder limits and optional folder icons.
- Copy Here…
	:: The reverse of “Copy To”. Right-click a folder (or empty space in a window) and choose files or folders from anywhere to copy into it. Handy when you are deep in a folder and want to bring in something from elsewhere, like the Desktop, without dragging between windows.
- Move Here…
	:: The reverse of “Move To”. Right-click a folder (or empty space in a window) and choose files or folders from anywhere to move into it. Handy when you are deep in a folder and want to bring in something from elsewhere, like the Desktop, without dragging between windows.
- Share
	:: Shows the old-style Share item that is a submenu instead of a separate popover, which is faster to access. You can exclude AirDrop, Messages, and Mail from the menu, which are normally forced to be shown. However, there is no way to hide the existing Share item.
- Inline Share Services
	:: Shows selected share extensions directly in the context menu for faster sharing. Customize which services appear in settings. [Screenshot of the share services in the context menu](https://www.dropbox.com/scl/fi/wqlofapn6k11s3x2atmcp/Screen-Shot-2025-10-19-at-23.52.14-1760892902.png?rlkey=ek55ijtrjufe6if922cll2k2j&raw=1)
- Open in App <guide:open-folder-in-vs-code-mac>
	:: Adds menu items like “Open in Visual Studio Code” directly to the Finder context menu. Text editors show up for folders and text files, while other apps only show up for types they support. [Screenshot of Open in App.](https://github.com/user-attachments/assets/980340bc-a257-475c-9a02-7b98853df9a7)
- Open in Terminal (like Go2Shell)
	:: Shown only when right-clicking a folder or an empty area in Finder. Supports Terminal, iTerm, Ghostty, kitty, WezTerm, Alacritty, Warp, Prompt, Kaku, Rex, and cmux.
- AirDrop
	:: Shares files via AirDrop.
- Email
	:: Creates a new email message in the default email app with the selected files as attachments. Works with Mail, Outlook, Spark, Mimestream, Airmail, Canary Mail, eM Client, and maybe other apps. Not Thunderbird.
- Run Shortcut
	:: Shares files with a shortcut from the Shortcuts app.
- Update Modified Date
- Folder Color <guide:change-folder-color-mac>
	:: Changes the color of folders. [Screenshot of Folder Color.](https://github.com/user-attachments/assets/0687455b-61d3-4fdd-a863-1e378a3701d5)
- Toggle Hidden Files <guide:show-hidden-files-mac>
	:: Toggles visibility of hidden files.
- New Folder Inside <guide:create-new-folder-mac>
	:: Creates a new folder inside the selected folder and automatically opens it for renaming. Only shown when selecting a single folder.
- Flatten Folder <guide:flatten-folder-mac>
	:: Moves all files from subfolders to the folder’s root, eliminating nesting. Useful for cleaning up messy downloads or simplifying complicated folder structures. Handles duplicate names automatically.
- Make Executable
	:: Makes files executable, similar to `chmod +x` in the terminal. Useful for shell scripts.
- Invert Selection
	:: Selects the files and folders in Finder that are not selected.
- Delete Immediately <guide:delete-files-without-trash-mac>
	:: Permanently deletes files and folders without sending them to the Trash.
- Copy Checksum
	:: SHA-1, SHA-256, SHA-384, SHA-512, MD5, CRC32
- Unquarantine <guide:open-app-from-unidentified-developer-mac>
	:: Removes the quarantine flag that macOS adds to downloaded files and apps. This removes [security prompts](https://github.com/user-attachments/assets/adbf3c7e-8fee-4cd9-9a90-3958badfa94e) and restrictions for trusted items.
- Scan QR Code
	:: Scans QR codes in images and copies the content to the clipboard. Only shown when right-clicking image files.
- Rename with AI
	:: Gives images, like screenshots, and PDFs a [descriptive name](#name-screenshots-with-ai) using Apple Intelligence on your Mac. Only shown when right-clicking images or PDFs.
- Restore Original Name
	:: Gives files renamed with AI back the name they had before. Only shown for files renamed with AI.
- Print <guide:print-multiple-files-mac>
	:: Prints files directly with the default printer without showing any dialog.
- Remove Location Metadata
	:: Removes GPS location metadata from images to protect your privacy.
- Remove All Metadata
	:: Removes all metadata (EXIF, GPS, etc.) from images.
- Lock / Unlock <guide:lock-file-or-folder-mac>
	:: Locks or unlocks files and folders. Locked items cannot be modified, renamed, or deleted until unlocked. Same as “Finder › Get Info › Locked”.
- Git: Go to Root
	:: Navigates to the Git repository root folder in the current Finder window. Only shown when inside a Git repository.
- Git: Show on GitHub
	:: Opens the selected file or folder on GitHub at the current commit. Only shown when inside a GitHub repository with an “origin” or “upstream” remote pointing to GitHub.
- App: Bundle Identifier <guide:find-app-bundle-id-mac>
	:: Shows the app’s bundle identifier. Only shown when selecting a single app. Click to copy.
- App: Version <guide:check-app-version-mac>
	:: Shows the app’s version. Only shown when selecting a single app. Click to copy.
- App: Show on App Store
	:: Opens the app’s page in the App Store app. Only shown when selecting a single app.
- App: Copy App Store URL
	:: Copies shareable links to the App Store pages of the selected apps.
- Is Identical <guide:check-if-files-are-identical-mac>
	:: Shows whether two or more selected files are identical.
- Is Identical (Interactive)
	:: Opens a comparison window showing whether selected files are identical. Supports drag-and-drop to add more files. Groups identical files together and lists unique files separately. [Screenshot of the comparison window.](https://www.dropbox.com/scl/fi/cctbogzq60huyxceoa5xh/Is-Identical-Supercharge-Screen-Shot-2025-12-11-at-04.59.12-1765425592.png?rlkey=gzwhyzvgmakzz5r14nvrkko1s&raw=1)
- Copy Folder Tree <guide:copy-folder-tree-mac>
	:: Copies the folder’s tree structure to the clipboard using a visual tree format with box-drawing characters. Useful for documentation, sharing folder layouts, or pasting into chat.
- Combine Contents of Folders <guide:merge-folders-mac>
	:: Moves all direct contents from the selected folders into the alphabetically first folder. Empty source folders are deleted. Only shown when selecting two or more folders.
- Show Symlink Original
	:: Reveals the original file or folder that a symlink points to. Only shown for symlinks.

*They appear at the bottom of the context menu. There is no way to change that. [They also won’t appear in iCloud, Dropbox, OneDrive or any other sync folder.](#finder-context-menu-icloud)*

#### Services {#macos-services}

- Copy Path
- Copy Filename
- Copy File URL
	:: Useful for deep links. Clicking such link reveals it in Finder.
- Copy Markdown Link
	:: Useful for deep links. Clicking such link reveals it in Finder.
- Copy File Contents
	:: Copies the contents of text files to the clipboard.
- Copy Checksum (SHA-1, SHA-256, SHA-384, SHA-512, MD5, CRC32)
	:: Copies checksums of files.
- AirDrop
	:: Shares files via AirDrop.
- Run Shortcut
	:: Shares files with a shortcut from the Shortcuts app.
- Scan QR Code
	:: Scans QR codes from images and copies their content to the clipboard.
- Rename with AI
	:: Gives images, like screenshots, and PDFs a [descriptive name](#name-screenshots-with-ai) using Apple Intelligence on your Mac.
- Restore Original Name
	:: Gives files renamed with AI back the name they had before.
- Email
	:: Creates a new email message in the default email app with the selected files as attachments. Works with Mail, Outlook, Spark, Mimestream, Airmail, Canary Mail, and maybe other apps. Not Thunderbird.
- Open URLs
	:: Opens all given URLs or those automatically detected in text.
- Copy URLs
	:: Copies all given URLs or those automatically detected in text.
<!-- - Remove Location Metadata
	:: Remove GPS location metadata from images.
- Remove All Metadata
	:: Remove all metadata (EXIF, GPS, etc.) from images. -->

Finder-specific services:

- Move To…
	:: Moves files and folders to a destination you choose each time.
- Copy To…
	:: Copies files and folders to a destination you choose each time.
- Open in Terminal
	:: Shown only when right-clicking a folder in Finder. Supports Terminal, iTerm, Ghostty, kitty, WezTerm, Alacritty, Warp, Prompt, Kaku, Rex, and cmux.
- Update Modified Date
	:: Updates the modified date of files and folders to the current time.
- Make Symlink
- Unquarantine
	:: Removes the quarantine flag that macOS adds to downloaded files and apps. This removes [security prompts](https://github.com/user-attachments/assets/adbf3c7e-8fee-4cd9-9a90-3958badfa94e) and restrictions for trusted items.
- New Folder Inside
	:: Creates a new folder inside the selected folder and opens it for renaming.
- Flatten Folder
	:: Moves all files from subfolders to the folder’s root, eliminating nesting.
- Make Executable
	:: Makes files executable, similar to `chmod +x` in the terminal. Useful for shell scripts.
- New Text File in Finder
	:: Creates a new text file in the current folder. You must right-click an existing file or folder to access it.
- Invert Selection in Finder
	:: Selects the files and folders in Finder that are not selected.
- Toggle Hidden Files in Finder
	:: Toggles visibility of hidden files.
- Lock
	:: Locks files and folders. Locked items cannot be modified, renamed, or deleted.
- Unlock
	:: Unlocks files and folders, allowing them to be modified, renamed, or deleted.
- Are Files Identical?
	:: Shows whether two or more selected files are identical.
- Are Files Identical? (Interactive)
	:: Opens a comparison window showing whether selected files are identical. Supports drag-and-drop to add more files. Groups identical files together and lists unique files separately.
- Copy Folder Tree
	:: Copies the folder’s tree structure to the clipboard using a visual tree format.
- Combine Contents of Folders
	:: Moves all direct contents from the selected folders into the alphabetically first folder. Empty source folders are deleted.
- Show Symlink Original
	:: Reveals the original file or folder that a symlink points to.
<!-- - Open in New Finder Window
	:: Opens the folder in a new window instead of a tab, even if you have set new windows to open as tabs. -->
<!-- - Delete Immediately
	:: Permanently delete files and folders without moving to Trash. -->

*[macOS Services](https://macreports.com/what-is-the-services-menu-in-macos/) are built-in quick actions available in right-click and app menus system-wide. They let you perform tasks like copying file info or text without leaving your current app. Supercharge adds extra, genuinely useful services to make these menus even more powerful.*

#### Capture text from anywhere on screen {#capture-text}

Select any region of your screen to instantly copy the text, even if it’s unselectable. Great for extracting text from images, PDFs, presentations, or any other content.

Powered by macOS’ built-in OCR. Text quality and language support depend on the system, not the app.

[Video of capturing text](https://www.dropbox.com/scl/fi/6t4hst8wtbnm9k5hvrg1q/Capture-Text-Screen-Shot-2025-09-02-at-21.32.17-1756825559.mp4?rlkey=hztcfyrcba7v7hn7ex34tjy2y&raw=1)

*Check out my [Text Lens](/text-lens) app for more features.*

[Supported languages](/text-lens#supported-languages)

#### Capture and translate text from anywhere on screen {#capture-translate-text}

Select any region of your screen to instantly translate text, even from images or unselectable text.

- [Screenshot of capturing and translating text](https://github.com/user-attachments/assets/e7c6b336-6b70-4dfe-bba1-ba6ca18907c0)
- [Supported languages](https://www.apple.com/macos/feature-availability/#translate-system-wide-translation) (except Hindi)

#### Scan QR codes and barcodes {#scan-qr-codes}

Select any region of your screen or use an image from your clipboard to instantly scan QR codes and barcodes and copy their content to the clipboard. Supports scanning multiple codes at once.

- [Screenshot of scanning a QR code](https://github.com/user-attachments/assets/caa5aed9-5db2-460e-bbbb-15fae45a5195)
- [Supported barcodes](https://developer.apple.com/documentation/vision/vnbarcodesymbology#Supported-Symbologies)

#### Name screenshots with AI {#name-screenshots-with-ai}

Gives new screenshots a descriptive name, for example, “Kyoto hotel reservation” instead of “Screenshot 2026-07-28 at 13.24.13”. It uses Apple Intelligence on your Mac, so your screenshots never leave it.

It also adds a one-sentence description of the screenshot, which Spotlight can search and Finder shows in “Get Info”. So you can find a screenshot later by what is in it.

You can choose the style of the name (“Kyoto hotel reservation”, “Kyoto Hotel Reservation”, or “kyoto-hotel-reservation”) and whether to add the file’s creation date at the start or end. “Style” and “Date in name” also apply to “Rename with AI” in Finder and Services, even when automatic screenshot naming is off. Long names are shortened to fit the filename limit, keeping the file extension. If a name is taken, a number is added to it.

When “Copy screenshots to clipboard” is enabled, each new screenshot is copied at once while AI names screenshots in order. If nothing has replaced the clipboard copy, Supercharge updates its file path after naming. If you rename a screenshot while it waits for AI, your name is kept.

It works with the built-in screenshot tool, and with CleanShot X when it saves to the same folder, including with custom filenames.

To name other images and PDFs, or screenshots you already have, use “Rename with AI” in the [Finder context menu](#finder-context-menu), the [Services menu](#macos-services) (also works in iCloud folders), or the “Rename Files with AI” Shortcuts action.

The app a screenshot was taken in is added as a Spotlight keyword, so searching for “Safari” finds the screenshots taken in Safari.

Requires Apple Intelligence.

#### Copy message link in Mail {#mail-copy-message-link}

When you are in the Mail app, you can [open the Supercharge menu](https://github.com/user-attachments/assets/5cce205b-6743-4a60-958c-074a308ccc68) to copy a direct link to one or more selected messages. You can also set up a keyboard shortcut for this. Copying a message link can be useful if you want to refer to specific emails in other contexts. The link will look like this: `message://%3c66e85e1db33c7_961cfc499cd@lowworker-c6756b946-4rskj.mail%3e`.

#### Copy note link in Notes {#notes-copy-note-link}

When you are in the Notes app, you can [open the Supercharge menu](https://github.com/user-attachments/assets/028c2952-d708-4eda-ad39-613767532eb7) to copy a direct link to one or more selected notes. You can also set up a keyboard shortcut for this. Copying a note link can be useful if you want to refer to specific notes in other contexts, like in a task manager or calendar event. The link will look like this: `applenotes:note/933C49CC-04F4-5F21-A3EE-2CA93AFC88DD`. When clicked, it opens directly in the Notes app.

#### Close and minimize windows and hide and quit apps directly from Mission Control {#mission-control-improvements}

Enhances Mission Control by letting you close windows or quit apps by right-clicking the hovered window and use keyboard shortcuts (++Command+W++, ++Command+Q++, ++Command+H++, ++Command+M++) on the window you are hovering over. This makes window management more efficient as you don’t have to exit Mission Control to perform these actions. [Example](https://github.com/user-attachments/assets/23c71431-4d3b-4913-b484-3a3f0b7b2b07)

You can also navigate windows with arrow keys and right-click a space thumbnail to close it.

Why not add an “X” overlay button on previews? Because right-click is faster and easier: you can click anywhere on the preview instead of hunting a tiny target. It keeps Mission Control visually clean, reduces misclicks, and avoids fighting its animations.

#### Dock folder click behavior {#dock-folder-click}

By default, clicking a folder in the Dock shows its contents in a popover. With Supercharge, you can make it directly reveal the folder in Finder instead. Right-clicking still shows the folder contents, and ++Option++-right-click shows the Dock menu. Revealing in Finder does not work with smart folders.

#### Export/import app settings {#export-import-app-settings}

Back up and restore settings for Mac apps. Export to `.app-settings` files, then import on any Mac that has Supercharge.

[Video](https://github.com/user-attachments/assets/82727408-3acb-4c18-91c6-428f1e0ad8c5)

**How it works**

- Export: Select apps to create backup files (saved to Downloads)
- Import: Double-click `.app-settings` files to restore

**Compatibility**

- Works: Apps that store settings in the standard way ([UserDefaults](https://en.wikipedia.org/wiki/Defaults_(software))). Most native Mac apps do, like: Apple apps, my apps, Things, OmniFocus, etc.
- Doesn’t work: Electron/Chrome-based apps and web wrappers (Slack, VS Code, Discord, Spotify, Notion) or apps that store settings outside UserDefaults

**Tips**

- Verify mission-critical apps before relying on this for migrations
- `.app-settings` are standard [Property List](https://en.wikipedia.org/wiki/Property_list) files, and can be opened in any text editor
- Use “Export All” for complete backup (timestamped folder)

### For Windows switchers {#from-windows}

Just moved to macOS from Windows? Supercharge helps you feel at home:

- Use ++Command+X++ and ++Command+V++ to move files in Finder
	:: Like Cut and Paste in Windows Explorer.
- Fill windows to screen size instead of entering fullscreen <guide:maximize-window-mac>
	:: Like Maximize in Windows.
- Hide apps by clicking their Dock icon <guide:click-dock-icon-to-minimize-mac>
	:: Like minimizing to the taskbar in Windows.
- Press ++Return++ to open files in Finder (rename with ++F2++ or ++Shift+Return++) <guide:open-files-with-enter-finder-mac>
- ++⌫++ moves files to the trash (no need for ++Command+⌫++) <guide:delete-files-delete-key-mac>
- Create new text files in Finder with ++Option+N++ or from the right-click menu <guide:create-text-file-mac>
	:: Like in Windows Explorer.
- Add “Move To” and “Copy To” to Finder’s right-click menu <guide:move-to-folder-right-click-mac>
	:: Like in Windows.
- Open Terminal from Finder <guide:open-terminal-in-folder-mac>
	:: Like “Open in Terminal” in Windows Explorer.
- Restore all app windows when focusing an app <guide:command-tab-minimized-windows-mac>
	:: Like the taskbar in Windows.
- “Delete Immediately” in Finder’s right-click menu <guide:delete-files-without-trash-mac>
	:: Like ++Shift+Delete++ in Windows.
- Minimize all windows or all but the frontmost <guide:minimize-all-windows-mac>
	:: Like ++Win+M++ or ++Win+Home++.
- ++Shift++-click Dock icons to open a new window <guide:open-new-window-from-dock-mac>
	:: Like ++Shift++-clicking taskbar icons.
- ++Command+Q++ (kinda) quits Finder
	:: Like closing Explorer in Windows.
- Finder shows a new window when activated with no windows open
	:: Windows Explorer always shows a window when launched.
- Click Dock folders to open them in Finder <guide:dock-folder-open-in-finder-mac>
	:: Like clicking taskbar folders in Windows, which opens Explorer.
- Use ++⌫++ / ++Shift+⌫++ in Safari to go back/forward
	:: Like in Windows browsers.
- Invert selection in Finder <guide:invert-selection-finder-mac>
	:: Like “Invert Selection” in Windows Explorer.
- Print files from Finder’s right-click menu <guide:print-multiple-files-mac>
	:: Like “Print” in the right-click menu of Windows.

Make macOS feel less foreign — and more powerful.

See all the [Mac guides for Windows users](/guides/from-windows).

## Tips

### Troubleshooting {#troubleshooting}

- Ensure you are on the latest version (click the “Check for Updates” button).
- Restart your computer.
- Try closing any anti-virus app you have running as it may [interfere with the app](/apps/faq#secure-input-problem) (or at least disable any Secure Keyboard Entry type setting it may have). And if you don’t have any anti-virus app, try closing down all apps and menu bar items, just to rule out some other app interfering. If it’s a work computer, your company may have something installed that prevents the app from working.
- Reset permissions: Try clicking “… › Debug › Reset Permissions” in the Supercharge menu.

#### Mouse or keyboard stops responding

If possible, capture a sample of Supercharge in Activity Monitor while the problem is happening, before quitting apps. Include the approximate time, what you were doing, and “Debug › Copy Debug Info” from the Supercharge menu in your report.

If Supercharge reports that an input tweak was paused after repeated timeouts, turn that tweak off and on in Settings, or relaunch Supercharge, to retry. Include the debug info if it happens again.

#### Accidental quit troubleshooting

A common issue is that macOS corrupts the privacy permissions. Try resetting permissions (see above).

If the Supercharge menu reports `loginwindow` as blocking keyboard shortcuts, lock your screen with ++Control+Command+Q++, then unlock it. This is a known macOS bug. Do not try to quit `loginwindow`.

#### Cut and paste files troubleshooting

When you cut the files, ensure you pressed ++Command+X++ (cut) and not ++Command+C++ (copy). You still paste with ++Command+V++.

To make sure you used the feature correctly, try this: Select a file in Finder, press ++Command+X++, change to a different folder, press ++Command+V++. The file should have been moved to this new folder.

> [!NOTE]
> You cannot cut, highlight a folder, and then paste. You have to actually go into the folder to paste to it. That’s just how Finder works. Same with copy-pasting.

If it’s still not working, try this: Select a file in Finder, press ++Command+C++, change to a different folder, press ++Option+Command+V++. The file should have been moved to this new folder. If this did not work, the problem is not this app, as those are the keyboard shortcuts it simulates.

As a last resort, try [resetting permissions](/apps/faq#mac-reset-permissions) and restarting your computer.

Also try closing any anti-virus app you have running as it may [interfere with the app](/apps/faq#secure-input-problem) (or at least disable any Secure Keyboard Entry type setting it may have). And if you don’t have any anti-virus app, try closing down all apps and menu bar items, just to rule out some other app interfering. If it’s a work computer, your company may have something installed that prevents the app from working.

### Launch browser

If you have enabled showing browsers in the menu, you can hold the Option key and click a browser in the menu to open it, rather than setting it as the default.

### Tricks

Some things you can already do that you may not know about:

- Hide an app by ++Option++-clicking on the app’s Dock icon.
- Show Control Center by pressing ++Fn+C++.
- Toggle a specific VPN using a keyboard shortcut with Shortcuts. Add the [“Toggle VPN” shortcut](https://www.icloud.com/shortcuts/a0c3171fe98a4379b8197299a84b060e) and set the VPN parameter and a keyboard shortcut.
- [Make Finder remember its size and position.](https://apple.stackexchange.com/a/171274/2363)
- [Prevent opening apps when clicking links that are Universal Links.](https://lapcatsoftware.com/articles/universal-links2.html)
- [Change the keyboard shortcut for menu item actions in a specific app.](https://support.apple.com/guide/mac-help/create-keyboard-shortcuts-for-apps-mchlp2271/mac)
- [Change the keyboard shortcut for menu item actions in all apps.](https://apple.stackexchange.com/a/125628/2363)
- Set Finder’s default view options: Open a folder, press ++Command+J++, adjust settings, and click “Use as Defaults”. To reset a folder’s custom settings, press ++Command+J++, hold ++Option++, and click “Restore to Defaults”.
- [Show “Dimensions” column in Finder.](https://apple.stackexchange.com/questions/18728/how-can-i-show-the-dimension-column-in-finder)
- ++Option++-click the sound menu bar icon to be able to also choose input device. Or use the tweak in Supercharge to see it by default.
- In open/save dialogs, navigate to a copied absolute path by pressing ++Command+V++.
- [Translate website in Safari using a keyboard shortcut.](https://www.reddit.com/r/Safari/comments/1auqjjc/how_to_make_safari_full_page_translation_by/)
- In Finder, select a file, and then press ++Option+Command+C++ to copy its path.

## Frequently Asked Questions {#faq}

### I have a feature request, bug report, or some feedback

Some things are not possible though:

- [Removing the Trash icon in the Dock.](https://apple.stackexchange.com/a/454812/2363)
- Removing the Finder icon in the Dock.
- Disabling Stage Manager animations.
- Fill the entire row with the file’s tag color in Finder.
- Naming spaces. Check out [this app](https://github.com/Jaysce/Spaceman) for showing space names in the menu bar.
- Removing or changing Finder context menu items. It can only add items.
- Colored Finder sidebar icons.
- Moving Stage Manager to the right without having the Dock on the left side.
- The “Mission Control tweaks” feature for Stage Manager.
- Toggle “auto brightness” system setting.

Some things are not planned:

- Window switcher
	:: I recommend [AltTab](https://alt-tab.app).
- Memory cleaner
	:: Apps like these are a scam. macOS handles memory efficiently. There is no need for an app like this.
- App uninstaller
	:: I recommend [Pearcleaner](https://github.com/alienator88/Pearcleaner).
- App thinner
	:: I recommend [Pearcleaner](https://github.com/alienator88/Pearcleaner).

### The app does not show up in the menu bar {#the-app-does-not-show-up-in-the-menu-bar}

[Try the steps in the general FAQ](/apps/faq#app-not-showing-in-menu-bar)

You may also have disabled the “Show menu bar icon” setting, which hides the menu bar icon. Launch the app again to show the main window.

### I moved to a new computer, how can I download the app again? {#reinstall}
<!-- @faq.keywords reinstall uninstall -->

If you purchased it on [Gumroad](https://gumroad.com), you can download the app again from your Gumroad account or the Gumroad receipt email.

### How do I move from the Setapp version to the direct version and keep my settings? {#switch-from-setapp}

The two versions use different bundle identifiers, so settings don’t carry over automatically. Transfer them with Supercharge’s own [Export/import app settings](#export-import-app-settings) feature. Export from the Setapp copy, then import into the direct copy. You can also use my [App Buddy](/app-buddy) app.

### The tweaks like Finder cut & paste no longer work {#the-tweaks-like-finder-cut--paste-no-longer-work}

This usually happens when an app [blocks keyboard input reading](/apps/faq#secure-input-problem).

### Why does Supercharge need “System & App Protection Override” access? {#system-access}
<!-- @faq.keywords accessibility device control permission -->

Supercharge adds features to Finder, the Dock, windows, the menu bar, the keyboard, and the mouse. To do this, it must work with other apps and see keyboard and mouse events. macOS gives this ability only through this permission. On macOS 27.3, macOS describes it with strong warnings because the permission is broad. Supercharge uses it only for the features you turn on. [How to give access.](/apps/faq#device-control-access)

### Can I give Supercharge access to only some apps? {#choose-apps}

No. Most features work across the whole system, such as the keyboard, the mouse, the Dock, and all windows, so they cannot be limited to a list of apps. If you choose specific apps, Supercharge asks for full access when it launches.

### Why does macOS show that Supercharge is controlling other apps? {#menu-bar-controlling-other-apps-indicator}

On macOS 27.3 and later, macOS shows an indicator in the menu bar when an app with “System & App Protection Override” access controls another app. This includes sending keystrokes or clicks to another app, and using another app through accessibility. Supercharge does this for features like Finder cut and paste, window actions, and actions that press keys for you. The indicator does not mean that something is wrong, and it cannot be turned off.

### Why does a feature ask for Full Disk Access? {#full-disk-access}

Some features change hidden settings of other apps (Safari, TextEdit, Maps) or read Notes data, and macOS protects these folders. On macOS 27.3 and later, you can give access to only the folder that the alert shows: in “[System Settings › Privacy & Security › Full Disk Access](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles)”, click +, select Supercharge, click “Choose Folder”, and select the folder. In the folder picker, press ++Shift+Command+G++ to type the path. The TextEdit and Maps settings and “Clear recent items” require full access.

[More about Full Disk Access and protected folders from Apple ›](https://support.apple.com/149699)

### Why is Supercharge so expensive? {#price}

- It’s really 10 apps in 1
	:: Supercharge packs dozens of powerful features that would typically require multiple separate apps.
- One-time purchase, lifetime value
	:: In a world where everything is subscription-based, Supercharge is a one-time purchase with unlimited free updates forever. No monthly fees, no restrictions on how many personal devices you can use it on.
- Fixes countless macOS annoyances
	:: Apple leaves many frustrating gaps in macOS functionality. Supercharge addresses dozens of these pain points that users encounter daily but Apple hasn’t fixed.
- Complex engineering under the hood
	:: The app performs very difficult technical tasks, from low-level system integration to advanced automation features. Each feature requires significant development effort to work reliably across macOS updates.
- Dedicated ongoing support
	:: You get responsive support and regular feature additions.
- Professional quality and reliability
	:: I have been obsessively crafting Mac apps for years.
- Small market, high development costs
	:: Mac power users are a niche market. The development costs must be spread across fewer users compared to mass-market apps.
- Support an indie developer
	:: Get actual human support, genuine privacy protection, and a developer who listens to your feedback, unlike faceless corporations where you’re just another number. I’m in it for the long haul.

Try the [trial](#trial) and see for yourself.

### I can already do this with the command line, BetterTouchTool, Keyboard Maestro, etc. {#i-can-already-do-this-with-the-command-line-bettertouchtool-keyboard-maestro-etc}
<!-- @faq.compares BetterTouchTool and Keyboard Maestro -->

Supercharge offers a simpler, more user-friendly approach. It’s designed for users who want quick access to useful features without the complexity of scripting or configuring advanced tools. Supercharge provides a curated set of enhancements that work right out of the box, saving you time and effort in setup and maintenance. If you prefer more granular control and don’t mind the setup process, those other tools might be a better fit for you.

### What are Dock spacers? {#dock-spacers}

Dock spacers are [invisible gaps](https://res.cloudinary.com/cpenned/image/upload/f_auto,w_auto/v1636732613/Blog/post-images/20211112-dock.jpg) you can add to your Mac’s Dock. They help organize your apps into groups, improving visual clarity. Supercharge lets you easily add these spacers, giving you better control over your Dock’s layout.

### How do I exit Cat Mode and Cleaning Mode? {#how-do-i-exit-cat-mode-and-cleaning-mode}

Press ++Command++ six times.

### Can I add custom actions to the app? {#can-i-add-custom-actions-to-the-app}

As of now, the app focuses on providing a curated set of built-in features for enhancing your Mac experience. I’m happy to consider requests.

### Can you add a certain toggle? {#can-you-add-a-certain-toggle}

I’m happy to consider requests, but I don’t intend for this app to turn into a “toggler” app. I have just provided some commonly needed toggles.

Some toggles I don’t plan to add:

- AirPods
- A duration for “Keep Awake” *(check out [Lungo](/lungo))*

### Does the app consume a lot of system resources? {#does-the-app-consume-a-lot-of-system-resources}

No, the app is optimized to run efficiently in the background with minimal CPU, memory, and battery usage. Most features are event-driven and only activate when needed.

### Why doesn’t the “Prevent accidental quit” tweak apply in the Command+Tab app switcher? {#why-doesnt-the-prevent-accidental-quit-tweak-apply-in-the-commandtab-app-switcher}

This is intentional. The feature exists for one specific slip: ++Q++ sits right next to ++W++, so it’s easy to hit ++Command+Q++ (quit) when you meant ++Command+W++ (close window). That mix-up can’t happen in the app switcher, because there’s no window to close there in the first place.

Quitting from the switcher is also already a deliberate, multi-step act: you hold ++Command++, tab to a specific app, and only then press ++Q++. It’s very hard to do by accident. And forcing a press-and-hold or double-tap there would defeat the purpose of the switcher, which is to quit apps quickly while cycling through them.

### I cannot use ++Control+Space++ or ++Control+Shift+Space++ as a keyboard shortcut {#i-cannot-use-controlspace-or-controlshiftspace-as-a-keyboard-shortcut}

Go to “[System Settings › Keyboard › Keyboard Shortcuts… › Input Sources](x-apple.systempreferences:com.apple.Keyboard-Settings.extension)” and disable them all.

### Why would I want to clear my clipboard? {#why-would-i-want-to-clear-my-clipboard}

Clearing the clipboard helps protect privacy by removing potentially sensitive information (like passwords or personal data) that might otherwise remain available for pasting. Any app can silently read the clipboard. And you could also accidentally paste it somewhere you didn’t intend to.

### Why don’t the Finder context menu items show up in iCloud, Dropbox, and OneDrive folders? {#finder-context-menu-icloud}

Finder Sync extensions, which power these context menu items, are intended to add sync functionality for third-party services in Finder. Since iCloud, Dropbox, and OneDrive folders have their own built-in sync, macOS doesn’t allow the Supercharge extension in these locations to prevent conflicts.

Some of the Finder context menu items are also available as [macOS services](#macos-services), which do show up in synced folders.

### I am seeing the Supercharge icon for external drives in the Finder sidebar when enabling context menu items {#finder-extension-sidebar-icon}

This is a macOS bug and out of my control. When context menu items are enabled for external volumes, macOS shows the Supercharge app icon for each drive instead of drive icons in the Finder sidebar. As a workaround, you can disable showing the context menu items on external drives.

### How can I add my preferred apps to the “Open Folder With” Finder context menu? {#add-app-open-folder-with}

The menu shows apps that declare support for opening folders. This is controlled by app developers, not by Supercharge. To get your preferred apps to appear in this menu, contact the developers of those apps and request them to add folder opening support.

The developer will need to add `public.folder` to `LSItemContentTypes` in their app’s Info.plist:

```xml
<key>LSItemContentTypes</key>
<array>
		<string>public.folder</string>
</array>
```

*(If the app already contains `public.directory`, it will still have to add `public.folder`)*

[Example report.](https://github.com/coteditor/CotEditor/issues/1809)

If you know the app supports opening folders but it doesn’t show up, it may be that the app has not properly declared support for it. Contact the app developer about adding the above. You could also [contact me](/feedback?product=Supercharge), and I can manually add the app.

### Can you add support for keyboard shortcuts to change default browser? {#can-you-add-support-for-keyboard-shortcuts-to-change-default-browser}

Maybe. For now, you can make a shortcut in the Shortcuts app, give it a keyboard shortcut, and use the “Set Default Browser” Shortcuts action that comes with Supercharge.

### Can you add more features to changing the default browser, like rules? {#can-you-add-more-features-to-changing-the-default-browser-like-rules}

Features like rules require the app to intercept and forward URLs by acting as the default browser. This is out of scope for this app. Check out my [Velja](/velja) app for that.

### Why do some tweaks have a list of pre-defined keyboard shortcuts instead of a shortcut recorder? {#why-do-some-tweaks-have-a-list-of-pre-defined-keyboard-shortcuts-instead-of-a-shortcut-recorder}

The pre-defined shortcuts are intentionally curated to help users quickly select sensible shortcuts that won’t conflict with built-in app shortcuts. This approach reduces potential support issues. Missing a useful key combination? Let me know, and I will consider adding it.

### Can you add a Finder keyboard shortcut to move selected items into a new folder? {#can-you-add-a-finder-keyboard-shortcut-to-move-selected-items-into-a-new-folder}

This is already supported natively. See the “File › New Folder with Selection” menu item. Select some items and then press ++Control+Command+N++. You can change the keyboard shortcut in the [System Settings](https://support.apple.com/guide/mac-help/create-keyboard-shortcuts-for-apps-mchlp2271/mac).

### Can the app support clearing clipboard formatting? {#pure-paste}

Check out my [Pure Paste](/pure-paste) app for this. I think it makes more sense as a separate app.

### Can it play a sound when pressing one of the keyboard shortcuts? {#can-it-play-a-sound-when-pressing-one-of-the-keyboard-shortcuts}

Use “Keyboard shortcut sounds” in the “Shortcuts” settings. Set it to the same shortcut to get audible feedback without changing how the shortcut behaves.

### How can I copy the original text in the translate popover? {#how-can-i-copy-the-original-text-in-the-translate-popover}

The translate popover is provided by macOS and does not support copying the original text. As a workaround, select the same language as the destination language, and then click “Copy Translation”.

### How can I run the actions from Raycast or Alfred? {#how-can-i-run-the-actions-from-raycast-or-alfred}

Most of the actions are exposed as Shortcuts actions, so create a shortcut with the action and run it from Raycast or Alfred.

### Can I trigger the actions using a custom URL scheme? {#can-i-trigger-the-actions-using-a-custom-url-scheme}

It’s something I plan to support at some point, but for now, you can use Shortcuts, as mentioned above.

### Can you localize the app into my language? {#language}

No, the app is English-only.

### Can the app support hiding menu bar items? {#can-the-app-support-hiding-menu-bar-items}

No, that’s out of scope for this app. I recommend [Thaw](https://www.getthaw.app).

### Can you add Alt-Tab functionality like Windows? {#can-you-add-alt-tab-functionality-like-windows}

No, this would be very complex to implement well and there is already an excellent free app called [AltTab](https://alt-tab.app) that does exactly this.

### Supercharge and Shortcutie seem to have some of the same actions for Shortcuts {#shortcutie}

There is some overlap, but [Shortcutie](/shortcutie) includes many more actions. Supercharge only includes actions for its own features.

Supercharge has the following Shortcuts actions that Shortcutie does not have:

- Pick Color
- Rename Files with AI
- Scan QR Code (Interactive)
- Capture Text (Interactive)
- Capture & Translate Text (Interactive)
- Get Links to Selected Mail Messages
- Copy Links to Selected Mail Messages
- Get Links to Selected Notes
- Copy Links to Selected Notes
- Start Cleaning Mode
- Start Cat Mode
- Export App Settings
- Get/Set Auto-Quit State
- Get/Set Dock Edge Activation
- Get/Set Keep Awake State
- Get/Set Sound Mute State
- Get/Set Microphone Mute State
- Toggle Finder
- Toggle Terminal
- Toggle Passwords Menu Bar Window
- Toggle Weather Menu Bar Window
- Toggle Now Playing Window
- Toggle Hot Corners
- Show Poof Animation
- Get/Set Media Keys App Control Target

<!-- Intentionally using the wrong header level so it doesn't show up as a main thing. -->

## Scripting

### Events

The [distributed notification](/apps/faq#distributed-notifications) `com.sindresorhus.defaultBrowserDidChange` is emitted when the default browser is changed from the app or the Shortcuts action.
