# Windows

## Elevated sessions and scoop's junctions

An SSH login, which is always elevated, is refused "The path cannot be traversed
because it contains an untrusted mount point" on most of scoop's `current`
junctions (seen 2026-11-27 on Windows 11 Pro 26300 with scoop 0.6.0). Which ones
fail is not predictable from their owner: `scoop`'s own, owned by the user,
passed while 48 others owned by the user failed, and the elevated install's
`tailscale` passed.

The PowerShell profile works around it in elevated sessions (its comment says
how), and `krypt system sshd` points sshd at pwsh's versioned folder, since sshd
checks that path before any profile runs. Verified: an SSH login loads the
profile with no errors and runs zoxide, rg, git, scoop and the uutils aliases;
an unelevated pwsh keeps `shims` and `current`.

The workaround does not cover:

- programs started in an elevated session without the profile
  (`pwsh -NoProfile`, Windows PowerShell, cmd from Explorer's "Run as
  administrator");
- an elevated session that outlives a `scoop update`, which keeps the old
  versioned paths until its next start.

Considered and not used: `scoop config no_junction`, which would leave the
Tailscale service, its tray startup entry and `CLAUDE_CODE_GIT_BASH_PATH`
pointing at a removed version after each update.

## Not ported

- `system clear`, `system clearkeys`, `menu mail`, `menu emoji-update` and
  `browser open` are gated to Linux and macOS (or Linux alone) and refuse on
  Windows, and their bash scripts are not deployed there.
- `env up`, `env down`, `system nproc` and `ollama pull-all` have Windows
  variants. The PowerShell ports in `.local/bin/*.ps1` repeat the bucket name,
  stage list and model lookup of their bash originals, so change both.
  `system nproc` is an inline step in `.krypt/commands.toml`.
- **fish:** Alacritty and the profile use PowerShell 7 with uutils coreutils
  until a usable native fish build exists; fish and its config are Linux and
  macOS only.

## PowerShell completions

cobra-based tools (gh, glab, doctl) print `Completion ended with directive: ...`
on stderr for every completion. An interactive shell does not show it, but a
`pwsh -Command` run whose stderr is captured does.
