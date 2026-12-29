# Agent CLIs

`krypt system agents` installs claude, codex, opencode, agy and grok. The
comments on its two variants in `.krypt/commands.toml` say where each CLI lands
and why, and the `agents` job in `.github/workflows/ci.yml`
(`.github/scripts/test-agents.ps1`) checks the result on Linux, macOS and
Windows. What that leaves out is in [the backlog](backlog/ci-coverage-gaps.md).

## opencode

Beyond the variables that comment names, opencode's README says the install
script honours `~/bin`; the script served at `opencode.ai/install` (checked
2026-09-29) does not. If it starts honouring any of them, installs move, the
`!file_exists` step and the `PATH` lines miss them, and the `agents` job fails.

opencode's docs give the script for macOS and Linux only (choco, scoop, npm or
mise on Windows), but the script handles Git Bash on Windows (`MINGW*` →
`windows-x64`). Its self-update does not reach that install
([backlog](backlog/opencode-windows-self-update.md)).

## Windows

- **codex's installer adds its own bin dir to the user `PATH`**, ahead of
  `~/.local/bin`, so outside the PowerShell profile `codex` resolves there
  directly. It is the same binary the shim starts.
- **Why shims and not symlinks:** Windows gives a symlinked exe the link's path
  as its own, and pwsh started through one looked for its DLLs beside the link
  and failed. A symlinked codex still ran its sandbox in a test. The shims are
  scoop's, so they need scoop.

## Considered and declined

- **`CODEX_INSTALL_DIR=~/.local/bin` on Windows.** The junction the installer
  makes of its install dir would replace `~/.local/bin` and everything in it.
