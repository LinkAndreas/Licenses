//  Copyright © 2026 Andreas Link. All rights reserved.

import Foundation
import os
import Security

/// Keeps the GitHub token in the keychain. Up to version 1.1.0, it was part of the preferences.
final class TokenStore {
    static let shared: TokenStore = .init(keychain: isRunningTests ? nil : KeychainItem())

    /// The app also runs as the host of its tests, which must not touch the token of the user.
    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private static let preferencesKey: String = "token"

    private let keychain: TokenKeychain?
    private let preferences: UserDefaults
    private let lock: NSLock = .init()
    /// Every request needs the token, so it is only read once.
    private var cachedToken: String?

    /// - Parameter keychain: The place of the token, or `nil` to only keep it in memory.
    init(keychain: TokenKeychain?, preferences: UserDefaults = .standard) {
        self.keychain = keychain
        self.preferences = preferences
    }

    var token: String {
        get {
            lock.lock()
            defer { lock.unlock() }

            if let cachedToken = cachedToken { return cachedToken }

            guard let keychain = keychain else { return "" }

            cachedToken = tokenFromPreferences(movingTo: keychain) ?? keychain.read()
            return cachedToken ?? ""
        }
        set {
            lock.lock()
            defer { lock.unlock() }

            guard newValue != cachedToken else { return }

            cachedToken = newValue
            guard let keychain = keychain else { return }

            keychain.save(newValue)
            preferences.removeObject(forKey: Self.preferencesKey)
        }
    }

    /// Moves the token of an earlier version to the keychain.
    func migrate() { _ = token }

    /// The token only leaves the preferences once the keychain has it. Otherwise, the next launch tries again.
    private func tokenFromPreferences(movingTo keychain: TokenKeychain) -> String? {
        guard let token = preferences.string(forKey: Self.preferencesKey) else { return nil }

        guard !token.isEmpty else {
            preferences.removeObject(forKey: Self.preferencesKey)
            return nil
        }

        if keychain.save(token), keychain.read() == token {
            preferences.removeObject(forKey: Self.preferencesKey)
        }

        return token
    }
}

protocol TokenKeychain {
    /// Returns an empty text if there is no token, and `nil` if the keychain can't be read, e.g., because it is locked.
    func read() -> String?

    /// Saves the token, or deletes it if it is empty. Returns whether this succeeded.
    @discardableResult
    func save(_ token: String) -> Bool
}

struct KeychainItem: TokenKeychain {
    var service: String = "de.linkandreas.licenses"

    private var query: [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: "github-token"]
    }

    func read() -> String? {
        var result: CFTypeRef?
        let query: [CFString: Any] = self.query.merging([kSecReturnData: true]) { $1 }
        let status: OSStatus = SecItemCopyMatching(query as CFDictionary, &result)

        switch status {
        case errSecSuccess:
            return (result as? Data).map { String(decoding: $0, as: UTF8.self) }

        case errSecItemNotFound:
            return ""

        default:
            log("read", status)
            return nil
        }
    }

    func save(_ token: String) -> Bool {
        let status: OSStatus = token.isEmpty ? delete() : write(token)
        if status != errSecSuccess { log("save", status) }
        return status == errSecSuccess
    }

    private func delete() -> OSStatus {
        let status: OSStatus = SecItemDelete(query as CFDictionary)
        return status == errSecItemNotFound ? errSecSuccess : status
    }

    private func write(_ token: String) -> OSStatus {
        let data: [CFString: Any] = [kSecValueData: Data(token.utf8)]
        let status: OSStatus = SecItemUpdate(query as CFDictionary, data as CFDictionary)
        guard status == errSecItemNotFound else { return status }

        let attributes: [CFString: Any] = data.merging([kSecAttrLabel: "Licenses (GitHub Token)"]) { $1 }
        return SecItemAdd(query.merging(attributes) { $1 } as CFDictionary, nil)
    }

    private func log(_ action: StaticString, _ status: OSStatus) {
        os_log("The keychain failed to %{public}@ the token: %d", type: .error, "\(action)", status)
    }
}
