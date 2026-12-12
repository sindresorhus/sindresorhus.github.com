---
title: 'How to Remove AirDrop from the Share Menu on Mac'
description: 'macOS always shows AirDrop, Mail, and Messages in the Share menu. Supercharge removes them with a switch, or you can do it with a Terminal command.'
publicationDate: 2026-12-14
topic: 'finder-and-desktop'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	The settings of macOS cannot remove AirDrop, Mail, or Messages from the Share menu. In [Supercharge](/supercharge), click “Tweaks”, and turn on the items you want to hide under “Exclude items from the system Share menu”. [Without an app](#without-an-app), use the `pluginkit` command in Terminal.
}

## With Supercharge

@Steps {
1. Open [Supercharge](/supercharge).
1. Open the Supercharge settings, and click “Tweaks”.
1. Scroll to “Exclude items from the system Share menu”, and turn on “AirDrop”, “Mail”, or “Messages”.
}

To show an item again, turn it off. When you exclude AirDrop, the “AirDrop” item of Supercharge in the right-click menu of Finder stops working too, and Supercharge tells you so.

## Without an app

Run this command in Terminal to remove AirDrop:

```console
pluginkit -e ignore -i com.apple.share.AirDrop.send
```

To show AirDrop again, run the same command with `use` in place of `ignore`.

For Mail and Messages, run these commands:

```console
pluginkit -e ignore -i com.apple.share.Mail.compose
pluginkit -e ignore -i com.apple.share.Mail.compose-back-to-sender
pluginkit -e ignore -i com.apple.share.Messages.window
pluginkit -e ignore -i com.apple.messages.ShareExtension
pluginkit -e ignore -i com.apple.messages.ReplyExtension
```

The last two are for macOS 26. On macOS 27, Messages has only `com.apple.share.Messages.window`.
