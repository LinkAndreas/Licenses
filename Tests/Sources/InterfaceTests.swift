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

    /// Uses the real keychain and preferences, but with names of its own.
    func testTokenIsKeptInKeychain() throws {
        let name = "de.linkandreas.licenses.tests.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: name))
        func makeStore() -> TokenStore { .init(keychain: KeychainItem(service: name), preferences: preferences) }
        defer {
            _ = KeychainItem(service: name).save("")
            preferences.removePersistentDomain(forName: name)
        }

        XCTAssertEqual(makeStore().token, "")

        preferences.set("old", forKey: "token")
        XCTAssertEqual(makeStore().token, "old", "The token of an earlier version must be moved")
        XCTAssertNil(preferences.object(forKey: "token"), "The unencrypted token must be gone")
        XCTAssertEqual(makeStore().token, "old")

        let store = makeStore()
        store.token = "nëw"
        XCTAssertEqual(store.token, "nëw")
        XCTAssertEqual(makeStore().token, "nëw")
        XCTAssertNil(preferences.object(forKey: "token"))

        store.token = ""
        XCTAssertEqual(makeStore().token, "")

        preferences.set("older", forKey: "token")
        makeStore().token = "newer"
        XCTAssertEqual(makeStore().token, "newer", "A replaced token must not come back")
    }

    func testTokenSurvivesUnavailableKeychain() throws {
        let name = "de.linkandreas.licenses.tests.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { preferences.removePersistentDomain(forName: name) }
        let keychain = KeychainStub()
        func makeStore() -> TokenStore { .init(keychain: keychain, preferences: preferences) }

        for (canSave, canRead) in [(false, false), (false, true), (true, false)] {
            preferences.set("old", forKey: "token")
            (keychain.canSave, keychain.canRead) = (canSave, canRead)
            XCTAssertEqual(makeStore().token, "old")
            XCTAssertEqual(preferences.string(forKey: "token"), "old", "The only copy must not be deleted")
        }

        (keychain.canSave, keychain.canRead) = (true, true)
        makeStore().migrate()
        XCTAssertNil(preferences.object(forKey: "token"), "The next launch must try again")
        XCTAssertEqual(makeStore().token, "old")

        let store = makeStore()
        keychain.canRead = false
        XCTAssertEqual(store.token, "")
        keychain.canRead = true
        XCTAssertEqual(store.token, "old", "A locked keychain must not be mistaken for a missing token")
    }

    func testTokenOfUserIsNotUsedInTests() {
        let store = TokenStore(keychain: nil)
        XCTAssertEqual(store.token, "")
        store.token = "abc"
        XCTAssertEqual(store.token, "abc")
        XCTAssertEqual(TokenStore.shared.token, "")
    }

    func testTokenStoreIsThreadSafe() {
        let store = TokenStore(keychain: nil)
        DispatchQueue.concurrentPerform(iterations: 1_000) { index in
            if index.isMultiple(of: 10) { store.token = "\(index)" } else { _ = store.token }
        }
        XCTAssertFalse(store.token.isEmpty)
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

private final class KeychainStub: TokenKeychain {
    var canSave: Bool = true
    var canRead: Bool = true
    private var token: String = ""

    func read() -> String? { canRead ? token : nil }

    func save(_ token: String) -> Bool {
        if canSave { self.token = token }
        return canSave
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
