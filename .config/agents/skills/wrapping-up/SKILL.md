---
name: wrapping-up
description: >-
  Wrap-up procedure when the user says "wrap up" or whenever pausing or
  finishing a session — stopping sub-agents, finishing verified slices, parking
  in-progress work, updating docs/backlog/plans, and sweeping repos.
---

# Wrapping up

Run this flow when the user says "**wrap up**" and **whenever pausing or
finishing work** (ending a session, pausing mid-task, or finishing the requested
work) — stop without losing work and without unverified code landing on the
default branch:

1. **Start nothing new.** Let running sub-agents finish or stop them, so the
   tree is stable before anything is committed.
2. **A slice in final verification before a push gets finished:** complete the
   verification, then push it. Never push it before the verification is done,
   and never abandon it.
3. **A slice still in progress is parked, not finished and not discarded:**
   commit it to a temporary branch, push that branch, and add a `docs/backlog/`
   item naming the branch, the state the work is in and what is left, so it can
   be picked up later. This is an exception to a repo's "keep all work on the
   default branch" rule, and an exception to not pushing unfinished work (Coder
   and reviewer, `~/.config/agents/docs/agents-and-gates.md`): the branch is a
   parking place, not a delivery, and never lands on the default branch or
   counts as done. **The item, file and line in the list, goes where the backlog
   normally lives, not on the parked branch:** in a repo that works on its
   default branch, commit and push it there, so the next session sees it without
   knowing the branch exists. Where `docs/backlog/` is not tracked (most likely
   gitignored), write the item into the local copy. **An unfinished fix for a
   security gap in a public repository is the exception:** commit it locally
   under a neutral branch name and don't push it. Whatever steps 3 to 5 would
   record about such a gap goes in the private note (Backlog,
   `~/.config/agents/docs/docs-and-planning.md`), not the backlog.
4. **Do not wait on CI when the user is leaving.** On an explicit wrap-up or
   pause, say which runs are still owed a verdict, note them in the backlog, and
   go straight on. A batch left open (Gates and batches,
   `~/.config/agents/docs/agents-and-gates.md`) gets a backlog item: the last
   commit with a green full gate, and what is left.
5. **Bring docs, backlog, and plans up to date, then push and sweep:** update
   relevant docs, `docs/backlog/` entries (including anything raised and not
   finished), and `docs/plan/` files to reflect what was finished, what changed,
   what is paused or parked, and what remains. Commit and push those updates
   where they are tracked, sweep every repo touched (`git fetch` and
   `git status -sb`) to confirm every finished and parked branch is pushed
   (except an unfinished security fix in a public repo, step 3), and clean up
   build output and temporary files (`~/.config/agents/docs/disk-space.md`).
