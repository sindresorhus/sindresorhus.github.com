---
isDraft: true
title: 'Nitti'
subtitle: 'Minimal Schengen 90/180-day calculator'
description: 'See how many days you can stay in the Schengen Area, and the date you must leave by. A simple 90/180-day calculator for iPhone and iPad.'
# TODO: Update
publicationDate: 2026-12-18
platforms: [
	'macOS'
	'iOS'
	'visionOS'
	'watchOS'
]
minimumOSVersion: '27.3'
isPaid: true
sharedQuestions: [
	'widget-missing'
	'lock-screen-widget-disappears'
	'lock-screen-after-restart'
]
---

Know how long you can stay in Europe. See how many days you have left in the Schengen Area, and the date you must leave by.

Add your trips, and the app does the 90/180-day math.

@Feature(title: "See the day you must leave", label: "Your stay") {
	One large number, and one date. To plan ahead, pick another arrival date. If you have no days left, the app shows the first day you can return.
}

@Feature(title: "Check a trip before you book it", label: "Planning") {
	Enter the dates and see right away if the trip is too long, and by how many days. The app also warns you when a new trip makes a later trip too long.

	![A trip to Athens from December 20 to February 5 that is 4 days too long, with February 1 as the limit](feature-trip.jpg)
}

@Feature(title: "Know the answer without opening the app", label: "Widgets") {
	Add a widget to the Home Screen or Lock Screen. Or ask Siri: “Get days left in Nitti”.

	![The Nitti widget on the Home Screen, which shows that you can stay 44 days, until January 30](feature-widget.jpg)
}

**Simple and private**

- Trips sync between your devices with iCloud
- Works offline
- Actions for the Shortcuts app
- One-time purchase, no subscription
- No accounts, ads, or tracking

## Frequently Asked Questions {#faq}

### What is the 90/180-day rule? {#rule}

You can stay in the Schengen Area for up to 90 days in any 180-day period. The period moves with you: on each day of your stay, count that day and the 179 days before it. You can be in the area on at most 90 of those 180 days.

