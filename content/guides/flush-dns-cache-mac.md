---
title: 'How to Flush the DNS Cache on Mac'
description: 'Flush the DNS cache of macOS with one command in Terminal, or with the “Flush DNS Cache” button of Supercharge, without Terminal.'
publicationDate: 2026-11-09
topic: 'internet-and-network'
command: 'sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder'
apps: [
	'supercharge'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), flush the DNS cache with the `dscacheutil` command in Terminal. To do it with a button, click “Flush DNS Cache” in the “Tools” settings of [Supercharge](/supercharge).
}

## With Supercharge

@Steps {
1. Open the settings of [Supercharge](/supercharge), and click “Tools”.
1. In the “Maintenance” section, click “Flush DNS Cache”.
1. Enter your administrator password.
}

Flushing the DNS cache can fix connection problems after a DNS change, like a website that does not load after it moved to a new server, or a [new DNS server](guide:change-dns-server-mac) that seems to have no effect.

## Without an app

Open the Terminal app, and run this command:

```console
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
```

Enter your administrator password, and press ++Return++. Terminal shows no characters while you type the password, and there is no output when it works. If you are comfortable with Terminal, this is just as good as the button.

To do it without Terminal, add the [“Flush DNS cache” shortcut](https://www.icloud.com/shortcuts/a91b36f037d74cd7a647284e8c376f3d) to the Shortcuts app. Then choose “Shortcuts › Settings”, click “Advanced”, and turn on “Allow Running Scripts”. The shortcut tells the DNS service of macOS to clear its cache (`killall -HUP mDNSResponder`), and asks for your administrator password.
