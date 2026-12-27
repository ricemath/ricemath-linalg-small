Plan: rewrite install section of python/README.md: pip install pyrmathlinalgsmall block first, one sentence about fewer functions, keep source build as second part, add Rust test under tests/ reading the page.
Edited python/README.md install section and added tests/python_install_page.rs; running cargo test.
Focused tests pass (5/5). Next: commit, run tools/gate.sh.
Gate failed only on cargo fmt in my test; formatted, re-running gate.
- 2026-12-27T22:25:57Z launcher: no commit for 60 s; 212 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:26:59Z launcher: no commit for 60 s; 274 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:28:00Z launcher: no commit for 60 s; 334 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
Package unpack has no python/: page test skips when README absent; gate rerun.
- 2026-12-27T22:30:01Z launcher: no commit for 60 s; 456 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:31:02Z launcher: no commit for 60 s; 517 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
