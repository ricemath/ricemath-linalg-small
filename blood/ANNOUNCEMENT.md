Status: draft for the owner. Not posted.

Before a post, the owner checks:

- The repository is public.
- The tag or commit of the install line exists. The install line uses commit `109a54c82d3062800aba507263393c3c20b4465d`; it existed when this draft was checked (`git cat-file -t`). No tag exists for the package except `py-v0.1.0`, which is a Python tag and not a Blood tag.
- The rules of each venue were read again on the day of the post.
- The Blood version of the text is still the tested one (Blood 0.0.25).

This draft was written offline. Nothing was posted, sent or submitted. No account was made, no login was used, no issue, discussion or pull request was opened, and no message was sent to a person.

## Venues

No web page was read in this run. Each venue below is marked `not read in this run`. No posting rule, account need or form is stated from memory.

### Blood project repository

- **Name:** Blood project repository.
- **Link:** https://github.com/anomalyco/blood
- **What it is:** The source repository of the Blood language and compiler. Its README, contribution rules, discussions and package list are the pages to check before any other.
- **Who may post:** not read in this run.
- **Posting rules:** not read in this run.
- **Account needed:** not read in this run.
- **Form (length, title, tags):** not read in this run.
- **Date read:** not read in this run.

### Blood project README, contribution rules and discussions

- **Name:** pages of the Blood project that name chat, forum or news places.
- **Link:** not read in this run (no link written).
- **What it is:** not read in this run.
- **Posting rules:** not read in this run.
- **Date read:** not read in this run.

### General news for programming languages

- **Name:** none.
- **Status:** no page of the Blood project that was read names a general place for language news. None is added.

### `blood guide packages` (compiler help, read locally)

- **Name:** `blood guide packages`, a help text of the installed compiler.
- **What it is:** Lists how to write `package.blood` and how to run `blood pkg add`. It names no place where announcements are posted.
- **Date read:** 2027-01-01, in this run.
- **Posting rules:** none stated in that text.
- **Account needed:** none; it is a local command.

## Texts

### Short text (at most 280 characters)

ricemath-linalg-small for Blood: exact linear algebra on small integer matrices. Native Blood, no C code. 24 matrix functions ported, same bits as the Rust library in the tests. Blood 0.0.25, pre-alpha. MIT or Apache-2.0.

### One paragraph

ricemath-linalg-small is a native Blood package for exact linear algebra on small integer matrices. It gives determinants, solutions, ranks, echelon forms, inverses and subspaces. It is written in Blood, has no C code and calls no C or Rust library, and its manifest sets `caps: []`. Each of the 24 ported matrix functions gives the same bits as the Rust library in the tests of the repository. The number forms `_ratio`, `_i64`, `_u` and `_propagate` are not ported. The package is tested with Blood 0.0.25 only. Blood is pre-alpha and not for production use, and this package is young. It is licensed under MIT or Apache-2.0. To add it, run the install line in the long text. Report faults as described in blood/COMPILER-BUGS.md.

### Long text

**ricemath-linalg-small: exact linear algebra for Blood**

ricemath-linalg-small is a package for exact linear algebra on small integer matrices. It is now written natively in Blood. It gives determinants, solutions of linear systems, ranks, reduced row echelon forms, inverses, adjugates, matrix powers, null spaces, column and row spaces, least-squares solutions and projection matrices.

Answers are exact. Fractions are reduced, and the decimal text is exact, not rounded.

The package is a native Blood package. It has no C code, it calls no C or Rust library, and its manifest sets `caps: []`, so it asks for no host access.

Each ported function gives the same bits as the Rust library in the tests of the repository. The repository holds 1127 replay input cases across the 24 matrix computations, and six error-display rows.

Not ported: the number forms `_ratio`, `_i64`, `_u` and `_propagate`. They need the shared number types as a Blood package.

The package is tested with Blood 0.0.25 only. Blood is pre-alpha, changes often, and is not for production use. This package is young: its release notes list version 0.1.0 and no other version.

To add the package, run this line in your application folder:

```sh
blood pkg add https://github.com/ricemath/ricemath-linalg-small.git --rev=109a54c82d3062800aba507263393c3c20b4465d --path=blood/linalg_small
```

Git access is needed for installation.

The licence is MIT or Apache-2.0, at your option.

To report a fault in the package or in the compiler, follow the form in blood/COMPILER-BUGS.md.

## Proof of each statement

- Native Blood package, `caps: []`, no C code: `blood/linalg_small/package.blood` line 1; no `.c` or `.h` file in `blood/linalg_small/`; `blood/README.md` line 19.
- Exact answers, reduced fractions, exact decimal text: `blood/README.md` lines 17-18 and 104-108.
- Same bits as the Rust library in the tests: `blood/PERFORMANCE.md` lines 536-538; `blood/linalg_small/*_tests.blood`.
- 24 matrix functions: `blood/PERFORMANCE.md` line 516; `blood/README.md` lines 485-486.
- 1127 replay input cases and six error rows: `blood/PERFORMANCE.md` lines 536-537.
- Not ported `_ratio`, `_i64`, `_u`, `_propagate`: `blood/README.md` line 483.
- Blood 0.0.25: `blood/README.md` line 15; `blood/PERFORMANCE.md` line 584.
- Pre-alpha, not for production: `blood/README.md` line 14.
- Young, version 0.1.0 only: `blood/README.md` line 498; `blood/linalg_small/package.blood` line 1.
- Licence MIT or Apache-2.0: `blood/README.md` line 505; `LICENSE-MIT`; `LICENSE-APACHE`.
- Install line: `blood/README.md` line 27 (same text, with the commit `109a54c82d3062800aba507263393c3c20b4465d`, checked by `git cat-file -t`).
- Git access needed: `blood/README.md` line 33.
- Fault reports: `blood/COMPILER-BUGS.md` lines 1-12.
- No speed number: none is given. `blood/PERFORMANCE.md` has no timing result.
- Tags: `git tag -l` shows only `py-v0.1.0`. No Blood tag or release is named in this file.
- Place where a tag or commit is needed: `TAG-OR-COMMIT` (not used; the install line names the existing commit).