This is not legal advice. The [EU law](https://eur-lex.europa.eu/eli/reg/2016/399/oj/eng) has the exact rule.

### Does the rule apply to me? {#who}
<!-- @faq.keywords visa citizen passport american british resident -->

Usually yes, if you are not a citizen of an EU or Schengen country, and you visit without a visa, or with a visa that allows 90 days. If your visa allows fewer days, do not use the app, as it always calculates with 90.

Days with a residence permit or a long-stay visa do not count, so do not add them. The rule can still apply when you visit Schengen countries other than the one that gave you the permit or visa.

This is not legal advice. If you are not sure, ask the embassy of the country you plan to visit.

### My spouse is an EU citizen. Does the rule apply to me? {#eu-family}
<!-- @faq.keywords partner husband wife married family member -->

Not when you travel with them, or to join them, in an EU country other than their own. You can then stay for up to 3 months in each country. When you travel alone without a residence card, the rule applies.

This is not legal advice. See [the EU rules for family members](https://europa.eu/youreurope/citizens/travel/entry-exit/non-eu-family/index_en.htm).

### Which countries are in the Schengen Area? {#countries}
<!-- @faq.keywords cyprus ireland romania bulgaria croatia switzerland norway list -->

29 countries: all EU countries except Cyprus and Ireland, plus Iceland, Liechtenstein, Norway, and Switzerland. They share one limit, so a day in Spain counts the same as a day in Norway. Days in Ireland, the UK, or Cyprus (not part of it yet) do not count. [More about the Schengen Area.](https://home-affairs.ec.europa.eu/policies/schengen/schengen-area_en)

This is not legal advice.

### Do the days I arrive and leave count? {#arrival-departure}
<!-- @faq.keywords entry exit flight -->

Yes, both count as full days. Friday to Sunday is 3 days. Use the dates you go through border control, which can be different from your flight dates.

This is not legal advice.

### Which trips should I add? {#which-trips}
<!-- @faq.keywords history previous -->

All trips to the Schengen Area that ended in the last 180 days, and the ones you plan. Older trips do not matter, but you can keep them. A visit to several Schengen countries in a row is one trip.

### I am already there. How long can I stay? {#current-trip}
<!-- @faq.keywords currently extend -->

Add the trip with the day you arrived and the day you plan to leave. “Leave by” then shows the last day you can stay.

This is not legal advice.

### Why not just subtract my days from 90? {#subtract}
<!-- @faq.keywords wrong number different calculation -->

Because your oldest days stop counting during your stay. In the screenshot at the top, the trips to Paris and Lisbon used 58 days, and 90 − 58 is 32. But you can stay for 44 days, as the days in Paris stop counting before you leave. Those 44 days also leave room for the 10 days in Rome.

Tap the number in the app to see this calculation for your own trips.

### When do I get my days back? {#days-back}
<!-- @faq.keywords reset renew return -->

Each day stops counting 180 days later, one by one. Leaving the area for a day does not reset the count. After 90 days in a row, you must stay out for 90 days.

This is not legal advice, only how the app calculates the rule.

### Why did the number go down when I added a later trip? {#later-trip}
<!-- @faq.keywords future planned upcoming -->

The app saves days for that trip. If you stay longer now, the later trip will be too long. To stay longer now, shorten or delete the later trip.

### Can I trust the number? {#accuracy}
<!-- @faq.keywords accurate official legal binding overstay -->

The app follows [the EU law](https://eur-lex.europa.eu/eli/reg/2016/399/oj/eng), but it only knows the trips you enter. Leave a few days unused, in case your flight is canceled.

This is not legal advice. Border officers make the final decision.

### Does ETIAS change the rule? {#etias}
<!-- @faq.keywords travel authorization waiver -->

No. ETIAS is a [travel authorization](https://home-affairs.ec.europa.eu/policies/schengen/smart-borders/european-travel-information-authorisation-system_en) for visitors who do not need a visa. It has not started yet, and it will not give you more days.

This is not legal advice. See the official [ETIAS website](https://travel-europe.europa.eu/en/etias).

### Can I stay longer in some countries? {#bilateral-agreements}
<!-- @faq.keywords bilateral agreement waiver extra -->

Maybe. Some Schengen countries have [agreements](https://op.europa.eu/en/publication-detail/-/publication/c067e92d-5a8b-11e9-9151-01aa75ed71a1) (list from 2019) that let citizens of certain countries stay longer. The app does not include them.

This is not legal advice. Ask the embassy of the country you plan to visit.

### How is this different from the official EU calculator? {#eu-calculator}
<!-- @faq.compares EU Calculator -->

The rule is the same. The [EU calculator](https://home-affairs.ec.europa.eu/policies/schengen/border-crossing/short-stay-calculator_en) is a web page that does not save your trips, so you enter all the dates again each time. Nitti keeps your trips and shows the answer in a widget.

### Can I check my remaining days officially? {#official-check}
<!-- @faq.keywords ees entry exit system online tool passport -->

Yes. The EU has an [online check](https://travel-europe.europa.eu/en/ees) for travelers in the Entry/Exit System (EES). You enter your passport number, and it shows how many days you have left. It does not count visits that started before April 10, 2026.

The check only knows what was recorded at the border. Compare it with Nitti, where you can also plan several trips.

### What if the EU has the wrong dates for me? {#wrong-record}
<!-- @faq.keywords ees missing exit overstay error correct proof -->

It can happen that [an entry or exit is missing](https://english.marechaussee.nl/topics/e/ees/incorrect-or-missing-registration-in-the-entry-exit-system-ees). Ask the country where you last entered or left the Schengen Area to correct it, and send proof, like boarding passes. So keep them.

Your trips in Nitti are not proof, but they help you find the mistake. Tap the number, and then the share button, to get a list of the trips that count.

This is not legal advice.

### Can it add my trips automatically? {#automatic}
<!-- @faq.keywords import ees passport stamps location calendar photos -->

No. The EU records when you enter and leave, but the app cannot read those records. A trip is only two dates, so it is fast to add one. You can also use the “Add Trip” action in Shortcuts.

### Can I track more than one person? {#multiple-people}
<!-- @faq.keywords family partner children passports -->

No, I want to keep the app simple. Each person can use the app on their own device.

### Does it work offline? {#offline}
<!-- @faq.keywords connection roaming airplane -->

Yes. Only syncing needs an internet connection.

### Who can see my trips? {#privacy}
<!-- @faq.keywords data tracking -->

Only you. They are stored on your device and in your iCloud account.

### Do my trips sync between my devices? {#icloud-sync}
<!-- @faq.keywords ipad backup -->

Yes, when the devices are signed in to the same iCloud account. There is no sync setting. If you change trips on two devices while they are offline, the changes are combined later. If it does not work, see [the troubleshooting steps](/apps/faq#icloud-sync).

### Is there a subscription? {#subscription}
<!-- @faq.keywords price cost pay free trial -->

No. You pay once.

### What does the name mean? {#name}

“Nitti” is Norwegian for ninety.
