//  Copyright © 2021 Andreas Link. All rights reserved.

import Combine
import Foundation

protocol AppEnvironment: AnyObject {
    var settingsDataSource: SettingsSynchronousDataSource { get set }
    var swiftPmDecodingStrategy: ManifestDecodingStrategy { get }
    var carthageDecodingStrategy: ManifestDecodingStrategy { get }
    var cocoaPodsDecodingStrategy: ManifestDecodingStrategy { get }
    var cocoaPodsProcessor: RepositoryProcessor { get }
    var licenseProcessor: RepositoryProcessor { get }
    var csvRowFactory: CSVRowFactory { get }
    var csvExporter: CSVExporter { get }
    var settingsBundleFactory: SettingsBundleFactory { get }
    var markdownFactory: MarkdownFactory { get }

    func manifestPublisher(filePaths: [URL]) -> AnyPublisher<Manifest, Never>
}

extension AppEnvironment {
    func export(_ repositories: [GithubRepository], to destination: URL, format: ExportFormat) throws {
        switch format {
        case .csv:
            try csvExporter.exportCSV(fromRows: csvRowFactory.makeRows(from: repositories), toDestination: destination)

        case .settingsBundle:
            try settingsBundleFactory.makePropertyList(from: repositories).write(to: destination, options: .atomic)

        case .markdown:
            try Data(markdownFactory.makeMarkdown(from: repositories).utf8).write(to: destination, options: .atomic)
        }
    }
}

class DefaultEnvironment: AppEnvironment {
    var settingsDataSource: SettingsSynchronousDataSource
    let swiftPmDecodingStrategy: ManifestDecodingStrategy
    let carthageDecodingStrategy: ManifestDecodingStrategy
    let cocoaPodsDecodingStrategy: ManifestDecodingStrategy
    let cocoaPodsProcessor: RepositoryProcessor
    let licenseProcessor: RepositoryProcessor
    let csvRowFactory: CSVRowFactory
    let csvExporter: CSVExporter
    let settingsBundleFactory: SettingsBundleFactory
    let markdownFactory: MarkdownFactory

    init(
        settingsDataSource: SettingsSynchronousDataSource = Defaults.shared,
        swiftPmDecodingStrategy: ManifestDecodingStrategy = SwiftPmManifestDecodingStrategy(),
        carthageDecodingStrategy: ManifestDecodingStrategy = CarthageManifestDecodingStrategy(),
        cocoaPodsDecodingStrategy: ManifestDecodingStrategy = CocoaPodsManifestDecodingStrategy(),
        cocoaPodsProcessor: RepositoryProcessor = CocoaPodsRepositoryProcessor(),
        licenseProcessor: RepositoryProcessor = LicenseRepositoryProcessor(),
        csvRowFactory: CSVRowFactory = .init(),
        csvExporter: CSVExporter = DefaultCSVExporter(),
        settingsBundleFactory: SettingsBundleFactory = .init(),
        markdownFactory: MarkdownFactory = .init()
    ) {
        self.settingsDataSource = settingsDataSource
        self.swiftPmDecodingStrategy = swiftPmDecodingStrategy
        self.carthageDecodingStrategy = carthageDecodingStrategy
        self.cocoaPodsDecodingStrategy = cocoaPodsDecodingStrategy
        self.cocoaPodsProcessor = cocoaPodsProcessor
        self.licenseProcessor = licenseProcessor
        self.csvRowFactory = csvRowFactory
        self.csvExporter = csvExporter
        self.settingsBundleFactory = settingsBundleFactory
        self.markdownFactory = markdownFactory
    }

    func manifestPublisher(filePaths: [URL]) -> AnyPublisher<Manifest, Never> {
        return ManifestPublisher(filePaths: filePaths).eraseToAnyPublisher()
    }
}
