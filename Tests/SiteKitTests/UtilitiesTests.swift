import Foundation
import Synchronization
import TestSupport
import Testing
@testable import SiteKit

struct UtilitiesTests {
	@Test
	func `frequencies count each distinct element`() {
		#expect(["ky", "got", "ky"].frequencies == ["ky": 2, "got": 1])
		#expect([String]().frequencies.isEmpty)
	}

	@Test
	func `a comparator selects the first of equal maximum elements`() {
		let values = ["longer", "short", "length"]
		#expect(values.max(using: KeyPathComparator(\.count)) == "longer")
		#expect(values.max(using: KeyPathComparator(\.count, order: .reverse)) == "short")
		#expect(values.prefix(0).max(using: KeyPathComparator(\.count)) == nil)
	}

	@Test(arguments: [(0, "0"), (9999, "9999"), (-9999, "-9999"), (10_000, "10,000"), (-10_000, "-10,000"), (Int.max, "9,223,372,036,854,775,807")])
	func `site numbers group only from five digits`(value: Int, expected: String) {
		#expect(value.formatted(.siteNumber) == expected)
	}

	@Test
	func `site numbers can format the smallest integer`() async {
		await #expect(processExitsWith: .success) {
			#expect(Int.min.formatted(.siteNumber) == "-9,223,372,036,854,775,808")
		}
	}

	@Test(.temporaryDirectory, arguments: [false, true])
	func `recursive listings preserve hidden file and directory filtering`(includesHiddenFiles: Bool) throws {
		let directory = try URL.temporaryDirectory(files: [
			"visible.txt": "Visible",
			"nested/inside.txt": "Inside",
			".hidden.txt": "Hidden",
			".secret/inside-secret.txt": "Hidden directory",
			"nested/.inside-hidden.txt": "Hidden file",
		])
		let allNames: Set<String> = ["visible.txt", "nested", "inside.txt", ".hidden.txt", ".secret", "inside-secret.txt", ".inside-hidden.txt"]
		let expected: Set<String> = includesHiddenFiles ? allNames : ["visible.txt", "nested", "inside.txt"]

		#expect(Set(try directory.checkedContentsRecursively(includesHiddenFiles: includesHiddenFiles).map(\.lastPathComponent)) == expected)
		#expect(Set(directory.contentsRecursively(includesHiddenFiles: includesHiddenFiles).map(\.lastPathComponent)) == expected)

		if includesHiddenFiles {
			#expect(Set(try directory.checkedContentsRecursively().map(\.lastPathComponent)) == allNames)
			#expect(Set(directory.contentsRecursively().map(\.lastPathComponent)) == allNames)
		}
	}

	@Test(.temporaryDirectory)
	func `checked recursive listings report an unreadable child directory`() throws {
		let directory = try URL.temporaryDirectory(files: ["blocked/notes.md": "Notes"])
		let blocked = directory.appending(path: "blocked")
		let manager = FileManager()
		try manager.setAttributes([.posixPermissions: 0], ofItemAtPath: blocked.path(percentEncoded: false))
		defer {
			try? manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: blocked.path(percentEncoded: false))
		}

		let error = try #require(throws: (any Error).self) {
			try directory.filesRecursively()
		}
		#expect((error as? CocoaError)?.code == .fileReadNoPermission)
	}

	@Test(.temporaryDirectory)
	func `checked recursive listings preserve errors for missing and non-directory roots`() throws {
		let directory = try URL.temporaryDirectory(files: ["notes.md": "Notes"])
		let missingError = try #require(throws: (any Error).self) {
			try directory.appending(path: "missing").filesRecursively()
		}
		#expect((missingError as? CocoaError)?.code == .fileReadNoSuchFile)

		let fileError = try #require(throws: (any Error).self) {
			try directory.appending(path: "notes.md").checkedContentsRecursively()
		}
		let underlyingError = (fileError as NSError).userInfo[NSUnderlyingErrorKey] as? POSIXError
		#expect(underlyingError?.code == .ENOTDIR)
	}

	@Test(.temporaryDirectory)
	func `cached file values of different types keep separate entries`() async throws {
		let file = try URL.temporaryDirectory(files: ["value.txt": "42"]).appending(path: "value.txt")
		let numberReads = Mutex(0)
		let textReads = Mutex(0)
		let numberRead = FileRead("value") { url in
			numberReads.withLock { $0 += 1 }
			return Int(try String(contentsOf: url, encoding: .utf8))
		}
		let textRead = FileRead("value") { url in
			textReads.withLock { $0 += 1 }
			return try String(contentsOf: url, encoding: .utf8)
		}

		for _ in 0..<2 {
			let number = try await file.cachedValue(using: numberRead)
			let text = try await file.cachedValue(using: textRead)
			#expect(number == 42)
			#expect(text == "42")
		}

		#expect(numberReads.withLock { $0 } == 1)
		#expect(textReads.withLock { $0 } == 1)
	}

	@Test(.temporaryDirectory)
	func `file read operations with the same result type keep separate identities`() async throws {
		let file = try URL.temporaryDirectory(files: ["value.txt": "42"]).appending(path: "value.txt")
		let first = FileRead("first") { _ in 1 }
		let second = FileRead("second") { _ in 2 }

		#expect(await file.cachedValue(using: first) == 1)
		#expect(await file.cachedValue(using: second) == 2)
		#expect(await file.cachedValue(using: first) == 1)
	}

	@Test(.temporaryDirectory)
	func `file reads through a symbolic link notice edits to its target`() async throws {
		let root = try URL.temporaryDirectory(files: ["target.txt": "Old"])
		let target = root.appending(path: "target.txt")
		let link = root.appending(path: "link.txt")
		try FileManager().createSymbolicLink(at: link, withDestinationURL: target)
		let operation = FileRead("symbolic link text") { file in
			"\(file.lastPathComponent): \(try String(contentsOf: file, encoding: .utf8))"
		}

		#expect(try await link.cachedValue(using: operation) == "link.txt: Old")
		try Data("Longer replacement".utf8).write(to: target)
		#expect(try await link.cachedValue(using: operation) == "link.txt: Longer replacement")
	}

	@Test(.temporaryDirectory)
	func `retargeted symbolic links get new cached values even with equal file stamps`() async throws {
		let root = try URL.temporaryDirectory(files: ["first.txt": "Old", "second.txt": "New"])
		var first = root.appending(path: "first.txt")
		var second = root.appending(path: "second.txt")
		let link = root.appending(path: "link.txt")
		var values = URLResourceValues()
		values.contentModificationDate = Date(timeIntervalSince1970: 1_000_000_000)
		try first.setResourceValues(values)
		try second.setResourceValues(values)
		try #require(FileStamp(first) == FileStamp(second))
		let operation = FileRead("retargeted link text") { file in
			try String(contentsOf: file, encoding: .utf8)
		}

		try FileManager().createSymbolicLink(at: link, withDestinationURL: first)
		#expect(try await link.cachedValue(using: operation) == "Old")
		try link.removeIfExists()
		try FileManager().createSymbolicLink(at: link, withDestinationURL: second)
		#expect(try await link.cachedValue(using: operation) == "New")
	}

	@Test(.temporaryDirectory)
	func `file reads preserve typed errors and do not cache failures`() async throws {
		enum Failure: Error {
			case unreadable
		}

		let file = try URL.temporaryDirectory(files: ["value.txt": "42"]).appending(path: "value.txt")
		let reads = Mutex(0)
		let operation = FileRead<Int, Failure>("retry") { _ throws(Failure) in
			let count = reads.withLock { count in
				count += 1
				return count
			}

			guard count > 1 else {
				throw Failure.unreadable
			}

			return 42
		}

		await #expect(throws: Failure.unreadable) {
			try await file.cachedValue(using: operation)
		}
		#expect(try await file.cachedValue(using: operation) == 42)
		#expect(try await file.cachedValue(using: operation) == 42)
		#expect(reads.withLock { $0 } == 2)
	}

	@Test
	func `the closest string is the misspelling within a third of its characters`() {
		#expect("notes".closest(in: ["note", "platform"]) == "note")
		#expect("titel".closest(in: ["title"]) == "title")
		#expect("platfrom".closest(in: ["platform"]) == "platform")
		// Two changes are too many for a string of four characters.
		#expect("abcd".closest(in: ["abzz"]) == nil)
		#expect("dato".closest(in: ["something-else-entirely"]) == nil)
	}

	@Test
	func `the closest string ignores case`() {
		#expect("Titel".closest(in: ["title"]) == "title")
	}

	/**
	The suggestion must be the same on each run, as the candidates can come from a set, whose order changes.
	*/
	@Test
	func `the closest string is the first alphabetically at the same distance`() {
		#expect("cato".closest(in: ["dato", "bato"]) == "bato")
	}
}
