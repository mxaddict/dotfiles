# CI

## Which krypt CI runs

`.github/actions/krypt` downloads krypt's newest release, resolved at run time.
So a broken release reddens CI with no change here, which is what the weekly
schedules exist to surface.

On Linux x86_64 that is the `x86_64-unknown-linux-gnu` asset, whose highest
required glibc symbol was `GLIBC_2.39` (`objdump -T` on the v0.7.0 asset; not
re-checked on later releases). The runners and container images CI uses are
newer, but nothing pins that: if a krypt release needs a newer glibc than an
image provides, that image fails at the action's `krypt --version` step, which
is the point of the check. krypt also publishes `x86_64-unknown-linux-musl`,
which would remove the coupling; nothing in this repo has run that build.

## Considered and declined

- **Comparing the resolved release with `krypt_min` (`.krypt.toml`) in CI.** A
  bash version comparison would duplicate the ordering krypt already implements
  for its own warning, and the exposure is a floor bumped ahead of the newest
  release, which shows only in the warning the next `krypt update` prints.
