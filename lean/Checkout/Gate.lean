/-
HUMAN-OWNED VERIFICATION GATE - protected by CODEOWNERS.

This is what CI actually checks. The build fails unless:

1. `checkout::discounts::checkout`, as Aeneas translated it from the Rust that
   ships, is proven to satisfy `Checkout.MeetsSpec`, and
2. that proof rests only on Lean's three standard axioms.

Point 2 rejects `sorry`, a custom `axiom` and `native_decide`. It also rejects
Rust that Aeneas could not translate: such a function becomes an axiom, and
every proof about its callers then depends on it.
-/
import Lean
import Checkout.Proofs

/-- The gate: the shipped Rust function meets the approved spec. -/
theorem gate : Checkout.MeetsSpec checkout.discounts.checkout :=
  Checkout.checkout_meets_spec

open Lean Elab Command in
run_cmd do
  let allowed := [``propext, ``Classical.choice, ``Quot.sound]
  let offending := (← liftCoreM <| collectAxioms ``gate).toList.filter (!allowed.contains ·)
  unless offending.isEmpty do
    throwError "the gate is not a real proof, it depends on: {offending}"
