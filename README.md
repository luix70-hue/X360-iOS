# X360-iOS

**X360-iOS** is an experimental iPhone-focused Xbox 360 emulator application project.

> **Status: early prototype.** The SwiftUI app does not currently boot Xbox 360 or run commercial games.

## Project direction

We are reusing the native XeniOS/Xenia project rather than rebuilding the Xbox 360 emulator from scratch in Swift. The upstream source is pinned and a reproducible macOS build script is available in [the XeniOS build guide](Documentation/XENIOS_UPSTREAM.md).

The upstream C++ engine is **not yet linked** into our SwiftUI app. XeniOS currently builds as its own iOS application, so the next integration stage is to use it as the native host and port our library and DLC-management features into it, or later extract a reusable engine framework.

## Current work

- Initial SwiftUI dashboard, game library, file importer, and DLC-package organization prototype.
- Metadata-only XEX2, ISO9660, and STFS readers.
- Bounded ISO directory traversal and XEX candidate discovery.
- A tested Swift backend boundary for a possible future native bridge.
- Pinned XeniOS source revision and a macOS build script.

## Important constraints

Current XeniOS iPhone/iPad documentation requires iOS/iPadOS 26 and lists A16-class hardware as its lowest tested tier. Running games also requires JIT setup. XeniOS is experimental and compatibility varies by device and title. The existing SwiftUI target still declares iOS 15 and has not been reconciled with these requirements.

Recognizing a file or finding an XEX candidate does not make it executable. DLC markers and package metadata do not mean DLC has been extracted, installed, or activated.

## Repository layout

- `Sources/X360Core/` — experimental Swift core and backend boundary.
- `Tests/X360CoreTests/` — automated tests.
- `Documentation/` — roadmap and native integration notes.
- `scripts/build-xenios-ios.sh` — fetch and build the pinned upstream XeniOS iOS app on macOS, applying X360-iOS bundle naming before IPA packaging.
- `.github/workflows/xenios-native-ios.yml` — manually dispatched native iOS 26 build that uploads the XeniOS-backed IPA separately from the SwiftUI prototype.
- `iOSApp/` — initial SwiftUI prototype.

## Swift tests

```sh
swift test
```

## Legal notes

Use only game files and system software you are legally permitted to use. Any XeniOS-derived redistribution must preserve BSD-3-Clause notices and disclaimers.
