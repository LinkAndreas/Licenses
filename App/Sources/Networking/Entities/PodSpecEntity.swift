//  Copyright © 2021 Andreas Link. All rights reserved.

struct PodSpecEntity: Codable {
    let source: SourceEntity
}

/// The source of a pod. Only pods that are distributed as a repository have a `git` address.
struct SourceEntity: Codable {
    let git: String?
}
