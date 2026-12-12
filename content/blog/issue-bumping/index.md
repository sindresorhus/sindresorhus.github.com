---
title: 'Issue Bumping'
description: 'Why commenting “Any updates?” on an old issue does not help, what to do instead, and when it is OK to bump an issue.'
publicationDate: 2020-10-09
tags: [
	'open-source'
]
---

![A GitHub comment that only says “any updates?”](issue-bumping.jpg)

I frequently receive notifications on GitHub where someone comments, “Any updates?” on an old issue thread. The answer is always “No”. Updates are in the issue.

A lack of recent activity on an issue can signify either a lack of time or interest from the maintainers, or that the issue is currently blocked by some external factor. Repeatedly asking for updates on such issues is not productive and will only result in spamming everyone who is subscribed to the issue.

## So What Can You Do?

The most helpful action you could take is to offer your assistance. Even providing some failing tests could be valuable. Another option is to leave a comment that contributes to the issue. For instance, you could provide additional information about a bug report, reproduction steps, a crash report, use cases for a feature, or suggestions on how to implement a feature or bug fix. If you simply want to express your agreement with an issue, you can use the reactions feature to give it a 👍🏻.

## When Is It OK to Bump an Issue?

It’s appropriate to bump an issue when there was supposed to be some action taken, but none occurred. For instance, if a maintainer promises to investigate an issue and fails to follow through, it’s acceptable to remind them. Similarly, if you submit a pull request, the maintainer reviews it, you address the review comments, but then don’t receive any further communication, it’s OK to bump.

Please keep in mind that open source is just a hobby for most maintainers and they are often overloaded with notifications. If you’re going to create a notification in someone’s inbox, make it worth it.

## A Reply for Maintainers

If you maintain a project, you can copy this reply for the next “Any updates?”, for example as a [saved reply](https://docs.github.com/en/get-started/writing-on-github/working-with-saved-replies/about-saved-replies) on GitHub:

```
There are no updates yet. When there are, you will see them in this issue.

If you need this, the best way to help is a failing test, a reproduction, or a pull request. To show your interest, give the first post a 👍🏻. It does not notify everyone who follows the issue.

More about this: https://sindresorhus.com/blog/issue-bumping
```
