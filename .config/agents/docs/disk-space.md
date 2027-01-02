# Disk Space and Worktree Hygiene

**The main session cleans up build output and temporary files as it goes, so
disk use stays in check.** Build directories only grow: every toolchain update,
feature set and profile adds another copy, and a Rust `target/` reaches tens of
gigabytes on its own. Nothing else on the machine removes them.

- **When:** build output as each task in a repo finishes, before ending the
  session, and whenever free space runs low; temporary files as soon as the work
  that used them is done (below). Not in the middle of work in a repo you are
  about to build again: a clean throws away the incremental state, and the next
  build starts from nothing.
- **What:** build output (`cargo clean`, the project's own `clean` script,
  `mvn clean`, `gradle clean`) and the temporary files the session made —
  scratch files it no longer needs, throwaway clones, a separate `CARGO_HOME` or
  `CARGO_TARGET_DIR`, rebuilds made to compare against. Use the project's clean
  command, which knows what it built, rather than deleting the directory by
  hand; where there is none, delete by name as the Destructive operations rules
  (`AGENTS.md`) say.
- **Not what:** anything untracked that could be work (`git clean` stays under
  Destructive operations), and caches shared across projects
  (`~/.cargo/registry`, the npm and pip caches, `~/.cache/go-build` when other
  sessions build Go). Clearing a shared cache makes every session download it
  again; ask first.
- **Whose:** only projects no other session is working in. A clean under a
  running build breaks that build. `ListAgents` first; a project with a running
  session is that session's to clean, so message it and ask, rather than
  cleaning under its feet.
- **Who:** build output is the main session's to clean, never a sub-agent's: a
  clean is a repo-wide command, which the Agents rules
  (`~/.config/agents/docs/agents-and-gates.md`) keep out of a write agent's
  brief. Temporary files are deleted by whoever made them (below).

**Reuse one checkout per stream of work, with incremental builds left on;**
writers that run in parallel are a stream each
(`~/.config/agents/docs/agents-and-gates.md`). A fresh worktree or clone per
slice starts every build cold, which costs minutes and, for a Rust workspace,
tens of gigabytes; don't turn incremental compilation off locally
(`CARGO_INCREMENTAL=0`) to save space either. Between slices, once the last one
is pushed, `git status` is clean and no sub-agent is working in the tree, run
`git fetch` and start the next slice from the remote default branch in the same
checkout (`git symbolic-ref --short refs/remotes/origin/HEAD` prints
`origin/<default>`; if it fails, run `git remote set-head origin --auto` first):

- **Where work goes through branches:**
  `git switch --no-track -c <branch> origin/<default>`, and push it the first
  time with `git push -u origin <branch>`. Without `--no-track` the new branch's
  upstream is the default branch, so `@{u}` names the wrong commit and a plain
  `git push` can go to the default branch. Until that first push there is no
  `@{u}`, so the attribution check reads `origin/<default>..HEAD` instead.
- **Where work lands on the default branch:** `git switch <default>`, then
  `git pull --ff-only`.
- **In a parallel writer's worktree:** the branch form above in every repo,
  since git won't check out one branch in two worktrees. Where work goes through
  branches, push and land it as usual there. Where work lands on the default
  branch, the branch needs no push of its own: the session rebases it onto
  `origin/<default>`, runs the gate and the attribution check, and pushes it
  with `git push origin <sha>:<default>`.

**Before the session ends, go through `git worktree list`:** land or park what
each of yours holds, then remove it with `git worktree remove <literal path>`,
never `--force`.

A stream of slices is one task for the When bullet above, so its build output is
cleaned when the stream or the session ends, not between slices.

**Big temporary files go under `~/.cache`, never `/tmp`.** On many Linux
machines `/tmp` is a tmpfs backed by RAM (`findmnt -n -o FSTYPE /tmp` prints
`tmpfs`), so a download, an unpacked archive, a throwaway clone, a separate
`CARGO_TARGET_DIR`, a dataset or a large test output put there takes memory from
every session on the machine, and filling it fails whatever else writes there.
On macOS and in Git Bash `/tmp` is on disk, but the rule is the same everywhere,
so it never depends on which machine you are on.

- **Big is anything whose size you cannot bound.** A file stays in `/tmp` only
  when you know it is small: a patch, a short script, a one-command log.
- **Give the work a new directory of its own**, named for it
  (`mkdir -p ~/.cache && mktemp -d ~/.cache/<project>-<task>-XXXXXX`), and write
  its name down: two sessions on one project must never share one, and it is
  deleted by that name.
- **Point tools at it:** set `TMPDIR` to it on the command that runs a tool
  which spills to `/tmp` (`TEMP`/`TMP` for a native Windows program); a tool
  that ignores it gets its own flag (`-Djava.io.tmpdir` for Java).
- **A harness's scratch directory can itself sit under `/tmp`**, so big files
  stay out of it too, even where the harness says to put every temporary file
  there: this rule takes precedence. Small ones can go in either. Claude Code
  started from fish has its scratch directory under `~/.cache/claude-tmp`
  instead, which no reboot clears, so delete your own files there too.
- **A sandbox that refuses `~/.cache`** is reported; a big file never falls back
  to `/tmp`.

**Delete temporary files, wherever they are, as soon as the work that needed
them is done**, rather than leaving them for the end of the session: when the
download is unpacked, the comparison is read, the throwaway clone has answered
its question. Nothing clears `~/.cache` on its own, so whatever is left there
stays until someone deletes it. Delete it by name, as the Destructive operations
rules (`AGENTS.md`) say, and only what this session, or a sub-agent it ran,
made: this is not a repo-wide clean, so a sub-agent deletes its own, and the
main session deletes what a stopped one left. Any other directory is asked
about, not removed.

Report what was freed, from the figure the tool prints (`cargo clean` ends with
`Removed N files, X total`) or from free space read before and after, and name
anything kept on purpose (an artifact the user wants, a cache the next step
reuses) with its path.
