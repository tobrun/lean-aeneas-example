/-
The agent's first proof attempt. Lean REJECTS this file, see `make demo-failure`.

Every rule but one goes through. The 50% cap does not: nothing bounds what is
left after ALL coupons, and the goal that Lean shows says so.
-/
import Checkout.Spec

open Aeneas Aeneas.Std Result ControlFlow WP

namespace Checkout
open checkout checkout.approved

/-- What `raw.max(0).min((product_price / 2) as i64) as u32` comes to. -/
theorem discount_capped (price : U32) (raw i i2 i3 : I64) {i1 : U32}
    (hi : i = core.cmp.impls.OrdI64.max raw 0#i64) (hi1 : i1.val = price.val / 2)
    (hi2 : i2 = UScalar.hcast .I64 i1) (hi3 : i3 = core.cmp.impls.OrdI64.min i i2) :
    2 * (IScalar.hcast .U32 i3).val ≤ price.val := by
  have hcap : i2.val = i1.val := by
    simpa [lift, hi2] using UScalar.hcast_inBounds_spec .I64 i1 (by scalar_tac)
  have hcast : (IScalar.hcast .U32 i3).val = i3.val := by
    simpa [lift] using IScalar.hcast_inBounds_spec .U32 i3 (by scalar_tac)
  scalar_tac

/-- Each individual coupon is capped. This part is true, and Lean accepts it. -/
@[step]
theorem coupon_discount_spec (price : U32) (c : Coupon) :
    discounts.coupon_discount price c ⦃ d => 2 * d.val ≤ price.val ⦄ := by
  unfold discounts.coupon_discount
  have hprice : (UScalar.hcast .I64 price).val = price.val := by
    simpa [lift] using UScalar.hcast_inBounds_spec .I64 price (by scalar_tac)
  cases c with
  | AmountOff cents => step*; exact discount_capped price _ _ _ _ i_post i1_post i2_post i3_post
  | PercentOff percent =>
    have : -2 ^ 63 ≤ (price.val : Int) * percent.val ∧ (price.val : Int) * percent.val < 2 ^ 63 := by
      have hp : price.val < 2 ^ 32 := by scalar_tac
      have hl : -2 ^ 31 ≤ percent.val := by scalar_tac
      have hh : percent.val < 2 ^ 31 := by scalar_tac
      constructor <;> nlinarith
    step*
    exact discount_capped price _ _ _ _ i_post i1_post i2_post i3_post

/-- The loop only ever lowers the price. Also true, also accepted. -/
@[step]
theorem checkout_loop_spec (price : U32) (coupons : Slice Coupon) :
    discounts.checkout_loop ⟨coupons, 0⟩ price price ⦃ left => left.val ≤ price.val ⦄ := by
  unfold discounts.checkout_loop
  apply loop.spec_decr_nat
    (measure := fun (iter, _) => coupons.length - iter.i)
    (inv := fun (iter, left) => iter.slice = coupons ∧ left.val ≤ price.val)
  · rintro ⟨iter, left⟩ ⟨rfl, hleft⟩
    unfold discounts.checkout_loop.body core.slice.iter.IteratorSliceIter.next
    dsimp only
    split
    · step*
    · simpa using hleft
  · simp

theorem checkout_spec (order : Order) (coupons : Slice Coupon) :
    discounts.checkout order coupons ⦃ receipt => Approved order receipt ⦄ := by
  unfold discounts.checkout SharedSlice.Insts.CoreIterTraitsCollectIntoIteratorSharedIter.into_iter
  step*
  constructor
  case products_add_up => scalar_tac
  case total_adds_up => scalar_tac
  case shipping_untouched => rfl
  -- Stuck: the goal is about ALL coupons together, and the only fact at hand,
  -- `coupon_discount_spec`, is about ONE coupon.
  case discount_cap => scalar_tac

theorem checkout_meets_spec : MeetsSpec discounts.checkout := by
  intro order coupons
  have h := checkout_spec order coupons
  cases hr : discounts.checkout order coupons <;> simp_all

end Checkout
