# X360-iOS

**X360-iOS** is an experimental, open-source research project exploring the foundations required for an Xbox 360 emulator written in Swift.

> **Status: very early prototype.** This repository does not currently boot the Xbox 360 system or run commercial games. The code is an educational starting point, not a usable emulator.

## Current scope

- A small Swift package that can be built and tested on supported Apple platforms.
- An initial model of 64-bit PowerPC general-purpose registers and selected CPU state.
- An experimental interpreter for a limited instruction subset: `mulli`, `addi`, `addis`, `addic`, `addic.`, `ori`, `oris`, `xori`, `xoris`, `andi.`, `andis.`, `add`, `subf`, `or`, `xor`, `and`, `nor`, `eqv` (with partial record-bit handling), `lwz`, `stw`, unconditional `b`/`bl`, partial `bc`/`bclr`, and `mfspr`/`mtspr` access to LR and CTR.
- Bounds-checked guest memory with big-endian 32-bit reads and writes.\n- Metadata-only recognition of common Xbox 360 file extensions (ISO, XEX, GOD, CON, LIVE, PIRS), with a configurable 400 GiB size ceiling; this does not validate or run game data.
- Unit tests for register state, big-endian memory, selected arithmetic/logical instructions, and basic control flow.

## Important technical reality

The Xbox 360 uses a custom multi-core Xenon CPU, a complex GPU, audio hardware, memory-mapped devices, and a substantial system software stack. A real emulator needs accurate CPU instruction execution, timing, graphics, audio, storage, and system services. The CPU interpreter is only a small starting subset; it is not yet a complete Xenon implementation. GPU, audio, timing, memory-mapped devices, and system services are not implemented. The file inspector only reads metadata and filename extensions; it does not prove that a file is a valid Xbox 360 game or make it playable. A 400 GiB file cannot fit on an iPhone 12's internal storage, so external storage would be necessary.

An iPhone 12 is a constrained target for this scale of emulation. Building the project on GitHub does not by itself install or run an app on an iPhone; an iOS app build and signing workflow will be needed later.

## Repository layout

- `Sources/X360Core/` — experimental emulator-core building blocks.
- `Tests/X360CoreTests/` — automated tests.
- `Documentation/ROADMAP.md` — staged development plan.\n- `iOSApp/` — initial SwiftUI dashboard prototype (not yet an installable Xcode project).

## Build and test

With Swift 5.9 or newer:

```sh
swift test
```

## Legal and preservation notes

This project does not include Xbox 360 firmware, copyrighted game data, keys, or proprietary SDK material. Use only software and system files you are legally permitted to use.

## Next milestones

See [the roadmap](Documentation/ROADMAP.md).
