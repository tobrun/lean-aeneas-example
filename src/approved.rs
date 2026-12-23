//! HUMAN-OWNED TYPES - protected by CODEOWNERS.
//!
//! The approved rules in `lean/Checkout/Spec.lean` are about these types, so changing them changes
//! what the rules mean. All money is in integer cents.

/// What the customer is buying, before any coupon is applied.
#[derive(Clone, Copy)]
pub struct Order {
    /// Price of the products in the cart.
    pub product_price: u32,
    /// Shipping cost.
    pub shipping: u32,
}

/// A discount coupon.
///
/// The values are deliberately unconstrained: the approved rules hold even for nonsensical
/// coupons, such as 900% off or a negative amount.
#[derive(Clone, Copy)]
pub enum Coupon {
    /// A percentage off the product price, for example `PercentOff(20)`.
    PercentOff(i32),
    /// A fixed amount off the product price.
    AmountOff(i32),
}

/// What the customer is charged.
#[derive(Clone, Copy)]
pub struct Receipt {
    /// Total discount granted across all stacked coupons.
    pub discount: u32,
    /// What is charged for the products.
    pub product_total: u32,
    /// What is charged for shipping.
    pub shipping: u32,
    /// The order total.
    pub total: u64,
}
