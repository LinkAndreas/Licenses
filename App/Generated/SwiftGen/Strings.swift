// swiftlint:disable all
// Generated using SwiftGen — https://github.com/SwiftGen/SwiftGen

import Foundation

// swiftlint:disable superfluous_disable_command file_length implicit_return

// MARK: - Strings

// swiftlint:disable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:disable nesting type_body_length type_name vertical_whitespace_opening_braces
internal enum L10n {
  /// Licenses
  internal static let appName = L10n.tr("Localizable", "app_name")

  internal enum Csv {
    internal enum Header {
      internal enum Author {
        /// Author
        internal static let title = L10n.tr("Localizable", "csv.header.author.title")
      }
      internal enum LicenseContent {
        /// License Content
        internal static let title = L10n.tr("Localizable", "csv.header.license_content.title")
      }
      internal enum LicenseName {
        /// License Name
        internal static let title = L10n.tr("Localizable", "csv.header.license_name.title")
      }
      internal enum LicenseSource {
        /// License Source
        internal static let title = L10n.tr("Localizable", "csv.header.license_source.title")
      }
      internal enum LicenseUrl {
        /// License URL
        internal static let title = L10n.tr("Localizable", "csv.header.license_url.title")
      }
      internal enum Name {
        /// Name
        internal static let title = L10n.tr("Localizable", "csv.header.name.title")
      }
      internal enum PackageManager {
        /// Package Manager
        internal static let title = L10n.tr("Localizable", "csv.header.package_manager.title")
      }
      internal enum Version {
        /// Version
        internal static let title = L10n.tr("Localizable", "csv.header.version.title")
      }
    }
    internal enum LicenseSource {
      /// Default branch
      internal static let defaultBranch = L10n.tr("Localizable", "csv.license_source.default_branch")
      /// Used version
      internal static let resolvedVersion = L10n.tr("Localizable", "csv.license_source.resolved_version")
    }
  }

  internal enum Detail {
    internal enum ListEntry {
      internal enum Author {
        /// Author:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.author.title")
      }
      internal enum LicenseContent {
        /// License Content:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.license_content.title")
      }
      internal enum LicenseName {
        /// License Name:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.license_name.title")
      }
      internal enum LicenseNote {
        /// No license was found for the version you use. This is the current one, which may differ.
        internal static let defaultBranch = L10n.tr("Localizable", "detail.list_entry.license_note.default_branch")
        /// Note:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.license_note.title")
      }
      internal enum LicenseUrl {
        /// License URL:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.license_url.title")
      }
      internal enum Name {
        /// Name:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.name.title")
      }
      internal enum PackageManager {
        /// Package Manager:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.package_manager.title")
      }
      internal enum Version {
        /// Version:
        internal static let title = L10n.tr("Localizable", "detail.list_entry.version.title")
      }
    }
    internal enum Placeholder {
      /// Import manifests, i.e., "Package.resolved" (SwiftPm), "Cartfile.resolved" (Carthage), or "Podfile.lock" (CocoaPods) files. Alternatively, start exploring using the example manifests below.
      internal static let subtitle = L10n.tr("Localizable", "detail.placeholder.subtitle")
      /// Start by selecting manifests
      internal static let title = L10n.tr("Localizable", "detail.placeholder.title")
      internal enum Button {
        internal enum ChooseManifests {
          /// Choose Manifests
          internal static let title = L10n.tr("Localizable", "detail.placeholder.button.choose_manifests.title")
        }
        internal enum ExampleManifest {
          /// Example Manifests
          internal static let title = L10n.tr("Localizable", "detail.placeholder.button.example_manifest.title")
        }
      }
    }
  }

  internal enum Error {
    /// GitHub Request limit exceeded. Please try again later or add a personal access token in preferences to increase your rate limit.
    internal static let githubRateLimitExceeded = L10n.tr("Localizable", "error.github_rate_limit_exceeded")
    /// No internet connection. Please check your connection and try again.
    internal static let notConnectedToInternet = L10n.tr("Localizable", "error.not_connected_to_internet")
    /// Unauthorized, please verify your personal access token in preferences.
    internal static let unauthorized = L10n.tr("Localizable", "error.unauthorized")
  }

  internal enum LegalNotice {
    /// Legal Notice
    internal static let title = L10n.tr("Localizable", "legal_notice.title")
    /// https://licenses.linkandreas.de/imprint/en/
    internal static let url = L10n.tr("Localizable", "legal_notice.url")
  }

  internal enum Notices {
    /// This project uses the following third-party libraries.
    internal static let introduction = L10n.tr("Localizable", "notices.introduction")
    /// Acknowledgements
    internal static let title = L10n.tr("Localizable", "notices.title")
    internal enum Warning {
      /// No license was found for the version you use of these libraries. The file contains the current one, which may differ: %@
      internal static func defaultBranch(_ p1: Any) -> String {
        return L10n.tr("Localizable", "notices.warning.default_branch", String(describing: p1))
      }
      /// No license was found for these libraries. They will be missing from the file: %@
      internal static func missing(_ p1: Any) -> String {
        return L10n.tr("Localizable", "notices.warning.missing", String(describing: p1))
      }
      /// and %d more
      internal static func more(_ p1: Int) -> String {
        return L10n.tr("Localizable", "notices.warning.more", p1)
      }
      /// Check these licenses before you publish them
      internal static let title = L10n.tr("Localizable", "notices.warning.title")
      internal enum Button {
        /// Cancel
        internal static let cancel = L10n.tr("Localizable", "notices.warning.button.cancel")
        /// Export Anyway
        internal static let export = L10n.tr("Localizable", "notices.warning.button.export")
      }
    }
  }

