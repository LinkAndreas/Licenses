//  Copyright © 2026 Andreas Link. All rights reserved.

import AppKit
import UniformTypeIdentifiers
import XCTest
@testable import Licenses

/// The files that are meant to be published along with an app.
final class NoticesExportTests: LicensesTestCase {
    private func makeRepository(
        _ name: String,
        text: String?,
        url: String? = nil,
        license: String = "MIT License",
        isFromDefaultBranch: Bool = false
    ) -> GithubRepository {
        .init(
            packageManager: .swiftPm,
            name: name,
            version: "1.0.0",
            url: url.flatMap(URL.init(string:)),
            license: text.map {
                .init(decodedContent: $0, license: .init(name: license), isFromDefaultBranch: isFromDefaultBranch)
            }
        )
    }

    private func export(_ repositories: [GithubRepository], format: ExportFormat) throws -> Data {
        let file = folder.appendingPathComponent(format.fileName)
        let reducer = AppReducer()
        var state = AppState(errorMessage: "Previous error", repositories: repositories, settingsDataSource: SettingsStub())
        _ = reducer.reduce(
            state: &state,
            action: .exportLicenses(destination: file, format: format),
            environment: DefaultEnvironment(settingsDataSource: SettingsStub())
        )
        XCTAssertNil(state.errorMessage)
        return try Data(contentsOf: file)
    }

    private func sections(of repositories: [GithubRepository]) throws -> [[String: String]] {
        let data = try export(repositories, format: .settingsBundle)
        let page = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        XCTAssertEqual(page?["Title"] as? String, L10n.Notices.title)
        return try XCTUnwrap(page?["PreferenceSpecifiers"] as? [[String: String]])
    }

    private func markdown(of repositories: [GithubRepository]) throws -> String {
        String(decoding: try export(repositories, format: .markdown), as: UTF8.self)
    }

    // MARK: Settings.bundle

    func testSettingsBundle() throws {
        XCTAssertEqual(
            try sections(of: [makeRepository("A", text: "Text <a> & \"b\"\n\n\tÜmläut 🎉\n"), makeRepository("B", text: "Other")]),
            [
                ["Type": "PSGroupSpecifier", "Title": "A", "FooterText": "Text <a> & \"b\"\n\n\tÜmläut 🎉"],
                ["Type": "PSGroupSpecifier", "Title": "B", "FooterText": "Other"]
            ]
        )
    }

    /// The GPL contains form feeds, which make a property list unreadable.
    func testControlCharactersKeepFileReadable() throws {
        let text = "Page 1\n\u{0C}Page 2\u{0}\u{1B}\u{FEFF}"
        XCTAssertEqual(try sections(of: [makeRepository("A", text: text)]).first?["FooterText"], "Page 1\nPage 2")
    }

    // MARK: Both formats

    func testGroupsOnlyIdenticalTexts() throws {
        let repositories = [
            makeRepository("A", text: "Copyright X\r\nText\r\n"), makeRepository("B", text: "Copyright Y\nText"),
            makeRepository("C", text: "Copyright X\nText"), makeRepository("C", text: "Copyright X\rText\n\n")
        ]
        XCTAssertEqual(try sections(of: repositories).map { $0["Title"] }, ["A, C", "B"])

        let markdown = try markdown(of: repositories)
        XCTAssertEqual(markdown.components(separatedBy: "\n").filter { $0.hasPrefix("## ") }, ["## A, C", "## B"])
        XCTAssertEqual(markdown.components(separatedBy: "\n").filter { $0.hasPrefix("- ") }.count, 4)
    }

    func testLeavesOutLibrariesWithoutText() throws {
        let repositories = [makeRepository("None", text: nil), makeRepository("Empty", text: " \n\u{0C}"), makeRepository("A", text: "T")]
        XCTAssertEqual(try sections(of: repositories).map { $0["Title"] }, ["A"])
        let markdown = try markdown(of: repositories)
        XCTAssertFalse(markdown.contains("None") || markdown.contains("Empty"))
        XCTAssertEqual(try sections(of: []), [])
    }

    // MARK: Markdown

