# Plan

What we intend to build, in order. Work raised and not planned lives in
[`docs/backlog.md`](../backlog.md).

1. Modernize and clean up: drop stow, fix the docs that called krypt's copies
   symlinks, lint Lua with stylua and the workflows with actionlint, parse TOML
   with `tomllib`. **Done** (2026-11-10).
2. [CI coverage](02-ci-coverage.md): check that the deployed configs load in the
   tools that read them, not only that they parse. **Partially done**
   (2026-12-12): the fish config is loaded and its functions checked in
   `setup.yml`'s setup job, `lint.yml`'s `git-config` job parses the tracked git
   config, and `setup.yml`'s `hypr` job verifies the deployed Hyprland config in
   an Arch container, headless and as a non-root user. Remaining: the Neovim
   config (a first attempt was backed out; see the backlog), the manifest
   cross-check and the non-interactive setup wizard.
