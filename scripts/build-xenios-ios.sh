#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PINNED_XENIOS_COMMIT="76d9d58c216d521abc9317c9d6d707f7b8f9bc27"
XENIOS_DIR="${XENIOS_SOURCE_DIR:-${ROOT_DIR}/vendor/XeniOS}"
BUILD_DIR="${XENIOS_BUILD_DIR:-${XENIOS_DIR}/build-ios}"
OUTPUT_DIR="${XENIOS_OUTPUT_DIR:-${ROOT_DIR}/build/xenios-artifacts}"
IOS_SDK_COMPAT_PATCH="${ROOT_DIR}/patches/xenios/ios-sdk-compat.patch"

fail() {
  echo "error: $*" >&2
  exit 2
}

if [[ "$(uname -s)" != "Darwin" ]]; then
  fail "XeniOS iOS builds require macOS with Xcode."
fi

for tool in git xcodebuild xcrun cmake ninja python3 gh shasum codesign; do
  command -v "${tool}" >/dev/null 2>&1 || fail "required build tool not found: ${tool}"
done

python3 - <<'PY'
import sys
if sys.version_info < (3, 13):
    raise SystemExit(
        "error: XeniOS's macOS build dependencies require Python 3.13+; "
        f"found {sys.version.split()[0]}. Put Python 3.13+ first on PATH."
    )
try:
    import mako, mesonbuild, packaging, yaml
except ImportError as error:
    raise SystemExit(
        f"error: missing Python build dependency ({error.name}). Install with: "
        "python3 -m pip install meson mako pyyaml packaging"
    )
PY

if [[ -n "${XENIOS_SOURCE_DIR:-}" ]]; then
  git -C "${XENIOS_DIR}" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || fail "XENIOS_SOURCE_DIR must point to an existing XeniOS git checkout: ${XENIOS_DIR}"
else
  git -C "${ROOT_DIR}" submodule update --init --recursive vendor/XeniOS
fi

[[ -f "${XENIOS_DIR}/CMakeLists.txt" ]] || fail "XeniOS checkout is missing CMakeLists.txt: ${XENIOS_DIR}"

echo "Checking out pinned XeniOS revision ${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" fetch --no-tags origin "${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" checkout --detach "${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" submodule sync --recursive
# Match the upstream Apple build: skip the unused DirectX shader compiler
# checkout and initialize wxWidgets' nested dependencies explicitly.
cd "${XENIOS_DIR}"
SUBMODULE_PATHS="$(git config -f .gitmodules --get-regexp path | awk '$2 != "third_party/DirectXShaderCompiler" { print $2 }')"
[[ -n "${SUBMODULE_PATHS}" ]] || fail "no XeniOS submodule paths were discovered"
git submodule update --init --depth=1 --jobs "$(sysctl -n hw.ncpu)" ${SUBMODULE_PATHS}
git submodule update --init --recursive --depth=1 --jobs "$(sysctl -n hw.ncpu)" third_party/wxWidgets
cd "${XENIOS_DIR}"

ACTUAL_COMMIT="$(git -C "${XENIOS_DIR}" rev-parse HEAD)"
[[ "${ACTUAL_COMMIT}" == "${PINNED_XENIOS_COMMIT}" ]] || fail "XeniOS checkout mismatch: ${ACTUAL_COMMIT}"

# The pinned upstream source uses iOS 27 external-display accessory types.
# Older installed SDKs (including the iOS 26 SDK) cannot parse those symbols,
# even though the code is guarded by @available at runtime. Compile that
# optional feature only when the SDK declares the API.
[[ -f "${IOS_SDK_COMPAT_PATCH}" ]] || fail "missing iOS SDK compatibility patch: ${IOS_SDK_COMPAT_PATCH}"
if git -C "${XENIOS_DIR}" apply --reverse --check "${IOS_SDK_COMPAT_PATCH}" >/dev/null 2>&1; then
  echo "XeniOS iOS SDK compatibility patch is already applied"
else
  git -C "${XENIOS_DIR}" apply --check "${IOS_SDK_COMPAT_PATCH}" \
    || fail "iOS SDK compatibility patch no longer matches the pinned XeniOS source"
  git -C "${XENIOS_DIR}" apply "${IOS_SDK_COMPAT_PATCH}"
  echo "Applied XeniOS iOS SDK compatibility patch"
fi

cd "${XENIOS_DIR}"

# Fetch the native launcher databases and the shader tools required by the
# iOS CMake configuration. These are upstream xb subcommands at this revision.
echo "Fetching XeniOS data repositories"
./xb fetchdata

echo "Downloading the pinned Slang shader compiler"
./xb slang

echo "Preparing Apple's Metal Shader Converter"
./xb msc

