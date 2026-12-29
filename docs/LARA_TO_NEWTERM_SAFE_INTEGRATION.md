# Safe Lara-f2 integration guide for NewTerm

This guide is for adding a user-space feature layer to NewTerm. It is not a jailbreak or sandbox-bypass guide.

Do not copy or expose Lara's kernel offsets, kernel read/write transport, sandbox patches, RemoteCall/process injection, persistence, platform-application entitlements, or no-container entitlements. Those parts are outside this integration and are not something I can provide instructions for.

## 1. Start from the branch

```sh
git clone --recurse-submodules https://github.com/NightVibes33/Test.git
cd Test
git switch temp/newterm-beta
git submodule update --init --recursive
```

The relevant layout is:

```text
Test/
├── LiveContainer/                 # existing main project
├── ThirdParty/NewTerm/            # pinned upstream NewTerm project
├── SwiftSourcePlayground/         # existing overlay/test package
└── docs/
```

NewTerm is a separate iOS application. Do not copy a downloaded `.deb` into `LiveContainer.app`; that does not add NewTerm's Xcode targets, Swift packages, login helper, resources, or terminal backend to the app.

## 2. Create a user-space adapter

Add a new folder to the NewTerm iOS target, for example:

```text
ThirdParty/NewTerm/App/UI/Lara/
├── LaraUserSpaceProvider.swift
├── LaraUserSpaceViewController.swift
└── LaraUserSpaceViewModel.swift
```

Keep the boundary narrow. A safe adapter can report capabilities and work with files the app already owns or the user explicitly selected:

```swift
import Foundation

struct LaraUserSpaceCapabilities: Sendable {
    let canReadImportedFiles: Bool
    let canWriteAppOwnedFiles: Bool
}

protocol LaraUserSpaceProviding: Sendable {
    func capabilities() async -> LaraUserSpaceCapabilities
    func readAppOwnedFile(named name: String) async throws -> Data
    func writeAppOwnedFile(_ data: Data, named name: String) async throws
}

struct AppOwnedLaraUserSpaceProvider: LaraUserSpaceProviding {
    private let root: URL

    init(fileManager: FileManager = .default) throws {
        root = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
    }

    func capabilities() async -> LaraUserSpaceCapabilities {
        LaraUserSpaceCapabilities(
            canReadImportedFiles: true,
            canWriteAppOwnedFiles: true
        )
    }

    func readAppOwnedFile(named name: String) async throws -> Data {
        let url = try safeURL(for: name)
        return try Data(contentsOf: url)
    }

    func writeAppOwnedFile(_ data: Data, named name: String) async throws {
        let url = try safeURL(for: name)
        try data.write(to: url, options: .atomic)
    }

    private func safeURL(for name: String) throws -> URL {
        guard !name.isEmpty, !name.contains(".."), !name.contains("/") else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        return root.appendingPathComponent(name, isDirectory: false)
    }
}
```

This example deliberately stays inside NewTerm's own app-owned directory. If you add a file importer, use security-scoped URLs and keep access alive only for the operation. Do not turn arbitrary path strings into a host-filesystem escape hatch.

## 3. Add the UI without changing the shell backend

NewTerm's terminal screen is UIKit-based. Add a separate `LaraUserSpaceViewController` or SwiftUI hosting controller, then open it from an ordinary NewTerm toolbar/menu action.

Keep `Common/Controllers/SubProcess.swift` and `Common/Controllers/TerminalController.swift` responsible for the terminal session. The user-space adapter should not call kernel APIs, change process credentials, inject into another process, or rewrite the shell path.

Recommended flow:

```text
NewTerm toolbar action
        ↓
LaraUserSpaceViewController
        ↓
LaraUserSpaceViewModel
        ↓
LaraUserSpaceProviding
        ↓
app-owned or user-imported files only
```

## 4. Add files to the Xcode target

In `ThirdParty/NewTerm/NewTerm.xcodeproj`:

1. Add the `App/UI/Lara` group to the `NewTerm (iOS)` target.
2. Add the Swift files to the target's Compile Sources phase.
3. Add any images or strings to the NewTerm app target's Copy Bundle Resources phase.
4. Do not add new private entitlements.
5. Leave NewTerm's existing `libiosexec` linkage and Swift Package dependencies unchanged.

If you edit the project file by hand, verify that the files appear under the `NewTerm (iOS)` target rather than only in the navigator.

## 5. Build and verify

Resolve the upstream packages and build the separate NewTerm target:

```sh
cd ThirdParty/NewTerm
xcodebuild -resolvePackageDependencies \
  -project NewTerm.xcodeproj \
  -scheme 'NewTerm (iOS)'

xcodebuild archive \
  -project NewTerm.xcodeproj \
  -scheme 'NewTerm (iOS)' \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath "$PWD/build/NewTerm.xcarchive" \
  ARCHS=arm64 \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=''
```

Verify the archive contains `NewTerm.app/Info.plist`, `Themes.plist`, `bell.m4a`, and `NewTermLoginHelper`. The branch workflow performs those checks automatically.

For the upstream jailbreak package, use the upstream Theos packaging path in the correct target environment:

```sh
ROOTLESS=1 make package
```

An unsigned IPA is not a replacement for a correctly staged jailbreak `.deb`, and a `.deb` is not a way to embed NewTerm into LiveContainer.

## 6. Acceptance checklist

- The NewTerm submodule remains pinned and clean.
- Lara UI/status code is isolated under `App/UI/Lara`.
- No kernel offsets or exploit transport are copied into NewTerm.
- No private entitlement is added to the app target.
- App-owned file operations reject path traversal.
- The adapter works with imported/app-owned files without requiring a hidden shell.
- Ubuntu validation passes before the macOS archive job.
- The archive and IPA resource checks pass.
