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

The check finds 18 functions of the part-two group (`inverse` to `projection_matrix`) absent in `fortran/`,
`matlab/` and `excel-xll/`. They are not in the table, because no reason allows them.
`r/`, `perl/` and `java/` have all of them: the gate fails when one is absent there.
The gate runs the check with `--open=fortran,matlab,excel-xll`. These three folders are listed, and
they do not stop the gate until the functions are added. See `docs/pages/functions.md`.
