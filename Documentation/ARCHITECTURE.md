# BO2-focused architecture

## Real emulator runtime

X360-iOS uses the pinned native [XeniOS/Xenia](XENIOS_UPSTREAM.md) project as its intended Xbox 360 runtime. XeniOS owns the Xenon CPU/JIT, Xenos GPU/Metal renderer, audio, kernel/HLE services, virtual filesystem, and title execution. This Swift package is not a substitute CPU or emulator.

The native XeniOS host is not yet built or connected to this SwiftUI prototype. Until that integration is completed and tested on hardware, the app cannot boot an Xbox 360 title.

## Swift support layer

The remaining `X360Core` package is limited to file inspection and metadata preparation:

- ISO-9660 volume and directory metadata.
- GDFX volume and directory inspection, including candidate `default.xex` discovery.
- XEX2 fixed-header and optional-header parsing.
- STFS metadata inspection.
- Xbox 360 content-directory classification for DLC, title updates, and saved games.
- Explicit load-plan blockers so recognizing a file is never confused with executing it.

These readers do not authenticate or decrypt commercial disc content, validate all container trust data, extract every executable format, map an executable into guest memory, or start a game.

## BO2 identification

The BO2 content title ID tracked by the metadata scanner is `415608C3`. Recognizing this ID or a DLC folder is only a metadata match; it does not establish that the game, a title update, or a DLC package is valid or compatible.

## Design principles

1. Keep actual CPU/GPU/audio/kernel execution in the upstream native emulator.
2. Keep file inspection separate from game execution.
3. Add parsing behavior only with bounded reads, tests, and documented assumptions.
4. Never describe a placeholder, file signature, or title ID match as a bootable game.
5. Use only game files and system software the user is legally permitted to use.
