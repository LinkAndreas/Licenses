//  Copyright © 2021 Andreas Link. All rights reserved.

import AppKit

enum FileExporter {
    /// - Parameter noticesWarning: Shown before a file is written that is meant to be published along with an app.
    static func exportFile(noticesWarning: String?, completion: @escaping (URL, ExportFormat) -> Void) {
        let savePanel: NSSavePanel = .init()
        let formatPicker: ExportFormatPicker = .init(savePanel: savePanel, format: Defaults.shared.exportFormat)
        savePanel.title = L10n.Panel.Save.title
        savePanel.canCreateDirectories = true
        savePanel.showsTagField = false
        savePanel.isExtensionHidden = false
        savePanel.accessoryView = formatPicker.view
        savePanel.level = .modalPanel
        savePanel.begin { result in
            // Keeps the picker alive as long as the panel is open.
            let format: ExportFormat = formatPicker.format
            guard result == .OK, let destination: URL = savePanel.url else { return }

            Defaults.shared.exportFormat = format
            if format.isNotice, let noticesWarning = noticesWarning, !confirm(noticesWarning) { return }

            completion(destination, format)
        }
    }

    private static func confirm(_ warning: String) -> Bool {
        let alert: NSAlert = .init()
        alert.alertStyle = .warning
        alert.messageText = L10n.Notices.Warning.title
        alert.informativeText = warning
        alert.addButton(withTitle: L10n.Notices.Warning.Button.export)
        alert.addButton(withTitle: L10n.Notices.Warning.Button.cancel).keyEquivalent = "\u{1b}"
        return alert.runModal() == .alertFirstButtonReturn
    }
}
