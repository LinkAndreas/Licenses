<picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/marketing/optimized/logo_dark.png">
    <img src="assets/marketing/optimized/logo_light.png" alt="Licenses: a native macOS app built using SwiftUI and Combine">
</picture>

<p align="center">
    <a href="https://github.com/LinkAndreas/Licenses/releases">
        <img src="https://img.shields.io/badge/Version-1.2.0-003049.svg"
             alt="Version: 1.2.0">
    </a>
    <img src="https://img.shields.io/badge/Swift-5-D62828.svg"
         alt="Swift: 5">
    <img src="https://img.shields.io/badge/Platform-macOS%2012%2B-F77F00.svg"
         alt="Platform: macOS 12 or later">
    <a href="https://github.com/LinkAndreas/Licenses/blob/develop/LICENSE">
        <img src="https://img.shields.io/badge/License-MIT-FCBF49.svg"
              alt="License: MIT">
    </a>
</p>

<p align="center">
  • <a href="#download">Download</a>
  • <a href="#features">Features</a>
  • <a href="#motivation">Motivation</a>
  • <a href="#architecture">Architecture</a>
  • <a href="#development">Development</a>
  • <a href="#credits">Credits</a>
  • <a href="#license">License</a>
  • <a href="https://github.com/LinkAndreas/Licenses/issues">Issues</a>
</p>

# Licenses

Have you ever been asked to put together the list of licenses of all frameworks that are used within your iOS, iPadOS, or macOS app? Manually completing this task quickly becomes tedious but may be required due to legal or customer requests.

To mitigate this issue, I developed **Licenses**, a native macOS app that automates this procedure by collecting and exporting your licenses into a single spreadsheet (CSV) file.

<p align="center">
    <img src="assets/marketing/optimized/licenses.png" alt="The Licenses app, showing a list of libraries and the license of the selected one">
</p>

## Download

