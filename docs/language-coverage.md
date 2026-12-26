# Language coverage

Each language folder has each function of the C header `capi/include/ricemath_linalg_small.h`.
`tools/check_language_functions.py` reads the function names from the header and compares them
with the source files of each folder. `tools/gate.sh` runs it and its `--self-test`.

The table lists the exceptions: a function that a language does not have, with the other name or the
reason. A reason "not written yet" fails the check. An entry that is not necessary fails the check too.
A language with no 32-bit number type (R, Excel) gets one line with the function `*_f32`.

| Language | Function | Other name or reason |
|---|---|---|

## Functions still absent

The check looks for the 18 functions of the part-two group (`inverse` to `projection_matrix`) in
every language folder. All of them are now in `fortran/`, `matlab/`, `excel-xll/` (and the COBOL call
layer `rmc_*`), `r/`, `perl/` and `java/`. The gate stops when one of them is removed from any folder.
`cobol/README.md` has a section for each one. The check accepts `--open=LANG,LANG` to list a folder
that still lacks functions without failing the gate. The gate passes no folder now.
See `docs/pages/functions.md`.
