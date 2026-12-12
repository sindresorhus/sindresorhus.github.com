---
title: 'How to Add a Watermark to Photos on iPhone'
description: 'Put your logo on one photo or on many with a shortcut: the same corner, size, and opacity each time, with the Shortcuts app or the free Actions app.'
publicationDate: 2026-12-20
topic: 'shortcuts'
apps: [
	'actions'
]
---

@QuickAnswer {
	Save your logo as a PNG with a transparent background. In a shortcut, the “Overlay Image (Extended)” action of the free [Actions](/actions) app puts it in a corner of each photo, with a margin that fits the size of the photo. [Without an app](#without-an-app), the “Overlay Image” action of Shortcuts puts it in a corner or at a custom position.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once. Save the logo in the Files app.
1. In the Shortcuts app, make a new shortcut, and add “Select Photos”. Turn on “Select Multiple”.
1. Add “Repeat with Each”, and put the [“Overlay Image (Extended)”](/actions#:~:text=Overlay%20Image%20%28Extended%29) action in it. Choose the logo as the overlay image, and “Repeat Item” as the base image.
1. Expand the action. Set “Position” to “Bottom Right”, “Size Unit” to “Pixels”, and “Width” to 800. Leave “Height” empty, so the logo keeps its shape.
1. Set “Offset Unit” to “Percent”, and both “X Offset” and “Y Offset” to -3. A positive number moves the logo right and down, so in this corner it must be negative.
1. Drag “Opacity” to about half.
1. Add “Save to Photos” below the action, still in the repeat, and run the shortcut.
}

800 pixels is about a fifth of the width of a 12-megapixel photo, which is 4032 pixels wide. “Percent” in “Size Unit” is a part of the size of the logo, not of the photo.

The originals do not change. The copies are PNG files, without the date and the location of the original. For smaller files, add “Convert Image” with JPEG before “Save to Photos”.

## Without an app

@Steps {
1. In the Shortcuts app, make a new shortcut, and add “Select Photos”. Turn on “Select Multiple”.
1. Add “Repeat with Each”, and put “Overlay Image” in it, with the logo as the image on top of the “Repeat Item”.
1. Expand the action, and turn off “Show Image Editor”. Otherwise, the shortcut stops at each photo, and you place the logo by hand.
1. Set the position, the width, and the opacity.
1. Add “Save to Photos” below it, still in the repeat, and run the shortcut.
}

This is enough when all your photos have the same size. For a name in place of a logo, use “Overlay Text”. Actions adds a margin in percent, blend modes, and flipping.
