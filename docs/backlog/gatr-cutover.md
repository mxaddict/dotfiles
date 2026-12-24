# Finish the gatr cut-over on the other machines

2026-12-07, last checked 2026-12-24

gatr shares no state with the old `agent-lock` (jobs, measurements or mode), so
each machine cuts over at once, by hand: after `krypt update`, which prunes the
deployed `agent-lock` and `agent-lock.ps1`, run `krypt deps --group kryptic` to
install gatr, and re-run `gatr mode low-compute` if the mode was on. Then remove
`~/.cache/agent-locks` by name once no `agent-lock` job is running there.

`krypt update` does not upgrade an installed gatr, while the rules in
`.config/agents/AGENTS.md` describe a recent one. A Windows machine was still on
0.1.0 on 2026-12-24: upgrade it with its package manager (`scoop update gatr`
where scoop installed it), once no job runs under the old version.

The Arch desktop has gatr and no `~/.cache/agent-locks` (checked 2026-12-24).
The other machines were not checked.
