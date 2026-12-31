//  Copyright © 2026 Andreas Link. All rights reserved.

import Foundation

/// A license text along with all libraries that use exactly this text.
struct Notice {
    let text: String
    var repositories: [GithubRepository]

    /// The names of the libraries, without repeating those that several package managers provide.
    var names: [String] {
        repositories.map(\.name).reduce(into: []) { names, name in
            if !names.contains(name) { names.append(name) }
        }
    }

    /// Libraries without a license text are left out.
    static func makeNotices(from repositories: [GithubRepository]) -> [Notice] {
        var indices: [String: Int] = [:]
        return repositories.reduce(into: []) { notices, repository in
            guard let text = repository.noticeText else { return }

            if let index = indices[text] {
                notices[index].repositories.append(repository)
            } else {
                indices[text] = notices.count
                notices.append(.init(text: text, repositories: [repository]))
            }
        }
    }
}

extension GithubRepository {
    private static let unsupportedCharacters: CharacterSet = CharacterSet.controlCharacters
        .subtracting(.init(charactersIn: "\n\t"))

    /// Whether there is a `noticeText`, without creating it.
    var hasNoticeText: Bool {
        let blankCharacters: CharacterSet = CharacterSet.whitespacesAndNewlines.union(.controlCharacters)
        return license?.decodedContent?.unicodeScalars.contains { !blankCharacters.contains($0) } ?? false
    }

    /// The license text with uniform line breaks. Control characters such as the form feeds in the GPL are removed,
    /// since property lists cannot contain them.
    var noticeText: String? {
        guard hasNoticeText, let content = license?.decodedContent else { return nil }

        let scalars = content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .unicodeScalars
            .filter { !Self.unsupportedCharacters.contains($0) }
        return String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .newlines)
    }
}
