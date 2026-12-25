# Bibliography register

Every public function shows its sources and its method. The register has four inputs:

- `works.toml`: one table for each work, named by first author and year, for example `[brent1973]`. Keys: `kind` (paper, book, standard, report, dataset, web, code), `authors` (list), `title`, `year`; when they exist `container`, `volume`, `issue`, `pages`, `publisher`, `edition`, `doi`, `url`. `checked` says where the data were checked and the date, or "no".
- `functions.toml`: one table for each public function, `["name"]` or `["Type::method"]`. `["Type::*"]` covers the plain accessors of a type. Keys: `kind`, `method` (`docs/methods/<module>.md#<heading>`), `refs`, `note`.
  - `kind` is published, textbook, derived, definition, algorithm, constants, or same-as (a bulk, `_u`, `_into` or typed form; the key `of` names the plain function; no refs).
  - A ref is `{work, locator, read, via, role}`. `read` is direct, via (then `via` is the key of the work that was read) or none. `role` is formula, algorithm, constants, range or see-also.
- `docs/methods/<module>.md`: one section for each function that is not same-as. It says what the function calculates, the equation, the steps that the code does, the range and errors, and the derivation or the source.
- `docs/missing-citations.txt`: `name<TAB>reason`, one line for each function that is not complete. `first-gaps.txt` lists the names at the start; it only gets shorter.

A function is complete when it is: definition or derived, with the definition or a full derivation in its section; or another kind with one ref that has a locator and `read` direct or via; or same-as a complete function. A work that nobody read has `read: none` and `locator: "missing"`.

Rules: write what the code does. Never invent a reference, page or equation. Use only sources that AGENTS.md permits.

Commands:

- `python3 -I tools/bibliography.py --write` makes `works.bib`, `docs/pages/bibliography.md`, the `# References` part of each rustdoc, the Sources line of each function in `docs/pages/functions.md` and the Sources line of `README.md`.
- `python3 -I tools/bibliography.py --check` fails, with the name and what to write, for each fault. The gate runs it.
