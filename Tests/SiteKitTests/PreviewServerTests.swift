import Foundation
import Network
import Subprocess
import TestSupport
import Testing
import SiteKit

struct PreviewServerTests {
	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `serves typed media types with text charset parameters at the HTTP boundary`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Page", "style.CSS": "body {}", "module.mjs": "export {};", "image.jxl": "image", "feed.rss": "feed", "font.woff2": "font", "file.unknownextension": "bytes"])
		try await running(PreviewServer(directory: directory, port: 0)) { port in
			for (path, expected) in [
				("/", "text/html; charset=utf-8"),
				("/style.CSS", "text/css; charset=utf-8"),
				("/module.mjs", "application/javascript; charset=utf-8"),
				("/image.jxl", "image/jxl"),
				("/feed.rss", "application/rss+xml"),
				("/font.woff2", "font/woff2"),
				("/file.unknownextension", "application/octet-stream"),
			] {
				let url = try #require(URL(string: "http://127.0.0.1:\(port)\(path)"))
				let (_, response) = try await URLSession.shared.httpData(for: URLRequest(url: url))
				#expect(response.value(forHTTPHeaderField: "Content-Type") == expected, "\(path)")
			}
		}
	}

	private struct State: Decodable {
		let version: String
		let revision: String
		let error: String?
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `a conditional range gets the complete file when the preview has no validator`() async throws {
		let directory = try URL.temporaryDirectory(files: ["demo.mp4": "0123456789"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			let url = try #require(URL(string: "http://127.0.0.1:\(port)/demo.mp4"))
			var request = URLRequest(url: url)
			request.setValue("bytes=4-7", forHTTPHeaderField: "Range")
			let (partial, partialResponse) = try await URLSession.shared.httpData(for: request)
			#expect(partialResponse.statusCode == 206)
			#expect(String(decoding: partial, as: UTF8.self) == "4567")

			for validator in [#""previous-file""#, "Sun, 06 Nov 1994 08:49:37 GMT"] {
				request.setValue(validator, forHTTPHeaderField: "If-Range")
				let (complete, response) = try await URLSession.shared.httpData(for: request)
				#expect(response.statusCode == 200)
				#expect(response.value(forHTTPHeaderField: "Content-Range") == nil)
				#expect(String(decoding: complete, as: UTF8.self) == "0123456789")
			}
		}
	}

	/**
	Runs the server on a port that the system picks while the body runs, and stops it afterwards.
	*/
	private func running(_ server: PreviewServer, body: (_ port: UInt16) async throws -> Void) async throws {
		let (ports, portContinuation) = AsyncStream.makeStream(of: UInt16.self)

		// The stream ends when the server stops, so a server that cannot start fails the test instead of hanging it.
		let task = Task {
			defer {
				portContinuation.finish()
			}

			try await server.run { port in
				portContinuation.yield(port)
			}
		}

		var iterator = ports.makeAsyncIterator()

		guard let port = await iterator.next() else {
			try await task.value
			Issue.record("The server stopped before it was ready.")
			return
		}

		#expect(port != 0)

		do {
			try await body(port)
		} catch {
			task.cancel()
			throw error
		}

		task.cancel()
		try await task.value
	}

	private func get(_ path: String, port: UInt16) async throws -> (status: Int, body: String) {
		let url = try #require(URL(string: "http://127.0.0.1:\(port)\(path)"))
		let (data, response) = try await URLSession.shared.httpData(for: URLRequest(url: url))
		return (response.statusCode, String(decoding: data, as: UTF8.self))
	}

	private func state(since revision: String, port: UInt16) async throws -> State {
		let response = try await get("/_preview-server/state?since=\(revision)", port: port)
		return try JSONDecoder().decode(State.self, from: Data(response.body.utf8))
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `serves pages like GitHub Pages and stops when cancelled`() async throws {
		// The secret is next to the served directory, so a path that leaves the directory would find it.
		let root = try URL.temporaryDirectory(files: ["site/about.html": "About", "site/blog/index.html": "Blog", "site/404.html": "Missing", "secret": "Secret"])

		try await running(PreviewServer(directory: root.appending(path: "site"), port: 0)) { port in
			for (path, status, body) in [("/about", 200, "About"), ("/blog", 200, "Blog"), ("/nope", 404, "Missing"), ("/%2e%2e/secret", 404, "Missing")] {
				let response = try await get(path, port: port)
				#expect(response.status == status, "\(path)")
				#expect(response.body == body, "\(path)")
			}
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `HEAD returns the same file headers as GET without sending a body`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Hello", "404.html": "Missing"])

		try await running(PreviewServer(directory: directory, port: 0, reloadsPages: true)) { port in
			for (path, status) in [("/", 200), ("/absent", 404)] {
				let url = try #require(URL(string: "http://127.0.0.1:\(port)\(path)"))
				let (getBody, getResponse) = try await URLSession.shared.httpData(for: URLRequest(url: url))
				var request = URLRequest(url: url)
				request.httpMethod = "HEAD"
				request.setValue("bytes=0-1", forHTTPHeaderField: "Range")
				let (body, response) = try await URLSession.shared.httpData(for: request)
				#expect(body.isEmpty)
				#expect(response.statusCode == status)
				#expect(response.value(forHTTPHeaderField: "Content-Length") == String(getBody.count))
				#expect(response.value(forHTTPHeaderField: "Content-Type") == getResponse.value(forHTTPHeaderField: "Content-Type"))
				#expect(response.value(forHTTPHeaderField: "Content-Range") == nil)
			}
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `a disallowed method advertises the preview server methods`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Hello"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			var request = URLRequest(url: try #require(URL(string: "http://127.0.0.1:\(port)/")))
			request.httpMethod = "POST"
			let (_, response) = try await URLSession.shared.httpData(for: request)
			#expect(response.statusCode == 405)
			#expect(response.value(forHTTPHeaderField: "Allow") == "GET, HEAD")
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `an occupied preview port is rejected without stopping its server`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Preview"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			await #expect(throws: (any Error).self) {
				try await PreviewServer(directory: directory, port: port).run()
			}

			// The check before the first build of `website serve` says it in plain words.
			await #expect(throws: PreviewServer.PortInUseError.self) {
				try await PreviewServer(directory: directory, port: port).checkPort()
			}

			let response = try await get("/", port: port)
			#expect(response.body == "Preview")
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `serves a file whose name starts with a combining mark`() async throws {
		let directory = try URL.temporaryDirectory(files: ["\u{301}example.txt": "Visible asset"])
		try await running(PreviewServer(directory: directory, port: 0)) { port in
			let result = try await get("/%CC%81example.txt", port: port)
			#expect(result.status == 200)
			#expect(result.body == "Visible asset")
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `a cancelled preview port check throws cancellation`() async throws {
		let server = PreviewServer(directory: try URL.temporaryDirectory(), port: 0)
		let task = Task {
			withUnsafeCurrentTask { $0?.cancel() }
			try await server.checkPort()
		}

		await #expect(throws: CancellationError.self) {
			try await task.value
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `cancelling the preview listener releases its port`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Preview"])
		var releasedPort: UInt16 = 0

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			releasedPort = port
		}

		try await running(PreviewServer(directory: directory, port: releasedPort)) { port in
			#expect(port == releasedPort)
			let response = try await get("/", port: port)
			#expect(response.body == "Preview")
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `answers a request for a range of bytes, like Safari for a video`() async throws {
		let directory = try URL.temporaryDirectory(files: ["video.mp4": "0123456789"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			// An invalid range, or several ranges, get the whole file.
			for (range, status, body, contentRange) in [
				(nil, 200, "0123456789", nil),
				("bytes=2-4", 206, "234", "bytes 2-4/10"),
				("bytes=7-", 206, "789", "bytes 7-9/10"),
				("bytes=-3", 206, "789", "bytes 7-9/10"),
				("bytes=-30", 206, "0123456789", "bytes 0-9/10"),
				("bytes=8-100", 206, "89", "bytes 8-9/10"),
				("bytes=0-0", 206, "0", "bytes 0-0/10"),
				("bytes=9-9", 206, "9", "bytes 9-9/10"),
				("bytes=10-", 416, "", "bytes */10"),
				("bytes=-0", 416, "", "bytes */10"),
				("bytes=4-2", 200, "0123456789", nil),
				("bytes=0-1,4-5", 200, "0123456789", nil)
			] as [(String?, Int, String, String?)] {
				var request = URLRequest(url: try #require(URL(string: "http://127.0.0.1:\(port)/video.mp4")))
				request.setValue(range, forHTTPHeaderField: "Range")
				let (data, httpResponse) = try await URLSession.shared.httpData(for: request)
				let label = range ?? "no range"
				#expect(httpResponse.statusCode == status, "\(label)")
				#expect(String(decoding: data, as: UTF8.self) == body, "\(label)")
				#expect(httpResponse.value(forHTTPHeaderField: "Content-Length") == String(data.count), "\(label)")
				#expect(httpResponse.value(forHTTPHeaderField: "Content-Range") == contentRange, "\(label)")
				#expect(httpResponse.value(forHTTPHeaderField: "Accept-Ranges") == (status == 416 ? nil : "bytes"), "\(label)")
			}
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `a HEAD response ends at its header delimiter on the wire`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Preview"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			try await withNetworkConnection(to: .hostPort(host: .ipv4(.loopback), port: NWEndpoint.Port(integerLiteral: port))) {
				TCP()
			} _: { connection in
				try await connection.send(Data("HEAD / HTTP/1.1\r\nHost: localhost\r\n\r\n".utf8))

				var response = Data()
				while true {
					let message = try await connection.receive(atMost: 1024)
					response.append(message.content)
					if message.metadata.endOfStream {
						break
					}
				}

				let header = try #require(response.range(of: Data("\r\n\r\n".utf8)))
				#expect(header.upperBound == response.endIndex)
				#expect(String(decoding: response, as: UTF8.self).contains("\r\nContent-Length: 7\r\n"))
			}
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `waits for the end of the preview request headers`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "Preview"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			try await withNetworkConnection(to: .hostPort(host: .ipv4(.loopback), port: NWEndpoint.Port(integerLiteral: port))) {
				TCP()
			} _: { connection in
				try await connection.send(Data("GET / HTTP/1.1\r\nHost: localhost\r\n".utf8), endOfStream: true)
				let response = try await connection.receive(atMost: 1)
				#expect(response.content.isEmpty)
				#expect(response.metadata.endOfStream)
			}
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `reads a range header at the end of the request size limit`() async throws {
		let directory = try URL.temporaryDirectory(files: ["video.mp4": "0123456789"])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			try await withNetworkConnection(to: .hostPort(host: .ipv4(.loopback), port: NWEndpoint.Port(integerLiteral: port))) {
				TCP()
			} _: { connection in
				let start = "GET /video.mp4 HTTP/1.1\r\nHost: localhost\r\nX-Padding: "
				let end = "\r\nRange: bytes=2-4\r\n\r\n"
				let padding = String(repeating: "a", count: 65_536 - start.utf8.count - end.utf8.count)
				try await connection.send(Data((start + padding).utf8))
				// Give the server time to read the first fragment before sending the range and header terminator.
				try await Task.sleep(for: .milliseconds(50))
				try await connection.send(Data(end.utf8))

				let statusLine = "HTTP/1.1 206 Partial Content\r\n"
				let response = try await connection.receive(exactly: statusLine.utf8.count)
				#expect(String(decoding: response.content, as: UTF8.self) == statusLine)
			}
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `reads binary byte ranges from a large sparse preview file`() async throws {
		let directory = try URL.temporaryDirectory(files: ["sample.mp4": "start"])
		let offset = 16 * 1024 * 1024
		let tail = Data([0xFF, 0x01, 0x00])
		let handle = try FileHandle(forWritingTo: directory.appending(path: "sample.mp4"))
		do {
			defer {
				try? handle.close()
			}
			try handle.seek(toOffset: UInt64(offset))
			try handle.write(contentsOf: tail)
		}

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			var request = URLRequest(url: try #require(URL(string: "http://127.0.0.1:\(port)/sample.mp4")))
			request.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range")
			let (data, response) = try await URLSession.shared.httpData(for: request)
			#expect(response.statusCode == 206)
			#expect(data == tail)
			#expect(response.value(forHTTPHeaderField: "Content-Range") == "bytes \(offset)-\(offset + 2)/\(offset + 3)")
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `a byte range of an empty file is unsatisfied`() async throws {
		let directory = try URL.temporaryDirectory(files: ["empty.mp4": ""])

		try await running(PreviewServer(directory: directory, port: 0)) { port in
			var request = URLRequest(url: try #require(URL(string: "http://127.0.0.1:\(port)/empty.mp4")))
			request.setValue("bytes=0-", forHTTPHeaderField: "Range")
			let (data, httpResponse) = try await URLSession.shared.httpData(for: request)
			#expect(httpResponse.statusCode == 416)
			#expect(data.isEmpty)
			#expect(httpResponse.value(forHTTPHeaderField: "Content-Range") == "bytes */0")
			#expect(httpResponse.value(forHTTPHeaderField: "Content-Length") == "0")
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `reloads pages and shows errors`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "<p>Page</p>"])
		let server = PreviewServer(directory: directory, port: 0, reloadsPages: true)

		try await running(server) { port in
			let page = try await get("/", port: port).body
			#expect(page.hasPrefix("<p>Page</p><script>"))

			// The page starts with the current version, so a reload right after it loads is not missed.
			let initial = try await state(since: "", port: port)
			#expect(page.contains("const version=\"\(initial.version)\""))
			#expect(initial.error == nil)

			// A request for the next change waits for it.
			let change = Task {
				try await state(since: initial.revision, port: port)
			}

			try await Task.sleep(for: .milliseconds(200))
			server.show(error: "Broken")
			let errorState = try await change.value
			#expect(errorState.error == "Broken")
			#expect(errorState.version == initial.version)

			server.reload()
			let reloaded = try await state(since: errorState.revision, port: port)
			#expect(reloaded.version != initial.version)
		}
	}

	@Test(.timeLimit(.minutes(1)), .temporaryDirectory)
	func `an unchanged preview revision keeps the existing error panel`() async throws {
		let directory = try URL.temporaryDirectory(files: ["index.html": "<p>Page</p>"])
		let server = PreviewServer(directory: directory, port: 0, reloadsPages: true)

		try await running(server) { port in
			let page = try await get("/", port: port).body
			let script = try #require(page.firstMatch(of: /<script>(.*)<\/script>/)).1
			let version = try await state(since: "", port: port).version
			let harness = #"""
			import assert from 'node:assert/strict';
			import {setImmediate} from 'node:timers/promises';

			const version = "\#(version)";
			const responses = [
				{version, revision: 'broken', error: 'Broken'},
				{version, revision: 'broken', error: 'Broken'},
				{version, revision: 'fixed'},
				{version: 'new-version', revision: 'rebuilt'},
			];
			const changes = [];
			const requests = [];
			const document = {
				createElement: () => ({style: {}, append(text) { this.text = text; }, remove() { changes.push('remove'); }}),
				documentElement: {append(panel) { changes.push(panel.text); }},
			};
			const location = {reload() { changes.push('reload'); }};
			const fetch = async path => {
				requests.push(new URL(path, 'http://localhost').searchParams.get('since'));
				const response = responses.shift();
				return response ? {json: async () => response} : new Promise(() => {});
			};

			\#(script)

			await setImmediate();
			assert.deepEqual(changes, ['Broken', 'remove', 'reload']);
			assert.deepEqual(requests, ['', 'broken', 'broken', 'fixed']);
			"""#

			do {
				let result = try await Subprocess.run(
					.name("node"),
					arguments: Arguments(["--input-type=module"]),
					input: .string(harness),
					output: .discarded,
					error: .string(limit: 100_000)
				)
				#expect(result.terminationStatus.isSuccess, "\(result.standardError)")
			} catch let error as SubprocessError where error.code == .executableNotFound && ProcessInfo.processInfo.environment["CI"] == nil {
				return
			}
		}
	}
}
