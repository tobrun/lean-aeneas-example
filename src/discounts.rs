//! AGENT-OWNED IMPLEMENTATION.
//!
//! Coupon stacking at checkout. Aeneas translates this file to `lean/Translated/Checkout.lean`, and the
//! proofs in `lean/Checkout/Proofs.lean` are about that translation. Nobody writes a model by hand.

use crate::approved::{Coupon, Order, Receipt};

/// What a single coupon asks for, before any limit is applied. Percentages round down.
fn coupon_value(product_price: u32, coupon: Coupon) -> i64 {
    match coupon {
        Coupon::PercentOff(percent) => {
            let hundredths = product_price as i64 * percent as i64;
            // `/` rounds toward zero, so a negative value is counted from -1.
            if hundredths >= 0 { hundredths / 100 } else { -1 - (-1 - hundredths) / 100 }
        }
        Coupon::AmountOff(cents) => cents as i64,
    }
}

/// The combined discount all coupons ask for, before any limit is applied.
///
/// An `i128` holds the sum of as many coupons as memory can, whatever they are worth.
fn requested_discount(product_price: u32, coupons: &[Coupon]) -> i128 {
    let mut requested: i128 = 0;
    for &coupon in coupons {
        requested += coupon_value(product_price, coupon) as i128;
    }
    requested
}

/// The largest discount an order may receive: 50% of the product price.
fn max_discount(product_price: u32) -> u32 {
    product_price / 2
}

/// Prices an order with stacked coupons.
pub fn checkout(order: Order, coupons: &[Coupon]) -> Receipt {
    let requested = requested_discount(order.product_price, coupons);
    let discount = requested.max(0).min(max_discount(order.product_price) as i128) as u32;
    let product_total = order.product_price - discount;
    Receipt {
        discount,
        product_total,
        shipping: order.shipping,
        total: product_total as u64 + order.shipping as u64,
    }
}
