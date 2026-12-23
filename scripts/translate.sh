#!/usr/bin/env bash
# Translates the Rust library to lean/Translated/Checkout.lean, with Charon and Aeneas.
set -euo pipefail
cd "$(dirname "$0")/.."

# Aeneas only sees what Charon compiled. Conditional compilation, or an attribute that changes the
# translation, could prove one function and ship another. The library needs neither.
if grep -rnE 'cfg|charon|aeneas|verify::|macro_rules|include!|path *=|extern' src --exclude=main.rs \
    | grep -vE '^[^:]+:[0-9]+:\s*//'; then
  echo "error: the library must compile the same way for Aeneas and for production" >&2
  exit 1
fi

# Start clean, so that nothing stale can be proven.
rm -rf build/checkout.llbc lean/Translated
mkdir -p build
.aeneas/charon cargo --preset=aeneas --dest-file="${PWD}/build/checkout.llbc" -- --lib --quiet
.aeneas/aeneas -backend lean -warnings-as-errors -no-progress-bar -dest lean/Translated build/checkout.llbc
