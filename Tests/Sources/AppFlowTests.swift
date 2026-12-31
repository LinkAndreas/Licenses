//  Copyright © 2026 Andreas Link. All rights reserved.

import Combine
import XCTest
@testable import Licenses

/// Runs the whole app logic without its views: searching manifests, fetching licenses and exporting them.
final class AppFlowTests: LicensesTestCase {
    private typealias AppBloc = Bloc<AppState, AppAction, AppEnvironment>

    private let settings: SettingsStub = .init()
    private var bloc: AppBloc!
    private var states: [(isProcessing: Bool, progress: Float?)] = []
    private var observation: AnyCancellable?

    override func setUpWithError() throws {
        try super.setUpWithError()
        bloc = .init(
            initialState: .init(settingsDataSource: settings),
            reducer: AppReducer().eraseToAnyBlocReducer(),
            environment: DefaultEnvironment(settingsDataSource: settings)
        )
        bloc.send(.registerErrorMessageSubscription)
        observation = bloc.$state.sink { [unowned self] in states.append(($0.isProcessing, $0.progress)) }
    }

    private func search(_ urls: [URL], timeout: TimeInterval = 15) {
        bloc.send(.searchManifests(filePaths: urls))
        waitUntil("search finishes", timeout: timeout) { isIdle }
    }

    /// The search starts asynchronously and is followed by the search for licenses.
    private var isIdle: Bool {
        guard states.contains(where: \.isProcessing), !bloc.state.isProcessing, bloc.state.progress == nil else {
            return false
        }
        RunLoop.main.run(until: Date() + 0.1)
        return !bloc.state.isProcessing
    }

    private func pins(_ locations: [String]) -> String {
        let pins = locations.enumerated().map { index, location in
            #"{"identity":"p\#(index)","location":"\#(location)","state":{"version":"1.0.\#(index)"}}"#
        }
        return #"{"pins":[\#(pins.joined(separator: ","))],"version":3}"#
    }

    private var licenses: [String: String] {
        .init(bloc.state.repositories.map { ($0.name, $0.license?.license?.name ?? "-") }) { first, _ in first }
    }

    // MARK: Fetching

