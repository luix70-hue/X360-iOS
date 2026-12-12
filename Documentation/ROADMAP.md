# BO2 Zombies development roadmap

## 1. File inspection layer
- [x] Keep bounded ISO-9660 volume and directory metadata readers.
- [x] Keep GDFX volume/directory inspection and candidate `default.xex` discovery.
- [x] Keep XEX2 fixed-header and optional-header parser.
- [x] Keep STFS metadata inspection.
- [x] Keep Xbox 360 content-directory classification for DLC, title updates, and saves.
- [x] Track BO2 title ID `415608C3` in metadata tests.
- [ ] Complete robust, bounded parsing and malformed-file tests.
- [ ] Add a user-facing ISO import/inspection flow connected to the production host.

## 2. Native XeniOS runtime
- [x] Pin upstream XeniOS revision `76d9d58c216d521abc9317c9d6d707f7b8f9bc27`.
- [x] Add a reproducible macOS build script.
- [x] Document native runtime architecture, license, and prerequisites.
- [ ] Build the native iOS app on a compatible macOS/Xcode environment.
- [ ] Verify the build artifact and signing configuration.
- [ ] Apply X360-iOS / BO2 Zombies branding and app icon to the native app target.
- [ ] Integrate the user's legally obtained game-file import workflow with XeniOS virtual filesystem.
- [ ] Confirm JIT availability and launch behavior on supported hardware.
- [ ] Test BO2 boot, Zombies mode, graphics, audio, controls, storage, and stability on physical devices.

## 3. iOS product integration
- [ ] Port only useful library, import, and metadata screens into the native XeniOS host.
- [ ] Remove prototype-only screens after their useful behavior has been ported.
- [ ] Add truthful per-title compatibility and failure reporting.
- [ ] Keep game files local and never bundle or distribute copyrighted game images.

## Constraints
- The Swift package is a metadata/file-inspection layer, not an Xbox 360 CPU or emulator.
- The XeniOS host is not yet built or integrated in this repository's app workflow.
- Current XeniOS documentation requires iOS/iPadOS 26 and lists A16-class hardware as its lowest tested tier. iPhone 12 is below that documented tier; no compatibility or performance guarantee is made.
- Game execution requires JIT and physical-device validation.
- Use only game data and system software the user is legally permitted to use.
