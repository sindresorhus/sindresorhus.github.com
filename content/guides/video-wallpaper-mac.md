---
title: 'How to Set a Video as Your Wallpaper on Mac'
description: 'Play your own MP4 or MOV video as the desktop wallpaper, muted and in a loop, with the free Plash app and a small HTML file.'
publicationDate: 2026-12-10
topic: 'finder-and-desktop'
apps: [
	'plash'
]
---

@QuickAnswer {
	Put the video in a folder with a small `index.html` file, and add the folder to the free [Plash](/plash) app with “Local Website…”. The video then plays behind your windows. [Without an app](#without-an-app), the Wallpaper settings of macOS have aerials that move, but they do not list your own videos.
}

## With Plash

@Steps {
1. Make a folder, like “Wallpaper” in your home folder. Put the video in it, and name it `video.mp4`.
1. Open TextEdit, make a new document, and choose “Format › Make Plain Text”. Paste the code below, and save the file as `index.html` in the same folder. If TextEdit asks about the extension, click “Use .html”.
1. Open [Plash](/plash), click its icon in the menu bar, and choose “Add Website…”.
1. Click “Local Website…”, choose the folder, and click “Add”.
}

```
<!doctype html>
<style>
	body {
		margin: 0;
	}

	video {
		width: 100vw;
		height: 100vh;
		object-fit: cover;
	}
</style>
<video src="video.mp4" autoplay muted loop playsinline></video>
```

The video fills the screen, and its edges are cut off if it has another shape. For a MOV file, use its name in the place of `video.mp4`.

@Tips {
- A video uses power all the time. On a MacBook, open the Plash settings, click “Advanced”, and turn on “Deactivate while on battery”.
- For a video from YouTube, you do not need a file. <guide:youtube-video-wallpaper-mac>
}

## Without an app

In “[System Settings › Wallpaper](x-apple.systempreferences:com.apple.Wallpaper-Settings.extension)”, choose an aerial, like a landscape or a city. It moves when you lock or unlock the Mac. For your own wallpaper, you can add photos, image files, and folders of images. <source:https://support.apple.com/guide/mac-help/mchlp3013/mac>

An aerial is the easiest way to get some motion. Plash is for a video of your own.
