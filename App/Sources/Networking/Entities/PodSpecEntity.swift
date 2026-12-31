//  Copyright © 2021 Andreas Link. All rights reserved.

struct PodSpecEntity: Decodable {
    let source: SourceEntity
}

/// The source of a pod. Only pods that are distributed as a repository have a `git` address.
struct SourceEntity: Decodable {
    let git: String?
    /// The commit, tag or branch of the released version.
    let reference: String?

    enum CodingKeys: String, CodingKey {
        case git
        case commit
        case tag
        case branch
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        git = try container.decodeIfPresent(String.self, forKey: .git)
        reference = [.commit, .tag, .branch].lazy
            .compactMap { try? container.decode(String.self, forKey: $0) }
            .first { !$0.isEmpty }
    }
}
