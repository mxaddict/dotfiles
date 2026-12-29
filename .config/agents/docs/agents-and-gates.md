# Agents, Coder–Reviewer Loop, Gates, and Background Work

## Agents

**There is no fixed limit on sub-agents: run as many as the work can use, within
reason.** `gatr` keeps their load on the machine sane
(`~/.config/agents/docs/gatr.md`), so every heavy command they run goes through
it. What bounds the number is your side of it:

- **Each one needs work of its own**, independent of what the others do.
  Splitting one task between agents that wait on each other gains nothing.
- **Each report has to be read and verified**, and each agent spends tokens.
  Start no more than you can review carefully.

**Two writers never share a working tree.** Sub-agents work in the parent's tree
unless told otherwise, with every edit live for the others at once, so one's
formatter run or `git checkout` undoes another's work, and a brief saying "touch
only these paths" is not a lock. This counts another session's writers in the
same checkout, and you: while a writer works in a tree, don't edit its files,
switch branches or rebase there. Land from a tree no writer is using. Each
writer that runs beside another gets:

- **a worktree of its own**, on a branch of its own. Keep a few and reuse them
  from slice to slice, since each holds a build directory
  (`~/.config/agents/docs/disk-space.md`);
- **files that do not overlap with the others'**, apart from shared bookkeeping
  (the changelog, the backlog list, a lockfile), whose conflicts are settled
  when the slice is rebased to land. If you cannot state the sets and see that
  they are disjoint, it is one task, not two.

The session lands their slices one by one (Gates and batches, below).

Whether one or several are running:

- **Name the working tree and the exact paths the write agent owns**, and tell
  it to touch nothing else (a reviewer gets the path of the tree too): a writer
  in your own tree works beside your uncommitted changes.
- **A write agent must not run anything repo-wide.** `cargo fmt --all`, a
  codemod, `git checkout`/`restore`/`stash`: each rewrites files outside its
  brief, including the parent's work in progress, and what they discard is not
  recoverable. Scope the formatter to that task's own files (for Rust,
  `rustfmt --edition <edition> <files>` matching `edition` in `Cargo.toml`,
  keeping in mind that a module root like `lib.rs`, `main.rs` or `mod.rs` also
  formats its out-of-line `mod` children on disk; see Rust in
  `~/.config/agents/docs/code-and-rust.md`).
- **Commit each cluster before briefing the next.** Work left uncommitted while
  the next task runs is work the next task can walk over.
- **Don't send fixes to a write agent while your own verification run is using
  the tree:** its edits change the files under test. Wait for the run, or stop
  it by PID and re-run after the fixes.
- **Tell a read-only agent what it must not run** beside a verification run or a
  write agent: GPU work, the workspace-wide suite, anything that rewrites files.
  "Read-only" alone does not stop it competing for the machine or the build
  directory.

Briefing them and reading what comes back:

- **The brief can be wrong** — a wrong term, a defect that does not reproduce. A
  brief that lists defects says to confirm each on the tree first, and to report
  the ones that are not real instead of changing code for them.
- **A change that flips a default breaks the tests pinning the old behaviour**,
  and the write agent will edit them, possibly outside its file list. Say so in
  the brief: such tests may be changed assertion by assertion, each change
  reported, and the reviewer compares old and new assertions line by line.
- **Every brief repeats the delete rule**, since sub-agents break it: delete
  files by their full literal path, never through a variable or a glob, in
  helper scripts and scratch directories too, and never rerun a refused command
  in another form.
- **Tell a reviewer which failure modes matter, never what to conclude.** When
  the stakes are high, add a second reviewer who has not seen the first review:
  second looks keep finding real defects the first missed.
- **"Completed" is not a report.** A sub-agent often stops while its own
  background job runs, and notifies again when that ends. Only a message with
  results is a report; if one shows completed and none arrived, ask it for the
  report and change nothing.
