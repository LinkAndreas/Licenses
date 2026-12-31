//  Copyright © 2021 Andreas Link. All rights reserved.

enum RegexPatterns {
    /// Matches resolved pods, e.g., `- Name/Subspec (1.0.0-beta.1)` or `- "Name/A+B (1.0.0)"`,
    /// but not requirements such as `- Name (~> 1.0)`.
    static let cocoaPods: String = "- \"?([^\\s\"(]+) \\(([0-9][^)]*)\\)"

    /// Matches the origin, source and version of a dependency, e.g., `github "author/name" "1.0.0"`.
    static let carthage: String = "(?m)^\\s*(github|git|binary)\\s+\"([^\"]+)\"\\s+\"([^\"]+)\""

    static let commit: String = "^[0-9a-fA-F]{40}$"
}
