import Foundation
import SiteKit

/**
A themed list of apps, like the free apps or the menu bar apps.
*/
enum AppCategory: String, ContentEnum, Encodable {
	// The order of the “Categories” menu of the apps page.
	case free
	case paid
	case setapp
	case macOS = "macos"
	case menuBar = "menu-bar"
	case iOS = "ios"
	case watchOS = "watchos"
	case visionOS = "visionos"
	case shortcuts
	case developerTools = "developer-tools"
	case clockAndCalendar = "clock-and-calendar"
	case ai
	case notes
	case files
	case browsers
	case archived

	/**
	The categories that visitors browse, without the archived apps.
	*/
	static var browsable: [Self] {
		allCases.filter { $0 != .archived }
	}

	/**
	The categories that the apps page shows as chips: all that visitors browse, except the Mac apps, which are almost all the apps, so the chip would leave out almost nothing, the Apple Vision apps, which few visitors look for, and the clock and calendar apps, the AI apps, and the apps for notes and to-dos, for files, and for browsers, which only some visitors look for. So the chips stay short.
	*/
	static var chips: [Self] {
		browsable.filter { ![.macOS, .visionOS, .clockAndCalendar, .ai, .notes, .files, .browsers].contains($0) }
	}

	/**
	The categories that visitors browse that are not chips (``chips``), which the “…” menu next to the chips has.
	*/
	static var menuCategories: [Self] {
		browsable.filter { !chips.contains($0) }
	}

	var path: RoutePath {
		RoutePath.apps.appending(rawValue)
	}

	/**
	Whether the category is a platform or a price, like the Mac apps and the free apps, not what the apps do. The apps page lists these categories in a group of their own.
	*/
	var isPlatformOrPrice: Bool {
		platform != nil || [.free, .paid, .setapp].contains(self)
	}

	/**
	The short name, like “Free”, for menus.
	*/
	var name: String {
		switch self {
		case .free:
			"Free"
		case .paid:
			"Paid"
		case .setapp:
			"Setapp"
		case .macOS:
			"Mac"
		case .menuBar:
			"Menu Bar"
		case .iOS:
			"iPhone & iPad"
		case .watchOS:
			"Apple Watch"
		case .visionOS:
			"Apple Vision"
		case .shortcuts:
			"Shortcuts"
		case .developerTools:
			"Dev Tools"
		case .clockAndCalendar:
			"Clock & Calendar"
		case .ai:
			"AI"
		case .notes:
			"Notes & To-Do"
		case .files:
			"Files & Finder"
		case .browsers:
			"Browsers & Links"
		case .archived:
			"Archived"
		}
	}

	/**
	The title of the page, like “Free Apps”. The Setapp apps and the developer tools have titles of their own, as “Setapp Apps” and “Dev Tools Apps” read badly.
	*/
	var title: String {
		switch self {
		case .setapp:
			"Apps on Setapp"
		case .developerTools:
			"Apps for Developers"
		default:
			"\(name) Apps"
		}
	}

	/**
	A short description for links, like “Apps that are free”.
	*/
	var summary: String {
		"Apps \(qualifier)"
	}

	/**
	The summary with the number of apps, like “33 apps that live in the menu bar”.
	*/
	func summary(count: Int) -> String {
		"\(count.formatted(counting: "app")) \(qualifier)"
	}

	/**
	For search results and the card of the page: the number of apps and the best known ones, like “33 apps that live in the menu bar, like Dato, Velja, Plash, and Pure Paste, by Sindre Sorhus.”
	*/
	func searchDescription(apps: [App], featuredApps: [App]) -> String {
		"\(summary(count: apps.count))\(apps.examples(featuring: featuredApps)), by \(Site.name)."
	}

	/**
	The platforms of the categories of one platform that have apps, by the names of the categories, like “Mac, iPhone & iPad, Apple Watch, and Apple Vision”.
	*/
	static func platformList(in content: SiteContent) -> String {
		allCases
			.filter { $0.platform != nil && !$0.apps(in: content).isEmpty }
			.map(\.name)
			.formattedList(.and)
	}

