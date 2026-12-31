I will inspect the npm manifest, generator and gate path allowed by the packet.
I will add the repository metadata and a focused check if no existing tool validates it.
I will run focused Rust and JavaScript checks available offline, without running the whole gate.
The validator self-test passes, including missing repository fields. The full basics check reports existing broken links; I will join parts, then rerun focused checks and inspect the diff.
The repository validator now self-tests missing and incorrect URL and directory values. Focused self-test passes; the full basics check remains blocked by an existing missing bibliography link. I will review the final diff and record the gate restriction.
A preservation assertion exposed that the base manifest has no private field. I left that field unchanged and will validate only the requested URL, directory and existing version.
Final: repository fields and checker self-test pass; full basics check still reports missing docs/pages/bibliography.md, and gate run is prohibited.
