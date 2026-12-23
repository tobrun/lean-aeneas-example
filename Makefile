.PHONY: toolchain verify translate prove test lint demo-failure

# Install the pinned Aeneas release and fetch the compiled Mathlib.
toolchain:
	scripts/toolchain.sh

# Everything CI runs. The three parts don't depend on each other, so they run side by side.
verify:
	$(MAKE) -j3 prove test lint
	@echo "Verified."

# Translate the Rust that ships to Lean.
translate:
	scripts/translate.sh

# Check the proofs and the gate, always on a fresh translation. Then replay them in Lean's kernel,
# which catches proofs that never went through it. (One process each: leanchecker 4.36.0 crashes on
# several modules at once.)
prove: translate
	lake build
	printf '%s\n' Translated.Checkout Checkout.Spec Checkout.Proofs Checkout.Gate \
		| xargs -n1 -P4 lake env leanchecker

# The example tests and the comparison with the Lean example, on the release build that ships.
test:
	cargo test --release --quiet

lint:
	cargo fmt --check
	cargo clippy --all-targets --quiet

# Walkthrough: show the gate refusing the agent's first attempt.
demo-failure:
	scripts/demo_failure.sh