    func testFetchesLicensesOfAllPackageManagers() throws {
        NetworkStub.start { url in
            switch url.absoluteString {
            case let address where address.contains("trunk.cocoapods.org"):
                return .init(body: #"{"data_url":"https://specs.example.com/spec.json"}"#)
            case "https://specs.example.com/spec.json":
                return .init(body: #"{"source":{"git":"https://github.com/pods/mono.git","commit":"abc"}}"#)
            case "https://api.github.com/repos/pods/mono/license?ref=abc":
                return .license("Apache License 2.0")
            default:
                return .license("MIT License")
            }
        }
        try write(pins(["https://github.com/a/swift"]), to: "Package.resolved")
        try write(#"github "a/carthage" "1.0""#, to: "Cartfile.resolved")
        try write("PODS:\n  - PodA (1.0.0)\n  - PodB (1.0.0)\n", to: "Podfile.lock")
        search([folder])

        XCTAssertEqual(licenses, [
            "swift": "MIT License", "carthage": "MIT License",
            "PodA": "Apache License 2.0", "PodB": "Apache License 2.0"
        ])
        XCTAssertNil(bloc.state.errorMessage)
        XCTAssertEqual(bloc.state.selection, bloc.state.repositories.first?.id)
        XCTAssertTrue(bloc.state.repositories.allSatisfy { !$0.isProcessing })
    }

    func testOnlyLooksUpGithubRepositories() throws {
        try write(pins(["https://gitlab.com/a/b", "https://github.com.evil.com/a/c", "/local/d"]), to: "Package.resolved")
        search([folder])

        XCTAssertEqual(licenses, ["b": "-", "c": "-", "p2": "-"])
        XCTAssertEqual(NetworkStub.requestedUrls, [])
    }

    /// Every package manager must ask for exactly the version that its manifest resolved.
    func testFetchesLicensesOfResolvedVersions() throws {
        let commit = String(repeating: "a1", count: 20)
        NetworkStub.start { url in
            switch url.host {
            case "trunk.cocoapods.org":
                return .init(body: #"{"data_url":"https://specs.example.com/\#(url.pathComponents[4])"}"#)
            case "specs.example.com":
                let reference = ["Tag": #""tag":"v3.0""#, "Commit": #""commit":"c0ffee","tag":"3.0""#, "Odd": #""tag":3"#]
                let name = url.lastPathComponent
                return .init(body: #"{"source":{"git":"https://github.com/pod/\#(name)",\#(reference[name]!)}}"#)
            default:
                return .license(url.query ?? "default branch")
            }
        }
        try write(#"""
        {"version":2,"pins":[
          {"identity":"tag","location":"https://github.com/a/tag","state":{"version":"1.0.0","revision":"\#(commit)"}},
          {"identity":"branch","location":"https://github.com/a/branch","state":{"branch":"main","revision":"beef"}},
          {"identity":"old","location":"https://github.com/a/old","state":{"version":"1.0.0"}},
          {"identity":"none","location":"https://github.com/a/none","state":{}}
        ]}
        """#, to: "Package.resolved")
        try write("""
        github "a/release" "v2.0"
        github "a/commit" "\(commit)"
        github "a/special" "feature/a+b&c"
        """, to: "Cartfile.resolved")
        try write("PODS:\n  - Tag (3.0)\n  - Commit (3.0)\n  - Odd (3.0)\n", to: "Podfile.lock")
        search([folder])

        XCTAssertEqual(licenses, [
            "tag": "ref=\(commit)", "branch": "ref=beef", "old": "ref=1.0.0", "none": "default branch",
            "release": "ref=v2.0", "commit": "ref=\(commit)", "special": "ref=feature/a%2Bb%26c",
            "Tag": "ref=v3.0", "Commit": "ref=c0ffee", "Odd": "default branch"
        ])
        XCTAssertEqual(bloc.state.repositories.first { $0.name == "commit" }?.version, "a1a1a1a")
    }

    func testFallsBackToDefaultBranchOnlyIfVersionIsMissing() throws {
        try write(pins(["https://github.com/a/b"]), to: "Package.resolved")
        let address = "https://api.github.com/repos/a/b/license"

        NetworkStub.start { $0.query == nil ? .license("MIT License") : .init(status: 404) }
        search([folder])
        XCTAssertEqual(licenses, ["b": "MIT License"])
        XCTAssertEqual(NetworkStub.requestedUrls, [address + "?ref=1.0.0", address])

        for response: NetworkStub.Response in [.rateLimited, .init(status: 401), .init(status: 500), .init(status: 404)] {
            NetworkStub.start { _ in response }
            states = []
            search([folder])
            XCTAssertEqual(licenses, ["b": "-"])
            XCTAssertEqual(NetworkStub.requestedUrls.count, response.status == 404 ? 2 : 1, "\(response.status)")
        }
    }

    func testMarksLicensesOfDefaultBranch() throws {
        NetworkStub.start { url in
            url.path.contains("/old/") && url.query != nil ? .init(status: 404) : .license("MIT License")
        }
        try write(pins(["https://github.com/a/new", "https://github.com/a/old", "https://gitlab.com/a/other"]), to: "Package.resolved")
        search([folder])

        let file = folder.appendingPathComponent("licenses.csv")
        bloc.send(.exportLicenses(destination: file))
        let rows = parseCSV(try String(contentsOf: file, encoding: .utf8))
        XCTAssertEqual(rows.map { $0[7] }, [
            L10n.Csv.Header.LicenseSource.title, L10n.Csv.LicenseSource.resolvedVersion,
            L10n.Csv.LicenseSource.defaultBranch, ""
        ])

        for repository in bloc.state.repositories {
            bloc.send(.selectedRepository(id: repository.id))
            let items = try XCTUnwrap(DetailListViewStateMapper.map(state: bloc.state)).items
            let notes = items.filter { $0.title == L10n.Detail.ListEntry.LicenseNote.title }
            XCTAssertEqual(notes.count, repository.name == "old" ? 1 : 0, repository.name)
        }
    }

    func testExampleManifests() {
        bloc.send(.useExampleManifests)
        waitUntil("examples load") { isIdle }
        XCTAssertEqual(bloc.state.repositories.count, 7)
    }

    func testManualFetch() throws {
        settings.isAutomaticFetchEnabled = false
        try write(pins(["https://github.com/a/b"]), to: "Package.resolved")
        search([folder])
        XCTAssertEqual(NetworkStub.requestedUrls, [])

        bloc.send(.fetchLicenses)
        waitUntil("license arrives") { licenses == ["b": "MIT License"] }
        waitUntil("finishes") { isIdle }

        bloc.send(.fetchLicenses)
        waitUntil("second run finishes") { isIdle }
        XCTAssertEqual(NetworkStub.requestedUrls.count, 1, "Known licenses must not be requested again")
    }

    // MARK: Failures

    private func searchWithFailure(_ response: NetworkStub.Response) throws {
        NetworkStub.start { _ in response }
        try write(pins(["https://github.com/a/b", "https://github.com/a/c"]), to: "Package.resolved")
        search([folder])
        XCTAssertEqual(licenses, ["b": "-", "c": "-"])
        XCTAssertTrue(bloc.state.repositories.allSatisfy { !$0.isProcessing })
    }

    func testRateLimit() throws {
        try searchWithFailure(.rateLimited)
        XCTAssertEqual(bloc.state.errorMessage, L10n.Error.githubRateLimitExceeded)

        NetworkStub.start { _ in .license("MIT License") }
        bloc.send(.fetchLicenses)
        waitUntil("retry succeeds") { licenses == ["b": "MIT License", "c": "MIT License"] }
        XCTAssertNil(bloc.state.errorMessage)
    }

    func testTooManyRequests() throws {
        try searchWithFailure(.init(status: 429))
        XCTAssertEqual(bloc.state.errorMessage, L10n.Error.githubRateLimitExceeded)
    }

    func testInvalidToken() throws {
        try searchWithFailure(.init(status: 401))
        XCTAssertEqual(bloc.state.errorMessage, L10n.Error.unauthorized)
    }

    func testOffline() throws {
        try searchWithFailure(.init(error: URLError(.notConnectedToInternet)))
        XCTAssertEqual(bloc.state.errorMessage, L10n.Error.notConnectedToInternet)
    }

    func testOfflineWithPods() throws {
        NetworkStub.start { _ in .init(error: URLError(.notConnectedToInternet)) }
        try write("PODS:\n  - PodA (1.0.0)\n", to: "Podfile.lock")
        search([folder])
        XCTAssertEqual(bloc.state.errorMessage, L10n.Error.notConnectedToInternet)
    }

    func testUnusableResponses() throws {
        for response: NetworkStub.Response in [
            .init(status: 404), .init(status: 500), .init(body: "<html>"), .init(body: ""),
            .init(error: URLError(.timedOut))
        ] {
            states = []
            try searchWithFailure(response)
        }
    }

    func testUnusablePodSpecs() throws {
        for spec in [#"{"source":{"http":"https://x/y.zip"}}"#, #"{"source":{}}"#, "{}", "", #"{"source":{"git":""}}"#] {
            NetworkStub.start { $0.host == "trunk.cocoapods.org" ? .init(body: #"{"data_url":"https://x.y/z"}"#) : .init(body: spec) }
            try write("PODS:\n  - PodA (1.0.0)\n", to: "Podfile.lock")
            states = []
            search([folder])
            XCTAssertEqual(licenses, ["PodA": "-"], spec)
            XCTAssertTrue(bloc.state.repositories.allSatisfy { !$0.isProcessing }, spec)
        }
    }

    // MARK: Searching

    func testFolderWithoutManifestsAndMissingFiles() throws {
        search([folder, folder.appendingPathComponent("missing"), folder.appendingPathComponent("Package.resolved")])
        XCTAssertTrue(bloc.state.repositories.isEmpty)
    }

    func testUnreadableManifest() throws {
        let url = folder.appendingPathComponent("Podfile.lock")
        try Data([0xFF, 0xFE, 0x00, 0xD8, 0x80]).write(to: url)
        search([url])
        XCTAssertTrue(bloc.state.repositories.isEmpty)
    }

    func testSkipsCheckoutsOfDependencies() throws {
        let path = "App.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
        try write(pins(["https://github.com/a/own"]), to: path)
        try write(pins(["https://github.com/a/own"]), to: "Package.resolved")
        for name in [".build/checkouts/X", "Pods/X", "Carthage/Checkouts/X", "SourcePackages/checkouts/X"] {
            try write(pins(["https://github.com/a/foreign"]), to: "\(name)/Package.resolved")
        }
        search([folder])
        XCTAssertEqual(bloc.state.repositories.map(\.name), ["own"])
    }

    func testNewSearchDuringRunningSearchIsIgnored() throws {
        NetworkStub.start { _ in
            var response = NetworkStub.Response.license("MIT License")
            response.delay = 0.1
            return response
        }
        try write(pins((0 ..< 9).map { "https://github.com/a/first\($0)" }), to: "one/Package.resolved")
        try write(pins(["https://github.com/a/second"]), to: "two/Package.resolved")

        bloc.send(.searchManifests(filePaths: [folder.appendingPathComponent("one")]))
        waitUntil("fetching starts") { bloc.state.progress != nil }
        bloc.send(.searchManifests(filePaths: [folder.appendingPathComponent("two")]))
        waitUntil("finishes") { isIdle }

        XCTAssertEqual(bloc.state.repositories.count, 9)
        XCTAssertTrue(licenses.values.allSatisfy { $0 == "MIT License" })
        let progress = states.compactMap(\.progress)
        XCTAssertTrue(progress.allSatisfy { (0 ... 1).contains($0) }, "\(progress)")
    }

    func testRefreshTwiceFetchesOnce() throws {
        settings.isAutomaticFetchEnabled = false
        try write(pins(["https://github.com/a/b"]), to: "Package.resolved")
        search([folder])
        bloc.send(.fetchLicenses)
        bloc.send(.fetchLicenses)
        waitUntil("finishes") { isIdle }
        XCTAssertEqual(NetworkStub.requestedUrls.count, 1)
    }

    /// Two searches in direct succession, before the first one has reported anything.
    func testTwoImmediateSearches() throws {
        try write(pins(["https://github.com/a/first"]), to: "one/Package.resolved")
        try write(pins(["https://github.com/a/second"]), to: "two/Package.resolved")
        bloc.send(.searchManifests(filePaths: [folder.appendingPathComponent("one")]))
        bloc.send(.searchManifests(filePaths: [folder.appendingPathComponent("two")]))
        waitUntil("finishes") { isIdle }
        XCTAssertEqual(bloc.state.repositories.map(\.name), ["first"])
    }

    func testDroppedFiles() throws {
        let url = try write(pins(["https://github.com/a/dropped"]), to: "Ordner mit Ümlaut/Package.resolved")
        bloc.send(.handle(providers: [NSItemProvider(object: url as NSURL), NSItemProvider(object: "text" as NSString)]))
        waitUntil("finishes") { isIdle }
        XCTAssertEqual(licenses, ["dropped": "MIT License"])
    }

    func testLargeProject() throws {
        try write(pins((0 ..< 1_500).map { "https://github.com/a/package\($0)" }), to: "Package.resolved")
        let start = Date()
        search([folder], timeout: 90)
        XCTAssertEqual(licenses.count, 1_500)
        XCTAssertTrue(licenses.values.allSatisfy { $0 == "MIT License" })
        XCTAssertLessThan(Date().timeIntervalSince(start), 40)
    }

    // MARK: Export

    func testExportCanBeReadBack() throws {
        let text = "Line \"one\",\r\nline two\n\nÜmläut 🎉; =1+1\n"
        NetworkStub.start { _ in .license("The \"X\", License", text: text) }
        try write(pins(["https://github.com/a/b", "https://gitlab.com/a/c"]), to: "Package.resolved")
        search([folder])

        let file = folder.appendingPathComponent("licenses.csv")
        bloc.send(.exportLicenses(destination: file))
        let rows = parseCSV(try String(contentsOf: file, encoding: .utf8))

        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows[1], ["b", "1.0.0", "swiftPm", "a", "https://example.com/LICENSE", "The \"X\", License", text, L10n.Csv.LicenseSource.resolvedVersion])
        XCTAssertEqual(rows[2], ["c", "1.0.1", "swiftPm", "a", "", "", "", ""])
        XCTAssertNil(bloc.state.errorMessage)
    }

    func testFailedExportShowsMessage() throws {
        bloc.send(.exportLicenses(destination: folder.appendingPathComponent("missing/licenses.csv")))
        XCTAssertFalse(try XCTUnwrap(bloc.state.errorMessage).isEmpty)
        XCTAssertFalse(bloc.state.isProcessing)

        bloc.send(.exportLicenses(destination: folder.appendingPathComponent("licenses.csv")))
        XCTAssertNil(bloc.state.errorMessage)
    }

    private func parseCSV(_ text: String) -> [[String]] {
        var rows: [[String]] = [[]]
        var field: String.UnicodeScalarView = .init()
        var isQuoted = false
        let scalars = Array(text.unicodeScalars)
        var index = 0

        while index < scalars.count {
            let scalar = scalars[index]
            if isQuoted {
                if scalar == "\"", index + 1 < scalars.count, scalars[index + 1] == "\"" {
                    field.append(scalar)
                    index += 1
                } else if scalar == "\"" {
                    isQuoted = false
                } else {
                    field.append(scalar)
                }
            } else if scalar == "\"" {
                isQuoted = true
            } else if scalar == "," || scalar == "\n" {
                rows[rows.count - 1].append(String(field))
                field = .init()
                if scalar == "\n" { rows.append([]) }
            } else {
                field.append(scalar)
            }
            index += 1
        }
        rows[rows.count - 1].append(String(field))
        return rows
    }
}
