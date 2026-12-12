---
title: 'How to Change the Default Printer on Mac'
description: 'Choose the default printer in Printers & Scanners on Mac, stop it from changing by itself, or switch it with a shortcut and the free Actions app.'
publicationDate: 2026-12-20
topic: 'mac'
apps: [
	'actions'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), open “System Settings › Printers & Scanners”, and choose the printer in the “Default printer” menu. If the default printer changes by itself, the menu is set to “Last Printer Used”. To switch between two printers with one click, use the “Set Default Printer” action of the free [Actions](/actions) app in a shortcut.
}

## With Actions

Use a shortcut when you often switch, like between a color printer and a label printer:

@Steps {
1. Install [Actions](/actions), and open it once.
1. In the Shortcuts app, make a new shortcut, and add the [“Set Default Printer”](/actions#:~:text=Default%20Printer) action.
1. Click “Printer” in the action, and choose the printer.
1. Make one such shortcut for each printer, and [put them in the menu bar](guide:add-shortcut-to-menu-bar-mac).
}

A printer shows in the action only after you add it in System Settings. To switch when you get to the office, add an automation with the “Wi-Fi” trigger to the shortcut, with the network of the office. This needs macOS 26 or later. <source:https://support.apple.com/125148>

## Without an app

@Steps {
1. Open “System Settings › Printers & Scanners”.
1. Click the “Default printer” menu, and choose the printer. You can also ++Control++-click a printer in the list, and choose “Set Default Printer”. <source:https://support.apple.com/guide/mac-help/mchlp1036/26/mac/26>
}

A printer that you choose here stays the default, also after you print to another one. “Last Printer Used” is different: the Mac remembers the last printer for each network location, so the default can change between your home and your work. If you print to one printer at each place, this setting already does what you need, and you do not need a shortcut.
