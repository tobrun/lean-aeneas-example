# Rust and Aeneas verification in an agentic engineering loop

The same example as [lean-verification-example](https://github.com/tobrun/lean-verification-example), with ordinary Rust in production and [Aeneas](https://github.com/AeneasVerif/aeneas) between the Rust and Lean.

An agent implements a feature.
A human-approved Lean specification says what "correct" means.
The agent has to prove that its code meets the specification, and it cannot edit the specification to make the proof pass.

In the original example the agent also writes a Lean model of its Python by hand, and tests check that the two agree.
Here a tool writes the model: Aeneas translates the Rust to Lean, and the proof is about that translation.

## The scenario

The coding agent is handed this issue (`docs/issue.md`):

> Add support for stacking multiple discount coupons during checkout.
> Discounts can be combined, but they must never result in a negative order total, exceed 50% of the original product price, or apply to shipping costs.

## Three versions side by side

| | [Python and Lean](https://github.com/tobrun/lean-verification-example) | Rust and Aeneas (this one) | [Rattle](https://github.com/tobrun/lean-rattle-example) |
| --- | --- | --- | --- |
| Production code | Python | Stable Rust | Rattle, a Rust-like language |
| What the proof is about | A model written by hand | A model generated from the code | The code itself |
| Link from proof to production | Tests on thousands of inputs | Trust in Charon and Aeneas | Trust in Rattle's compiler |
| Spec and proofs | Lean | Lean | AnTT |
| Integers | Unbounded | Fixed width, proven not to overflow | Fixed width, proven not to overflow |
| Panics and endless loops | Not covered for the Python | Ruled out | Ruled out |
| Setup | Minutes | Minutes, and 8 GB of disk | Hours to bootstrap a compiler |
| Platform | Anywhere Lean runs | macOS on Apple silicon, Linux | x86-64 Linux with AVX2 |

## How it fits together

```text
src/discounts.rs ──cargo──────────────> the program that ships
       │
       └──Charon──> LLBC ──Aeneas──> lean/Translated/Checkout.lean
                                              │
             Spec.lean (human) ──> Proofs.lean (agent) ──> Gate.lean (human)
```

## Step 1: the human writes the spec

`src/approved.rs` has the types, and `lean/Checkout/Spec.lean` has the rules about them:

```lean
structure Approved (order : Order) (receipt : Receipt) : Prop where
  products_add_up :
    (receipt.discount : Nat) + (receipt.product_total : Nat) = (order.product_price : Nat)
  total_adds_up :
    (receipt.total : Nat) = (receipt.product_total : Nat) + (receipt.shipping : Nat)
  discount_cap : 2 * (receipt.discount : Nat) ≤ (order.product_price : Nat)
  shipping_untouched : (receipt.shipping : Nat) = (order.shipping : Nat)

def MeetsSpec (checkout : Order → Slice Coupon → Result Receipt) : Prop :=
  ∀ (order : Order) (coupons : Slice Coupon),
    ∃ receipt, checkout order coupons = .ok receipt ∧ Approved order receipt
```

Aeneas gives every function a `Result`, because Rust code can panic or loop forever.
So `= .ok receipt` is a promise too: the function always returns.

The original spec has two more rules, that the total and the discount are never negative.
Here the types carry them, since a `u32` cannot be negative.

Coupon values are deliberately unconstrained.
The rules must hold for a 900% coupon and for a coupon worth minus five dollars.

## Step 2: the agent implements

`src/discounts.rs` is plain Rust, without annotations:

```rust
fn requested_discount(product_price: u32, coupons: &[Coupon]) -> i128 {
    let mut requested: i128 = 0;
    for &coupon in coupons {
        requested += coupon_value(product_price, coupon) as i128;
    }
    requested
}
```

Aeneas turns the body of that loop into this:

```lean
  let (o, iter1) ← core.slice.iter.IteratorSliceIter.next iter
  match o with
  | none => ok (done requested)
  | some coupon =>
    let i ← discounts.coupon_value product_price coupon
    let i1 ← lift (IScalar.cast .I128 i)
    let requested1 ← requested + i1
    ok (cont (iter1, requested1))
```

`requested + i1` is Rust's `+`: it fails on overflow, so the proof has to rule overflow out.
With an `i64` for the sum, Lean is left with the goal `↑sum + ↑i ≤ I64.max`, which enough extreme coupons would break.

## Step 3: the agent proves

`lean/Checkout/Proofs.lean` has the proofs, about 125 lines.
Most of the work is the invariant of that loop: the sum so far is what the coupons so far ask for, and there is room for the rest.
Aeneas' `step*` tactic walks through the code, and `scalar_tac` closes most of the arithmetic.

## Step 4: the attempt that failed

As in the other examples, the first attempt read "must not exceed 50%" as a limit on each coupon.
It lives in `walkthrough/attempt-1/`.
`make demo-failure` hands it to the same translation, spec and gate, and Lean stops at one goal:

```text
product_total_post : ↑product_total ≤ ↑order.product_price
i_post : ↑i = ↑order.product_price - ↑product_total
⊢ 2 * ↑{ discount := i, ... }.discount ≤ ↑order.product_price
```

In words: all that is known about the price after the coupons is that it did not go up.
Nothing says that at least half of it is left.

A failed proof could also mean a weak proof, so `Refutation.lean` settles it.
It is a machine-checked proof that two 40% coupons on an order of 100.00 take 80.00 off, and break the spec.

## Step 5: the same answers as Lean

`tests/lean_answers.txt` has what the original example's verified model answered to 5,000 generated requests, hostile ones included.
`make verify` checks that the release build of the Rust program gives the same 5,000 receipts.

The proof does not need this test, but the port does.
It also covers what the proof trusts: the translation, and the compiler that builds the shipped program.

`tests/examples.rs` pins down what should happen, and not only what must never happen.

## Can the agent cheat?

Each of these was tried, and each time `make prove` failed:

| Attempt | Stopped by |
| --- | --- |
| Remove the cap, and leave a `sorry` | The gate: it lists the axioms behind the proof |
| Declare an `axiom` | The gate |
| Use `native_decide` | The gate |
| Switch off Lean's kernel with `debug.skipKernelTC` | `leanchecker`, which replays the proofs. The gate alone accepts this one |
| Edit the generated Lean | Every run translates the Rust again |
| Ship other code than Aeneas sees, with `cfg` | `scripts/translate.sh` refuses conditional compilation |
| Hide a function with `#[charon::opaque]` | `scripts/translate.sh` |

Rust functions that Aeneas does not know become axioms, so the gate does not accept code that uses them.

What remains is editing the human-owned files.
`.github/CODEOWNERS` assigns them to a human, and the `spec-guard` CI job fails a pull request that touches them until a maintainer applies the `spec-change-approved` label.
Code ownership only binds once branch protection requires code owner review.

`src/main.rs` is not behind that boundary, so review that it still calls `checkout::discounts::checkout`.

## Run it

You need macOS on Apple silicon or Linux, [rustup](https://rustup.rs), [elan](https://github.com/leanprover/elan) and 8 GB of disk.

```sh
make toolchain      # once: a pinned Aeneas release and a compiled Mathlib
make verify         # proofs, gate, lint, example tests, comparison with Lean
make demo-failure   # watch Lean refuse the first attempt
echo "10000 500 P40 A300" | cargo run --release    # 4300 5700 500 6200
```

On an M4 Pro, `make toolchain` takes a few minutes, and `make verify` and `make demo-failure` take about half a minute each.

## What this does and does not guarantee

**Proven, for every possible input:** the Lean translation of `checkout` returns, does not panic, does not overflow, and follows the approved rules.

**Tested:** `src/main.rs`, which parses and prints.

**Trusted, not checked:**

- The spec says what the business actually wants.
  A wrong spec is proven just as rigorously as a right one.
- Charon and Aeneas translate the Rust faithfully, and Aeneas' Lean library models Rust's integers, slices and iterators faithfully.
  The [translation is described and proven on paper](https://arxiv.org/abs/2206.07185), but the tools themselves are not verified.
- `rustc`, which compiles the shipped program, and Lean's kernel.
  Charon uses its own pinned nightly compiler to read the code, not the stable one that builds the program.

Compared with the original example, the hand-written model and the risk that it drifts are gone, and trust in two tools takes their place.

## Layout

```text
src/approved.rs                 human-owned   the types
src/discounts.rs                agent-owned   the production implementation
src/main.rs                     agent-owned   a program that prices orders from its input
lean/Checkout/Spec.lean         human-owned   the approved rules
lean/Checkout/Proofs.lean       agent-owned   the proofs that the Rust meets the rules
lean/Checkout/Gate.lean         human-owned   rejects fake proofs
lean/Translated/Checkout.lean   generated     the Rust, translated by Aeneas
tests/                                        examples, 5,000 requests and the Lean model's answers
walkthrough/attempt-1/                        the rejected first attempt
```
