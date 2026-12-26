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

The 18 functions of the part-two group (`inverse` to `projection_matrix`) are now in `fortran/` and
`matlab/`. The gate stops when one of them is removed from these two folders.

They are still absent in `r/`, `perl/`, `java/` and `excel-xll/`. The COBOL call layer `rmc_*` does not
have them either, although `cobol/README.md` names them on the line "Not in this language", which the
check accepts. These folders are not in the table, because no reason allows them. The gate runs the
check with `--open r,perl,java,excel-xll`: a problem in a named folder is printed and does not fail
the gate. Remove a folder from that list when its functions are added. See `docs/pages/functions.md`.
