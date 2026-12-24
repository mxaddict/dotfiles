# Is any `~/.files` clone left?

2026-10-21, last checked 2026-12-24

The README's migration retires a stow-era clone, and its steps 3 and 4 keep the
files that `~/.claude`, `~/.claude-work` and `~/.codex` pointed at, credentials
and session state included. Two Linux desktops have none, one of them migrated
on 2026-12-24. The office laptop and the Windows and macOS machines have not
been checked.

Look for `~/.files` on each of those. Where there is one, run the README's
migration. Once none is left, delete this item, and the global AGENTS.md
sentence that says some machines still have symlinks into such a clone.