- **A sub-agent's report is a claim, not evidence.** Read the diff and re-run
  the verification yourself — a task whose own checks failed can still report
  success, and reading its report is not checking its work. Its "all checks
  green" can also predate its last edit: verify the final tree, and ask for each
  check's summary line, never a bare "passed".

## Coder and reviewer

**Every code change goes through a coder–reviewer loop**: a feature, a fix, a
refactor, a test, a script, a CI workflow. The coder writes the change, a
reviewer that did not write it reads it, the coder fixes everything the review
found, and the reviewer reads it again. **Agents are fresh per slice and the
same within it:** one coder and one reviewer carry a slice through all its
rounds, and once the slice is done both are dropped and the next slice starts
with a new pair. **A slice lands only when a review finds no more blockers and
no more nits, and its gate (Gates and batches, below) is green on the tree that
review read.** Until then it is not pushed and not reported as done; the
exceptions are parking an in-progress slice on a temporary branch during a
wrap-up (the `wrapping-up` skill) and handing a coordination branch between
sessions or machines for checking (Pushing in `AGENTS.md`), neither of which
lands on the default branch or counts as done.

- **The coder is a write sub-agent; the main session never writes the change
  itself**, except where no write sub-agent can be started (the last bullet).
  Everything that lands in the slice's commit is the coder's: the code, its
  tests, its changelog entry, and the backlog, topic doc and plan edits for what
  the slice itself ships or closes
  (`~/.config/agents/docs/docs-and-planning.md`), a closed phase's leftovers
  moved to the backlog among them. **The reviewer** is a read-only sub-agent.
  Give it the brief and the diff, not your verdict on them, and name the failure
  modes that matter.
