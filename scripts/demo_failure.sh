#!/usr/bin/env bash
# Hands the agent's first attempt to the same translation, spec and gate as the shipped code, in a
# scratch copy of the project. Succeeds when the 50% rule, and nothing else, refuses it.
set -euo pipefail
cd "$(dirname "$0")/.."

copy="build/attempt-1"
rm -rf "${copy}"
mkdir -p "${copy}/.lake"
cp -R Cargo.toml Cargo.lock src lean lakefile.toml lake-manifest.json lean-toolchain scripts "${copy}"
cp -R walkthrough/attempt-1/{src,lean} "${copy}"
ln -s "${PWD}/.aeneas" "${copy}/.aeneas"
ln -s "${PWD}/.lake/packages" "${copy}/.lake/packages"
cd "${copy}"

scripts/translate.sh

echo "== The refutation: Lean accepts a proof that attempt 1 breaks the spec."
lake build Checkout.Refutation

echo "== The gate: Lean refuses attempt 1."
if lake build Checkout.Gate > gate.log 2>&1; then
  echo "unexpected: the first attempt was accepted" >&2
  exit 1
fi
cat gate.log
# Exactly one open goal, and it is the cap: twice the discount is at most the product price.
if [[ "$(grep -c "^error: lean/" gate.log)" != 1 ]] || ! grep -qE "^⊢ 2 \* .*\.discount ≤" gate.log; then
  echo "unexpected: it failed for another reason" >&2
  exit 1
fi
echo
echo "The gate refused the first attempt because of the 50% rule, as expected."
