# The `agent-clis` hook failed on a Windows machine

2026-12-24

On one Windows machine the `post-update` hook `agent-clis` failed, and codex,
opencode and agy are missing there; claude is installed. `krypt system agents`
stops at its first failing step, and codex is the first one missing, so codex's
installer is the likely culprit and the later ones were probably never tried.
That is a guess: krypt logs only that an ignored hook failed, not why (krypt's
`docs/backlog/ignored-hook-errors.md`).

To find the cause, run `krypt system agents` by hand there, which prints the
failing step's error. The `agents` workflow installs all of them on a Windows
runner, so compare with its last green run first.
