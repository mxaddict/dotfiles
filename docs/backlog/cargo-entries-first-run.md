# `cargo:` entries fail on a fresh apt or dnf machine

2026-09-15

`cargo:` entries build with `cargo`, which Debian's and Fedora's `rustup`
packages leave without a default toolchain until `rustup default stable` runs.
`rustup-default-stable` now runs on both `post-setup` and `post-update` before
`kryptic-deps`, so `krypt setup` sets the default toolchain when `rustup` is
already installed.

What still fails on a fresh apt or dnf machine:

- **Manual `krypt deps` runs no hooks** (`krypt` only has `post-setup` and
  `post-update` phases, with no pre-deps or per-group hook). On dnf, `core`
  (`cargo:starship`, `cargo:tealdeer`) is declared before `dev` (`rustup`), and
  even after `dev` installs `rustup`, `krypt deps` never runs
  `rustup default stable` before `apps` (`cargo:dysk`) or `kryptic`.
- **`krypt setup` before `dev`:** `rustup-default-stable` is gated on
  `command_exists:rustup`, so if `krypt setup` runs before `dev` installs
  `rustup`, `kryptic-deps` still has no `cargo`.

Unverified: no apt or dnf machine has run the `post-setup` or `post-update`
hooks. The same first run on Windows is a coverage gap in krypt's own backlog
(`kryptic-sh/krypt`, `docs/backlog/package-managers-untested.md`).
