//  Copyright © 2026 Andreas Link. All rights reserved.

import AppKit

/// The menu in the save panel, which also adapts the name of the file to the chosen format.
final class ExportFormatPicker: NSObject {
    private(set) var format: ExportFormat

    let view: NSView

    private let savePanel: NSSavePanel
    private let popUpButton: NSPopUpButton = .init()
    private let hintLabel: NSTextField = .init(wrappingLabelWithString: "")

    init(savePanel: NSSavePanel, format: ExportFormat) {
        self.savePanel = savePanel
        self.format = format

        let label: NSTextField = .init(labelWithString: L10n.Panel.Save.Format.title)
        let row: NSStackView = .init(views: [label, popUpButton])
        let stackView: NSStackView = .init(views: [row, hintLabel])
        stackView.orientation = .vertical
        stackView.edgeInsets = .init(top: 12, left: 20, bottom: 12, right: 20)
        view = stackView

        super.init()

        hintLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        hintLabel.textColor = .secondaryLabelColor
        hintLabel.alignment = .center
        hintLabel.isSelectable = false
        hintLabel.preferredMaxLayoutWidth = 380
        NSLayoutConstraint.activate([
            hintLabel.widthAnchor.constraint(equalToConstant: 380),
            // Room for two lines, so that the panel keeps its size when the format changes.
            hintLabel.heightAnchor.constraint(equalToConstant: 28)
        ])

        popUpButton.addItems(withTitles: ExportFormat.allCases.map(\.title))
        popUpButton.selectItem(at: ExportFormat.allCases.firstIndex(of: format) ?? 0)
        popUpButton.target = self
        popUpButton.action = #selector(didChooseFormat)
        popUpButton.setAccessibilityLabel(L10n.Panel.Save.Format.title)

        savePanel.nameFieldStringValue = format.fileName
        update()
    }

    @objc
    private func didChooseFormat() {
        let previousName: String = baseName(of: format.fileName)
        format = ExportFormat.allCases[popUpButton.indexOfSelectedItem]

        // Only replace the suggested name, but not one that the user has entered.
        let name: String = baseName(of: savePanel.nameFieldStringValue)
        let newName: String = name == previousName ? baseName(of: format.fileName) : name
        update()
        savePanel.nameFieldStringValue = "\(newName).\((format.fileName as NSString).pathExtension)"
    }

    private func update() {
        savePanel.allowedContentTypes = [format.contentType]
        hintLabel.stringValue = format.hint
    }

    private func baseName(of fileName: String) -> String {
        let knownExtensions: [String] = ExportFormat.allCases.map { ($0.fileName as NSString).pathExtension }
        let name: NSString = fileName as NSString
        return knownExtensions.contains(name.pathExtension.lowercased()) ? name.deletingPathExtension : fileName
    }
}
