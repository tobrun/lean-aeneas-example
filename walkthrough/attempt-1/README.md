# Attempt 1: capping each coupon

This is the agent's first implementation, preserved to show the self-correction step.
Nothing here ships.

- `src/discounts.rs` - the Rust the agent wrote first.
- `lean/Checkout/Proofs.lean` - the proof attempt Lean rejects.
- `lean/Checkout/Refutation.lean` - a machine-checked proof that this attempt violates the approved spec.

`make demo-failure` from the repository root copies the project to `build/attempt-1/`, swaps these files in, and runs the normal pipeline on them.

The bug: each coupon is capped at 50% of the product price, but the sum of the coupons is not.
An order of 100.00 with two 40% coupons gets 80.00 off.