	/**
	What the apps have in common, after “Apps”, like “that are free”.
	*/
	private var qualifier: String {
		switch self {
		case .free:
			"that are free"
		case .paid:
			"that are paid"
		case .setapp:
			"available on Setapp"
		case .macOS:
			"that run on the Mac"
		case .menuBar:
			"that live in the menu bar"
		case .iOS:
			"that run on iPhone and iPad"
		case .watchOS:
			"that run on Apple Watch"
		case .visionOS:
			"that run on Apple Vision"
		case .shortcuts:
			"related to the Shortcuts app"
		case .developerTools:
			"for developers"
		case .clockAndCalendar:
			"that show the time, the date, or your calendar"
		case .ai:
			"that use AI"
		case .notes:
			"for notes and to-dos"
		case .files:
			"for files and Finder"
		case .browsers:
			"for browsers and links"
		case .archived:
			"that are no longer being worked on"
		}
	}

	/**
	A link to the page of the category, with the summary.
	*/
	var link: LabeledLink {
		LabeledLink(name, destination: .path(path), description: summary)
	}

	/**
	Markdown.
	*/
	var description: String {
		switch self {
		case .free:
			"The apps of mine that are completely free (without ads!)."
		case .paid:
			"The apps of mine that are paid. One-time payment. Own forever."
		case .setapp:
			"The apps of mine that are on [Setapp](\(SetappID.vendorProgramURL.absoluteString)), a subscription with many Mac apps and a free trial of 7 days. Each app is also a one-time purchase on its own page, without a subscription."
		case .macOS:
			"The apps of mine that run on the Mac."
		case .iOS:
			"The apps of mine that run on iPhone and iPad."
		case .watchOS:
			"The apps of mine that run on Apple Watch."
		case .visionOS:
			"The apps of mine that run on Apple Vision."
		case .menuBar:
			"I love making menu bar apps."
		case .archived:
			"Apps that are no longer being worked on."
		case .shortcuts:
			"Apps related to the [Shortcuts app](https://support.apple.com/guide/shortcuts-mac/intro-to-shortcuts-apdf22b0444c/mac)."
		case .developerTools:
			"The apps of mine for developers, from the “Developer Tools” category of the App Store."
		case .clockAndCalendar:
			"The apps of mine that show the time, the date, or your calendar."
		case .ai:
			"The apps of mine that use AI. Some of them run the AI model on your device, so your data stays there. Others send your input to an AI service, like ChatGPT."
		case .notes:
			"The apps of mine for notes and to-dos. [Scratchpad](/scratchpad) is one quick note, always one click or tap away, [Plain Text Editor](/plain-text-editor) edits text files, and [Memo Widget](/memo-widget) puts a note on the Home Screen and the desktop. [One Task](/one-task) and [One Thing](/one-thing) show one to-do at a time, and [Bare](/bare) is a grocery list."
		case .files:
			"The apps of mine for files and folders. [Supercharge](/supercharge) adds cut and paste and many other features to Finder, and [Command X](/command-x) is only the cut and paste. [Folder Peek](/folder-peek) and [Super Menu](/super-menu) put folders in the menu bar, [Menu Drop](/menu-drop) sends files with AirDrop from the menu bar, [Shareful](/shareful) adds Copy, Save As, and Open In to the share menu, and [DS_Store Inspector](/ds-store-inspector) shows what is in a .DS_Store file."
		case .browsers:
			"The apps of mine for links, browsers, and email. [Velja](/velja) opens each link in the browser or app that you choose, [Default Browser](/default-browser) switches the default browser from the menu bar, [Mailway](/mailway) opens email links in any email app or webmail, and [Hyperduck](/hyperduck) sends links from your iPhone, iPad, or Apple Vision to your Mac."
		}
	}

