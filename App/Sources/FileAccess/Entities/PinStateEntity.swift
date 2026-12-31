//  Copyright © 2021 Andreas Link. All rights reserved.

struct PinStateEntity: Decodable, Equatable {
    let branch: String?
    let revision: String?
    let version: String?
}

extension PinStateEntity {
    /// The version or, for packages without one, the branch or the abbreviated commit.
    var displayVersion: String {
        version ?? branch ?? revision.map { String($0.prefix(7)) } ?? ""
    }

    /// The commit comes first, since tags may differ from the version (e.g., `v1.0.0`) and branches move on.
    var reference: String? { revision ?? version ?? branch }
}
