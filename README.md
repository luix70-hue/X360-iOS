# X360-iOS

**X360-iOS** is an experimental, open-source research project exploring an iPhone-focused Xbox 360 emulator application.

> **Status: early prototype.** This repository does not currently boot the Xbox 360 system or run commercial games. Its Swift core contains research building blocks and metadata readers, not a complete emulator.

## Project direction

Rather than recreate the entire Xbox 360 stack in Swift, X360-iOS is preparing to use the native XeniOS/Xenia engine as its eventual execution backend while retaining its own SwiftUI application, library, import workflow, and content organization.

See [the XeniOS integration plan](Documentation/XENIOS_INTEGRATION.md). A Swift backend boundary and tests have been added, but **the native XeniOS C++ engine is not linked yet**. The app cannot launch games.

## Current scope

- Swift package and initial SwiftUI dashboard prototype.
- Starter PowerPC interpreter and Xenon CPU topology model; not a complete CPU implementation.
- Bounds-checked guest memory.
- Metadata readers and discovery for XEX2, ISO9660, STFS, and common Xbox 360 content directory markers.
- Initial library and DLC-package organization UI; no actual DLC extraction, installation, or activation.
- A tested engine-backend interface designed to isolate a future Objective-C++/C++ XeniOS bridge.

## Important technical reality

A real Xbox 360 emulator needs accurate CPU/JIT execution, GPU, audio, kernel services, timing, memory-mapped devices, and storage. Those components are not implemented by this Swift prototype. Recognizing a file or finding an XEX candidate does not make it executable. A 400 GiB metadata ceiling is not a promise that a 400 GiB game can be stored or run on an iPhone.

XeniOS is itself experimental and has platform requirements that differ from this app's current iOS 15 deployment target. Its current iPhone/iPad documentation specifies iOS/iPadOS 26 and A16-class hardware as its lowest tested tier, and game execution requires JIT setup. These constraints must be reconciled before integration or compatibility claims.

## Repository layout

- `Sources/X360Core/` — experimental core building blocks and backend interface.
- `Tests/X360CoreTests/` — automated tests.
- `Documentation/ROADMAP.md` — staged development plan.
- `Documentation/XENIOS_INTEGRATION.md` — native engine integration design.
- `iOSApp/` — initial SwiftUI dashboard prototype.

## Build and test

With Swift 5.9 or newer:

```sh
swift test
```

## Legal and preservation notes

This project does not include Xbox 360 firmware, copyrighted game data, keys, or proprietary SDK material. Use only software and system files you are legally permitted to use. Any future XeniOS-derived distribution must preserve applicable BSD license notices and disclaimers.

## Next milestones

See [the roadmap](Documentation/ROADMAP.md).