	/**
	One line of Markdown after the list of apps, like a link to a related category. The page shows more before it on the free and the paid apps (``AppCategoryPage``).
	*/
	var footer: String? {
		switch self {
		case .free:
			"See also my [paid apps](\(Self.paid.path)) and the free [older versions](\(RoutePath.olderVersions)) of them."
		case .paid:
			"You can also find my [free apps](\(Self.free.path))."
		case .setapp, .macOS, .iOS, .watchOS, .visionOS, .menuBar, .archived, .shortcuts, .developerTools, .clockAndCalendar, .ai, .notes, .files, .browsers:
			nil
		}
	}

	/**
	The apps in the category, newest first.
	*/
	func apps(in content: SiteContent) -> [App] {
		(self == .archived ? content.listedApps : content.activeApps).filter { includes($0, in: content) }
	}

	/**
	The platform of a category of the apps of one platform, like `.macOS` for the Mac apps.
	*/
	var platform: Platform? {
		switch self {
		case .macOS:
			.macOS
		case .iOS:
			.iOS
		case .watchOS:
			.watchOS
		case .visionOS:
			.visionOS
		case .free, .paid, .setapp, .menuBar, .shortcuts, .developerTools, .clockAndCalendar, .ai, .notes, .files, .browsers, .archived:
			nil
		}
	}

	/**
	Whether the cards on the page of the category show “Paid” or “Free”. Not on the pages of the free and the paid apps, where each card would repeat the title of the page, and not on the page of the Setapp apps, which are all paid, so “Paid” does not read as a price on top of Setapp.
	*/
	var showsPrice: Bool {
		![.free, .paid, .setapp].contains(self)
	}

	/**
	Whether the card of an app with a trial shows “Free Trial” on the page of the category: only when the trial is a way to try what the page lists. Not on the page of another platform when the trial is only for the Mac, and not on the page of the Setapp apps, as the introduction gives all of them the free trial of Setapp.
	*/
	func showsTrial(_ trial: App.Trial) -> Bool {
		self != .setapp && (!trial.isMacOnly || platform == nil || platform == .macOS)
	}

	/**
	The names that visitors use for the platform of the category in a path, like `iphone` and `ipad` for the iOS apps, as the slugs are the names of the operating systems. Empty for a category that is not a platform.
	*/
	var otherNames: [String] {
		switch self {
		case .macOS:
			["mac"]
		case .iOS:
			["iphone", "ipad"]
		case .watchOS:
			["apple-watch", "watch"]
		case .visionOS:
			["apple-vision", "vision-pro"]
		case .free, .paid, .setapp, .menuBar, .shortcuts, .developerTools, .clockAndCalendar, .ai, .notes, .files, .browsers, .archived:
			[]
		}
	}

	/**
	Whether the app is in the category, like on the page of the category. It does not check that the app is active, so use it only for an active app, like `.free`, which is true for an archived free app. ``archived`` is the exception.
	*/
	func includes(_ app: App, in content: SiteContent) -> Bool {
		switch self {
		case .free:
			!app.isPaid
		case .paid:
			app.isPaid
		case .setapp:
			app.setappID != nil
		case .macOS, .iOS, .watchOS, .visionOS:
			platform.map(app.platforms.contains) ?? false
		case .menuBar:
			app.isMenuBarApp
		case .shortcuts, .clockAndCalendar, .ai, .notes, .files, .browsers:
			app.categories.contains { $0.category == self }
		// The category of the App Store, which the build fetches, so an app that is not on the App Store is not in it.
		case .developerTools:
			content.listing(of: app).appStoreInfo?.schemaApplicationCategory == .developer
		case .archived:
			app.isArchived
		}
	}
}

extension [App] {
	/**
	The titles of the first four apps, the featured ones first (``SiteContent/featuredApps``), after “like”, like “, like Dato, Velja, Plash, and Pure Paste”, for a description of a list of apps. When the titles are all the apps, they are not examples, so they come after a colon, like “: Jiffy, Touch Bar Simulator, and Front Flash”. Empty for no apps.
	*/
	func examples(featuring featuredApps: [App]) -> String {
		let titles = startingWith(featuredApps).prefix(4).map(\.title)

		guard let list = titles.nilIfEmpty?.formattedList(.and) else {
			return ""
		}

		return titles.count == count ? ": \(list)" : ", like \(list)"
	}

