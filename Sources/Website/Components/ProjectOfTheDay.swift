import Elementary
import Foundation
import SiteKit

/**
One of my projects, like an npm package or a repo, as a card that links to it, the same for everyone on a day, with a button that shows a random other one, so visitors find projects they did not know.

The projects for the button are in a JSON file (``listJSON(_:)``), which the script loads on the first click, so the page does not have them.
*/
struct ProjectOfTheDay: ScriptedElement {
	static let script = ElementScript()

	/**
	The production project collections, each paired with the route and labels of its discovery card.
	*/
	enum Source: CaseIterable {
		case packages
		case repositories

		/**
		The file with the projects for the button.
		*/
		var path: RoutePath {
			switch self {
			case .packages:
				.npmPackages
			case .repositories:
				.repositories
			}
		}

		/**
		The title of the card.
		*/
		var title: String {
			switch self {
			case .packages:
				"Package of the Day"
			case .repositories:
				"Repo of the Day"
			}
		}

		/**
		The title of the card after the button picked a project.
		*/
		var randomTitle: String {
			switch self {
			case .packages:
				"Random Package"
			case .repositories:
				"Random Repo"
			}
		}

		/**
		The icon before the number of a project, like the star of the stars of a repo, like the popular projects of the about page. The downloads of a package have none.
		*/
		var detailIcon: Icon? {
			switch self {
			case .packages:
				nil
			case .repositories:
				.star
			}
		}

		/**
		The projects published at the source's route and used for its initial daily selection.
		*/
		func projects(in content: SiteContent) -> [Project] {
			switch self {
			case .packages:
				content.discoverablePackages
			case .repositories:
				content.discoverableRepositories
			}
		}
	}

	/**
	The daily card of one production collection, sharing the identity of its published JSON file.
	*/
	init?(source: Source, content: SiteContent) {
		self.init(source: source, projects: source.projects(in: content), date: content.buildDate)
	}

	/**
	A project that the card can show.
	*/
	struct Project: Encodable {
		let name: String
		let description: String

		/**
		A number about the project, like “4.2M+ downloads a week” or “1.2K+ stars”.
		*/
		let detail: String

		let url: URL
	}

	let source: Source
	let project: Project

	/**
	The project of the day of the projects, which changes each day of the build, like the related apps. `nil` when there are no projects.
	*/
	init?(source: Source, projects: [Project], date: Date) {
		var generator = SeededRandomNumberGenerator.daily(source.path.description, on: date)

		guard let project = projects.randomElement(using: &generator) else {
			return nil
		}

		self.source = source
		self.project = project
	}

	/**
	The file with the projects for the button.
	*/
	static func listJSON(_ projects: [Project]) -> Data {
		// Sorted keys, so the file is the same in every build with the same projects.
		Data(JSONEncoder.pageJSON(projects).utf8)
	}

	var config: Config? {
		Config(listPath: source.path, randomTitle: source.randomTitle)
	}

	var content: some HTML {
		// The button is next to the title, above the project, so it stays in place when the next project has a longer or shorter description, and the visitor can keep clicking.
		div {
			p(.part(Parts.title)) {
				source.title
			}
			.style {
				$0
					.margin(.zero)
					.eyebrow()
			}

			// Only the icon, so the title stays on one line next to it, also in the narrow columns, and the button does not move when the title changes. The tooltip and screen readers have the label.
			button(.part(Parts.next), .type(.button), .title("Another One")) {
				Icon.shuffle.size(.rootEm(1.125))
				VisuallyHidden("Another One")
			}
			.style {
				$0
					.iconButton(hoverFill: .cardHover, isOutset: true)
					// Without hover, a faint fill always shows, so the icon looks like a button.
					.media(.cannotHover) {
						$0.background(.card)
					}
					// Above the link of the name, which covers the card and comes after the button, so a click on the button shows another project.
					.position(.relative)
					.zIndex(1)
			}
		}
		.hstack(alignment: .center, justification: .spaceBetween, spacing: .rootEm(1))
		.style {
			$0.frame(width: .percent(100))
		}

		// A live region, so screen readers announce the next project after a press of the button, which keeps the focus.
		div(.role(.status)) {
			// In the font of the names of the popular projects below, and a link that covers the card, like their cards, so a click anywhere on the card opens the project.
			a(.part(Parts.name), .href(.url(project.url))) {
				project.name
			}
			.style(AboutPage.Styles.projectName)
			.style {
				$0
					.cardCoveringLink()
					.color(.primaryText)
			}

			// The size and line height of body text, not of the prose around the card.
			p(.part(Parts.description)) {
				project.description
			}
			.style {
				$0
					.margin(.zero)
					.textStyle(.body)
					.color(.bodyText)
			}

			// At the bottom of the card, like the stars of the popular projects, so the details of two cards next to each other are level when one description is longer. Stars have the star and the look of the stars of the popular projects, so the stars of the page look the same. The icon is outside the part, so the script only changes the text.
			if let detailIcon = source.detailIcon {
				p {
					detailIcon.size(.rootEm(0.875))

					span(.part(Parts.detail)) {
						project.detail
					}
				}
				.style(AboutPage.Styles.projectStars)
				// Without the space of a paragraph of the prose around the card.
				.style {
					$0.margin(top: .auto, horizontal: .zero, bottom: .zero)
				}
			} else {
				p(.part(Parts.detail)) {
					project.detail
				}
				.style {
					$0
						.margin(top: .auto, horizontal: .zero, bottom: .zero)
						.padding(.top, .rootEm(0.25))
						.secondaryText()
				}
			}
		}
		.vstack(alignment: .start, spacing: .rootEm(0.375))
		// It fills the card, so the details can be at the bottom.
		.style {
			$0.flexGrow(1)
		}
	}

