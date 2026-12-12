---
title: 'How to Store an API Key Safely in Shortcuts on iPhone and Mac'
description: 'Keep an API key in the keychain, not in the text of a shortcut, with the free Actions app, so you can share the shortcut without the key.'
publicationDate: 2026-11-23
updateDate: 2026-12-20
topic: 'shortcuts'
apps: [
	'actions'
]
---

@QuickAnswer {
	Save the key once with the “Keychain: Set” action of the free [Actions](/actions) app. Then get it in your shortcut with “Keychain: Get”, so the key is not in the shortcut. [Without an app](#without-an-app), on iOS 27 and macOS 27 or later, save the key with the “Store Content” action, and read it with “Get Stored Content”.
}

A key in a “Text” action is part of the shortcut. When you share the shortcut, the key goes with it.

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. Make a new shortcut, and add the [“Keychain: Set”](/actions#:~:text=Keychain) action of Actions.
1. Type a name for the key, like `openai`, and paste the API key as the value. To have the key on all your devices, expand the action, and turn on “Sync to iCloud”.
1. Run the shortcut once. Then delete the shortcut, so the key is only in the keychain.
1. In the shortcut that uses the API, add “Keychain: Get” with the same name. Use its result, “Keychain Value”, where the key goes, like in a header of “Get Contents of URL”.
}

“Sync to iCloud” needs iCloud Keychain. Without it, the key is only on the device where you saved it. When the key does not exist, “Keychain: Get” returns nothing.

@Tips {
- To remove a key, use “Keychain: Delete”.
- To check that a key exists before you use it, use “Keychain: Has Key”.
- For ChatGPT, Claude, and Gemini, the actions of AI Actions keep the key in their own settings. <guide:chatgpt-in-shortcuts>
}

## Without an app

On iOS 27, iPadOS 27, and macOS 27 or later, the Shortcuts app can store a value outside the actions of the shortcut: <source:https://support.apple.com/149045>

@Steps {
1. In the shortcut that uses the API, add the “Text” action with the key, and the “Store Content” action with a name, like `openai`.
1. Run the shortcut once. Then remove the two actions, so the key is not in the shortcut.
1. Add “Get Stored Content” with the same name, and use its result where the key goes.
}

When you share the shortcut, [other people do not get the stored value](https://www.macstories.net/stories/ios-and-ipados-27-review/12/). The release notes of Apple do not say if the value is encrypted, so for a key that costs you money when it leaks, the keychain is the better place.

On an older version, you can keep the key in a text file in iCloud Drive, and read it with “Get File from Folder”. But all apps and people that can open the file can read the key.