  internal enum Onboarding {
    /// Search and collect licenses of your libraries and export them into a single spreadsheet file (CSV).
    internal static let subtitle = L10n.tr("Localizable", "onboarding.subtitle")
    /// Welcome to Licenses
    internal static let title = L10n.tr("Localizable", "onboarding.title")
    internal enum PrimaryButton {
      /// Start searching licenses
      internal static let title = L10n.tr("Localizable", "onboarding.primary_button.title")
    }
    internal enum SupportedManifests {
      /// The following package managers are supported:
      internal static let description = L10n.tr("Localizable", "onboarding.supported_manifests.description")
      internal enum Carthage {
        /// Carthage
        internal static let title = L10n.tr("Localizable", "onboarding.supported_manifests.carthage.title")
      }
      internal enum CocoaPods {
        /// CocoaPods
        internal static let title = L10n.tr("Localizable", "onboarding.supported_manifests.cocoa_pods.title")
      }
      internal enum SwiftPm {
        /// Swift PM
        internal static let title = L10n.tr("Localizable", "onboarding.supported_manifests.swift_pm.title")
      }
    }
  }

  internal enum Panel {
    internal enum Open {
      /// Source
      internal static let title = L10n.tr("Localizable", "panel.open.title")
    }
    internal enum Save {
      /// licenses.csv
      internal static let filename = L10n.tr("Localizable", "panel.save.filename")
      /// Destination
      internal static let title = L10n.tr("Localizable", "panel.save.title")
      internal enum Format {
        /// Format:
        internal static let title = L10n.tr("Localizable", "panel.save.format.title")
        internal enum Csv {
          /// All libraries with their versions and licenses, for example for customers or legal teams.
          internal static let hint = L10n.tr("Localizable", "panel.save.format.csv.hint")
          /// Spreadsheet (CSV)
          internal static let title = L10n.tr("Localizable", "panel.save.format.csv.title")
        }
        internal enum Markdown {
          /// A readable file with all license texts, for example for a repository or website.
          internal static let hint = L10n.tr("Localizable", "panel.save.format.markdown.hint")
          /// Markdown
          internal static let title = L10n.tr("Localizable", "panel.save.format.markdown.title")
        }
        internal enum SettingsBundle {
          /// Shows the licenses in the Settings app. Add the file to your Settings.bundle and link it in Root.plist.
          internal static let hint = L10n.tr("Localizable", "panel.save.format.settings_bundle.hint")
          /// Settings.bundle (iOS)
          internal static let title = L10n.tr("Localizable", "panel.save.format.settings_bundle.title")
        }
      }
    }
  }

  internal enum PrivacyPolicy {
    /// Privacy Policy
    internal static let title = L10n.tr("Localizable", "privacy_policy.title")
    /// https://licenses.linkandreas.de/privacy/en/
    internal static let url = L10n.tr("Localizable", "privacy_policy.url")
  }

  internal enum Settings {
    /// Settings
    internal static let title = L10n.tr("Localizable", "settings.title")
    internal enum Tabs {
      internal enum General {
        /// General
        internal static let title = L10n.tr("Localizable", "settings.tabs.general.title")
        internal enum AutomaticLicenseSearch {
          /// Automatic License Search
          internal static let title = L10n.tr("Localizable", "settings.tabs.general.automatic_license_search.title")
        }
      }
      internal enum Token {
        /// Add your personal access token to increase the rate limit of the GitHub API.
        internal static let description = L10n.tr("Localizable", "settings.tabs.token.description")
        /// Please enter your personal access token
        internal static let placeholder = L10n.tr("Localizable", "settings.tabs.token.placeholder")
        /// Github Token
        internal static let title = L10n.tr("Localizable", "settings.tabs.token.title")
      }
    }
  }

  internal enum Toolbar {
    internal enum ExportLicenses {
      /// Export Licenses
      internal static let tooltip = L10n.tr("Localizable", "toolbar.export_licenses.tooltip")
    }
    internal enum FetchLicenses {
      /// Fetch Licenses
      internal static let tooltip = L10n.tr("Localizable", "toolbar.fetch_licenses.tooltip")
    }
    internal enum ImportManifests {
      /// Import Manifests
      internal static let tooltip = L10n.tr("Localizable", "toolbar.import_manifests.tooltip")
    }
    internal enum ToggleMenu {
      /// Toggle Menu
      internal static let tooltip = L10n.tr("Localizable", "toolbar.toggle_menu.tooltip")
    }
  }

  internal enum Website {
    /// Licenses Website
    internal static let title = L10n.tr("Localizable", "website.title")
    /// https://licenses.linkandreas.de/
    internal static let url = L10n.tr("Localizable", "website.url")
  }
}
// swiftlint:enable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:enable nesting type_body_length type_name vertical_whitespace_opening_braces

// MARK: - Implementation Details

extension L10n {
  private static func tr(_ table: String, _ key: String, _ args: CVarArg...) -> String {
    let format = BundleToken.bundle.localizedString(forKey: key, value: nil, table: table)
    return String(format: format, locale: Locale.current, arguments: args)
  }
}

// swiftlint:disable convenience_type
private final class BundleToken {
  static let bundle: Bundle = {
    #if SWIFT_PACKAGE
    return Bundle.module
    #else
    return Bundle(for: BundleToken.self)
    #endif
  }()
}
// swiftlint:enable convenience_type
