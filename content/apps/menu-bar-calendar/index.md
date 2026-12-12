---
title: 'Menu Bar Calendar'
subtitle: 'A monthly calendar, one click away'
description: 'Click the Mac menu bar icon to see a monthly calendar. Click a date to open it in the Calendar app or Google Calendar, or right-click a day to create an event.'
publicationDate: 2023-08-31
platforms: [
	'macOS'
]
isPaid: true
isMenuBarApp: true
appStoreID: 1558360383
hasNoNetworkAccess: true
categories: [
	'clock-and-calendar'
]
sharedQuestions: [
	'week-53'
	'december-week-1'
	'incorrect-week-number'
	'iso-week-number'
]
olderVersions: [
	{
		version: '1.6.2'
		macOS: '15'
		url: 'https://www.dropbox.com/scl/fi/cta1rtf4fe7w68m6id7jc/Menu-Bar-Calendar-1.6.2-macOS-15-1774301589.zip?rlkey=wqdq2zmtxgn2lcppf6za2js4f&raw=1'
	}
	{
		version: '1.4.1'
		macOS: '14'
		url: 'https://www.dropbox.com/scl/fi/ldlznw1f2oo04i6j2hcnt/Menu-Bar-Calendar-1.4.1-macOS-14-1737700069.zip?rlkey=arklgyyq4k9dcodg1sq1us65n&raw=1'
	}
	{
		version: '1.2.0'
		macOS: '13'
		url: 'https://github.com/sindresorhus/meta/files/13922546/Menu.Bar.Calendar.1.2.0.-.macOS.13.zip'
	}
]
pressQuotes: [
	{
		quote: 'With Menu Bar Calendar, developer Sindre Sorhus presents his latest project. […] Sorhus’s Menu Bar Calendar does no more and no less than provide this monthly overview.'
		source: 'ifun.de'
		translatedFrom: 'German'
		url: 'https://www.ifun.de/menu-bar-calendar-schlichtes-monats-kalenderblatt-fuer-die-menueleiste-217230/'
		year: 2023
	}
]
---

Click the menu bar icon to see a monthly calendar. Click a date to open it in the Calendar app or Google Calendar, or right-click a day to create an event.

The app is intentionally simple. Check out [Dato](/dato) for more features and settings.

The calendar displays dates and days in your language, but the rest of the app is in English.

> [!NOTE] Good to know before you buy
> - It does not show your calendar events. My [Today](/today) (free) and [Dato](/dato) (paid) apps do. <section:does-it-show-calendar-events>
> - It cannot mark the days with events, as it does not read your calendars. <section:event-indicators>

## Tips

- **Go to today (current month):** Click the month name or press the ++Space++ key.
- **Switch months:** Press arrow keys or swipe horizontally on the calendar.
- **Switch years:** While holding the ++Option++ key, click the `‹` / `›` button, press arrow keys, or swipe horizontally on the calendar.
- **Close calendar window:** Press the ++Esc++ key.
- **Open the calendar from any app:** Set the “Toggle calendar” keyboard shortcut in the settings.
- **Show the date in the menu bar:** Choose a “Menu bar style” with the date in the settings.
- **Open date in the Calendar app (or Google Calendar):** Click a date in the calendar. <guide:google-calendar-menu-bar-mac>
- **Open week in the Calendar app (or Google Calendar):** Click a week number in the calendar (turn on “Show week numbers” in the settings).
- **Go to a specific date:** Right-click the month name or press ++G++.
- **Create new event on a specific day:** Right-click the day in the calendar. To create an event with one click, set “Clicking calendar day” to “Creates new event” in the settings.
- **Copy the date for a day in the calendar:** Right-click the day in the calendar.

## Frequently Asked Questions {#faq}

### Does it show calendar events? {#does-it-show-calendar-events}

No. That is outside the scope of the app. My [Today](/today) (free) and [Dato](/dato) (paid) apps have that.

### Can it show a dot on days with events? {#event-indicators}
<!-- @faq.keywords dot indicator marker busy days appointments highlight -->

No. To show which days have events, the app would need access to your calendars, and it is intentionally simple. My [Dato](/dato) app can show a dot on days with events and reminders.

### Can it show my upcoming events in a list? {#event-list}
<!-- @faq.keywords future appointments agenda view -->

No. The app is intentionally simple and only shows a monthly calendar. It does not read your calendar events, so it does not need calendar access. My [Today](/today) app (free) shows a list of your events for today, and my [Dato](/dato) app (paid) shows a monthly calendar together with a list of your events for the coming days.

### Can macOS do this without an app? {#built-in}

Partly. Click the date and time in the menu bar to open Notification Center, and add the Calendar widget to it. The widget shows the current month, but you cannot go to other months.

| | macOS | Menu Bar Calendar |
| --- | --- | --- |
| Current month, from the menu bar | ✓ | ✓ |
| Go to any month or year | × | ✓ |
| Open a date in Google Calendar | × | ✓ |

### What does Dato add? {#dato}
<!-- @faq.compares Dato -->
<!-- @faq.keywords highlight widgets time format events -->

My [Dato](/dato) app adds:

- Highlighting certain days of the week (this app can dim the weekend)
- Widgets
- The time in the menu bar, with a custom format
- Your calendar events and reminders
- World clocks

### How do I go back to today? {#today}
<!-- @faq.keywords current month reset jump return home -->

Click the month name at the top of the calendar, or press the ++Space++ key.

### Why does it open on another month? {#another-month}
<!-- @faq.keywords reopen previous today current -->

The calendar shows the month that you looked at last. [Go back to today.](#today)

### How do I close the calendar without clicking the menu bar icon? {#close}
<!-- @faq.keywords dismiss hide escape esc outside -->

Press the ++Esc++ key or click anywhere outside the calendar. You can also set the “Toggle calendar” keyboard shortcut in the settings to open and close it from any app.

### Does it have a 3-month view? {#does-it-have-a-3-month-view}

No.

### Can it open Zoho Calendar instead of Apple/Google Calendar? {#zoho}

No. Zoho Calendar does not support opening to a specific date via URL, so this integration is not possible. You can, however, [sync your Zoho Calendar to the macOS Calendar app](https://www.zoho.com/calendar/help/setup-caldav-sync.html) and then use the “Show in Calendar” click action.

### How can I open Google Calendar in a specific browser? {#how-can-i-open-google-calendar-in-a-specific-browser}

Use my [Velja app](/velja). You can create a rule to open any link clicked in this app in your chosen browser.

### How can I scroll to switch months? {#how-can-i-scroll-to-switch-months}

You can swipe horizontally to switch months.

If you don’t have a trackpad, there are [apps](https://mybyways.com/blog/configure-a-mouse-for-macos-trackpad-like-gestures) that let you make scrolling trigger swipe.

### Why is the app suddenly paid? It used to be free. {#why-is-the-app-suddenly-paid-it-used-to-be-free}

While I love making free apps that are available to anyone, the high volume of support requests became unsustainable. After providing the app for free for 3 years with 48K downloads, I made the decision to make it paid. This isn’t about revenue. It’s about managing my time more effectively by reducing the support burden to a sustainable level.