	struct Config: Encodable {
		let listPath: RoutePath
		let randomTitle: String
	}

	enum Parts: String, ElementPartSet {
		case title
		case name
		case description
		case detail
		case next
	}

	enum Styles: String, ElementStyleSet {
		case root

		var style: Style {
			switch self {
			case .root:
				// A card that is a link, with the title and the button above the project, like the cards of the popular projects: their padding, and their light under the pointer. It is the positioned parent of the link of the name, which covers it.
				Style()
					.position(.relative)
					.vstack(alignment: .start, spacing: .rootEm(1))
					.padding(.cardPadding)
					.cardSurface()
			}
		}
	}
}

extension ProjectOfTheDay.Project {
	init?(package: NPMStatistics.Package) {
		// The card shows a number, so a package without its downloads is left out, like one without a description.
		guard
			let description = package.description,
			let downloads = package.weeklyDownloadsLabel
		else {
			return nil
		}

		self.init(
			name: package.name,
			description: description,
			detail: downloads,
			url: package.url
		)
	}

	init?(repository: GitHubRepository) {
		guard let summary = repository.summary else {
			return nil
		}

		self.init(
			name: repository.displayName,
			description: summary,
			detail: repository.stars.approximateCount(counting: "star"),
			url: repository.url
		)
	}
}

extension SiteContent {
	/**
	The npm packages for ``ProjectOfTheDay``: the ones with a description, as a package without one says nothing about itself, and at least 100 downloads a week, as the card shows my work to new visitors. Not the packages of the Yeoman and imagemin organizations. The repos only have the repos of my account and of the organizations of my projects (``GitHub/owners``), so they have none of theirs.

	The npm search does not say whether a package is deprecated, so a package with an archived repo is left out instead. Only the repos of the ``GitHub/owners`` are known, so a deprecated package in the repo of another organization can still be shown.
	*/
	var discoverablePackages: [ProjectOfTheDay.Project] {
		let excludedOwners: Set = ["yeoman", "imagemin"]
		let archivedRepositories = Set((gitHubAccount?.repositories ?? []).filter(\.isArchived).map(\.nameWithOwner))

		return (npmStatistics.packages ?? [])
			.filter { ($0.weeklyDownloads ?? 0) >= 100 }
			.filter { package in
				// The repository is like `yeoman/environment`.
				guard let repository = package.repository else {
					return true
				}

				return !excludedOwners.contains(repository.owner.lowercased())
					&& !archivedRepositories.contains(repository)
			}
			.compactMap(ProjectOfTheDay.Project.init(package:))
	}

	/**
	The repos for ``ProjectOfTheDay``: the ones with a description and at least 50 stars that are not forks or archived. The repos of npm packages are left out, as the packages have their own card, so the repos are the other projects, like Swift packages and lists. Repos for settings, like `.github`, are not projects.
	*/
	var discoverableRepositories: [ProjectOfTheDay.Project] {
		let packageRepositories = Set((npmStatistics.packages ?? []).compactMap(\.repository))

		return (gitHubAccount?.repositories ?? [])
			.filter {
				$0.stars >= 50
					&& !$0.isFork
					&& !$0.isArchived
					&& !$0.name.hasPrefix(".")
					&& !packageRepositories.contains($0.nameWithOwner)
			}
			.compactMap(ProjectOfTheDay.Project.init(repository:))
	}
}
