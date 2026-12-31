//  Copyright © 2021 Andreas Link. All rights reserved.

/// A package of a `Package.resolved` file.
///
/// Version 1 uses the keys `package` and `repositoryURL`, versions 2 and 3 use `identity` and `location`.
struct PinEntity: Decodable, Equatable {
    let name: String
    let location: String
    let state: PinStateEntity

    enum CodingKeys: String, CodingKey {
        case package
        case repositoryUrl = "repositoryURL"
        case identity
        case location
        case state
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        if container.contains(.identity) {
            name = try container.decode(String.self, forKey: .identity)
            location = try container.decodeIfPresent(String.self, forKey: .location) ?? ""
        } else {
            name = try container.decode(String.self, forKey: .package)
            location = try container.decode(String.self, forKey: .repositoryUrl)
        }

        state = try container.decode(PinStateEntity.self, forKey: .state)
    }
}
