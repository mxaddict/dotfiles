# Carry over or drop the rest of the old `.deps` setup

2026-11-05

The deleted `.local/bin/.deps` script (commit `dfe7f99`) applied `.root/` before
`krypt system root` did. Two things it did are still not done:

- Signing fwupd's EFI binary with `sbctl sign` for Secure Boot, which
  `DisableShimForSecureBoot` in `.root/etc/fwupd/fwupd.conf` relies on. It needs
  sbctl keys enrolled first, so it is per machine.
- The `vi`, `vim` and `v` symlinks to nvim in `/usr/local/bin`. The fish config
  and the PowerShell profile define all three as `hjkl`, so the symlinks would
  only matter outside an interactive shell.

For each:

- (a) Carry it over.
- (b) Drop it.
- (c) For the signing: make it a manual step in the README.

Recommendation, a suggestion and not an answer: (b) for the symlinks, since the
shells give those names to `hjkl`; (c) for the signing, since it depends on keys
enrolled per machine.
