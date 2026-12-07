# Pinned XeniOS source and native build

## Upstream source

- Repository: https://github.com/xenios-jp/XeniOS
- Pinned commit: `76d9d58c216d521abc9317c9d6d707f7b8f9bc27`
- License: BSD-3-Clause; preserve upstream notices and disclaimers.
- The source checkout is materialized under `.build/XeniOS` and is intentionally not copied into this repository.

## Build

On a Mac with Xcode and the required native build tools installed, run:

```sh
bash scripts/build-xenios-ios.sh
```

The script checks the host platform and tools, clones or reuses the pinned upstream checkout, checks out the exact commit, initializes all recursive submodules, and invokes the upstream documented command:

```sh
./xb build --target_os=ios --config=debug
```

Set `XENIOS_SOURCE_DIR` to use a different local checkout directory. The script does not install the app on a device, configure signing credentials, or enable JIT.

## Architecture finding

The upstream iOS target is currently an application target (`xenia-app`) in `cmake/ios/App.cmake`. It compiles the iOS Objective-C++ entry point and links the Xenia CPU, GPU/Metal, APU, kernel, VFS, HID, and UI targets directly into the app. The repository does not currently expose a ready-made standalone iOS framework that our SwiftUI target can import.

Therefore, a direct `import XeniOS` or a small Swift Package dependency is not a valid integration. The realistic next engineering step is to treat the pinned XeniOS iOS app as the native host and port X360-iOS product features into its UI, or undertake a substantial upstream refactor to extract a stable engine framework and Objective-C++ API. This project must not claim that its SwiftUI app already embeds the engine.

## Device constraints

Current XeniOS iPhone/iPad documentation specifies iOS/iPadOS 26 and A16-class hardware as the lowest tested tier. Running games also requires a supported JIT setup. This build script only compiles the native upstream project; it does not change those requirements or guarantee a playable game.

## Scope

- This script builds the pinned upstream XeniOS app separately.
- It does not link the C++ engine into `X360-iOS`.
- It does not copy game files, firmware, keys, or proprietary content.
- It does not bypass signing, JIT, license, or platform security requirements.
