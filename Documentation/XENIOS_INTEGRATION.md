# XeniOS engine integration plan

## Decision

X360-iOS will reuse the native XeniOS/Xenia implementation rather than
attempting to recreate the Xbox 360 CPU, GPU, audio, kernel, and virtual
filesystem in Swift. The Swift project remains useful as a prototype for
library management, metadata inspection, and DLC organization.

Upstream: https://github.com/xenios-jp/XeniOS
Pinned source revision: `76d9d58c216d521abc9317c9d6d707f7b8f9bc27`.
See [the pinned build instructions](XENIOS_UPSTREAM.md).

## Architecture findings

XeniOS is an Apple-focused C++ fork of Xenia. Its documented architecture
includes a PowerPC-to-ARM64 JIT pipeline, a Xenos GPU command processor with a
Metal backend, XMA audio decoding, Xbox kernel/XAM high-level emulation, and a
virtual filesystem for ISO, XEX, ZAR, and XContent/STFS/SVOD/GOD containers.

The upstream iOS CMake target is an application (`xenia-app`), not a ready-made
iOS framework. Its iOS entry point is Objective-C++ and it links the Xenia CPU,
GPU/Metal, APU, kernel, VFS, HID, and UI targets directly into the app.
Consequently, a Swift `import` or simple package dependency cannot integrate
the engine. A genuine framework extraction would be a substantial upstream
refactor.

**Chosen first integration path:** build and pin the upstream XeniOS iOS app as
the native host, then port X360-iOS features (library organization, metadata
views, and DLC workflow) into that host. Keep the Swift backend contract as a
possible future boundary if the engine is later extracted into a stable API.

## Source checkout

The pinned upstream repository is now recorded as a Git submodule at `vendor/XeniOS`, using revision `76d9d58c216d521abc9317c9d6d707f7b8f9bc27`. This keeps the upstream implementation linked as source instead of copying thousands of files into this repository. The build script initializes that submodule recursively before building. The submodule reference is source reuse only; it does not mean the engine is linked into the SwiftUI app.

## Build path added

`scripts/build-xenios-ios.sh` now:
- Requires macOS, Xcode, CMake, Ninja, Python 3.13+, and the documented Python build modules (`meson`, `mako`, `pyyaml`, `packaging`).
- Initializes the pinned `vendor/XeniOS` submodule (or accepts an existing checkout through `XENIOS_SOURCE_DIR`), verifies the exact pinned commit, and initializes recursive submodules.
- Fetches upstream launcher data repositories and prepares Slang and Apple's Metal Shader Converter using the pinned `xb` commands.
- Configures the actual iOS device target directly with CMake (`CMAKE_SYSTEM_NAME=iOS`, arm64, iPhoneOS SDK, iOS 26.0), builds `xenia-app`, and invokes the upstream IPA packaging script.
- Allows the build and output directories to be overridden with `XENIOS_BUILD_DIR` and `XENIOS_OUTPUT_DIR`.

This follows the pinned upstream tree's documented CMake iOS path; it has **not yet been executed on a Mac**. Even if it builds successfully, the IPA is currently the native XeniOS host with its original branding. X360-iOS SwiftUI features have not yet been merged into that host.

## Platform constraints

- This repository's existing SwiftUI target currently declares iOS 15.
- Current XeniOS iPhone/iPad documentation requires iOS/iPadOS 26 and lists
  A16-class hardware as its lowest tested tier.
- Running games requires JIT setup; app installation alone is not enough.
- XeniOS is experimental; title compatibility and performance vary.
- Do not claim compatibility with older iPhones without physical-device tests.

## Integration sequence

1. [x] Pin the upstream XeniOS revision and review its build/dependency graph.
2. [x] Add a reproducible script for the upstream iOS debug build.
3. [x] Expand the native build script to use the documented native iOS CMake and IPA packaging pipeline (execution on a Mac remains pending).
4. [ ] Run the native build on a Mac and capture actual build results.
5. [ ] Decide whether to port our SwiftUI features into the XeniOS host or
   extract the Xenia engine targets into a reusable framework.
6. [ ] Implement a real native bridge only after the upstream API boundary is
   defined; do not ship a placeholder as if it were an engine.
7. [ ] Reconcile iOS deployment target, JIT requirements, entitlements, memory
   limits, signing, and supported devices.
8. [ ] Port library metadata, cover art, and DLC organization without claiming
   DLC is installed until the actual content pipeline is implemented.
9. [ ] Validate startup, shutdown, storage, graphics, audio, and compatibility
   on physical devices using legally obtained content.

## Licensing and provenance

XeniOS documents BSD-3-Clause licensing. Any source or binary distribution
derived from it must retain the applicable copyright notice, conditions, and
disclaimer. Record the exact upstream commit and all local modifications.

## Not implemented yet

- The upstream C++ engine is not linked into the current SwiftUI target.
- No Objective-C++ engine bridge has been implemented.
- The build script has not been run on a Mac in this environment.
- No game execution, DLC extraction/installation, or device compatibility is
  claimed by this integration work.


## Native feature reuse findings

A source-level review of the pinned revision confirmed that the iOS host already
contains native implementations for game discovery and library storage
(`ios_game_library.*`, `ios_game_library_store.*`), document importing
(`ios_document_import_coordinator.*`), game artwork
(`ios_game_art.*`), per-game actions
(`ios_game_actions_view_controller.*`), and installed content
(`ios_game_content_view_controller.*`, `ios_content_management.*`).

In particular, its content manager distinguishes DLC (`00000002`) from title
updates (`000B0000`), reads package metadata and title IDs, installs or links
packages into a title-specific content directory, lists installed items, and
supports removal. Our current Swift prototype only classifies paths and does
not perform those operations. See
[the native feature port map](XENIOS_FEATURE_PORT_MAP.md).

This changes the UI strategy: retain XeniOS's native library, import,
artwork, controls, settings, and DLC pipeline as the functional foundation.
Apply X360-iOS branding and presentation around those native systems rather
than porting placeholder SwiftUI sheets as if they were working emulator
features.


## First performance milestone (iPhone 12)

Performance targets are acceptance criteria, not current capabilities:

1. **Boot milestone:** one legally obtained, known-compatible title reaches gameplay on the native XeniOS host; record title, build SHA, iOS version, and JIT configuration.
2. **10 FPS milestone:** sustain at least 10 rendered frames per second during a repeatable 5-minute gameplay capture, reporting average FPS, 1% low, frame-time graph, thermal state, and memory pressure.
3. **60 FPS milestone:** only target titles/scenes that can sustain 16.67 ms frame time; profile CPU/JIT, GPU/Metal, shader compilation, audio, and storage separately. Do not claim a blanket 60 FPS target for all Xbox 360 games.
4. **Regression gate:** every performance result must include device model, OS, title/build identity, graphics settings, and a reproducible scene. Simulator results do not count as iPhone 12 results.

The SwiftUI prototype's screen refresh rate is not emulator FPS. Until the native engine is running a game, this project has no meaningful game-FPS measurement.
