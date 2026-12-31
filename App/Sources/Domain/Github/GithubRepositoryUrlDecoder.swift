//  Copyright © 2021 Andreas Link. All rights reserved.

import Foundation

// Inspired by:
// https://github.com/mono0926/LicensePlist/blob/master/Sources/LicensePlistCore/Entity/SwiftPackage.swift
enum GithubRepositoryUrlDecoder {
    struct Components: Equatable {
        let host: String
        let author: String?
        let name: String

        var isGithub: Bool { ["github.com", "www.github.com", "ssh.github.com"].contains(host) }

        /// The web address of the repository, regardless of whether it was given as an SSH or HTTPS address.
        var url: URL? { URL(string: "https://" + [host, author, name].compactMap { $0 }.joined(separator: "/")) }
    }

    /// Returns the name and author of a repository on GitHub, or `nil` if it is hosted elsewhere.
    static func decode(repositoryURL: URL?) -> (name: String, author: String)? {
        guard
            let repositoryURL = repositoryURL,
            let components = components(from: repositoryURL.absoluteString),
            components.isGithub,
            let author = components.author
        else { return nil }

        return (components.name, author)
    }

    /// Splits the address of a remote repository on any host, e.g., `https://host/author/name.git`,
    /// `ssh://git@host/author/name.git` or `git@host:author/name.git`. Returns `nil` for local paths.
    static func components(from repositoryUrlString: String) -> Components? {
        var address: String = repositoryUrlString.trimmingCharacters(in: .whitespacesAndNewlines)

        if let schemeSeparator = address.range(of: "://") {
            guard address[..<schemeSeparator.lowerBound].lowercased() != "file" else { return nil }

            address = String(address[schemeSeparator.upperBound...])
        } else if let colon = address.firstIndex(of: ":"), !address[..<colon].contains("/") {
            address.replaceSubrange(colon ... colon, with: "/")
        } else {
            return nil
        }

        address = address.components(separatedBy: CharacterSet(charactersIn: "?#"))[0]

        var path: [String] = address.components(separatedBy: "/").filter { !$0.isEmpty }
        guard path.count >= 2 else { return nil }

        let hostWithoutUser: String = path.removeFirst().components(separatedBy: "@").last ?? ""
        let host: String = hostWithoutUser.components(separatedBy: ":")[0].lowercased()
        let name: String = path.removeLast().removing(suffix: ".git")
        guard !host.isEmpty, !name.isEmpty else { return nil }

        return .init(host: host, author: path.isEmpty ? nil : path.joined(separator: "/"), name: name)
    }
}
