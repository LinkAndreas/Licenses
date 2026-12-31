//  Copyright © 2021 Andreas Link. All rights reserved.

/// Content of a `Package.resolved` file.
///
/// Version 1 nests the pins in `object`, versions 2 and 3 list them at the top level.
struct ResolvedPackagesEntity: Decodable {
    let pins: [PinEntity]

    enum CodingKeys: String, CodingKey {
        case object
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        if let object = try container.decodeIfPresent(PinsEntity.self, forKey: .object) {
            pins = object.pins
        } else {
            pins = try PinsEntity(from: decoder).pins
        }
    }
}
