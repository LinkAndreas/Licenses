//  Copyright © 2026 Andreas Link. All rights reserved.

import Combine
import XCTest
@testable import Licenses

final class SettingsStub: SettingsSynchronousDataSource {
    var token: String = ""
    var isAutomaticFetchEnabled: Bool = true
    var isOnboardingCompleted: Bool = true
}

/// Answers all requests of the app, so that no test depends on the network.
final class NetworkStub: URLProtocol {
    struct Response {
        var status: Int = 200
        var headers: [String: String] = [:]
        var body: String = ""
        var error: URLError?
        var delay: TimeInterval = 0
    }

    private static let lock: NSLock = .init()
    private static var handler: (URL) -> Response = { _ in .init(status: 404) }
    private static var urls: [String] = []

    static var requestedUrls: [String] { lock.lock(); defer { lock.unlock() }; return urls }

    static func start(_ newHandler: @escaping (URL) -> Response) {
        lock.lock()
        handler = newHandler
        urls = []
        lock.unlock()
        URLProtocol.registerClass(NetworkStub.self)
    }

    static func stop() { URLProtocol.unregisterClass(NetworkStub.self) }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url else { return }

        Self.lock.lock()
        Self.urls.append(url.absoluteString)
        let handler = Self.handler
        Self.lock.unlock()

        let response = handler(url)
        if response.delay > 0 { Thread.sleep(forTimeInterval: response.delay) }

        if let error = response.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }

        let httpResponse = HTTPURLResponse(
            url: url, statusCode: response.status, httpVersion: "HTTP/2", headerFields: response.headers
        )!
        client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(response.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

extension NetworkStub.Response {
    static func license(_ name: String, text: String = "Some text") -> Self {
        let json: [String: Any] = [
            "download_url": "https://example.com/LICENSE",
            "content": Data(text.utf8).base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed]),
            "license": ["name": name]
        ]
        return .init(body: String(decoding: try! JSONSerialization.data(withJSONObject: json), as: UTF8.self))
    }

    static let rateLimited: Self = .init(
        status: 403,
        headers: ["x-ratelimit-limit": "60", "x-ratelimit-remaining": "0", "x-ratelimit-reset": "1800000000"]
    )
}

class LicensesTestCase: XCTestCase {
    private(set) var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NetworkStub.start { _ in .license("MIT License") }
    }

    override func tearDownWithError() throws {
        NetworkStub.stop()
        try FileManager.default.removeItem(at: folder)
    }

    @discardableResult
    func write(_ content: String, to path: String) throws -> URL {
        let url = folder.appendingPathComponent(path)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try Data(content.utf8).write(to: url)
        return url
    }

    func collect(_ publisher: AnyPublisher<GithubRepository, Never>) -> [GithubRepository] {
        let finished: DispatchSemaphore = .init(value: 0)
        var result: [GithubRepository] = []
        let cancellable = publisher.sink(
            receiveCompletion: { _ in finished.signal() },
            receiveValue: { result.append($0) }
        )
        XCTAssertEqual(finished.wait(timeout: .now() + 20), .success)
        cancellable.cancel()
        return result
    }

    func waitUntil(_ what: String, timeout: TimeInterval = 15, _ condition: () -> Bool) {
        let end = Date() + timeout
        while !condition(), Date() < end { RunLoop.main.run(until: Date() + 0.01) }
        XCTAssertTrue(condition(), "Timed out: \(what)")
    }
}
