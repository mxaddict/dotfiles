# Choose how macOS gets a terminal

2026-09-15

Homebrew disabled the `alacritty` cask on 2026-09-01 because it fails
Gatekeeper, so `.krypt/deps.toml` no longer lists it for macOS.
`.config/alacritty/macos.toml` is still deployed, for a manual install.

- (a) Install the DMG from Alacritty's GitHub releases by hand. It is the file
  the disabled cask downloaded (`formulae.brew.sh`, read 2026-12-24), so macOS
  blocks it until it is allowed: System Settings, Privacy & Security, "Open
  Anyway" (Apple's support page 102445, read 2026-12-24). Not tried on a Mac.
- (b) Add `cargo:alacritty`: a binary without the `.app` bundle, so no Dock or
  Finder launch.
- (c) Use another terminal on macOS.

Recommendation: (a), a suggestion and not an answer. It keeps the app bundle and
the deployed config, at the price of that manual override.

## The deployed entry has not run on a Mac

`macos.toml` runs fish through `/usr/bin/env` with a `PATH` naming both Homebrew
prefixes, because a configured shell is spawned with Alacritty's own environment
(read in `alacritty_terminal`'s `tty/unix.rs`) and an app started from Finder
gets launchd's `PATH`. Alacritty cannot run in CI.
