# ZenMobile — regular Cronus Zen companion for iPhone

A SwiftUI companion with a stock-iOS runtime target of iOS 18+, an official Zen Studio Live WebKit workspace and local controller / accessory diagnostics. No proprietary application source is bundled, and no device commands are inferred or sent. This is not an official Collective Minds application.

## What works by design (verify CI and hardware separately)

- Observe accessories iOS exposes through ExternalAccessory and their advertised protocol names. This is not generic USB enumeration.
- Observe real GameController connections and read extended gamepad controls, including axes, triggers and supported buttons.
- Load the official Studio workspace, with explicit loading and recovery states, origin-restricted native capability responses and an on-page bridge self-test.
- Keep eight offline slot notes and edit imported GPC source *as local text*. Export profile, source text, or sanitized diagnostic JSON. No scripts are compiled or programmed.
- Persist a local appearance setting. No credentials, device IDs, telemetry, or remote device bridge are collected.

## Direct PROG-port conclusion

The intended wired setup is iPhone USB-C to regular Zen PROG. The manufacturer labels the official Studio Live application as not supporting iOS. Apple's public APIs do not establish a general raw USB HID route on iPhone. Observed accessories and controller input do not prove programming access. No actual programming transport, device information, settings writes, slot writes, firmware updates or backups are claimed. Settings, remapping and firmware operations must use the manufacturer's supported desktop workflow. Sideload signing cannot grant restricted entitlements or raw hardware access.

## Source and platform investigation

- [Manufacturer Studio Live](https://zenstudio.collectivemindsstore.com/) describes Chromium desktop support, including programming, monitoring and firmware workflows. [Official downloads](https://collectivemindsstore.com/pages/downloads/) explicitly lists Studio Live as not supporting iOS.
- [Cronus controller testing](https://guide.cronus.support/controller-testing) distinguishes PROG programming from the CONSOLE/PC controller connection. [Apple-device guide](https://guide.cronus.support/apple) discusses controller use, not a stock iPhone programming interface. [Firmware guidance](https://guide.cronus.support/step1-update-firmware) uses the official updater and the documented hardware bootloader/port; it is not invoked by this app. Official help entry: https://guide.cronus.support/; official firmware URL: https://cronus.support/fw.
- [ExternalAccessory](https://developer.apple.com/documentation/externalaccessory), [EASession](https://developer.apple.com/documentation/externalaccessory/easession): MFi/accessory manufacturer protocols must be available and authorized. No published Zen MFi programming protocol was established.
- [GameController](https://developer.apple.com/documentation/gamecontroller): provides mapped controller input, not arbitrary HID reports or USB configuration endpoints.
- [USBDriverKit](https://developer.apple.com/documentation/usbdriverkit) supports macOS and eligible M-series iPads, not iPhone. Even the iPad route needs appropriate driver approval/entitlements and real compatibility testing.
- CoreBluetooth exposes BLE services, not a USB endpoint. Network.framework is a network transport, not a USB host driver. No documented programming BLE or network endpoint was found for the regular Zen; no Zen LINK assumptions.
- [WKScriptMessageHandlerWithReply](https://developer.apple.com/documentation/webkit/wkscriptmessagehandlerwithreply): native Promise replies are supported, but a shim does not make an unsupported physical capability available. The app reports native browser API presence and does not install fabricated navigator.hid / navigator.usb objects.

## Existing implementations reviewed

| Project | Practical boundary | License / reuse decision |
|---|---|---|
| [adriweb/safari-webusb](https://github.com/adriweb/safari-webusb) | Safari extension and macOS native libusb/IOHID companion; project explicitly excludes iOS targets. | LGPL-2.1-or-later, not embedded |
| [OpenPolyfill/WebHID](https://github.com/OpenPolyfill/WebHID) | Firefox extension plus local desktop daemon; requires host HID permissions, not available as a stock iPhone transport. | Not embedded; no license reliance |
| [libusb/hidapi](https://github.com/libusb/hidapi) | Desktop/native HID backends; upstream's advertised platforms do not include iPhone. | Not embedded; no license reliance |
| [google/web-serial-polyfill](https://github.com/google/web-serial-polyfill) | Web Serial over an already available WebUSB interface, not a native USB driver. | Not embedded |
| [usbipd-win](https://github.com/dorssel/usbipd-win) | USB sharing from a separate Windows host. It cannot capture the iPhone's directly attached PROG port and does not implement a Zen programming contract. | Not embedded |
| [UTM iOS](https://docs.getutm.app/installation/ios/) | Stock iOS versions do not grant USB sharing by emulating a desktop OS; extra USB sharing is described for limited TrollStore devices. | Not embedded |

No guessed device protocol, USB exploit, jailbreak, remote daemon or nonpublic entitlement is included. Use the official Studio Live in an actual supported desktop Chromium browser when device programming is required. The iPhone companion's local profile is not a device backup.

## Build

The branch's dedicated workflow uses the [official Xcode 27 runner image](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) with macOS 27. XcodeGen generates the project (build-only tool, [MIT](https://github.com/yonaskolb/XcodeGen/blob/master/LICENSE)). The app uses Apple SDK frameworks and an original local Swift package, with no shipped external code dependency. The icon is original. The branch-only skip in the pre-existing LiveContainer workflow prevents unrelated CI execution on ZenMobile pushes; main is untouched.

From macOS with Xcode and XcodeGen installed:
```sh
cd ZenMobile
swift test --package-path Core
xcodegen generate
xcodebuild -project ZenMobile.xcodeproj -scheme ZenMobile -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

The workflow checks the bundle ID and arm64 slice, tests the ZIP and publishes the unsigned IPA plus SHA-256. Sign with a valid developer profile using your usual supported sideload workflow. No special entitlement is requested.

## Verification matrix

| Check | Method / state |
|---|---|
| Core origin policy, request validation, capability truth, profile encoding, diagnostics | Swift unit tests in CI |
| Native build and archive integrity | Xcode and IPA validation in CI |
| On-device launch / iOS 18–27 | Not tested here |
| Official Studio page rendering / native reply | Instrumented in app; run on physical iPhone in Studio tab and inspect Diagnostics |
| Real controller connect, input and disconnect | Physical controller test required |
| Regular Zen PROG discovery or read/write | Not established/supported on stock iPhone |
| Firmware/slots/settings persistence | Not implemented; requires verified supported transport |

No passing compile or mock self-test proves hardware compatibility.
