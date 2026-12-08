#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PINNED_XENIOS_COMMIT="76d9d58c216d521abc9317c9d6d707f7b8f9bc27"
XENIOS_DIR="${XENIOS_SOURCE_DIR:-${ROOT_DIR}/vendor/XeniOS}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: XeniOS iOS builds require macOS with Xcode." >&2
  exit 2
fi

for tool in git xcodebuild xcrun cmake ninja python3; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "error: required build tool not found: ${tool}" >&2
    exit 2
  fi
done

if [[ -n "${XENIOS_SOURCE_DIR:-}" ]]; then
  if [[ ! -d "${XENIOS_DIR}/.git" ]]; then
    mkdir -p "$(dirname "${XENIOS_DIR}")"
    git clone --filter=blob:none https://github.com/xenios-jp/XeniOS.git "${XENIOS_DIR}"
  fi
else
  git -C "${ROOT_DIR}" submodule update --init --recursive vendor/XeniOS
fi

echo "Checking out pinned XeniOS revision ${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" fetch --no-tags origin "${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" checkout --detach "${PINNED_XENIOS_COMMIT}"
git -C "${XENIOS_DIR}" submodule sync --recursive
git -C "${XENIOS_DIR}" submodule update --init --recursive

echo "Building upstream XeniOS iOS target (this is not yet linked to X360-iOS SwiftUI)."
cd "${XENIOS_DIR}"
./xb build --target_os=ios --config=debug

echo "XeniOS native iOS build command completed."
echo "Inspect the upstream build output before attempting packaging or device installation."
