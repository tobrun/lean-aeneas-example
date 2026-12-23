/-
Why the first proof attempt could never succeed.

A failed proof only says "not proven yet". This file settles the question: it
is a machine-checked proof that the first attempt VIOLATES the approved spec,
with a concrete order as the witness.
-/
import Checkout.Spec

open Aeneas Aeneas.Std Result ControlFlow WP

namespace Checkout
open checkout checkout.approved

/-- A 100.00 order with 5.00 shipping. -/
def witnessOrder : Order := { product_price := 10000#u32, shipping := 500#u32 }

/-- Two coupons that are each individually fine: 40% off, twice. -/
def witnessCoupons : Slice Coupon :=
  .from [.PercentOff 40#i32, .PercentOff 40#i32] (by scalar_tac)

/-- Each of them takes 40.00 off, which is within the cap. -/
@[step]
theorem witness_coupon (c : Coupon) (hc : c = .PercentOff 40#i32) :
    discounts.coupon_discount 10000#u32 c ⦃ d => d.val = 4000 ⦄ := by
  subst hc
  unfold discounts.coupon_discount
  step*
  have hraw : raw.val = 4000 := by simp_all
  have hcap : i2.val = 5000 := by simp [i1_post, i2_post]
  have hmin : i3.val = 4000 := by scalar_tac
  simp [hmin]

/-- Stacked, they take 80.00 off a 100.00 order. -/
theorem witness_discount :
    discounts.checkout witnessOrder witnessCoupons ⦃ receipt => receipt.discount.val = 8000 ⦄ := by
  have hlen : witnessCoupons.val.length = 2 := rfl
  unfold discounts.checkout discounts.checkout_loop
  simp only [SharedSlice.Insts.CoreIterTraitsCollectIntoIteratorSharedIter.into_iter, witnessOrder]
  -- Once per coupon, and once to find that there are no more.
  iterate 3
    unfold loop
    simp [discounts.checkout_loop.body, core.slice.iter.IteratorSliceIter.next, hlen]
  step*
  all_goals rfl

/-- The first attempt does not satisfy the approved rules. -/
theorem checkout_violates_spec : ¬ MeetsSpec discounts.checkout := by
  intro h
  obtain ⟨receipt, returns, approved⟩ := h witnessOrder witnessCoupons
  have hcap := approved.discount_cap
  have hdiscount := witness_discount
  simp_all [witnessOrder]

end Checkout
