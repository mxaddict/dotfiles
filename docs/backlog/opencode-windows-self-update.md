# opencode cannot update itself on Windows

2026-09-29

opencode's self-update pipes `opencode.ai/install` into bare `bash`, which on
Windows is the WSL launcher: with WSL installed, the update lands inside WSL.
`krypt update` keeps it current instead, since the Windows variant of
`krypt system agents` runs opencode's installer under Git's bash on every call
([agent CLIs](../agent-clis.md#opencode)).

- (a) Put Git's `bin` ahead of `WindowsApps` on `PATH` in the PowerShell
  profile, so that `bash` there means Git Bash.
- (b) Leave it, and let `krypt update` do the updating.

Recommendation: (b), a suggestion and not an answer. (a) changes what `bash`
means for everything started from the profile, to fix an update that already
happens.
