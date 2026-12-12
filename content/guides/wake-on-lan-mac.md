---
title: 'How to Wake a Computer with Wake on LAN from Mac'
description: 'Wake a computer on your network from its MAC address with the Wake on LAN action of the free Actions app in Shortcuts, as macOS has no command for it.'
publicationDate: 2026-11-09
updateDate: 2026-12-20
topic: 'internet-and-network'
apps: [
	'actions'
]
---

@QuickAnswer {
	macOS has no built-in way to send a Wake on LAN packet. The free [Actions](/actions) app adds a “Wake on LAN” action to the Shortcuts app on Mac, which wakes a computer on your network from its MAC address.
}

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, click the add button to make a new shortcut.
1. Add the [“Wake on LAN”](/actions#:~:text=Wake%20on%20LAN) action of Actions.
1. Enter the MAC address of the computer, like `AA:BB:CC:DD:EE:FF`. For a computer on the same network, keep the default address (`255.255.255.255`) and port (9).
1. Run the shortcut.
}

The computer must have Wake on LAN turned on. A success only means that the packet was sent, not that the computer woke up. If the action cannot send the packet, turn on Actions in “[System Settings › Privacy & Security › Local Network](x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension)”. To wake it in one click, [put the shortcut in the menu bar](guide:add-shortcut-to-menu-bar-mac). The action is only on Mac, as iOS needs a special permission for it.

## Without an app

macOS has no command that sends the packet, but it can let a Mac be woken by others:

- **Desktop Mac:** Open “System Settings › Energy”, and turn on “Wake for network access”.
- **Mac laptop:** Open “[System Settings › Battery](x-apple.systempreferences:com.apple.Battery-Settings.extension)”, click “Options”, and choose an option in the pop-up menu next to “Wake for network access”. <source:https://support.apple.com/guide/mac-help/mchle41a6ccd/mac>

Then another Mac on the same network can often wake it when it connects to it, like in Finder or Screen Sharing. If you use Terminal, a tool like `wakeonlan` from Homebrew sends the packet too.
