# X360-iOS — BO2 Zombies focus

An experimental iPhone-focused Xbox 360 emulator project, currently targeting the user's legally obtained Call of Duty: Black Ops II game data and Zombies mode.

> **Status: not playable yet.** The current Swift app does not boot Xbox 360 games. The native XeniOS host has not yet been built, integrated, or validated on an iPhone.

## Technical direction

Use the pinned native [XeniOS/Xenia](Documentation/XENIOS_UPSTREAM.md) implementation as the actual emulator runtime. Do not recreate Xenon CPU execution, GPU rendering, audio, kernel services, or JIT in the Swift metadata package.

The SwiftUI prototype is separate from the native XeniOS host. The production path is to build and brand the XeniOS native iOS app, then integrate the file-library and BO2-focused workflows into that host.

## Branding

- BO2 Zombies icon artwork: [`Branding/BO2-Zombies-II-icon.jpg`](Branding/BO2-Zombies-II-icon.jpg). It is prepared as the app-icon artwork; this repository does not yet contain an Xcode app project or asset catalog to wire it into the signed native bundle.

## Kept in this repository

- Bounded ISO-9660 and GDFX disc metadata/directory readers.
- XEX2 header parser and candidate executable discovery.
- STFS metadata reader and Xbox 360 content-directory scanner.
- BO2 title-ID metadata recognition (`415608C3`).
- Load-plan models that report missing execution stages.
- Pinned XeniOS source revision and reproducible macOS build script.
- Native build workflow and Swift metadata tests.

The incomplete Swift PowerPC interpreter, CPU topology container, and toy guest-memory model were removed because they are not the real Xbox 360 runtime and could give a false impression that games can execute.

## Device and build constraints

The XeniOS documentation currently requires iOS/iPadOS 26 and lists A16-class hardware as its lowest tested tier. An iPhone 12 uses A14, so it is below that documented test tier; compatibility and performance are unknown and cannot be promised. Running games also requires a supported JIT setup.

The standard GitHub-hosted macOS runner may be subject to account minute quotas and availability. This project must not switch to a paid larger runner without the user's approval.

## Legal and compatibility notes

Use only game files and system software you are legally permitted to use. The app may inspect a user-provided file, but an extension, ISO directory, XEX candidate, or matching title ID does not prove the content is valid or executable. No copyrighted game images are distributed by this repository.

## Build and test

Run the Swift metadata tests with:

```sh
swift test
```

Build the pinned native XeniOS iOS host on a compatible Mac using [the build guide](Documentation/XENIOS_UPSTREAM.md) and `scripts/build-xenios-ios.sh`.
