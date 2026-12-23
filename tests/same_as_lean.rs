//! The shipped program gives the receipts that the Lean example's verified model gave.

use std::fs::File;
use std::process::Command;

#[test]
fn five_thousand_receipts_are_the_same() {
    let requests = File::open("tests/requests.txt").unwrap();
    let output = Command::new(env!("CARGO_BIN_EXE_pricing")).stdin(requests).output().unwrap();
    assert!(output.status.success());

    let answers = String::from_utf8(output.stdout).unwrap();
    let expected = include_str!("lean_answers.txt");
    assert_eq!(expected.lines().count(), 5_000);
    assert_eq!(answers.lines().count(), 5_000);
    let requests = include_str!("requests.txt").lines();
    for ((request, answer), expected) in requests.zip(answers.lines()).zip(expected.lines()) {
        assert_eq!(answer, expected, "for {request}");
    }
}
