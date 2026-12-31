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
}
