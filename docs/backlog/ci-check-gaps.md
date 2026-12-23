# CI's lint and setup checks have gaps

2026-09-15

- **`.github/scripts/*.sh` are not shellchecked.** The `shellcheck` job in
  `lint.yml` globs `.local/bin/` only, so the scripts CI runs are linted only
  when someone runs shellcheck by hand. None has been measured against the rules
  that would flag the rest of the tree.
- **PSScriptAnalyzer enforces `ParseError` and `Error` only** (the
  `psscriptanalyzer` job). How many warnings the `.ps1` files raise has not been
  measured, so turning warnings on may need fixes or per-rule suppressions
  first.
- **`test-setup.ps1` never deletes its sandbox.** It creates
  `dotfiles-home-<guid>` under the temp directory, deploys into it and leaves
  it, so every local run adds a directory; a runner discards it. Removing it in
  the `finally` needs care, because the failure messages quote paths inside it.
- **Its fish check misses `source` of a directory.** fish prints
  `source: Error while reading file '…'`, not the
  `Error encountered while sourcing file` line the check fails on, so a config
  that sources a directory still passes (fish's message not re-checked on
  2026-12-24). Nothing in `config.fish` does that today.
