//  Copyright © 2026 Andreas Link. All rights reserved.

import Combine
import XCTest
@testable import Licenses

final class InterfaceTests: LicensesTestCase {
    private func tableView(in view: NSView) -> NSTableView? {
        if let tableView = view as? NSTableView { return tableView }
        if let scrollView = view as? NSScrollView { return scrollView.documentView as? NSTableView }
        return view.subviews.lazy.compactMap { self.tableView(in: $0) }.first
    }

    func testListFollowsStateWithoutReportingBack() throws {
        var entries = (0 ..< 5).map { RepositoryListEntry(title: "Entry \($0)", showsProgressIndicator: true) }
        let parent: CurrentState = .init(.init(entries: [], selection: nil))
        let receiver: Receiver = .init()
        let store = ViewStore<RepositoryListViewState, RepositoryListViewAction>(
            statePublisher: .init(publisher: parent), actionReceiver: .init(receiver: receiver)
        )
        let controller = RepositoryListViewController(store: store)
        let table = try XCTUnwrap(tableView(in: controller.view))

        parent.state = .init(entries: entries, selection: nil)
        XCTAssertEqual(table.numberOfRows, 5)

        parent.state = .init(entries: entries, selection: entries[2].id)
        XCTAssertEqual(table.selectedRow, 2, "A changed selection must be shown even if the entries are the same")

        entries = entries.map { .init(id: $0.id, title: $0.title, showsProgressIndicator: false) }
        parent.state = .init(entries: entries, selection: entries[2].id)
        XCTAssertEqual(table.selectedRow, 2, "The selection must survive updated entries")

        entries.insert(.init(title: "New"), at: 0)
        parent.state = .init(entries: entries, selection: entries[3].id)
        XCTAssertEqual(table.selectedRow, 3)
        XCTAssertEqual(receiver.count, 0, "Updates by the app are no selection of the user")

        table.selectRowIndexes([1], byExtendingSelection: false)
        XCTAssertEqual(receiver.count, 1)

        parent.state = .init(entries: [], selection: nil)
        XCTAssertEqual(table.numberOfRows, 0)
    }

    func testSettings() {
        let settings = SettingsStub()
        let bloc = Bloc(
            initialState: SettingsState(settingsDataSource: settings),
            reducer: SettingsReducer().eraseToAnyBlocReducer(),
            environment: SettingsEnvironment(settingsDataSource: settings)
        )
        bloc.send(.didChangeToken("abc"))
        bloc.send(.didChangeIsAutomaticFetchEnabled(false))
        waitUntil("settings are read back") { bloc.state.token == "abc" && !bloc.state.isAutomaticFetchEnabled }
        XCTAssertEqual(settings.token, "abc")
    }

    func testTokenIsOnlySentToGithub() {
        let settings = SettingsStub()
        let plugin = AuthPlugin(settingsDataSource: settings)
        let request = URLRequest(url: URL(string: "https://example.com")!)

        func header(for token: String, isGithub: Bool) -> String? {
            settings.token = token
            var result: String?
            let publisher = isGithub
                ? plugin.prepare(request, target: Github.license(name: "a", author: "b", reference: nil))
                : plugin.prepare(request, target: Generic.data(url: request.url!))
            _ = publisher.sink { result = $0.value(forHTTPHeaderField: "Authorization") }
            return result
        }

        XCTAssertEqual(header(for: " abc\n", isGithub: true), "token abc")
        XCTAssertNil(header(for: "", isGithub: true))
        XCTAssertNil(header(for: "abc", isGithub: false))
    }

    func testTranslationsAreComplete() throws {
        let strings = try ["en", "de"].map { language -> [String: String] in
            let path = try XCTUnwrap(Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: language))
            return try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: String])
        }
        XCTAssertEqual(Set(strings[0].keys), Set(strings[1].keys))
        XCTAssertTrue(strings.allSatisfy { $0.values.allSatisfy { !$0.isEmpty } })
        for (key, value) in strings.flatMap({ $0 }) where key.hasSuffix(".url") {
            XCTAssertEqual(URL(string: value)?.scheme, "https", key)
        }
    }
}

private final class CurrentState: StatePublisher {
    @Published var state: RepositoryListViewState
    var statePublisher: AnyPublisher<RepositoryListViewState, Never> { $state.eraseToAnyPublisher() }

    init(_ state: RepositoryListViewState) { self.state = state }
}

private final class Receiver: ActionReceiver {
    private(set) var count: Int = 0

    func send(_ action: RepositoryListViewAction) { count += 1 }
}
