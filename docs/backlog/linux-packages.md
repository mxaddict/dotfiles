# Package the tools apt, dnf and scoop lack

2026-09-15

What `.krypt/deps.toml` leaves out, having no distro package, usable crate or
scoop manifest to name:

- **apt:** `doctl`. **dnf:** `lazygit`.
- **apt and dnf:** `buffr`, `inbx` and `hodl`. On crates.io `buffr` and `hodl`
  are 0.0.0 placeholders (`hodl`'s from 2021, with no repository), and `inbx`
  has no crate (checked 2026-12-24). buffr's releases carry `.deb` and `.rpm`
  assets, which `krypt deps` cannot install by name; the latest inbx and hodl
  releases carry neither (same day).
- **scoop:** `inbx` and `hodl`, which `kryptic-sh/scoop-bucket` does not carry
  (bucket listing, 2026-12-24).

`pikr` and `krypt` are on crates.io, so they need
[only an entry](cargo-pikr-krypt.md).

Options:

- (a) A kryptic-sh apt and rpm repository. It serves buffr, and inbx and hodl
  once their releases build packages; it does nothing for `doctl`, `lazygit` or
  scoop.
- (b) Leave these tools to the Arch and Homebrew lists.

Recommendation: (b), a suggestion and not an answer. A package repository is
lasting upkeep for a few tools, and no apt or dnf machine has run these
dotfiles' hooks yet.
