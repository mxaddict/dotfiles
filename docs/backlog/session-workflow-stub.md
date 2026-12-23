# The `session` workflow stubs Claude and skips two branches

2026-11-10

The workflow checks the "Starting a Claude session" flow with the real tmxr,
`t`, `c` and shell configs.

## The stub

`claude` is `.github/scripts/claude-stub.ps1`, since the CLI cannot log in in
CI. Not covered: the real trust prompt's wording and keys, and how Claude Code
spells a Windows path as its key in `.claude.json` (the stub writes
`(Get-Location).Path`).

- (a) Give CI a Claude Code credential.
- (b) Keep the stub, and check the two points by hand on a machine.

Recommendation: (b), a suggestion and not an answer. It puts no credential in a
public repository's CI.

## Existing-session branches

Step 1 has three branches for an existing session. `start_claude` in
`.github/scripts/test-session.sh` covers a session idle at the shell, not
"Claude already running there" or "anything else, ask". The first cannot be told
apart from the shell on Windows in CI: the stub runs under `pwsh`, the same
`#{pane_current_command}` as the shell. What real Claude Code shows there is
unverified on Windows; on Linux it is `claude`.