- **The main session orchestrates.** It briefs both agents, passes findings
  between them (confirmed on the tree first, below), re-runs the verification
  itself, sees each gate through, commits, pushes and watches CI. It also
  records what the slice does not do (a deferred finding, a decision for the
  user, a wrap-up's parked branch) as backlog items, in a commit of their own
  where the backlog is tracked. A fix it spots itself goes to the coder like any
  review finding, however small.
- **Each slice gets a fresh coder and a fresh reviewer.** Start a new pair for
  every slice, brief each from the plan, the backlog and the tree, and keep that
  pair across the slice's review rounds only: the reviewer checks its own
  earlier findings, the coder knows its own diff. Retire both once the slice is
  pushed; never resume a finished slice's agent for the next one. A recycled
  agent carries every earlier slice's context into each message, reviews code it
  has already grown used to, which defeats the independent read the loop exists
  for, and works from assumptions the tree has since moved past.
- **Blockers and nits both go back to the coder.** A blocker makes the change
  wrong or unshippable: a bug, a failing or missing check, a test that cannot
  fail, a broken rule from `AGENTS.md`. A nit is anything smaller: a name, a
  comment, a stale number, a duplicate, a simpler form. Nits are not optional: a
  review with only nits in it still sends the change back.
- **The loop is scoped to the current task.** A finding about code the change
  did not write or alter, and does not depend on, is not a blocker or a nit of
  this change: it goes in the backlog, as anything else raised and not finished
  does, and the loop goes on without it.
- **Confirm each finding on the tree before passing it on**: a review is a
  claim, like any other report. A finding that does not hold goes back to the
  reviewer with the evidence, and is closed when the reviewer agrees or the user
  decides; it is never dropped silently. One the user declines goes in the doc
  that owns the topic, as considered and declined.
- **Every round, the coder runs the formatter, and the linter and tests of the
  packages it touched**, before the change goes back.
- **The main session runs the slice's gate on the final tree**, before it is
  pushed. A failure there sends the change back into the loop, and the gate runs
  again on the tree that comes out of it.
- **Every round, the reviewer reads the whole change again**, not just the
  fixes: it checks that each earlier finding was fixed and looks for what the
  fixes broke.
- **A loop that stops converging goes to the user.** The same finding coming
  back, or each round turning up as much as the last, says the approach is
  wrong, not the details: stop and say what keeps recurring.
- **Where the harness cannot start a sub-agent for a role**, say plainly which
  role had none: that the change was not written by a separate coder, that it
  was not independently reviewed, or both. Without a write sub-agent the main
  session writes the change itself; a busy writer is no reason to: start another
  in its own worktree, or wait. Reviewing its own diff is not the loop, so a
  read-only reviewer still reads it wherever one can be started.

Report how it ended: that the last review found nothing, which gate ran on that
tree and its result, and anything the user declined.

## Gates and batches

**Every slice passes the light gate before it lands; the full gate runs once per
batch**, on the commit of its last slice. A full gate after every slice holds up
every agent on the machine.

- **A batch is the slices planned together** (a plan, a feature). The session
  that opens it owns it to the end, a red gate included. Between two full gates
  there are at most about 10 slices or a day, so that a fault can still be
  traced. **A change on its own is a batch of one:** it gets the full gate
  before it lands. A commit that only touches docs or the backlog needs just the
  checks that read those files, and can land while a batch is open, but not in
  the middle of a cut (the `release` skill). A file that is itself deployed or
  loaded by a program or an agent, such as a rules file or a prompt, is not docs
  here.
- **The light gate:** the formatter, the linter for this platform, the tests of
  the packages the slice touches and of those that depend on them, and the
  repo's cheap whole-tree checks (scripts, source scanners, doc links), which
  its AGENTS.md lists.
- **The full gate:** everything CI runs, on every platform (the whole suite, the
  linter over the whole repo, the docs build; the project's full formatter,
  linter and tests where there is no CI), and what CI cannot run, such as GPU
  suites and accuracy runs. For a batch, CI runs its part on the last slice's
  commit, and only the rest runs locally. Where it is due before landing, run it
  as far as this machine can, or in CI on a work branch.
- **A batch is done only when its full gate is green.** Until then it is not
  reported as done, no new batch starts, and nothing is tagged, released or
  deployed from the default branch. The next slice does not wait for CI, but CI
  that finishes red is fixed before another slice lands; writing and reviewing
  go on.
- **A slice's commits are consecutive and each one builds**, so that a late
  failure can be bisected.
- **One session lands the slices**; others hand it a branch and sha. The one
  that conflicts most goes last, each is rebased, and what meets new code is
  tested again.

Some slices need more than the light gate before they land:

- **The full gate:** a security fix, a dependency or toolchain update, and every
  slice in a repo whose default branch is installed or deployed directly (its
  README installs from git, or krypt pulls it), where each slice is a batch of
  its own. A batch there may instead collect on a work branch and land once the
  full gate is green on it.
- **The part of the full gate that exercises it:** what the light gate cannot
  judge, such as unsafe code, locking, build and CI files, or code for another
  platform (its lint or CI job, or Miri).
- **The tests that name the changed kernel or route, on one device:** a change
  that can alter results (kernels, planning, maths, memory layout), since wrong
  results pass unit tests. Never land two of these on the same path without a
  full gate between them.

## Waiting on background work

**Wait on the process, never on a pattern that names it.**
`until ! pgrep -f "<pattern>"; do sleep N; done` (or `while pgrep -f …`) never
exits: the shell running the loop has the pattern in its own command line, so
`pgrep -f` matches the waiter itself. `pkill -f <pattern>` kills the shell that
runs it, for the same reason. Keep the PID of what you start; wait on it
(`tail --pid=<pid> -f /dev/null`), poll the job's own log or result file for a
line, or run the job in the foreground under `timeout`; stop it with
`kill <pid>`.

**A pipeline that ends in `grep` exits 1 when the grep finds nothing**, so a run
filtered for errors that had none reads as a failed run. Judge a run by the
tool's own summary line, not by the exit code of a pipeline that ends in grep.

**A background shell that has outlived its job is suspect.** Read its command
line (`tr '\0' ' ' < /proc/<pid>/cmdline`); if it is a waiter that cannot exit,
kill it by PID and tell the agent that owns it.
