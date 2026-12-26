Start: inspect state of branch vs base, continue missing functions per language.
Fortran+MATLAB done on branch. Remaining: COBOL (rmc_* flat layer + test + README) and XLL. Doing COBOL first.
COBOL: rmcobol.c flat layer + spaces.cob written; next errors_spaces.cob, run.sh, README, then XLL
COBOL layer+tests green (run.sh). Next: cobol README, then XLL.
COBOL README done. Next XLL (xll.c, udf_list.h, tests, docs/excel-xll.md).
- 2026-12-26T09:09:05Z launcher: no commit for 60 s; 211 s elapsed. Files changed so far: cobol/README.md, cobol/src/rmcobol.c, cobol/test/errors_spaces.cob, cobol/test/run.sh, cobol/test/spaces.cob, docs/worker-notes/demand-bb9fea2b55fc49e48f4fcadf45c537c3.md.
XLL: xll.c shape_space + udf_list.h rows written; spaces.c replay in progress (lsq residual part is messy: rewrite)
XLL code+replay green under wine. Next: lint, docs/excel-xll.md, gate --open flag, coverage doc, changelog.
XLL lint+docs done; next: full gate run, then final.
- 2026-12-26T09:15:10Z launcher: no commit for 60 s; 575 s elapsed. Files changed so far: CHANGELOG.md, cobol/README.md, cobol/src/rmcobol.c, cobol/test/errors_spaces.cob, cobol/test/run.sh, cobol/test/spaces.cob, docs/excel-xll.md, docs/language-coverage.md, docs/worker-notes/demand-bb9fea2b55fc49e48f4fcadf45c537c3.md, excel-xll/src/udf_list.h, excel-xll/src/xll.c, excel-xll/tests/docs.c.
- 2026-12-26T09:16:10Z launcher: no commit for 60 s; 636 s elapsed. Files changed so far: CHANGELOG.md, cobol/README.md, cobol/src/rmcobol.c, cobol/test/errors_spaces.cob, cobol/test/run.sh, cobol/test/spaces.cob, docs/excel-xll.md, docs/language-coverage.md, docs/worker-notes/demand-bb9fea2b55fc49e48f4fcadf45c537c3.md, excel-xll/src/udf_list.h, excel-xll/src/xll.c, excel-xll/tests/docs.c.
- 2026-12-26T09:17:11Z launcher: no commit for 60 s; 696 s elapsed. Files changed so far: CHANGELOG.md, cobol/README.md, cobol/src/rmcobol.c, cobol/test/errors_spaces.cob, cobol/test/run.sh, cobol/test/spaces.cob, docs/excel-xll.md, docs/language-coverage.md, docs/worker-notes/demand-bb9fea2b55fc49e48f4fcadf45c537c3.md, excel-xll/src/udf_list.h, excel-xll/src/xll.c, excel-xll/tests/docs.c.
- 2026-12-26T09:18:11Z launcher: no commit for 60 s; 757 s elapsed. Files changed so far: CHANGELOG.md, cobol/README.md, cobol/src/rmcobol.c, cobol/test/errors_spaces.cob, cobol/test/run.sh, cobol/test/spaces.cob, docs/excel-xll.md, docs/language-coverage.md, docs/worker-notes/demand-bb9fea2b55fc49e48f4fcadf45c537c3.md, excel-xll/src/udf_list.h, excel-xll/src/xll.c, excel-xll/tests/docs.c.
