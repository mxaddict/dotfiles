# Backlog

Open work only, one line per item: its title, linked to its file in this
directory, and its issue number if it has one. The commit that closes an item
deletes its file and its line.

## Waiting on the owner

- [Choose where cargo's config is deployed, or delete it](cargo-config-path.md)
- [`krypt update` resets a machine's own desktop look](desktop-look-per-machine.md)
- [The global gitignore is a drifted copy nothing deploys](git-global-ignore.md)
- [Package the tools apt, dnf and scoop lack](linux-packages.md)
- [Choose how macOS gets a terminal](macos-terminal.md)
- [Carry over or drop the rest of the old `.deps` setup](old-deps-leftovers.md)
- [opencode cannot update itself on Windows](opencode-windows-self-update.md)
- [The PowerShell profile misses a redirected Documents folder](redirected-documents.md)
- [The `session` workflow stubs Claude and skips two branches](session-workflow-stub.md)
- [Install Tailscale outside Arch and macOS](tailscale-install.md)

## Next

- [Rotate the hrdr hub token](hrdr-hub-token-rotation.md)
- [Is any `~/.files` clone left?](stow-clones-left.md)

## CI

- [CI's lint and setup checks have gaps](ci-check-gaps.md)
- [CI installs only `core` and runs no krypt hook](ci-coverage-gaps.md)

## Windows

- [The `agent-clis` hook failed on a Windows machine](agent-clis-windows-failed.md)
- [Check on a Windows machine what CI cannot](windows-manual-checks.md)
- [SSH logins to Windows are elevated](windows-ssh-elevated.md)

## Commands, packages and root configs

- [`auto-power-profile` assumes a laptop](auto-power-profile-desktop.md)
- [`cargo:` entries fail on a fresh apt or dnf machine](cargo-entries-first-run.md)
- [Add `cargo:pikr` and `cargo:krypt-cli` for apt and dnf](cargo-pikr-krypt.md)
- [`system nproc` prints nothing and `system clearkeys` cannot prompt](command-output-lost.md)
- [Fix stale statements in the manifests and CONTRIBUTING.md](stale-statements.md)

## Agent tools

- [Finish the gatr cut-over on the other machines](gatr-cutover.md)
- [Drop two Windows gatr caveats once a release fixes them](gatr-windows-caveats.md)
- [Add the other machines to the hrdr hub](hrdr-hub-nodes.md)