	/**
	The apps with the given apps first, in their order, like the featured apps (``SiteContent/featuredApps``). A given app that is not one of the apps is left out.
	*/
	func startingWith(_ firstApps: [App]) -> [App] {
		let slugs = Set(map(\.slug))
		let firstSlugs = Set(firstApps.map(\.slug))
		return firstApps.filter { slugs.contains($0.slug) } + filter { !firstSlugs.contains($0.slug) }
	}
}

/**
A category that the frontmatter of an app puts it in (`categories`), as no field of the app says it. The other categories come from fields, like `isPaid`, `platforms`, and `isMenuBarApp`, so they would silently do nothing in `categories`, and the type has no case for them.
*/
enum HandPickedCategory: String, ContentEnum {
	case shortcuts
	case clockAndCalendar = "clock-and-calendar"
	case ai
	case notes
	case files
	case browsers

	/**
	The category of the apps page that the app is in.
	*/
	var category: AppCategory {
		switch self {
		case .shortcuts:
			.shortcuts
		case .clockAndCalendar:
			.clockAndCalendar
		case .ai:
			.ai
		case .notes:
			.notes
		case .files:
			.files
		case .browsers:
			.browsers
		}
	}
}

/**
A set of apps that work well together for one task, like the apps for meetings, which the apps page shows below the featured apps (“Better Together”), so a visitor finds a second and a third app for the task. The apps of each set are picked by hand (``slugs``), from their hand-picked category, the guides for Windows users, or what their pages say they do, and a set with an app that is archived or has no page is left out.
*/
enum AppSet: CaseIterable {
	/**
	Dato shows meetings and their links, Camera Preview checks the camera before a call, and Zone Bar plans meetings across time zones.
	*/
	case meetings

	/**
	Velja opens links in a browser, Mailway opens email links in an email app, and Hyperduck sends links from an iPhone to the Mac.
	*/
	case links

	/**
	The apps of the most guides for Windows users: Supercharge and Command X add cut and paste of files to Finder, and Menu Bar Calendar adds a calendar to the clock of the menu bar.
	*/
	case fromWindows

	/**
	The apps of the notes category that keep a note or a to-do in view: Scratchpad, One Task, and Memo Widget.
	*/
	case notes

	/**
	The title of the section of the sets on the apps page and in its Markdown copy.
	*/
	static let sectionTitle = "Better Together"

	var title: String {
		switch self {
		case .meetings:
			"For Meetings"
		case .links:
			"For Links"
		case .fromWindows:
			"From Windows"
		case .notes:
			"For Notes"
		}
	}

	var summary: String {
		switch self {
		case .meetings:
			"Meeting alerts, a camera check, and time zones"
		case .links:
			"Each link in the right browser or email app"
		case .fromWindows:
			"Cut and paste in Finder, and a menu bar calendar"
		case .notes:
			"A quick note, one task, and a note widget"
		}
	}

	private var slugs: [ContentSlug] {
		switch self {
		case .meetings:
			["dato", "camera-preview", "zone-bar"]
		case .links:
			["velja", "mailway", "hyperduck"]
		case .fromWindows:
			["supercharge", "command-x", "menu-bar-calendar"]
		case .notes:
			["scratchpad", "one-task", "memo-widget"]
		}
	}

	/**
	The sets whose apps are all available, with their apps (``apps(in:)``).
	*/
	static func available(in content: SiteContent) -> [(set: Self, apps: [App])] {
		allCases.compactMap { set in
			set.apps(in: content).map { (set: set, apps: $0) }
		}
	}

	/**
	The apps of the set, in their order, or `nil` when one of them is not an active app with a page, like after it was archived, so the set is left out.
	*/
	func apps(in content: SiteContent) -> [App]? {
		let availableApps = content.activeAppsWithPages
		let apps = slugs.compactMap { slug in
			availableApps.first { $0.slug == slug }
		}

		return apps.count == slugs.count ? apps : nil
	}
}
