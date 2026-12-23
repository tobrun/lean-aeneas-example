//! The agent's FIRST attempt, kept for the walkthrough. Do not ship this.
//!
//! It reads the issue as "no coupon may take more than 50% off" and caps each coupon individually.
//! Stacking two 40% coupons then takes 80% off. `make demo-failure` hands it to the pipeline.

use crate::approved::{Coupon, Order, Receipt};

/// The discount of one coupon, capped at 50% of the product price.
fn coupon_discount(product_price: u32, coupon: Coupon) -> u32 {
    let raw = match coupon {
        Coupon::PercentOff(percent) => product_price as i64 * percent as i64 / 100,
        Coupon::AmountOff(cents) => cents as i64,
    };
    raw.max(0).min((product_price / 2) as i64) as u32
}

/// Prices an order with stacked coupons.
pub fn checkout(order: Order, coupons: &[Coupon]) -> Receipt {
    let mut product_total = order.product_price;
    for &coupon in coupons {
        product_total -= coupon_discount(order.product_price, coupon).min(product_total);
    }
    Receipt {
        discount: order.product_price - product_total,
        product_total,
        shipping: order.shipping,
        total: product_total as u64 + order.shipping as u64,
    }
}
