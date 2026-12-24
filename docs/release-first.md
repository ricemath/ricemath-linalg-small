# First release: steps of the owner

This page gives the order of the steps for each registry. The workflows never run for a plain push.
Each one starts only for its own tag. A manual start (workflow_dispatch) is a check or a dry run.
No workflow stores a token: crates.io and npm use trusted publishing (OpenID Connect).

Do the steps in this order. Do not tag before the step before it is done.

## 1. crates.io (tag `v<version>`, workflow `release.yml`)

1. In `Cargo.toml` remove `publish = false` and set the version.
2. On crates.io add a trusted publisher: repository `ricemath/ricemath-linalg-small`, workflow `release.yml`,
   environment `crates-io`. Create the GitHub environment `crates-io`.
3. Start `release` by hand. The `check` job must pass.
4. Push the tag `v<version>`. The tag must equal `v` plus the version of `Cargo.toml`.
5. Check: `cargo search ricemath-linalg-small`, the page `https://crates.io/crates/ricemath-linalg-small`,
   and `https://docs.rs/ricemath-linalg-small`.

## 2. npm (tag `npm-v<version>`, workflow `npm.yml`)

1. In `wasm/js/package.json` remove `"private": true` and set the version. Change the `private` check in
   `wasm/tests/package.mjs` too.
2. On npm add a trusted publisher for `@ricemath/linalg-small`: workflow `npm.yml`, environment `npm`.
   Create the GitHub environment `npm`.
3. Start `npm` by hand. This is a dry run.
4. Push the tag `npm-v<version>`.
5. Check: `npm view @ricemath/linalg-small version` and the provenance mark on the npm page.

## 3. CPAN (tag `perl-v<version>`, workflow `cpan.yml`)

1. Set the version in `perl/lib/Math/RiceMath/LinalgSmall.pm`.
2. Create the GitHub environment `cpan` and add the secrets `PAUSE_USER` and `PAUSE_PASSWORD` to it.
3. Start `CPAN` by hand. This builds and tests the distribution only.
4. Push the tag `perl-v<version>`.
5. Check: `https://metacpan.org/release/Math-RiceMath-LinalgSmall` shows the version.

## 4. Go (tag `go/v<version>`)

The module path is `ricemath.com/linalg-small`. The module is in the directory `go/`, so its tag has the prefix `go/`.

1. Set up the vanity path: `https://ricemath.com/linalg-small?go-get=1` must give a `go-import` meta tag
   that points to the repository.
2. Update `go/CHANGELOG.md`.
3. Push the tag `go/v<version>`.
4. Check: `go list -m ricemath.com/linalg-small@v<version>`, then request the module once on
   `https://pkg.go.dev/ricemath.com/linalg-small` so that the page appears.