- [Mac App Store](https://apps.apple.com/us/app/licenses/id1545822966)
- [Direct download](https://github.com/LinkAndreas/Licenses/releases/latest/download/Licenses.dmg) (`.dmg`, notarized by Apple)

Version 1.2.0 requires macOS 12 or later. See the [version history](https://licenses.linkandreas.de/versions/en/) for
what's new, and [licenses.linkandreas.de](https://licenses.linkandreas.de/) for more about the app.

## Features

- Reads the manifests of SwiftPM (`Package.resolved`), Carthage (`Cartfile.resolved`), and CocoaPods (`Podfile.lock`)
- Looks up the license of the exact version you use on GitHub, and tells you when it had to use the one from the default branch
- Exports all licenses into a single spreadsheet (CSV)
- From version 1.3.0: exports the license texts for the Settings.bundle of an iOS app, or as a Markdown file
- Takes an optional GitHub token for a higher request limit, and keeps it in the keychain

### Licenses in the Settings app

Export the licenses in the format *Settings.bundle (iOS)*, add the file `Acknowledgements.plist` to the Settings.bundle
of your app, and link it in its `Root.plist`:

```xml
<dict>
    <key>Type</key>
    <string>PSChildPaneSpecifier</string>
    <key>Title</key>
    <string>Acknowledgements</string>
    <key>File</key>
    <string>Acknowledgements</string>
</dict>
```

## Motivation

This project aims to explore the capabilities of SwiftUI on the Mac and to examine whether both SwiftUI and Combine are ready to be used in production. I have documented the steps that I took as well as the challenges that I faced when building the project in the following article:

- Building a native macOS app using SwiftUI and Combine ([GitHub](article.md)) ([Medium](https://linkandreas.medium.com/building-a-native-macos-app-using-swiftui-and-combine-ee076d337cef))

## Architecture

*Licenses* uses a redux-inspired architecture, as illustrated below, consisting of Data-, Bloc-, ViewStore- and UI-related components. This way, state changes only occur within the bloc's reducer function, transforming incoming actions as well as the current state to an updated state that is ultimately consumed by the UI.

<p align="center">
    <img src="assets/documentation/optimized/architecture.png"
      width=650>
</p>

Also, side effects are performed by returning publishers from the reducer resulting in additional actions that are sent to the bloc. Hence, asynchronous work is treated similarly to synchronous work in the way that it only affects the state from within the reducer. Thus, the correctness of the reducer and as such the correctness of all state changes becomes testable through unit tests.

Note that blocs are not directly connected to the UI, but rather via view stores that act as the main communication gateway of the view. As a result, domain-specific knowledge is not exposed, but rather gets translated into view-specific models that only include the formatted data that is ready to be shown in the UI. As an example, instead of passing repositories, i.e.,  `[GitHubRepository]`, to the view directly, we can rather pass a list of items, i.e., `[ListItem]`, where each item only consists of UI-related data (e.g., `title` or `subtitle`) and omits any internal data that is repository-specific. Similarly, view actions are translated into domain-specific actions that are forwarded by the view store to the bloc. Excluding business- and domain-specific knowledge out of the view keeps them lean and facilitates simplified previews using mock data in Xcode.

## Development

### Tests

```sh
xcodebuild test -project Licenses.xcodeproj -scheme Licenses -destination 'platform=macOS'
```

Or press ⌘U in Xcode. The tests answer all network requests themselves, so they also run offline. Loading the
Aphrodite package needs Git LFS (`brew install git-lfs`).

### Deploying to App Store Connect

The [Deploy to App Store Connect](.github/workflows/deploy.yml) workflow runs on every merge into `main` and can
also be started manually from the Actions tab. On a self-hosted Mac runner (labels `self-hosted`, `macOS`) with Xcode
and `xcbeautify` installed, it runs the tests, archives the app, and uploads the signed `.pkg` to App Store Connect.
The build number is the number of the run plus 100. It needs these repository settings:

| Kind | Name | Value |
|---|---|---|
| Variable | `TEAM_ID` | Apple Developer team ID |
| Secret | `API_KEY_ID`, `API_KEY_ISSUER_ID` | App Store Connect API key ID and issuer ID |
| Secret | `API_KEY_BASE64` | The API key's `.p8` file, base64-encoded |
| Secret | `MAC_SIGNING_CERTIFICATE_BASE64`, `MAC_SIGNING_CERTIFICATE_PASSWORD` | Apple Distribution certificate as `.p12`, and its password |
| Secret | `MAC_INSTALLER_CERTIFICATE_BASE64`, `MAC_INSTALLER_CERTIFICATE_PASSWORD` | Mac Installer Distribution certificate as `.p12`, and its password |
| Secret | `KEYCHAIN_PASSWORD` | Any password for the temporary CI keychain |
| Secret | `PROVISIONING_PROFILE_BASE64`, `PROVISIONING_PROFILE_NAME` | Mac App Store profile for `de.linkandreas.licenses` |

Encode a file and store it as a secret in one step, for example:

```sh
base64 -i Certificate.p12 | gh secret set MAC_SIGNING_CERTIFICATE_BASE64
```

### Direct download (outside the Mac App Store)

The [Release direct download](.github/workflows/release-direct.yml) workflow runs on the same merges. It has Apple
notarize the app, packs it into `Licenses.dmg`, and attaches that to the GitHub release of the app's version, whose
tag (e.g. `1.2.0`) must be pushed together with the merge. Until the certificate below is stored, the workflow skips
itself. It reuses the API key, `TEAM_ID` and `KEYCHAIN_PASSWORD` from above, plus:

| Kind | Name | Value |
|---|---|---|
| Secret | `DEVELOPER_ID_CERTIFICATE_BASE64`, `DEVELOPER_ID_CERTIFICATE_PASSWORD` | Developer ID Application certificate as `.p12`, and its password |

## Credits

- LicensePlist - Masayuki Ono ([Reference](https://github.com/mono0926/LicensePlist))
- The Composable Architecture - Point-Free ([Reference](https://github.com/pointfreeco/swift-composable-architecture))
- Redux like state Containers in SwiftUI - Swift with Majid ([Reference](https://swiftwithmajid.com/2019/09/18/redux-like-state-container-in-swiftui/))

## License

This project is released under the [MIT License](https://github.com/LinkAndreas/Licenses/blob/develop/LICENSE). See LICENSE for details.
