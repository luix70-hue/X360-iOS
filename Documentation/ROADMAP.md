# Development roadmap

## Stage 1 — Core scaffolding
- [x] Swift package and automated test target
- [x] Initial PowerPC state model with 32 general-purpose registers
- [x] Bounds-checked guest memory with big-endian 32-bit access
- [x] GitHub Actions workflow running `swift test`

## Stage 2 — CPU research and execution
- [ ] Document the Xbox 360 Xenon CPU architecture from reliable references
- [x] Add initial instruction decoding with focused unit tests
- [x] Add bounded PowerPC execution driver with instruction budgets and explicit stop reasons
- [x] Implement a starter instruction subset including immediate arithmetic/logical operations, selected register arithmetic/logical operations, loads/stores, and basic branches; full Xenon verification remains
- [x] Add `xor`, `and`, `nor`, and `eqv` register operations with record-bit CR0 updates
- [x] Add record-bit CR0 updates for `add`, `subf`, and `or`
- [x] Add a tested three-core / six-hardware-thread topology and independent starter thread-state containers (scheduler and parallel execution remain unimplemented)
- [x] Add starter carry-in arithmetic instructions (`adde`, `subfe`, `addze`, `subfze`); validate semantics with automated tests
- [x] Track the XER carry flag for `addic` / `addic.` and test CR0 record behavior
- [ ] Investigate VMX128 separately; do not assume standard AltiVec is identical

## Stage 3 — System components
- [ ] Define the console memory map from documented sources
- [x] Add metadata-only game-file inspection for ISO, XEX, GOD, CON, LIVE, and PIRS extensions (up to a configurable 400 GiB limit)
- [x] Detect Xbox 360 GDFX disc filesystem markers at the upstream-documented candidate offsets and validate root-directory bounds (metadata only)
- [x] Read bounded GDFX directory trees, resolve Windows-1252 filenames, and discover `default.xex` without extracting or executing it
- [x] Parse fixed XEX2 header metadata at an embedded offset within a GDFX disc image
- [x] Separate CON/LIVE/PIRS package files from standalone games in the iOS library (container contents remain unverified)
- [x] Recognize Xbox 360 content directory markers for DLC (`00000002`), title updates (`000B0000`), and saved games (`00000001`), and capture the adjacent title ID when present
- [x] Parse fixed STFS header fields (signature label, content type, and title ID) with bounded reads; this is metadata only
- [ ] Validate STFS block tables, hashes, signatures, and license/trust state without bypasses
- [x] Add bounded XEX2 fixed-header and optional-header parser, including file-streaming read path
- [x] Add common multi-format load-plan model with explicit blockers for XEX, ISO, GOD and STFS
- [x] Parse ISO9660 primary volume metadata using bounded descriptor reads
- [x] Validate ISO volume geometry and ensure the root directory extent stays inside the declared volume
- [x] Parse ISO9660 directory records and locate `.xex` candidates using bounded traversal; extraction and validation remain pending
- [ ] Add streaming/container validation
- [x] Extend flat guest-memory test buffer with checked byte-range and big-endian 64-bit access
- [ ] Add GPU command and audio subsystem interfaces
- [ ] Add guest exception, interrupt, and device models

## Stage 4 — iOS application prototype
- [x] Add initial SwiftUI startup screen, dashboard, game shelf and file importer
- [x] Persist imported file references with app-local bookmarks
- [ ] Verify installation on a physical iPhone
- [ ] Measure performance on real supported Apple hardware

## Stage 5 — XeniOS native integration
- [x] Research XeniOS architecture, license, and documented iOS prerequisites
- [x] Define a future Swift backend boundary and test its disconnected state
- [x] Pin upstream XeniOS revision `76d9d58c216d521abc9317c9d6d707f7b8f9bc27`
- [x] Add a reproducible macOS script to build the pinned upstream iOS target
- [ ] Run the upstream native build on a Mac and verify output
- [ ] Choose the native-host porting path or extract a reusable Xenia engine framework
- [x] Map the pinned native library, file-import, artwork, per-game actions, storage, and DLC-management implementations
- [ ] Port X360-iOS branding and selected presentation into the native host while preserving its working engine-backed flows
- [ ] Implement a real Objective-C++ bridge only if a stable framework boundary is created
- [ ] Reconcile iOS 26, JIT, entitlements, signing, memory, and hardware constraints
- [ ] Validate graphics, audio, storage, startup, shutdown, and title compatibility on devices

## Scope and limitations

This repository remains an experimental project, not a working Xbox 360
emulator. The Swift core contains foundational structures and metadata readers.
The XeniOS source is pinned and can be fetched/built with the new script, but
its C++ engine is not linked into our SwiftUI app. No game execution or DLC
installation is claimed. Compatibility and performance require physical-device
validation.
