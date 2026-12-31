//  Copyright © 2021 Andreas Link. All rights reserved.

struct PinsEntity: Decodable {
    let pins: [PinEntity]

    enum CodingKeys: String, CodingKey {
        case pins
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pins = try container.decode([DecodablePin].self, forKey: .pins).compactMap(\.pin)
    }
}

/// Skips a pin that can't be read, instead of failing for all pins.
private struct DecodablePin: Decodable {
    let pin: PinEntity?

    init(from decoder: Decoder) throws {
        pin = try? PinEntity(from: decoder)
    }
}
