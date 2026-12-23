# Drop two Windows gatr caveats once a release fixes them

2026-12-07

"Performance measurements" in `.config/agents/AGENTS.md` has agents:

- run MSYS programs other than bash (Git's `sort`, `grep`, `find`) inside
  `bash -c`, since gatr quotes only Git Bash's arguments for MSYS;
- name a script on `PATH` with its extension, since gatr never tries an
  extensionless bare name as typed.

Both are open in `kryptic-sh/gatr`, in
`docs/backlog/windows-command-resolution.md` (read 2026-12-24, after v0.2.0).
Drop each caveat once a gatr release fixes it. That Git's other MSYS programs
receive arguments like `it's` or `*.c` changed was read from the msys2 runtime,
not run.
