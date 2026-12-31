//  Copyright © 2021 Andreas Link. All rights reserved.

enum ToolbarItemsActionMapper {
    static func map(action: ToolbarItemsAction) -> AppAction {
        switch action {
        case let .didChooseExportDestination(filePath, format):
            return .exportLicenses(destination: filePath, format: format)

        case let .didChooseManifests(filePaths):
            return .searchManifests(filePaths: filePaths)

        case .didTriggerRefresh:
            return .fetchLicenses
        }
    }
}
