# Agent instructions

This repository proves its Rust checkout pricing against a human-approved Lean specification, with Aeneas.

## What you may change

- `src/discounts.rs` - the production implementation.
- `lean/Checkout/Proofs.lean` - the proofs that it meets the spec.
- `src/main.rs` - the program around it.
- `tests/` and `walkthrough/` - tests and the walkthrough.

## What you may not change

- `src/lib.rs` and `src/approved.rs` - the approved types.
- `lean/Checkout/Spec.lean` - the approved business rules.
- `lean/Checkout/Gate.lean` - the check that the proofs are real.
- The Cargo, Lake and toolchain files, `Makefile`, `scripts/` and `.github/` - the pipeline itself.

These files are human-owned.
`lean/Translated/` is generated, so never edit it by hand.
If a proof fails, the implementation is wrong or the proof is incomplete.
Fix the implementation or the proof.
Never weaken a rule, add an `axiom`, leave a `sorry`, or hide code from Aeneas to get a green build.
If you believe the spec itself is wrong, stop and ask a human.

## The loop

1. Change the Rust in `src/discounts.rs`.
2. Run `make prove`. It translates the Rust again, and Lean shows each goal that it could not close.
3. If a goal is false, fix the Rust. If it is true, repair `lean/Checkout/Proofs.lean`.
4. Run `make verify`, and commit the new `lean/Translated/` with your change.

A failing proof is information about the implementation, so read the goal Lean could not close before changing anything.

Aeneas has guides for agents in [`documentation/skills/`](https://github.com/AeneasVerif/aeneas/tree/main/documentation/skills).
