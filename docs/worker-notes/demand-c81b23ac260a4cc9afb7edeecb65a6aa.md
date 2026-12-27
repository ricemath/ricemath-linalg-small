Plan: read python/README.md install section, remove "not published" sentences, add pip install block, keep source build as second part; add test tests/python_install_page.rs (exists, fmt red); run tools/gate.sh.
Fixed cargo fmt in tests/python_install_page.rs; README already has pip block. Running gate.
- 2026-12-27T22:34:12Z launcher: no commit for 60 s; 121 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:35:12Z launcher: no commit for 60 s; 182 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
Gate package step ran a stale test binary from target/package-test; cleaning that package and rerunning gate.
- 2026-12-27T22:37:14Z launcher: no commit for 60 s; 303 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:38:15Z launcher: no commit for 60 s; 364 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:39:16Z launcher: no commit for 60 s; 425 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:40:16Z launcher: no commit for 60 s; 486 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:41:17Z launcher: no commit for 60 s; 547 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:42:18Z launcher: no commit for 60 s; 608 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:43:19Z launcher: no commit for 60 s; 669 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:44:21Z launcher: no commit for 60 s; 730 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:45:22Z launcher: no commit for 60 s; 792 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:46:24Z launcher: no commit for 60 s; 853 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:47:24Z launcher: no commit for 60 s; 914 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:48:26Z launcher: no commit for 60 s; 975 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
Package tests pass after clearing stale target/package-test; full gate needs >580s, rerunning in background (log /tmp/gate-lsm4.log).
- 2026-12-27T22:50:28Z launcher: no commit for 60 s; 1097 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:51:29Z launcher: no commit for 60 s; 1159 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:52:30Z launcher: no commit for 60 s; 1220 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:53:31Z launcher: no commit for 60 s; 1281 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
- 2026-12-27T22:54:32Z launcher: no commit for 60 s; 1342 s elapsed. Files changed so far: docs/worker-notes/demand-c81b23ac260a4cc9afb7edeecb65a6aa.md, python/README.md, tests/python_install_page.rs.
Gate GREEN (log /tmp/gate-lsm4.log). Committing.
