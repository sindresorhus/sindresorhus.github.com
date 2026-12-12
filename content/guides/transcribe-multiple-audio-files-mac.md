---
title: 'How to Transcribe Multiple Audio Files at Once on Mac'
description: 'Select the recordings in Finder, and get a text file for each one, with a ready shortcut for Aiko, or with the Transcribe Audio action of Shortcuts.'
publicationDate: 2026-12-20
topic: 'audio-and-video'
apps: [
	'aiko'
]
---

@QuickAnswer {
	Select the recordings in Finder, right-click, and run a shortcut from “Quick Actions” that transcribes them one after the other. [Aiko](/aiko) has a ready shortcut for this, which makes text or subtitles in about 100 languages. [Without an app](#without-an-app), make the same shortcut with the “Transcribe Audio” action of Shortcuts.
}

## With Aiko

@Steps {
1. Install [Aiko](/aiko), and open it once.
1. Add the [“Transcribe multiple files in Finder” shortcut](https://www.icloud.com/shortcuts/d03bb8e17513432190a1ed711f99d423).
1. Select the audio files in Finder, right-click one of them, and choose the shortcut in “Quick Actions”. If it is not there, choose “Quick Actions › Customize…”, and turn it on.
1. Wait until it is done. The text of each recording is saved as a file next to it.
}

Aiko transcribes one file at a time, so the time is the sum of all the files. Nothing is sent to a server, so you can leave it running at night, also offline. To make subtitles, change “Output Type” in the action of the shortcut to “SRT (Subtitles)”.

@Tips {
- To get a note for each recording in the Notes app, use [the other batch shortcut](/aiko#batch), also on iPhone.
- The shortcut also takes MP4 and MOV videos.
- To try it first, get [the free trial of Aiko](/aiko#trial).
}

## Without an app

@Steps {
1. In the Shortcuts app, make a new shortcut. In its details, turn on “Use as Quick Action”, and choose “Finder”.
1. Add “Repeat with Each” with the input of the shortcut.
1. In the repeat, add the “Transcribe Audio” action. Add “Set Name” with the name of the “Repeat Item”, so the text gets the name of its recording.
1. After the repeat, add “Stop and Output” with the “Repeat Results”. Finder saves the output next to the recordings.
1. Select the files in Finder, right-click, and choose the shortcut in “Quick Actions”. If it is not there, turn it on in “Quick Actions › Customize…”. <source:https://support.apple.com/guide/shortcuts-mac/apd163eb9f95/mac>
}

This is free, and it is enough for clear recordings in a language that Apple supports. For one recording, you need no shortcut. <guide:transcribe-audio-to-text-mac>