# Upstream's iOS target is configured directly with CMake; 'xb setup' configures
# the host macOS build and does not select the iOS SDK.
echo "Installing Apple's Metal Toolchain required by the iOS Metal backend"
for attempt in 1 2 3 4 5; do
  if xcodebuild -downloadComponent MetalToolchain; then
    break
  fi
  if [[ "${attempt}" -eq 5 ]]; then
    fail "Apple MetalToolchain download failed after 5 attempts"
  fi
  sleep $((attempt * 20))
done

echo "Building the host shader compiler required by the iOS target"
HOST_BUILD_DIR="${XENIOS_HOST_BUILD_DIR:-${XENIOS_DIR}/build-host}"
mkdir -p "${HOST_BUILD_DIR}"
HOST_BUILD_DIR="$(cd "${HOST_BUILD_DIR}" && pwd)"
cmake -S . -B "${HOST_BUILD_DIR}" -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build "${HOST_BUILD_DIR}" --target xenia-shader-cc
HOST_SHADER_COMPILER="$(find "${HOST_BUILD_DIR}" -type f -name xenia-shader-cc -perm -u+x -print -quit)"
[[ -n "${HOST_SHADER_COMPILER}" ]] || fail "xenia-shader-cc was not produced"
export XENIA_SHADER_CC="${HOST_SHADER_COMPILER}"

echo "Downloading and verifying Apple's iOS Metal Shader Converter library"
MSC_IOS_DIR="${XENIOS_MSC_IOS_DIR:-${ROOT_DIR}/build/metal-shader-converter-ios}"
mkdir -p "${MSC_IOS_DIR}"
gh release download ios-4.0.3 \
  --repo xenios-jp/metal-shader-converter \
  --pattern libmetalirconverter.dylib \
  --dir "${MSC_IOS_DIR}" \
  --clobber
MSC_IOS_LIBRARY="${MSC_IOS_DIR}/libmetalirconverter.dylib"
echo "bd6b729dcbde133a511d95130eb4d287a1e18b4170453f8b350e78a20bfc37aa  ${MSC_IOS_LIBRARY}" | shasum -a 256 -c -
codesign --verify --strict "${MSC_IOS_LIBRARY}"
xcrun vtool -show-build "${MSC_IOS_LIBRARY}" | grep -q "platform IOS" \
  || fail "Metal Shader Converter library is not built for iOS"

echo "Configuring the arm64 iOS device build"
mkdir -p "${BUILD_DIR}/lto-objects"
cmake -S . -B "${BUILD_DIR}" \
  -G "Ninja Multi-Config" \
  -DCMAKE_EXE_LINKER_FLAGS="-Wl,-object_path_lto,${BUILD_DIR}/lto-objects" \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_SYSROOT=iphoneos \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=26.0 \
  -DCMAKE_CONFIGURATION_TYPES=Release \
  -DXENIA_BUILD_IOS_TRACE_APP=OFF \
  -DXENIA_IOS_COMPATIBILITY_DATA_DIR="${XENIOS_DIR}/build/data_repos/game-compatibility" \
  -DXENIA_IOS_HOST_SHADER_COMPILER="${XENIA_SHADER_CC}" \
  -DXENIA_IOS_SHADER_CONVERTER_LIBRARY="${MSC_IOS_LIBRARY}"

echo "Building the native XeniOS iOS application"
cmake --build "${BUILD_DIR}" --config Release --target xenia-app

# Apply the X360-iOS product name to the native host bundle before packaging.
# This changes bundle metadata only; upstream engine and launcher code stay intact.
APP_DIR="${BUILD_DIR}/bin/iOS/Release"
APP_BUNDLE="$(find "${APP_DIR}" -maxdepth 1 -type d -name '*.app' -print -quit)"
[[ -n "${APP_BUNDLE}" ]] || fail "native iOS app bundle not found in ${APP_DIR}"
INFO_PLIST="${APP_BUNDLE}/Info.plist"
[[ -f "${INFO_PLIST}" ]] || fail "native app Info.plist not found: ${INFO_PLIST}"
for KEY in CFBundleDisplayName CFBundleName; do
  /usr/libexec/PlistBuddy -c "Delete :${KEY}" "${INFO_PLIST}" >/dev/null 2>&1 || true
  /usr/libexec/PlistBuddy -c "Add :${KEY} string X360-iOS" "${INFO_PLIST}"
done

echo "Packaging the X360-iOS-branded native host as an ad-hoc-signed IPA"
tools/build_apple_release.sh \
  --out "${OUTPUT_DIR}" \
  --config release \
  --ios-build-dir "${BUILD_DIR}" \
  --ios-bundle-id com.luix70hue.x360ios

NATIVE_IPA="${OUTPUT_DIR}/xenios_ios_iphone_ipad.ipa"
[[ -f "${NATIVE_IPA}" ]] || fail "native IPA was not created: ${NATIVE_IPA}"
mv "${NATIVE_IPA}" "${OUTPUT_DIR}/X360-iOS-native.ipa"

echo "X360-iOS native IPA build and packaging commands completed."
echo "The IPA uses the native XeniOS host with X360-iOS bundle branding; SwiftUI prototype features are not merged into it yet."
