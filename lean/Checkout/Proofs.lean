/-
AGENT-OWNED PROOFS.

Proves that the shipped Rust in `src/discounts.rs` satisfies the human-approved
rules in `Spec.lean`. The definitions in `checkout.discounts` are Aeneas'
translation of that file.

Every theorem of the form `f x ⦃ r => ... ⦄` also says that `f x` returns, so
nothing in it overflows or divides by zero, and its loop ends.
-/
import Checkout.Spec

open Aeneas Aeneas.Std Result ControlFlow WP

namespace Checkout
open checkout checkout.approved

/-- What a single coupon asks for. `/` on `Int` rounds down for a positive divisor. -/
def couponValue (productPrice : Nat) : Coupon → Int
  | .PercentOff percent => productPrice * percent.val / 100
  | .AmountOff cents => cents.val

/-- What all coupons ask for together. -/
def requested (productPrice : Nat) (coupons : List Coupon) : Int :=
  (coupons.map (couponValue productPrice)).sum

/-- Widening a `u32` to a signed integer keeps its value. -/
@[simp, scalar_tac_simps]
theorem hcast_i64_val (x : U32) : (UScalar.hcast .I64 x).val = x.val := by
  simpa [lift] using UScalar.hcast_inBounds_spec .I64 x (by scalar_tac)

@[simp, scalar_tac_simps]
theorem hcast_i128_val (x : U32) : (UScalar.hcast .I128 x).val = x.val := by
  simpa [lift] using UScalar.hcast_inBounds_spec .I128 x (by scalar_tac)

/-- Widening a signed integer keeps its value. -/
theorem cast_i64_val (x : I32) : (IScalar.cast .I64 x).val = x.val := by simp

theorem cast_i128_val (x : I64) : (IScalar.cast .I128 x).val = x.val := by simp

/-- A `u32` times an `i32` fits an `i64`. -/
theorem hundredths_bound (price : U32) (percent : I32) :
    -2 ^ 63 ≤ (price.val : Int) * percent.val ∧ (price.val : Int) * percent.val < 2 ^ 63 := by
  have hp : price.val < 2 ^ 32 := by scalar_tac
  have hl : -2 ^ 31 ≤ percent.val := by scalar_tac
  have hh : percent.val < 2 ^ 31 := by scalar_tac
  constructor <;> nlinarith

/-- No coupon is worth more than this, positive or negative. -/
theorem couponValue_bound (price : U32) (c : Coupon) :
    -2 ^ 57 ≤ couponValue price c ∧ couponValue price c ≤ 2 ^ 57 := by
  cases c with
  | AmountOff cents => simp only [couponValue]; scalar_tac
  | PercentOff percent =>
    have := hundredths_bound price percent
    simp only [couponValue]
    omega

@[step]
theorem coupon_value_spec (price : U32) (c : Coupon) :
    discounts.coupon_value price c ⦃ v => v.val = couponValue price c ⦄ := by
  unfold discounts.coupon_value
  cases c with
  | AmountOff cents => simp [couponValue]
  | PercentOff percent =>
    have := hundredths_bound price percent
    step*
    all_goals simp_all only [couponValue, hcast_i64_val, cast_i64_val]
    · rw [Int.tdiv_eq_ediv_of_nonneg (by scalar_tac)]
    · rw [Int.tdiv_eq_ediv_of_nonneg (by scalar_tac)]
      omega

/--
The loop invariant: the sum so far is what the coupons so far ask for, and the
sum still has room, because a slice has fewer than 2^64 coupons.
-/
@[step]
theorem requested_discount_spec (price : U32) (coupons : Slice Coupon) :
    discounts.requested_discount price coupons ⦃ r => r.val = requested price coupons.val ⦄ := by
  unfold discounts.requested_discount discounts.requested_discount_loop
  step as ⟨start, hslice, hzero⟩
  apply loop.spec_decr_nat
    (measure := fun (iter, _) => coupons.length - iter.i)
    (inv := fun (iter, sum) =>
      iter.slice = coupons ∧ iter.i ≤ coupons.length ∧
      sum.val = requested price (coupons.val.take iter.i) ∧
      -(iter.i * 2 ^ 57 : Int) ≤ sum.val ∧ sum.val ≤ iter.i * 2 ^ 57)
  · rintro ⟨iter, sum⟩ ⟨rfl, hi, hsum, hlo, hhi⟩
    have hlen : iter.slice.length < 2 ^ 64 := by
      have := iter.slice.property
      have := Usize.bounds_eq
      scalar_tac
    unfold discounts.requested_discount_loop.body core.slice.iter.IteratorSliceIter.next
    split
    · rename_i h
      have hbound := couponValue_bound price iter.slice[iter.i]
      have hnext : requested price (iter.slice.val.take (iter.i + 1)) =
          sum.val + couponValue price iter.slice[iter.i] := by
        rw [hsum, List.take_succ_eq_append_getElem (by scalar_tac)]
        simp only [requested, List.map_append, List.sum_append, List.map_cons, List.map_nil, List.sum_singleton]
        rfl
      step*
      have hcast := cast_i128_val i
      rw [← i1_post] at hcast
      refine ⟨by scalar_tac, by omega, ?_, ?_, by scalar_tac⟩ <;> push_cast <;> omega
    · rename_i h
      have : iter.i = iter.slice.val.length := by scalar_tac
      simp [hsum, this]
  · simp [requested, hslice, hzero]

theorem checkout_spec (order : Order) (coupons : Slice Coupon) :
    discounts.checkout order coupons ⦃ receipt => Approved order receipt ⦄ := by
  unfold discounts.checkout discounts.max_discount
  step*
  all_goals
    have hdiscount : discount.val = i3.val := by
      simpa [lift, discount_post] using IScalar.hcast_inBounds_spec .U32 i3 (by scalar_tac)
  · scalar_tac
  · constructor <;> simp only [] <;> scalar_tac

theorem checkout_meets_spec : MeetsSpec discounts.checkout := by
  intro order coupons
  have h := checkout_spec order coupons
  cases hr : discounts.checkout order coupons <;> simp_all

end Checkout
