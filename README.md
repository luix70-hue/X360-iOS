# X360-iOS

**X360-iOS** is an experimental iPhone-focused Xbox 360 emulator application project.

> **Status: early prototype.** The SwiftUI app does not currently boot Xbox 360 or run commercial games.

## Project direction

We are reusing the native XeniOS/Xenia project rather than rebuilding the Xbox 360 emulator from scratch in Swift. The upstream source is pinned and a reproducible macOS build script is available in [the XeniOS build guide](Documentation/XENIOS_UPSTREAM.md).

The SwiftUI prototype and XeniOS native host are separate apps; they cannot be combined by simply linking a Swift package. **The selected production architecture is to use XeniOS as the single native app**, because its Objective-C++/UIKit host already owns the C++ engine, Metal renderer, JIT flow, game library, importer, artwork, and DLC manager. The SwiftUI app remains a design/core prototype. The native host build applies the X360-iOS bundle identity; port any additional product-specific screens into that host rather than trying to launch the engine from the prototype.

## Current work

- Initial SwiftUI dashboard, game library, file importer, and DLC-package organization prototype.
- Metadata-only XEX2, ISO9660, and STFS readers.
- Bounded ISO directory traversal and XEX candidate discovery.
- A Swift backend placeholder used for architecture experiments; it is not connected to the native runtime.
- Pinned XeniOS source revision and a macOS build script.

## Important constraints

Current XeniOS iPhone/iPad documentation requires iOS/iPadOS 26 and lists A16-class hardware as its lowest tested tier. Running games also requires JIT setup. XeniOS is experimental and compatibility varies by device and title. The SwiftUI prototype still declares iOS 15; the native XeniOS host follows its own iOS 26 requirements.

Recognizing a file or finding an XEX candidate does not make it executable. DLC markers and package metadata do not mean DLC has been extracted, installed, or activated.

## Repository layout

- `Sources/X360Core/` — experimental Swift core and backend boundary.
- `Tests/X360CoreTests/` — automated tests.
- `Documentation/` — roadmap and native integration notes.
- `scripts/build-xenios-ios.sh` — fetch and build the pinned upstream XeniOS iOS app on macOS, applying X360-iOS bundle naming before IPA packaging.
- `.github/workflows/xenios-native-ios.yml` — manually dispatched native iOS 26 build that uploads the XeniOS-backed IPA separately from the SwiftUI prototype.
- `iOSApp/` — separate SwiftUI design/core prototype, not the production emulator runtime.

## Swift tests

```sh
swift test
```

## Legal notes

Use only game files and system software you are legally permitted to use. Any XeniOS-derived redistribution must preserve BSD-3-Clause notices and disclaimers.
