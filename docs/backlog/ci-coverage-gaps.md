# CI installs only `core` and runs no krypt hook

2026-09-15

## Deps groups

The `deps` job in `.github/workflows/ci.yml` installs the `core` group on each
system; every other group is only resolved with `krypt deps --check`, so a
package that resolves but does not install goes unseen. That includes gatr: no
dotfiles CI job runs it, and gatr's own CI tests it. Running `gatr status` here
would mean installing the `kryptic` group in CI, which was not done.

## Hooks

No job runs `krypt setup` or `krypt update`, so no `[[hook]]` in `.krypt.toml`
is exercised through krypt:

- **The post-update hooks:** `krypt update` needs a repo it can pull, and
  `test-setup.ps1` uses `krypt link`.
- **`ensure-hypr-workspaces`:** `test-hyprland.sh` does the hook's `touch`
  itself, so a broken or removed hook leaves the `hypr` job green.
- **`agent-clis`:** the `agents` job in `ci.yml` runs `krypt system agents`
  directly, not through the hook, and no CLI updates itself afterwards there.
- **`developer-mode` and `openssh-server`** (Windows).

Running the post-setup hooks means `krypt setup --yes`, which also installs the
`kryptic` deps group, the agent CLIs and, on Arch, the root configs, so a run is
long and needs the network. The wizard itself, with hooks skipped, is in the
[CI coverage plan](../plan/ci-coverage.md).
