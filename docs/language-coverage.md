# Language coverage

Each language folder has each function of the C header `capi/include/ricemath_linalg_small.h`.
A function can have another name in a language, for example without `rm_` or with `Float32` for `_f32`.
If a language cannot have a function, the table below gives the technical reason. An empty table means
that each language has each function. A reason such as "later" is refused by the check.

`tools/check_language_functions.py` runs in `tools/gate.sh`. It reads the names from the header and
compares them with the source files of each folder. `tools/language_gaps.txt` lists the functions that
are not written yet. That list only becomes shorter.

| language | function | reason |
|---|---|---|
