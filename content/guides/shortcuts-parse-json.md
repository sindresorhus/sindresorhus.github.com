---
title: 'How to Parse JSON in Shortcuts on iPhone and Mac'
description: 'Get a nested value with a path like address.city in Get Dictionary Value, or get all the matching values of a list with one JSONPath of the free Actions app.'
publicationDate: 2026-12-20
topic: 'shortcuts'
apps: [
	'actions'
]
---

@QuickAnswer {
	[Without an app](#without-an-app), get one value with the “Get Dictionary Value” action of Shortcuts and the path to the value, like `address.city`. To get a value from each item of a list without a repeat, use the “Get Values Using JSONPath” action of the free [Actions](/actions) app, with a path like `$.users[*].name`.
}

The examples here use this JSON:

```
{"users": [
	{
		"name": "John",
		"age": 30,
		"address": {"city": "Oslo"}
	},
	{
		"name": "Jane",
		"age": 25,
		"address": {"city": "Bergen"}
	}
]}
```

## With Actions

@Steps {
1. Install [Actions](/actions), and open it once.
1. In your shortcut, get the JSON, like with “Get Contents of URL” or “Select File”.
1. Add the [“Get Values Using JSONPath”](/actions#:~:text=Get%20Values%20Using%20JSONPath) action. For “JSON File”, touch and hold the field (right-click it on Mac), and select the result of the earlier action.
1. In “JSONPath”, type the path. It always starts with `$`.
}

| Path | Result |
| --- | --- |
| `$.users[*].name` | John, Jane |
| `$.users[0].address.city` | Oslo |
| `$.users[?@.age > 26].name` | John |
| `$..city` | Oslo, Bergen |

The result is always a list of text, also for one value or a number. The action follows the JSONPath standard, [RFC 9535](https://www.rfc-editor.org/rfc/rfc9535.html), where the first item of a list is 0. In Shortcuts itself, the first item is 1.

To change a value in the JSON, use “Set Dictionary Value Using JSONPath”.

## Without an app

@Steps {
1. If the JSON is text, add “Get Dictionary from Input”. “Get Contents of URL” already gives you a dictionary when the server sends JSON.
1. Add “Get Dictionary Value” with the key `users`, which gives the list.
1. Add “Repeat with Each”, and in the repeat, add “Get Dictionary Value” with the key `address.city`. The dots go into the nested dictionary. <source:https://support.apple.com/guide/shortcuts/apdf01294032/ios>
1. Use “Repeat Results” after the repeat. It is the list of all the cities.
}

This is enough for most APIs, and it keeps numbers as numbers. A JSONPath is shorter when the value is deep in lists in lists, or when you want only the items that match a condition.

For a table of values, see [how to read a CSV file](guide:shortcuts-parse-csv).
