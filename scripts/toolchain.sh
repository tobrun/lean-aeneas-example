#!/usr/bin/env bash
# Installs the pinned Aeneas release into .aeneas/: Charon, Aeneas and its prebuilt Lean library.
# The checksums are part of the pin, because everything that is proven rests on these binaries.
set -euo pipefail
cd "$(dirname "$0")/.."

release="nightly-2026.12.23-6aaefc2"

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)
    platform="macos-aarch64"
    checksum="9d3c748f3ced12a468cac58221611346c91f437c9c243be039d177ca45a45f12" ;;
  Linux-aarch64)
    platform="linux-aarch64"
    checksum="84902d8e688ea2325ddb6c20e591610ecaee6b419b6439fc205c36077bc3515c" ;;
  Linux-x86_64)
    platform="linux-x86_64"
    checksum="cbbae7f09a6f5d4c32faf0f6a6ab62ab0b249f576a09bab44f4c0368f964b2dc" ;;
  *)
    echo "Aeneas has no prebuilt release for $(uname -s) $(uname -m)." >&2
    exit 1 ;;
esac

if [[ "$(cat .aeneas/release 2>/dev/null)" == "${release}" ]]; then
  echo "Aeneas ${release} is already installed."
else
  mkdir -p build
  archive="build/aeneas-${platform}.tar.gz"
  curl --fail --location --silent --show-error --output "${archive}" \
    "https://github.com/AeneasVerif/aeneas/releases/download/${release}/aeneas-${platform}.tar.gz"
  echo "${checksum}  ${archive}" | shasum -a 256 --check
  rm -rf .aeneas
  mkdir .aeneas
  tar -xzf "${archive}" -C .aeneas
  rm "${archive}"
  echo "${release}" > .aeneas/release
fi

# Aeneas' Lean library builds on Mathlib. Fetch the modules it imports, already compiled.
grep -rhoE '^(public |meta |private )*import (all )?Mathlib[A-Za-z0-9_.]*' .aeneas/backends/lean --include='*.lean' \
  | awk '{print $NF}' | sort -u | xargs lake exe cache get

# The stable Rust that builds the program, and the nightly that Charon reads it with. Installing them
# here keeps the parallel jobs of `make verify` from installing the same toolchain at once.
rustup toolchain install
.aeneas/charon print-sysroot
