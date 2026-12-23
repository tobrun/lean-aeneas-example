//! The behavior the business expects, case by case. The approved rules only say what must never
//! happen: a checkout that ignored every coupon would satisfy them.

use checkout::approved::Coupon::{AmountOff, PercentOff};
use checkout::approved::{Coupon, Order};
use checkout::discounts::checkout;

/// Discount, product total, shipping and total.
fn price(product_price: u32, shipping: u32, coupons: &[Coupon]) -> (u32, u32, u32, u64) {
    let receipt = checkout(Order { product_price, shipping }, coupons);
    (receipt.discount, receipt.product_total, receipt.shipping, receipt.total)
}

#[test]
fn no_coupons_charges_full_price() {
    assert_eq!(price(10_000, 500, &[]), (0, 10_000, 500, 10_500));
}

#[test]
fn single_percent_coupon() {
    assert_eq!(price(10_000, 500, &[PercentOff(20)]), (2_000, 8_000, 500, 8_500));
}

#[test]
fn single_amount_coupon() {
    assert_eq!(price(10_000, 500, &[AmountOff(1_500)]), (1_500, 8_500, 500, 9_000));
}

#[test]
fn coupons_stack() {
    let coupons = [PercentOff(20), AmountOff(1_500), PercentOff(10)];
    assert_eq!(price(10_000, 500, &coupons), (4_500, 5_500, 500, 6_000));
}

/// 10% and 10% is 20% of the original price, not 19% compounded.
#[test]
fn percent_coupons_apply_to_the_original_price() {
    assert_eq!(price(10_000, 0, &[PercentOff(10), PercentOff(10)]), (2_000, 8_000, 0, 8_000));
}

/// The bug from the first attempt: two coupons that are each within the cap.
#[test]
fn stacked_coupons_are_capped_at_half_the_product_price() {
    assert_eq!(price(10_000, 500, &[PercentOff(40), PercentOff(40)]), (5_000, 5_000, 500, 5_500));
}

/// Half of 9.99 is 4.995, and the cap must not exceed it.
#[test]
fn cap_rounds_in_the_merchants_favor() {
    assert_eq!(price(999, 0, &[PercentOff(100)]), (499, 500, 0, 500));
}

#[test]
fn shipping_is_never_discounted() {
    assert_eq!(price(1_000, 2_500, &[AmountOff(50_000)]), (500, 500, 2_500, 3_000));
}

#[test]
fn free_order_stays_free() {
    assert_eq!(price(0, 500, &[PercentOff(50), AmountOff(100)]), (0, 0, 500, 500));
}

#[test]
fn negative_coupons_never_raise_the_price() {
    assert_eq!(price(10_000, 500, &[AmountOff(-3_000)]), (0, 10_000, 500, 10_500));
}

#[test]
fn extreme_values_do_not_overflow() {
    let coupons = [PercentOff(i32::MAX), PercentOff(i32::MIN), AmountOff(i32::MIN)];
    assert_eq!(price(u32::MAX, u32::MAX, &coupons), (0, u32::MAX, u32::MAX, 8_589_934_590));
}
