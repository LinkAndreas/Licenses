//  Copyright © 2026 Andreas Link. All rights reserved.

import XCTest
@testable import Licenses

final class ManifestTests: LicensesTestCase {
    private func summary(_ strategy: ManifestDecodingStrategy, _ content: String) -> [String] {
        collect(strategy.decode(content: content))
            .map { "\($0.name)|\($0.version)|\($0.author ?? "-")|\($0.url?.absoluteString ?? "-")" }
            .sorted()
    }

    // MARK: Addresses

    func testRepositoryAddresses() {
        let github = "github.com|author|name"
        let cases: [(String, String?)] = [
            ("https://github.com/author/name.git", github),
            ("https://github.com/author/name", github),
            ("https://github.com/author/name/", github),
            ("http://GitHub.com/author/name.git", github),
            ("https://user:secret@github.com/author/name.git", github),
            ("https://github.com:443/author/name.git", github),
            ("https://github.com/author/name.git?x=1#y", github),
            ("ssh://git@github.com/author/name.git", github),
            ("ssh://git@github.com:22/author/name.git", github),
            ("git@github.com:author/name.git", github),
            ("git://github.com/author/name.git", github),
            (" https://github.com/author/name.git\n", github),
            ("https://github.com/author/name.swift", "github.com|author|name.swift"),
            ("https://github.com/author/name.git/", github),
            ("https://gitlab.com/group/sub/name.git", "gitlab.com|group/sub|name"),
            ("https://host/name.git", "host|-|name"),
            ("/Users/me/name", nil), ("../name", nil), ("file:///Users/me/name", nil),
            ("", nil), ("https://", nil), ("https://github.com", nil), ("https://github.com/", nil),
            ("://", nil), ("@:/", nil), ("https:///.git", nil), ("https://github.com/.git", nil)
        ]

        for (address, expected) in cases {
            let result = GithubRepositoryUrlDecoder.components(from: address)
                .map { "\($0.host)|\($0.author ?? "-")|\($0.name)" }
            XCTAssertEqual(result, expected, address)
        }
    }

    // MARK: SwiftPM

    func testSwiftPmVersions() {
        let pin = #""state":{"branch":null,"revision":"abc","version":"1.0.0"}"#
        let expected = ["name|1.0.0|author|https://github.com/author/name"]
        let url = "https://github.com/author/name.git"
        let strategy = SwiftPmManifestDecodingStrategy()

        XCTAssertEqual(summary(strategy, """
        {"object":{"pins":[{"package":"Name","repositoryURL":"\(url)",\(pin)}]},"version":1}
        """), expected)

        for version in [2, 3, 4] {
            XCTAssertEqual(summary(strategy, """
            {"originHash":"x","pins":[{"identity":"name","kind":"remoteSourceControl","location":"\(url)",\(pin)}],
            "version":\(version)}
            """), expected)
        }
    }

    func testSwiftPmPinsWithoutVersionOrRepository() {
        XCTAssertEqual(summary(SwiftPmManifestDecodingStrategy(), """
        {"pins":[
        {"identity":"a","location":"https://github.com/x/a","state":{"branch":"main","revision":"1234567890"}},
        {"identity":"b","location":"https://github.com/x/b","state":{"revision":"1234567890"}},
        {"identity":"c","location":"https://github.com/x/c","state":{}},
        {"identity":"mona.d","kind":"registry","state":{"version":"1.0.0"}},
        {"identity":"e","kind":"localSourceControl","location":"/Users/me/e","state":{"version":"2.0.0"}}
        ],"version":2}
        """), [
            "a|main|x|https://github.com/x/a", "b|1234567|x|https://github.com/x/b",
            "c||x|https://github.com/x/c", "e|2.0.0|-|-", "mona.d|1.0.0|-|-"
        ])
    }

    func testOneBrokenPinDoesNotHideTheOthers() {
        XCTAssertEqual(summary(SwiftPmManifestDecodingStrategy(), """
        {"pins":[{"identity":"broken"},{"identity":"a","location":"https://github.com/x/a","state":{"version":"1"}}],
        "version":3}
        """), ["a|1|x|https://github.com/x/a"])
    }

    func testInvalidContentIsIgnored() {
        for content in ["", "{", "[]", "null", "{}", #"{"version":3}"#, #"{"pins":{}}"#, "\0\0", "PODS:\n"] {
            XCTAssertEqual(summary(SwiftPmManifestDecodingStrategy(), content), [], content)
            XCTAssertEqual(summary(CarthageManifestDecodingStrategy(), content), [], content)
            XCTAssertEqual(summary(CocoaPodsManifestDecodingStrategy(), content), [], content)
        }
    }

