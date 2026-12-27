Plan: rewrite install section of python/README.md: pip install pyrmathlinalgsmall block first, one sentence about fewer functions, keep source build as second part, add Rust test under tests/ reading the page.
Edited python/README.md install section and added tests/python_install_page.rs; running cargo test.
Focused tests pass (5/5). Next: commit, run tools/gate.sh.
Gate failed only on cargo fmt in my test; formatted, re-running gate.
