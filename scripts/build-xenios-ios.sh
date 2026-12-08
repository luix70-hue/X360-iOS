#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PINNED_XENIOS_COMMIT="76d9d58c216d521abc9317c9d6d707f7b8f9bc27"
XENIOS_DIR="${XENIOS_SOURCE_DIR:-${ROOT_DIR}/vendor/XeniOS}"

fail() {
  echo "error: $*" >&2
  exit 2
}

if [[ "$(uname -s)" != "Darwin" ]]; then
  fail "XeniOS iOS builds require macOS with Xcode."
fi

for tool in git xcodebuild xcrun cmake ninja python3; do
  command -v "${tool}" >/dev/null 2>&1 || fail "required build tool not found: ${tool}"
done

python3 - <<'PY'
import sys
if sys.version_info < (3, 14):
    raise SystemExit(
        "error: XeniOS's documented macOS build dependencies require Python 3.14+; "
        f"found {sys.version.split()[0]}. Put Python 3.14 first on PATH."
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
  if [[ ! -d "${XENIOS_DIR}/.git" ]]; then
    fail "XENIOS_SOURCE_DIR must point to an existing XeniOS git checkout: ${XENIOS_DIR}"
  fi
else
  git -C "${ROOT_DIR}" submodule update --init --recursive vendor/XeniOS
fi

[[ -f "${XENIOS_DIR}/xb" ]] || fail "XeniOS checkout is missing xb: ${XENIOS_DIR}"

echo "Checking out pinned XeniOS revision ${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" fetch --no-tags origin "${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" checkout --detach "${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" submodule sync --recursive
git -C "${XENIOS_DIR}" submodule update --init --recursive

ACTUAL_COMMIT="$(git -C "${XENIOS_DIR}" rev-parse HEAD)"
[[ "${ACTUAL_COMMIT}" == "${PINNED_XENIOS_COMMIT}" ]] || fail "XeniOS checkout mismatch: ${ACTUAL_COMMIT}"

cd "${XENIOS_DIR}"

# These are documented upstream prerequisites; running only 'xb build' skips
# the Slang and Apple Metal Shader Converter setup required by CMake.
echo "Downloading the pinned Slang shader compiler"
./xb slang

echo "Preparing the Apple Metal Shader Converter"
./xenia-build.py msc

echo "Configuring the native iOS build"
./xb setup --target_os=ios

echo "Building the upstream XeniOS iOS application"
./xb build --target_os=ios --config=debug

echo "XeniOS native iOS build command completed."
echo "This builds the upstream XeniOS app separately; it does not yet package or link it into X360-iOS."
