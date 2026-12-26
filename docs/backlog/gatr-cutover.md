# Finish the gatr cut-over on the other machines

2026-12-07, last checked 2026-12-24

gatr shares no state with the old `agent-lock` (jobs, measurements or mode), so
each machine cuts over at once, by hand: after `krypt update`, which prunes the
deployed `agent-lock` and `agent-lock.ps1`, run `krypt deps --group kryptic` to
install gatr, and re-run `gatr mode low-compute` if the mode was on. Then remove
`~/.cache/agent-locks` by name once no `agent-lock` job is running there.

`krypt update` does not upgrade an installed gatr, while the rules in
`.config/agents/AGENTS.md` need 0.3.0 or newer. Upgrade it with the machine's
package manager, after the jobs that run or wait have finished (`gatr status`),
and every copy on the machine together: 0.2.0 may move running jobs of 0.3.0 to
other CPUs, which can crash a build.
