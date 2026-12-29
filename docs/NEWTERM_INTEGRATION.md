# NewTerm 3 Beta integration

This branch adds the upstream [NewTerm](https://github.com/hbang/NewTerm) project as a pinned submodule at `ThirdParty/NewTerm`.

The integration is deliberately a companion target. The main project in this repository is LiveContainer, while NewTerm is a separate iOS application with its own Xcode targets, Swift Package dependencies, login helper, terminal renderer, and `libiosexec` backend. Copying a downloaded `.deb` into the LiveContainer bundle would not make those targets part of the app and would leave the bundle internally inconsistent.

## What the branch provides

- The NewTerm source is pinned to commit `cf74efb27e65a5cc7021c317c18d26b3e5cc6cb3`.
- `.github/workflows/newterm-build.yml` validates the pinned source on `ubuntu-24.04`, then builds the upstream `NewTerm (iOS)` scheme on `macos-26` with Xcode 26.4.
- The workflow archives with signing disabled, packages `NewTerm.app` into an unsigned IPA, checks the required app resources, and uploads a SHA-256 checksum.
- The upstream Apache-2.0 license remains with the submodule.

## Runtime expectation

NewTerm is a jailbreak terminal. Its normal device configuration expects a jailbreak-provided shell and rootless paths such as `/var/jb`; an unsigned IPA installed on stock iOS or through SideStore is not a substitute for the Chariz package and should not be expected to provide a working shell.

This branch does not add kernel offsets, sandbox patches, cross-process injection, or a hidden privilege path. It only adds the independently buildable NewTerm source and packaging path.

## Building the actual `.deb`

The upstream project already contains the Theos packaging rules. On a Mac with Theos configured, run:

```sh
cd ThirdParty/NewTerm
ROOTLESS=1 make package
```

That step is intentionally kept separate from the unsigned IPA workflow because a `.deb` is a jailbreak package and its final staging/signing environment must match the target jailbreak. The CI workflow verifies the source build without claiming that an unsigned IPA is installable on a particular device.
