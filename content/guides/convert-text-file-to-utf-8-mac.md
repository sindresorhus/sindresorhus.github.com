---
title: 'How to Convert a Text File to UTF-8 on Mac'
description: 'Fix a CSV or text file from Windows that shows � in place of letters like ø or é: convert it to UTF-8 with iconv in Terminal, or with the free Actions app.'
publicationDate: 2026-12-20
topic: 'text-and-images'
command: 'iconv -f WINDOWS-1252 -t UTF-8 old.csv > new.csv'
apps: [
	'actions'
]
---

@QuickAnswer {
	A text file that shows � in place of letters like ø, é, or ü is often in an old encoding of Windows. [Without an app](#without-an-app), convert it with the `iconv` command in Terminal. If you do not know the encoding, use the “Convert Text File Encoding” action of the free [Actions](/actions) app, which can find it for you.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add “Select File”.
1. Add the [“Convert Text File Encoding”](/actions#:~:text=Convert%20Text%20File%20Encoding) action. Leave the input encoding empty to detect it, and keep “UTF-8” as the output.
1. Add “Save File”, and run the shortcut.
1. Open the new file, and check the letters that were wrong.
}

A text file does not say which encoding it has, so the action must guess, and a short file with few such letters can fool it. If the result is wrong, choose the encoding yourself: “Windows-1252 (Western European)” for most of Western Europe, “Windows-1251 (Cyrillic)”, or “Shift-JIS (Japanese)”.

The action also works the other way, for an old program that cannot read UTF-8. It then stops at a character that the old encoding does not have, like an emoji. Turn on “Allow Lossy Conversion” to replace such characters.

## Without an app

@Steps {
1. Open Terminal, type `cd` and a space, drag the folder of the file into the window, and press ++Return++.
1. Look at the encoding that macOS guesses, with `file -I old.csv`.
1. Convert the file, with the name of the old encoding after `-f`:
}

```console
iconv -f WINDOWS-1252 -t UTF-8 old.csv > new.csv
```

For a file from Western Europe, `file` often says `iso-8859-1`, or `unknown-8bit` when the file has curly quotes or a euro sign. Use `WINDOWS-1252` for both: it has the same letters as `iso-8859-1`, and also these characters of Windows. `iconv -l` lists all the names.

Do not use the same name for both files, as the shell empties the file before `iconv` reads it.

This is the best way for many files in a script, and you need no app. If the file shows two characters for each letter, like “BjÃ¸rn” for “Bjørn”, do not convert it. The file is UTF-8 already, and the other app reads it as Windows-1252. Choose UTF-8 in the import window of that app.
