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
- [x] Separate CON/LIVE/PIRS package files from standalone games in the iOS library (container contents remain unverified)
- [x] Recognize Xbox 360 content directory markers for DLC (00000002), title updates (000B0000), and saved games (00000001), and capture the adjacent title ID when present
- [x] Parse fixed STFS header fields (signature label, content type, and title ID) with bounded reads; this is metadata only
- [ ] Validate STFS block tables, hashes, signatures, and license/trust state without bypasses
- [x] Add bounded XEX2 fixed-header and optional-header parser, including file-streaming read path
- [x] Add common multi-format load-plan model with explicit blockers for XEX, ISO, GOD and STFS
- [x] Parse ISO9660 primary volume metadata (volume ID, size, block size, root directory extent/size) using bounded descriptor reads; this does not validate Xbox-specific filesystem content
- [x] Parse ISO9660 directory records, read the root directory with a configurable size cap, and locate `.xex` candidates using bounded directory traversal; executable extraction and validation remain pending
- [ ] Add streaming/container validation; extension recognition alone does not prove a file is a valid game
- [x] Extend flat guest-memory test buffer with checked byte-range and big-endian 64-bit access
- [ ] Add GPU command and audio subsystem interfaces
- [ ] Add guest exception, interrupt, and device models

## Stage 4 — iOS application
- [x] Add initial SwiftUI startup screen, dashboard, profile header, game shelf, selected-game panel and file importer
- [x] Persist imported file references with app-local bookmarks
- [ ] Create an Xcode app project and verify installation on a physical iPhone
- [ ] Measure performance on real supported Apple hardware
- [ ] Investigate signing, packaging, and iOS platform constraints

## Scope and limitations
This repository is an experimental research project, not a working Xbox 360
emulator. It currently contains foundational data structures and a small, incomplete PowerPC instruction interpreter. It cannot
boot the Xbox 360 dashboard or run commercial games. Compatibility, accuracy,
and performance must be demonstrated by tests rather than assumed.