    func testMarkdown() throws {
        let repositories = [
            makeRepository("My_Lib*", text: "Text", url: "https://github.com/a/b"),
            makeRepository("Local", text: "# Title\n````\ncode\n````", url: "ssh://git@github.com/a/c", license: "Other")
        ]
        XCTAssertEqual(try markdown(of: repositories), """
        # \(L10n.Notices.title)

        \(L10n.Notices.introduction)

        ## My\\_Lib\\*

        - [My\\_Lib\\*](<https://github.com/a/b>) · 1.0.0 · MIT License

        ```text
        Text
        ```

        ## Local

        - Local · 1.0.0

        `````text
        # Title
        ````
        code
        ````
        `````

        """)
    }

    // MARK: Warning

    func testWarning() throws {
        let good = makeRepository("Good", text: "T")
        let missing = (1 ... 12).map { makeRepository("Missing\($0)", text: nil) }
        let uncertain = makeRepository("Uncertain", text: "T", isFromDefaultBranch: true)
        XCTAssertNil(NoticesWarning.makeMessage(for: []))
        XCTAssertNil(NoticesWarning.makeMessage(for: [good]))

        let message = try XCTUnwrap(NoticesWarning.makeMessage(for: [good, uncertain] + missing))
        XCTAssertFalse(message.contains("Good") || message.contains("Missing11") || message.contains("%"))
        XCTAssertTrue(message.contains("Uncertain") && message.contains("Missing10 \(L10n.Notices.Warning.more(2))"))

        // A library without a license is missing from the file, no matter where it was looked up.
        let empty = makeRepository("Empty", text: "", isFromDefaultBranch: true)
        XCTAssertEqual(NoticesWarning.makeMessage(for: [empty]), L10n.Notices.Warning.missing("Empty"))
    }

    func testToolbarOffersWarningWithoutDelay() {
        let text = String(repeating: "All rights reserved. ", count: 1_000)
        let repositories = (0 ..< 2_000).map { makeRepository("A\($0)", text: text, isFromDefaultBranch: true) }
        let start = Date()
        let state = AppState(repositories: repositories, settingsDataSource: SettingsStub())
        XCTAssertNotNil(ToolbarItemsStateMapper.map(state: state).noticesWarning)
        XCTAssertLessThan(Date().timeIntervalSince(start), 0.25)
    }

    // MARK: Format

    func testFormats() {
        for format in ExportFormat.allCases {
            let fileExtension = (format.fileName as NSString).pathExtension
            XCTAssertTrue(format.contentType.tags[.filenameExtension]?.contains(fileExtension) ?? false, format.rawValue)
        }
        XCTAssertEqual(ExportFormat.allCases.filter(\.isNotice), [.settingsBundle, .markdown])
    }

    func testPickerAdaptsFileName() throws {
        let panel = NSSavePanel()
        let picker = ExportFormatPicker(savePanel: panel, format: .csv)
        let button = try XCTUnwrap(picker.view.subviews.flatMap(\.subviews).compactMap { $0 as? NSPopUpButton }.first)
        func choose(_ format: ExportFormat) throws {
            button.selectItem(at: try XCTUnwrap(ExportFormat.allCases.firstIndex(of: format)))
            _ = button.sendAction(button.action, to: button.target)
            XCTAssertEqual(picker.format, format)
            XCTAssertEqual(panel.allowedContentTypes, [format.contentType])
        }
        XCTAssertEqual(panel.nameFieldStringValue, ExportFormat.csv.fileName)

        try choose(.settingsBundle)
        XCTAssertEqual(panel.nameFieldStringValue, "Acknowledgements.plist")
        try choose(.markdown)
        XCTAssertEqual(panel.nameFieldStringValue, "THIRD_PARTY_NOTICES.md")

        panel.nameFieldStringValue = "My v1.2 list.md"
        try choose(.csv)
        XCTAssertEqual(panel.nameFieldStringValue, "My v1.2 list.csv")
        panel.nameFieldStringValue = "v1.2"
        try choose(.settingsBundle)
        XCTAssertEqual(panel.nameFieldStringValue, "v1.2.plist")
    }
}
