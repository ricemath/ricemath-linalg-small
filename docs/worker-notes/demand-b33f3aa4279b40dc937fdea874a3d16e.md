I will read project rules and inspect Go module path references.
I will change only stale module references in the authorized Go scope.
I will run focused Go checks and report the gate restriction accurately.
Updated module path references and the Rust checks that assert them. Root Go tests pass; all-package Go tests hit an unavailable cgo link target. Next: confirm no old module path remains and record final status.
Final: module references now use the crate name; focused Rust and Go core tests pass. Whole gate stayed unrun because session rules prohibit it.
