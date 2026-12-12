---
title: 'How to Run a Shortcut from Terminal or a URL on Mac'
description: 'Run a shortcut with the shortcuts command, with files as input and output, or with a URL that does not open the Shortcuts app, with Short Run.'
publicationDate: 2026-12-20
topic: 'shortcuts'
command: 'shortcuts run "My Shortcut"'
apps: [
	'short-run'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), type `shortcuts run` and the name of the shortcut in quotes in Terminal. For an app that can open only a URL, use a `shortrun://` URL of [Short Run](/short-run). It runs the shortcut in the background, while a `shortcuts://` URL opens the Shortcuts app.
}

## With Short Run

Many tools cannot run a command, but they can open a link, like a note, a launcher, or a button of a macro pad:

@Steps {
1. Install [Short Run](/short-run), and open it.
1. Write the URL with the exact name of the shortcut, with `%20` for each space: `shortrun://run-shortcut?name=My%20Shortcut`
1. To give the shortcut text, add `&input=text&text=Hello` at the end. To give it the text on the clipboard, add `&input=clipboard`.
1. Put the URL in the other app. To try it first, open it from Terminal:
}

```console
open 'shortrun://run-shortcut?name=My%20Shortcut'
```

Keep the quotes, as `?` and `&` have a meaning in the shell. The URL does not give a result back. When a script needs the result, use the command below.

## Without an app

The `shortcuts` command is part of macOS:

```console
shortcuts run "My Shortcut"
```

@Steps {
1. Run `shortcuts list` to see the exact names.
1. Run the shortcut with `shortcuts run` and its name.
1. To give it a file, add `--input-path photo.heic`, or `-i`. To save its result, add `--output-path photo.jpg`, or `-o`. <source:https://support.apple.com/guide/shortcuts-mac/apd455c82f02/mac>
}

For a name that does not exist, the command prints “Couldn’t find shortcut”, and its exit code is 1, so a script can stop. If the shortcut asks for something, the command waits for your answer, so do not use such a shortcut in a script that runs by itself.

In a script, the command is better than a URL, as it waits for the shortcut and gives you the result. macOS also has a URL, `shortcuts://run-shortcut?name=My%20Shortcut`, which is enough if you do not mind that the Shortcuts app opens. <source:https://support.apple.com/guide/shortcuts-mac/apd624386f42/mac>
