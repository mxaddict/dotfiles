# Install Tailscale outside Arch and macOS

2026-11-27

`.krypt/deps.toml` installs Tailscale on Arch and macOS only. Debian and Fedora
ship no `tailscale` package; it comes from Tailscale's own apt and rpm
repository, which krypt cannot add. scoop's `extras/tailscale` has a
`pre_install` that errors unless the shell is elevated, while `krypt deps` runs
scoop as the user, so listing it would fail every Windows install. The first
Windows machine has it from an elevated `scoop install`.

- (a) A `krypt system` step that adds the repository, or elevates for this one
  package.
- (b) Install it by hand: `curl -fsSL https://tailscale.com/install.sh | sh` on
  Linux, an elevated `scoop install extras/tailscale` on Windows.

Recommendation: (b), a suggestion and not an answer. (a) is a script to maintain
for one package that is installed once per machine.
