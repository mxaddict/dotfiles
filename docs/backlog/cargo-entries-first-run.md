# `cargo:` entries fail on a fresh apt or dnf machine

2026-09-15

`cargo:` entries build with `cargo`, which Debian's and Fedora's `rustup`
packages leave without a default toolchain until `rustup default stable` runs.
The `rustup-default-stable` hook runs on `krypt update` only, never on
`krypt setup` or a manual `krypt deps`. So on a fresh apt or dnf machine the
`kryptic-deps` post-setup hook (`cargo:gpur`, `cargo:hjkl`, …) should fail until
the first `krypt update`, whose `kryptic-deps` hook runs after
`rustup-default-stable`. The `cargo:` entries in `core` and `apps` on dnf need
the same toolchain.

Unverified: no apt or dnf machine has run either hook. The same first run on
Windows is a coverage gap in krypt's own backlog (`kryptic-sh/krypt`,
`docs/backlog/package-managers-untested.md`).
