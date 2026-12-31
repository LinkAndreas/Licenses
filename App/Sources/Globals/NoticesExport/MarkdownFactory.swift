//  Copyright © 2026 Andreas Link. All rights reserved.

import Foundation

struct MarkdownFactory {
    func makeMarkdown(from repositories: [GithubRepository]) -> String {
        let sections: [String] = Notice.makeNotices(from: repositories).map(makeSection(for:))
        return (["# \(L10n.Notices.title)", L10n.Notices.introduction] + sections).joined(separator: "\n\n") + "\n"
    }

    private func makeSection(for notice: Notice) -> String {
        let fence: String = makeFence(for: notice.text)
        return [
            "## \(notice.names.map(escape).joined(separator: ", "))",
            notice.repositories.map(makeEntry(for:)).joined(separator: "\n"),
            "\(fence)text\n\(notice.text)\n\(fence)"
        ].joined(separator: "\n\n")
    }

    private func makeEntry(for repository: GithubRepository) -> String {
        var name: String = escape(repository.name)
        if let url = repository.url, ["http", "https"].contains(url.scheme?.lowercased()) {
            name = "[\(name)](<\(url.absoluteString)>)"
        }
        // GitHub calls licenses "Other" that it does not recognize.
        let licenseName: String? = repository.license?.license?.name
        let details: [String] = [repository.version, licenseName == "Other" ? "" : licenseName ?? ""].map(escape)
        return "- " + ([name] + details.filter { !$0.isEmpty }).joined(separator: " · ")
    }

    private func escape(_ string: String) -> String {
        let special: Set<Character> = ["\\", "`", "*", "_", "[", "]", "<", ">", "#", "|", "~", "&"]
        return string
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .map { special.contains($0) ? "\\\($0)" : String($0) }
            .joined()
    }

    /// Longer than any row of backticks in the text, so that the text cannot end the block.
    private func makeFence(for text: String) -> String {
        let longestRow: Int = text.split { $0 != "`" }.map(\.count).max() ?? 0
        return .init(repeating: "`", count: max(3, longestRow + 1))
    }
}
