---
title: 'Day Progress'
subtitle: 'Time remaining today in your menu bar'
description: 'See how much of your day or workday is left, as a progress pie or bar in your Mac menu bar. A small nudge to use the time well.'
publicationDate: 2023-06-18
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 6450280202
hasNoNetworkAccess: true
categories: [
	'clock-and-calendar'
]
sharedQuestions: [
	'blurry-secondary-display'
]
# testFlightURL: 'https://testflight.apple.com/join/mFx764Kp'
olderVersions: [
	{
		version: '2.0.3'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/mntravypnb9a11938lk28/Day-Progress-2.0.3-macOS-15-1775397609.zip?rlkey=gjl8jl22miwb9csldzdpd8786&raw=1'
	}
	{
		version: '1.4.0'
		macOS: '14'
		url: 'https://github.com/user-attachments/files/18767518/Day.Progress.1.4.0.-.macOS.14.zip'
	}
	{
		version: '1.3.0'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/13979415/Day.Progress.1.3.0.-.macOS.13.zip'
	}
]
pressQuotes: [
	{
		quote: 'It’s a really simple idea but is at the same time important for those who really take productivity seriously.'
		source: '9to5Mac'
		url: 'https://9to5mac.com/2023/06/20/day-progress-mac-app/'
		year: 2023
	}
	{
		quote: 'Day Progress aims to help users see how much time is left in their day at a glance. The app runs in the macOS Menu Bar, so it’s always visible to the user.'
		source: '9to5Mac'
		url: 'https://9to5mac.com/2024/08/28/mac-utilities/'
		year: 2024
	}
	{
		quote: 'The app installs in the menu bar. By clicking its icon and going to Settings, you enter your schedule (this also works for the kids’ school), and the progress is shown right in front of you.'
		source: 'Compétence Mac'
		translatedFrom: 'French'
		url: 'https://competencemac.com/macos-gardez-un-oeil-sur-le-temps-restant-dune-tache-depuis-la-barre-des-menus/'
		year: 2023
	}
]
---

See how much of your day or workday is left, as a progress pie or bar in your menu bar. A small nudge to use the time well.

You can customize your day’s start and end times per day, even allowing for a day’s end past midnight, such as 2 AM.

You can set up multiple time ranges to run one after another throughout your day. The menu bar shows a single progress at a time. Perfect for tracking different parts of your day like work hours and personal time.

Choose from 7 progress styles (a pie, circles, and bars), and show the percentage, the time, or the minutes, elapsed or remaining. To keep the menu bar free outside your time ranges, turn off “Show while inactive” in the “Menu Bar” settings, and the menu bar item hides until the next time range starts.

For example, this is what the menu bar can show at 15:16 on a workday from 9:00 to 17:00:

| Style | Menu bar |
| --- | --- |
| Percentage remaining | 22% |
| Time remaining | 1h 44m |
| Time elapsed | 6h 16m |
| Minutes remaining | 104 |

With the Shortcuts app, you can add a custom duration, enable or schedule a duration, and get the progress of the active duration.

## Tips

<!-- #### Time presets

You can use the Shortcuts app to make time presets. For example, you can make a shortcut that sets the day range to `13:00 - 18:00` and run it on the days where you want that range, and another shortcut to reset it back to the normal day range. [Example shortcut.](https://www.icloud.com/shortcuts/9636a1f2f0624aa787727afd306ff667)

#### Countdown from 8 hours when you decide

You can use a shortcut to make it count down 8 hours from when you decide. [Example shortcut.](https://www.icloud.com/shortcuts/39c8db30ce9d456bbbbdfcc8ba5eb136)

#### Make the day range be sunrise to sunset for the current location

Run [this shortcut](https://www.icloud.com/shortcuts/830746d544ce471cb1ff70b2f4de0e22) every day using [Shortery](https://apps.apple.com/app/id1594183810) and you will always have the correct sunrise and sunset times. -->

### Reminder about shortcuts

A shortcut can be run from the menu bar, using a global keyboard shortcut, from Spotlight, or from Raycast. You can use Shortcuts automations to make it run automatically, for example, when you change to the work focus. For more automation triggers, you can use [Shortery](https://apps.apple.com/app/shortery/id1594183810?mt=12).

### Hide the system clock {#hide-system-clock}

You could use Day Progress as an abstract clock instead of the system clock, to minimize anxiety and distraction from time, enhancing focus and productivity.

Unfortunately, it’s not possible to fully hide the built-in menu bar clock. However, you could make it an analog clock, which makes it a lot less visible. In “[System Settings › Menu Bar › Clock Options](x-apple.systempreferences:com.apple.ControlCenter-Settings.extension)”, choose the analog clock and disable showing the date.

### Events

The [distributed notification](/apps/faq#distributed-notifications) `com.sindresorhus.Day-Progress.dayEnded` is emitted when a progress finishes.

## Frequently Asked Questions {#faq}

### Can you add widgets? {#can-you-add-widgets}

I plan to do that at some point, but I cannot say when.

### Can you add support for iOS? {#can-you-add-support-for-ios}

I plan to do that at some point, but I cannot say when.

### Can you support more countdown ranges, like until the end of the week or a certain date? {#can-you-support-more-countdown-ranges-like-until-the-end-of-the-week-or-a-certain-date}

There are already lots of apps for counting down to a specific date. I wanted to make something more unique. Also, the app name is “Day Progress”.

### Can you support specifying different day ranges for different days of the week? {#can-you-support-specifying-different-day-ranges-for-different-days-of-the-week}

You can set up multiple schedules with different time ranges, both for different days and within the same day. Each time range runs its progress one after another in the menu bar. For even more flexibility, use the “Set Duration Schedule” and “Set Duration Enabled” actions in the Shortcuts app.

### Does the app provide end-of-day notifications? {#does-the-app-provide-end-of-day-notifications}

At this time, the app doesn’t support this. Considering the wide-ranging user preferences of notifications, from system alerts to fullscreen notifications and differing “do not disturb” settings, I’ve opted to keep the app straightforward and not include notifications for now.

### Can you add Pomodoro features? {#can-you-add-pomodoro-features}

This is outside the scope of the app. Day Progress is meant as a general day progress indicator, not a task timer. There are many dedicated Pomodoro apps available in the App Store.

### Can it show a progress bar for how much time I have left in my life? {#can-it-show-a-progress-bar-for-how-much-time-i-have-left-in-my-life}

This is out of scope for this app, and there are existing apps for that already.
