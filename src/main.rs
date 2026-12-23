//! Prices one order per line of its input. It speaks the protocol of the Lean example's oracle:
//!
//!   request:   <product price> <shipping> [P<percent> | A<cents>]...
//!   response:  <discount> <product total> <shipping> <total>
//!
//! For example, `10000 500 P40 A300` gives `4300 5700 500 6200`.
//!
//! This file is tested, not proven. Only `checkout` is behind the gate.

use std::io::{self, BufRead, Write};

use checkout::approved::{Coupon, Order};
use checkout::discounts::checkout;

const USAGE: &str = "error: expected <product price> <shipping> [P<percent> | A<cents>]...";

fn parse_coupon(word: &str) -> Option<Coupon> {
    if let Some(percent) = word.strip_prefix('P') {
        percent.parse().ok().map(Coupon::PercentOff)
    } else {
        word.strip_prefix('A')?.parse().ok().map(Coupon::AmountOff)
    }
}

fn answer(line: &str) -> Option<String> {
    let mut words = line.split_whitespace();
    let product_price = words.next()?.parse().ok()?;
    let shipping = words.next()?.parse().ok()?;
    let coupons = words.map(parse_coupon).collect::<Option<Vec<_>>>()?;
    let receipt = checkout(Order { product_price, shipping }, &coupons);
    Some(format!("{} {} {} {}", receipt.discount, receipt.product_total, receipt.shipping, receipt.total))
}

fn main() -> io::Result<()> {
    let mut output = io::stdout().lock();
    for line in io::stdin().lock().lines() {
        writeln!(output, "{}", answer(&line?).as_deref().unwrap_or(USAGE))?;
    }
    Ok(())
}
