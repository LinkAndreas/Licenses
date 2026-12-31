//  Copyright © 2021 Andreas Link. All rights reserved.

import Foundation

struct DetailListViewState: Equatable {
    let items: [DetailItem]

    init(items: [DetailItem] = []) {
        self.items = items
    }
}

struct DetailItem: Equatable, Identifiable {
    var id: String { title }
    let title: String
    let content: String

    init(
        title: String = "",
        content: String = ""
    ) {
        self.title = title
        self.content = content
    }
}
