# Drop the Windows gatr caveat once a release fixes it

2026-12-07

"Performance measurements" in `.config/agents/AGENTS.md` has agents run MSYS
programs other than bash (Git's `sort`, `grep`, `find`) inside `bash -c`, since
gatr quotes only Git Bash's arguments for MSYS.

It is open in `kryptic-sh/gatr`, in `docs/backlog/windows-command-resolution.md`
(read 2026-12-26 at v0.3.0). Drop the caveat once a gatr release fixes it. That
Git's other MSYS programs receive arguments like `it's` or `*.c` changed was
read from the msys2 runtime, not run.