    // MARK: CocoaPods

    private let podfile: String = """
    PODS:
      - Beta (2.0.0-beta.1)
      - Build (1.0.0+7)
      - Plain (1.2.3)
      - "GoogleUtilities/NSData+zlib (8.0.0)":
        - GoogleUtilities/Logger
      - GoogleUtilities/Logger (8.0.0)
      - SnapKit/Core (5.0.1):
        - Plain (= 9.9.9)

    DEPENDENCIES:
      - Plain (~> 1.0)
      - Other (>= 3.0)
      - Local (from `../Local`)

    SPEC REPOS:
      trunk:
        - Plain

    SPEC CHECKSUMS:
      Plain: 7682d43245de14874acd142ec137b144aa1dd335

    PODFILE CHECKSUM: 68c7abf770896bd0a5491215e2618054338bed0e

    COCOAPODS: 1.16.2
    """

    func testCocoaPods() {
        let expected = [
            "Beta|2.0.0-beta.1|-|-", "Build|1.0.0+7|-|-", "GoogleUtilities|8.0.0|-|-",
            "Plain|1.2.3|-|-", "SnapKit|5.0.1|-|-"
        ]
        XCTAssertEqual(summary(CocoaPodsManifestDecodingStrategy(), podfile), expected)
        XCTAssertEqual(
            summary(CocoaPodsManifestDecodingStrategy(), podfile.replacingOccurrences(of: "\n", with: "\r\n")),
            expected
        )
    }

    // MARK: Carthage

    func testCarthage() {
        let content = """
        # 🎉👨‍👩‍👧 github "commented/out" "1.0.0"
        github "Alamofire/Alamofire" "5.0.0"
        github "a/branch" "release/1.0"
        github "a/commit" "0123456789abcdef0123456789abcdef01234567"
        github "https://ghe.example.com/team/tool" "1.0"
        git "https://gitlab.com/acme/tool.git" "v1.0"
        git "git@github.com:a/ssh.git" "1.0"
        git "file:///dir/local" "1.0"
        binary "https://example.com/sdk/MySDK.json" "2.3.0"
        """
        let expected = [
            "Alamofire|5.0.0|Alamofire|https://github.com/Alamofire/Alamofire",
            "MySDK|2.3.0|-|-",
            "branch|release/1.0|a|https://github.com/a/branch",
            "commit|0123456|a|https://github.com/a/commit",
            "local|1.0|-|-",
            "ssh|1.0|a|https://github.com/a/ssh",
            "tool|1.0|team|https://ghe.example.com/team/tool",
            "tool|v1.0|acme|https://gitlab.com/acme/tool"
        ]
        XCTAssertEqual(summary(CarthageManifestDecodingStrategy(), content), expected)
        XCTAssertEqual(
            summary(CarthageManifestDecodingStrategy(), content.replacingOccurrences(of: "\n", with: "\r\n")),
            expected
        )
    }

    // MARK: Robustness

    /// Damages valid manifests at random. Any result is fine, as long as nothing crashes.
    func testDamagedManifestsDoNotCrash() throws {
        var random = SeededGenerator(seed: 42)
        let samples = try ["Package.resolved", "Cartfile.resolved", "Podfile.lock"].map { name in
            try String(contentsOf: XCTUnwrap(Bundle.main.url(forResource: name, withExtension: nil)))
        } + [podfile]
        let junk: [String] = ["\"", "/", ":", "@", "://", "\0", "🎉", "\u{301}", "{", "}", "(", ")", "\r", "%", " ", ".git"]

        for _ in 0 ..< 20_000 {
            var characters = Array(samples.randomElement(using: &random)!)
            for _ in 0 ..< Int.random(in: 1 ... 8, using: &random) where !characters.isEmpty {
                let index = characters.indices.randomElement(using: &random)!
                if Bool.random(using: &random) {
                    characters.removeSubrange(index ..< min(index + 5, characters.count))
                } else {
                    characters.insert(contentsOf: junk.randomElement(using: &random)!, at: index)
                }
            }
            let content = String(characters)
            _ = SwiftPmManifestDecodingStrategy().decode(content: content).sink { _ in }
            _ = CocoaPodsManifestDecodingStrategy().decode(content: content).sink { _ in }
            _ = collect(CarthageManifestDecodingStrategy().decode(content: content))
            _ = GithubRepositoryUrlDecoder.components(from: String(content.prefix(60)))?.url
        }
    }
}

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
