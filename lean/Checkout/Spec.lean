/-
HUMAN-OWNED SPECIFICATION - protected by CODEOWNERS.

This file is the approved, mathematical statement of what "correct" means for
coupon stacking at checkout. It is the translation of the GitHub issue in
`docs/issue.md` into precise properties.

It is about the Rust types in `src/approved.rs`, which are human-owned too.
Agents may not change this file to make an implementation pass. Any edit here
requires human review.

All money is in integer cents.
-/
import Translated.Checkout

open Aeneas.Std (Slice Result)

namespace Checkout
open checkout.approved

/--
The approved business rules, for one order and its receipt.

`↑` reads a fixed-width Rust integer as a mathematical one, so nothing in here
can wrap around. The rules only add, because subtraction of natural numbers
stops at zero and could hide a bug.
-/
structure Approved (order : Order) (receipt : Receipt) : Prop where
  /-- The receipt adds up: the reported discount is the discount actually applied. -/
  products_add_up :
    (receipt.discount : Nat) + (receipt.product_total : Nat) = (order.product_price : Nat)
  /-- The total is what is charged for the products and for shipping. -/
  total_adds_up :
    (receipt.total : Nat) = (receipt.product_total : Nat) + (receipt.shipping : Nat)
  /-- Issue rule 2: the combined discount never exceeds 50% of the product price. -/
  discount_cap : 2 * (receipt.discount : Nat) ≤ (order.product_price : Nat)
  /-- Issue rule 3: discounts never apply to shipping costs. -/
  shipping_untouched : (receipt.shipping : Nat) = (order.shipping : Nat)

/-
Issue rule 1, no negative order total, and the rule added during spec review of
the Lean example, no negative discount, need no line of their own: `u64` and
`u32` have no negative values.
-/

/--
What the shipped function has to do, for every order and every list of coupons:
return, without a panic or an endless loop, a receipt that follows the rules.
-/
def MeetsSpec (checkout : Order → Slice Coupon → Result Receipt) : Prop :=
  ∀ (order : Order) (coupons : Slice Coupon),
    ∃ receipt, checkout order coupons = .ok receipt ∧ Approved order receipt

end Checkout
