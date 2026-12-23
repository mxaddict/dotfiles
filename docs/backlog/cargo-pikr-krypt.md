# Add `cargo:pikr` and `cargo:krypt-cli` for apt and dnf

2026-09-15

The `kryptic` group in `.krypt/deps.toml` lists neither for apt or dnf, yet
crates.io carries `pikr` 0.11.0 and `krypt-cli` 0.8.0, each with a binary
(checked 2026-12-24). Add them like the other `cargo:` entries, and change the
comment above the group with them. Which system libraries pikr needs to build on
Debian and Fedora was not checked.
