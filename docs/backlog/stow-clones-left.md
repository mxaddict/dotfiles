# Is any `~/.files` clone left?

2026-10-21

The README's migration retires a stow-era clone, and its steps 3 and 4 keep the
files that `~/.claude`, `~/.claude-work` and `~/.codex` pointed at, credentials
and session state included. It is not recorded whether any machine still has a
clone.

- (a) None does: delete this item.
- (b) One does: run the README's migration there.

Recommendation: look for `~/.files` on each machine that was set up the stow way
before picking, a suggestion and not an answer. It settles the question without
relying on memory.
