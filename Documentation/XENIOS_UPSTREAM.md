# Pinned XeniOS source and native build

## Upstream source

- Repository: https://github.com/xenios-jp/XeniOS
- Pinned commit: `76d9d58c216d521abc9317c9d6d707f7b8f9bc27`
- License: BSD-3-Clause; preserve upstream notices and disclaimers.
- The source checkout is a Git submodule at `vendor/XeniOS`.

## Build

On a compatible Mac with Xcode and the required native build tools installed, run:

```sh
bash scripts/build-xenios-ios.sh
```

The script initializes the pinned submodule, verifies the exact upstream commit, applies the local compatibility patch in `patches/xenios/ios-sdk-compat.patch`, installs/prepares the upstream shader and data dependencies, configures the arm64 iOS device target with CMake, builds `xenia-app`, and packages the native host as an ad-hoc-signed IPA. The patch compile-time guards the optional iOS 27 external-display scene-accessory API so an iOS 26 SDK does not attempt to compile symbols it does not declare; external-display accessory registration is omitted on older SDKs.

A manual GitHub Actions workflow is also available at `.github/workflows/xenios-native-build.yml`. It uses the standard `macos-26` runner (not a paid larger runner) and is triggered manually from the Actions tab. GitHub account minute quotas and runner availability may still apply.

The script does not install the app on a device, configure a developer signing identity, or enable JIT.

## Architecture finding

The upstream iOS target is currently an application target (`xenia-app`) in `cmake/ios/App.cmake`. It compiles the iOS Objective-C++ entry point and links the Xenia CPU, GPU/Metal, APU, kernel, VFS, HID, and UI targets directly into the app. The repository does not currently expose a ready-made standalone iOS framework that our SwiftUI target can import.

Therefore, a direct `import XeniOS` or a small Swift Package dependency is not a valid integration. The realistic path is to use the pinned XeniOS iOS app as the native host and port X360-iOS product features into its UI, or undertake a substantial upstream refactor to extract a stable engine framework and Objective-C++ API. The separate SwiftUI app does not embed the engine.

## Device constraints

Current XeniOS iPhone/iPad documentation specifies iOS/iPadOS 26 and A16-class hardware as the lowest tested tier. Running games also requires a supported JIT setup. A successful build alone does not guarantee a playable game, and an iPhone 12 (A14) is below the documented tested hardware tier.

## Scope

- The native workflow builds the upstream XeniOS app with X360-iOS bundle branding.
- It does not link the C++ engine into the separate SwiftUI prototype.
- It does not copy game files, firmware, keys, or proprietary content.
- It does not bypass signing, JIT, license, or platform security requirements.
- It does not establish that Black Ops II boots; that requires a successful on-device test with legally obtained game data.
