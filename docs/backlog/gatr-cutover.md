# Finish the gatr cut-over on the other machines

2026-12-07

gatr shares no state with the old `agent-lock` (jobs, measurements or mode), so
each machine cuts over at once, by hand: after `krypt update`, which prunes the
deployed `agent-lock` and `agent-lock.ps1`, run `krypt deps --group kryptic` to
install gatr, and re-run `gatr mode low-compute` if the mode was on. Then remove
`~/.cache/agent-locks` by name once no `agent-lock` job is running there.

The Arch desktop has gatr and no `~/.cache/agent-locks` (checked 2026-12-24).
The other machines were not checked.
