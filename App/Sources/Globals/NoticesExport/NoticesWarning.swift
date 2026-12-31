//  Copyright © 2026 Andreas Link. All rights reserved.

/// What to check before publishing the licenses along with an app.
enum NoticesWarning {
    private enum Constants {
        static let maximumNumberOfNames: Int = 10
    }

    static func makeMessage(for repositories: [GithubRepository]) -> String? {
        let missing: [GithubRepository] = repositories.filter { !$0.hasNoticeText }
        let uncertain: [GithubRepository] = repositories.filter {
            $0.hasNoticeText && $0.license?.isFromDefaultBranch == true
        }

        var messages: [String] = []
        if !missing.isEmpty { messages.append(L10n.Notices.Warning.missing(makeList(of: missing))) }
        if !uncertain.isEmpty { messages.append(L10n.Notices.Warning.defaultBranch(makeList(of: uncertain))) }
        return messages.isEmpty ? nil : messages.joined(separator: "\n\n")
    }

    private static func makeList(of repositories: [GithubRepository]) -> String {
        let names: [String] = repositories.map(\.name)
        let list: String = names.prefix(Constants.maximumNumberOfNames).joined(separator: ", ")
        let remaining: Int = names.count - Constants.maximumNumberOfNames
        return remaining > 0 ? "\(list) \(L10n.Notices.Warning.more(remaining))" : list
    }
}
