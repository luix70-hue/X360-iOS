# XeniOS engine integration plan

## Decision

X360-iOS will keep its SwiftUI application, library, file import flow, metadata
inspectors, and DLC organization layer. The long-term execution backend will
be an adapter around the native XeniOS/Xenia engine, rather than a second
complete Xbox 360 emulator written from scratch in Swift.

Upstream project: https://github.com/xenios-jp/XeniOS

XeniOS is an Apple-focused C++ fork of Xenia. Its documented architecture
includes a PowerPC-to-ARM64 JIT pipeline, a Xenos GPU command processor with a
Metal backend, XMA audio decoding, Xbox kernel/XAM high-level emulation, and a
virtual filesystem for ISO, XEX, ZAR, and XContent/STFS/SVOD/GOD containers.

## Important compatibility constraints

- This repository currently targets iOS 15. XeniOS's current iPhone/iPad
  documentation specifies iOS/iPadOS 26 and A16-class hardware as its lowest
  tested tier. These requirements must be reconciled before claiming that the
  engine can run on this app's deployment target or older devices.
- XeniOS game execution requires JIT. Its current setup documentation
  describes device- and OS-dependent runtime setup. The app must report
  missing prerequisites rather than presenting a game as launchable.
- XeniOS is experimental. Compatibility and performance vary by title and
  device; integration does not guarantee that a particular game will boot.
- The native C++ engine is not a Swift Package dependency. A real integration
  needs a pinned upstream revision, build-system integration, an Objective-C++
  bridge, iOS-specific build settings, and physical-device validation.
- Do not copy only the app shell or treat our Swift metadata parser as the
  XeniOS execution engine.

## Integration boundary added in X360-iOS

`Sources/X360Core/EngineBackend.swift` defines:
- `Xbox360EngineBackend`, the backend contract consumed by Swift code.
- `XeniOSNativeBridge`, the Objective-C++/C++ adapter contract.
- `XeniOSEngineBackend`, which delegates only when a native bridge is injected.
- Explicit preparation states: ready, runtime setup required, unsupported,
  and unavailable.

No native bridge is linked yet. The default adapter returns unavailable; it
cannot launch games. Unit tests verify this and verify delegation through a
test bridge.

## Integration sequence

1. Pin and review an upstream XeniOS commit and its BSD-3-Clause notices.
2. Confirm upstream build prerequisites and iOS target settings.
3. Add the native engine as a separately built target or reproducible source
   dependency; do not vendor a moving branch without a pinned revision.
4. Implement a narrow Objective-C++ bridge for initialization, game
   preparation, runtime diagnostics, and shutdown.
5. Connect the bridge to `XeniOSEngineBackend`; keep SwiftUI independent of C++.
6. Reconcile deployment target, JIT requirements, entitlements, memory limits,
   and supported hardware with Apple's signing/runtime rules.
7. Test with homebrew or legally dumped user-owned content, then publish
   per-device and per-title compatibility results.

## Licensing and provenance

XeniOS documents that it inherits the upstream Xenia BSD license. Before
redistributing source or binaries, retain applicable copyright, license, and
disclaimer notices, and do not imply endorsement by upstream contributors.
Record the exact upstream commit and all local modifications.

## Not included yet

- No XeniOS C++ source has been copied or linked into this repository.
- No native Objective-C++ bridge implementation exists yet.
- No JIT setup, kernel, GPU, audio, or game execution has been added by this
  integration scaffold.
- Existing XEX/ISO/STFS readers remain metadata and discovery tools only.
