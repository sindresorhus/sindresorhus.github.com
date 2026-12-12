---
title: 'How to Set the Same Date on Multiple Photos on iPhone and Mac'
description: 'The Photos app moves the dates of many photos by the same amount. To give them all one date, like scanned photos, use a shortcut with the free Actions app.'
publicationDate: 2026-12-20
topic: 'shortcuts'
apps: [
	'actions'
]
---

@QuickAnswer {
	To give many photos one date, like the scans from one day in 1994, use the “Set Image/Video Capture Date” action of the free [Actions](/actions) app in a shortcut. [Without an app](#without-an-app), the Photos app gives the new date to the first photo, and moves the others by the same amount.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add “Select Photos”. Turn on “Select Multiple”.
1. Add the [“Set Image/Video Capture Date”](/actions#:~:text=Image%2FVideo%20Capture%20Date) action. Choose the date and the time, and use the photos as its input.
1. Add “Save to Photos”, and run the shortcut.
1. Check the new photos in the Photos app, and then delete the old ones.
}

The shortcut makes new copies with the new date, and does not change the photos that you chose. It also takes MOV and MP4 videos. The copies are not in the albums of the originals, so do this before you sort the scans into albums.

On Mac, you can give the action files from Finder in place of photos, so the scans have the right date before you import them.

## Without an app

Photos can correct the dates when the clock of the camera was wrong, like when it was one hour off during a trip:

@Steps {
1. In Photos on Mac, select the photos.
1. Choose “Image › Adjust Date and Time”.
1. Type the correct date and time of the first photo, and click “Adjust”. <source:https://support.apple.com/guide/photos/phta4e5a733f/mac> The others move by the same amount.
}

On iPhone, select the photos, and use “Adjust Date & Time” in the “More” menu.

For this, Photos is better than a shortcut: the photos keep their order, their albums, and their edits, and there are no copies. You can also use it to set one photo to any date, so for two or three scans, change them one by one. The date of the file in Finder is another date. <guide:change-file-date-mac>
