# LiveContainer + Swift Playground

This repository starts from the official [LiveContainer](https://github.com/LiveContainer/LiveContainer) source pinned as a submodule. The overlay adds a **Swift Playground** tab to that real app.

The playground imports or edits a `.swift` file, checks it with Swift's parser, interprets an allowlisted SwiftUI subset, and renders supported controls with native SwiftUI. Imported source is not compiled or loaded as machine code; unsupported Swift constructs show diagnostics. This is an educational prototype, not a general Swift runtime.

Clone with submodules:

```sh
git clone --recurse-submodules https://github.com/NightVibes33/Test.git
```

GitHub Actions tests the interpreter, applies the overlay to the pinned LiveContainer checkout, archives the iOS app unsigned, and uploads `LiveContainer-unsigned-ipa`. An Apple signing profile is required to install the IPA.

## NewTerm 3 Beta test branch

The `temp/newterm-beta` branch also pins the upstream [NewTerm 3 Beta](https://github.com/hbang/NewTerm) project under `ThirdParty/NewTerm`. Its separate workflow builds an unsigned NewTerm IPA and verifies the app bundle. NewTerm remains a companion jailbreak application; it is not copied into or silently merged with the LiveContainer app. See [docs/NEWTERM_INTEGRATION.md](docs/NEWTERM_INTEGRATION.md) for the build and `.deb` packaging notes.

For a user-space Lara-to-NewTerm handoff, read [docs/LARA_TO_NEWTERM_FOLLOWUP.md](docs/LARA_TO_NEWTERM_FOLLOWUP.md) and [docs/LARA_TO_NEWTERM_SAFE_INTEGRATION.md](docs/LARA_TO_NEWTERM_SAFE_INTEGRATION.md).
