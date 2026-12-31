I will inspect the npm manifest, generator and gate path allowed by the packet.
I will add the repository metadata and a focused check if no existing tool validates it.
I will run focused Rust and JavaScript checks available offline, without running the whole gate.
The validator self-test passes, including missing repository fields. The full basics check reports existing broken links; I will join parts, then rerun focused checks and inspect the diff.
