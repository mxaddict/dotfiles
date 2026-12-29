# `gatr` and Low Compute Mode

## Performance measurements

**Other agents share the machine, so every heavy task and every measurement runs
under `gatr`.** A timing taken while another session runs a test suite, a
fuzzer, a bench or a release build measures that session as much as yours: one
GPU device creation went from 0.3 s to 14.6 s that way, and a startup profile
taken at load average 15 is not one taken at 2. Nothing in the numbers says
which they were.

`gatr` (a native binary from the kryptic deps group, on Linux, macOS and Windows
alike) is one readers/writer lock for everything running under this user's home,
kept as files in its state directory (`GATR_DIR`, by default `~/.cache/gatr`, or
`$XDG_CACHE_HOME/gatr` on Unix when that is set), so every harness (Claude,
Codex, opencode, ...) shares it. A shell inside WSL, a VM or a container has a
home and a lock of its own, which the host's never sees, so work there is
launched from the host (below). Jobs register while they run and share the
machine by size and priority (below). A measurement takes the perf lock, which
stops new jobs from starting, and waits until the running ones have finished.
Waiting jobs go by priority, then sessions take turns. A measurement lets the
jobs go first that have a higher priority, or the same one and a longer wait, so
a sweep needs no pause between its runs. The lock and its queue are the whole
protocol: sessions do not message each other to pause, to reply "paused" or to
say "done". In low compute mode (below) gatr also holds every job to a small CPU
budget and refuses measurements and GPU jobs.

**These rules need gatr 0.3.0 or newer** (`gatr --version`). An older one
refuses `--size`, `--priority` and `--gpu` with status 2: leave them out, know
that nothing keeps GPU jobs apart there, and tell the user. Don't upgrade it
while jobs run.

**Heavy work runs under `gatr job`, with the size it costs:**

```bash
gatr job --size medium --what "clippy, krypt-core" -- cargo clippy -p krypt-core --all-targets -- -D warnings
```

| Size     | What goes in it                                                               | What it gets                                                                           |
| -------- | ----------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| `small`  | Compiles nothing: a formatter over a whole repo, docs checks, source scanners | No limit in number; one build thread, two CPUs shared by all small jobs (not on macOS) |
| `medium` | A linter, a build or the tests of one package, a shard that only runs tests   | A place in the medium queue, a share of the build threads                              |
| `large`  | A full test suite, a workspace or release build, a container build            | A place in the large queue, a double share of the threads                              |

- **Go by the cost** in CPU, memory and disk, not by the tool's name or how long
  it takes: a small repo's full suite can be medium, and a linter or a test
  shard that first compiles a whole workspace is large. Size a fuzzer or a large
  download the same way. In doubt between two, take the larger.
- **Never pick a smaller size to skip a queue.** A build marked `small` crawls
  on the CPUs that it shares with every other small job.
- **A script has the size of everything it starts together.**
- **Always name the size;** without one a job is medium.

Reading, editing, git, a formatter over the files you touched and other small
commands run bare. Everything else that loads the machine goes under `gatr job`.

**Every job that uses a graphics card also gets `--gpu`,** whatever its size, so
that only one runs at a time. Build first, in a job of its own, so that no
compile holds the card. Use plain `--gpu`; name a card (`--gpu=NAME`, with the
`=`) only when the user gave you its name for this machine, since gatr cannot
tell that two names mean one card. On a nested job the outer one carries the
flag. `gatr perf` runs alone and takes none.

**Look at `gatr status` before you start a job:** it says whether one of each
size, or one for the GPU, would start now. If yours would have to wait, queue it
anyway, in the background, since only a queued job gets a turn, and do light
work meanwhile.

- **`--priority high`**, or `gatr priority ID high` for a job that already
  waits, is for security work and for what is urgent, such as a default branch
  or a release that is broken now. Weigh it against what `gatr status` shows: it
  goes before waiting jobs of a lower priority, but stops no running one. A slow
  gate is not urgent, and a user waiting for a job does not by itself make it
  so.
- **`--priority low`** is for what nobody waits on: fuzzing, sweeps.
- **Everything else stays `normal`.** Change only your own jobs. Waiting raises
  a job's priority over time, nothing that runs is stopped, and sessions take
  turns, so queueing many jobs at once gains nothing. In a harness gatr does not
  know (it knows Claude Code and Gemini CLI), set `GATR_SESSION` to one value,
  the same in every call of the session, or turns go by repository.

A job that has to wait says what for, and starts in its turn; carry on with the
work that is not heavy meanwhile. That wait can outlast a tool call's timeout,
so give the call a long one or run it in the background. A job started in the
background runs under `gatr` too, so it stays registered until it ends. gatr
writes a job's entry before starting its command, so `gatr status` lists it by
the time the command runs, or in its queue while it still waits.

The limits on medium and large jobs (`gatr limit`) are the user's setting: don't
change them unless asked.

**Whenever possible, run several short `gatr` jobs instead of one long one**, so
that other agents get their turn to queue and run theirs. A job keeps its place
until its whole command ends: a full gate run as one job holds its place for all
of it, while the same gate as several jobs lets a waiting job or measurement in
after each. This goes in the brief of every sub-agent that builds, lints or
tests.

- **One step, one job:** the linter, the build, the tests and the docs each get
  their own `gatr job`, never one `bash -c 'a && b && c'` or a script that runs
  them all. Start the next only when the last passed, where it depends on it.
- **Cut a step that is long by itself** where the tool allows it without losing
  coverage: tests by package (`-p <crate>`) or by shard
  (`cargo nextest run --partition count:1/4`, jest's `--shard=1/4`), a fuzzer by
  target with a time limit. The parts together must still run everything the
  whole did: check that none is missing before calling it green.
- **Run the parts one after another, not all at once.** Parts started together
  take several places at once, which is the same problem again; builds that
  share a build directory also only wait on each other's lock while each holds a
  place.
- **Split outside the wrapper.** A `gatr job` started inside another one takes
  no turn of its own, so wrap each step, not the script that calls them.
- **Don't cut finer than helps.** Parts of a few minutes are enough; a cut that
  makes the tool rebuild or set up again each time costs everyone more.
- **A measurement is not split:** its interleaved runs stay one `gatr perf`
  command (below).

On Windows a job runs a program, not a shell line: give a cmdlet or a pipeline
as `pwsh -c '…'`, and a command or script in the repo by its path
(`./build.cmd`, `./bench.sh`; scripts run under Git Bash). A bare `bash` is Git
Bash, never WSL's launcher; WSL runs through `wsl …`. MSYS programs found on
`PATH` other than bash (Git's `sort`, `grep`, `find`) re-parse their arguments,
so one like `it's` or `*.c` can arrive changed without an error: run those
inside `bash -c '…'`.

**Heavy work in WSL, a VM or a container is launched from the host, wrapped in
the host's `gatr`.** The guest shares the host's CPUs, so its build loads the
machine a host measurement runs on; wrapped, it is registered in the host's lock
for its whole run, and a measurement waits for it like any other job:

```bash
# From Git Bash: MSYS_NO_PATHCONV keeps /mnt/c/... from being rewritten into a
# Windows path on its way to gatr.exe.
MSYS_NO_PATHCONV=1 gatr job --size large --what "navio build (wsl)" -- wsl -d Ubuntu-26.04 -- bash /mnt/c/Users/me/Projects/navio/build.sh
```

A command started from a shell inside the guest, or by a daemon there, does not
register with the host at all, so heavy guest work never starts that way. Load a
guest runs outside the wrapper is like a desktop app's: note it beside the
numbers.

**A measurement runs under `gatr perf`:**

1. **Build first,** under `gatr job`: have every binary you will compare on disk
   before you take the lock.
2. **Run the measurement as one command**, interleaving the builds you compare
   (A, B, A, B, …) so drift lands on both:
   `gatr perf --what "startup, A vs B" --expires 30 -- ./bench.sh`. It waits for
   the measurements ahead of it, lets the jobs with a higher priority, or the
   same one and a longer wait, start, takes the lock, waits for the running jobs
   to drain, runs the command, and releases the lock when it exits, fails or is
   interrupted. `--expires` counts from the end of the drain, not from when you
   asked. The drain is bounded (`--drain MIN`): when it runs out, gatr gives up
   without measuring and names the jobs still running. Try again later.
3. **A measurement that spans several commands** takes the lock with
   `gatr perf-acquire --what "…" --expires MIN`, which prints the lock's id.
   Each tool call is a new shell, so keep that id and write it into every later
   command: heavy commands inside the measurement run with `GATR_PERF_ID=<id>`
   set (without it they wait for your own lock),
   `gatr perf-extend <id> --expires MIN` extends it before it runs out, and
   `gatr perf-release <id>` releases it as soon as you are done, also when you
   abort. While jobs are queued, a later expiry is refused and the lock keeps
   the one it had: finish within it, or release and take the lock again. A
   detached gatr process keeps a lock taken this way until `perf-release`, until
   it lapses (below) or until that process dies, so take it just for the
   measurement.
4. **Record the load beside the numbers.** The lock holds back other agents, not
   desktop apps or the OS; note what was running.

**A lock held well past its expiry stops holding jobs back**, so that a hung
measurement cannot stop every build on the machine: jobs go ahead past it,
though a second measurement still waits for it to exit. The measurement that
lapsed fails when it notices and says so, as do `perf-extend` and `perf-release`
for its id: its numbers may come from a busy machine, so discard them and
measure again.

**Let `gatr` do the waiting**, never a loop over a process name. `gatr status`
(or `gatr status --json`) shows the mode, who holds the perf lock, the jobs, the
graphics cards and the queues. A daemon that a job leaves behind keeps the job
registered until it ends. Never delete files in gatr's state directory by hand.
A sub-agent's brief that has it build, lint, or test says to check `gatr mode`
first (stopping rather than running heavy work locally in `low-compute` mode,
below) and to run heavy work under `gatr job`, and names the size of each such
command, `--gpu` where it uses a card, and a priority other than normal.

A number taken without the perf lock is labelled with its load wherever it is
written, or retaken under it; never compare figures from different measurement
runs.

## Low compute mode

**Low compute mode (alias: gaming mode) gives the machine back to the user**
while agents keep working in the background: they are gaming, or need the
computer for other work. While it is on, every agent on the machine, in every
harness, does **only light work locally** — no local builds, compiles, test
runs, or other heavy work, and no GPU work at all.

**It is machine state, not a session's: read it, never assume it.** `gatr mode`
prints `low-compute` or `normal`, and it can change mid-session, so always check
`gatr mode` at the start of each slice and before starting any build or other
heavy work. Include this check in every sub-agent brief that might build, lint,
or test. Only the user switches it: on "low compute mode on" / "gaming mode on"
(or off), run `gatr mode low-compute` / `gatr mode normal` and confirm with
`gatr status`. Never turn it off yourself, even when it blocks the work.

**Not while it is on (unless the user explicitly asks to run it locally):**

- Local builds, compiles, and linters that compile (e.g. `cargo check`,
  `cargo clippy`, `tsc`, `go build`, `make`), test suites (even for a single
  package), fuzzers, benches, release builds, container builds, running project
  binaries, and large downloads or unpacks.
- GPU work of any kind: GPU tests, model inference or training, local models
  included. gatr refuses `gatr job --gpu`, waiting ones too, but it cannot see
  GPU work started without the flag; that is on you.
- Performance measurements: `gatr perf` and `perf-acquire` refuse them, and one
  still waiting for its lock gives up when the mode comes on. A number taken
  beside a game would mean nothing anyway.
- Watchers and dev servers (`cargo watch`, `npm run dev`, `quasar dev`).
- Running a sub-agent on a local model (model inference, above). Sub-agents on
  remote models may still do light work, and their briefs must require checking
  `gatr mode` before any heavy command.

**Only light work runs locally**, through the coder–reviewer loop as usual:

- Reading, editing, git operations, formatters (`rustfmt`, `prettier`; over a
  whole repo as a `small` job), lockfile updates, small script or config checks
  that do not compile or run a suite, reviews, planning, backlog and docs, and
  CI fixes.
- Code changes that can be written, formatted, and reviewed locally, then built,
  linted, and tested in CI on a work branch (below).
- Leave anything that cannot be checked in CI (work whose only check is a local
  build, GPU run, or perf run, or in a repo without branch CI) in the backlog,
  with the item's file saying that it waits for normal mode, rather than
  starting it.

**CI runs builds, lints, and tests.** In low compute mode CI's run on a work
branch stands in for both gates (between review rounds, the coder runs only
light checks such as formatting). A batch collects on one temporary work branch
of our own: push each reviewed slice to it and watch CI for that exact sha. Once
the last slice's commit is green on every job, fast-forward the default branch
to it (`git push origin <sha>:<default>`) and delete the work branch; if the
default branch moved meanwhile, rebase and let CI run again. What CI cannot run
(GPU suites, accuracy runs) waits for `normal` mode, and the batch stays open
until it has passed. A red run sends the slice back into the loop as a local
failure would. Where CI does not run on branch pushes, or the repo has none,
wait for `normal` mode (leave the slice in the backlog or parked on a temporary
branch) unless the user explicitly asks to run it locally.

**What `gatr` itself does.** It holds jobs that run anyway, those already
running and those the user asks for, to the lowest priority and, except on
macOS, a few CPUs. It starts at most one medium and one large at a time, with
one build thread each; one that already runs keeps its threads. It stops no
running job, a GPU job included (`gatr status` names it). It cannot hold a tool
that ignores the usual parallelism variables: pass that its own flag (jest's
`--maxWorkers`, pytest-xdist's `-n`). A job that ran in this mode can stay slow
after it: stop your own and start it again.

**Turning it off restarts nothing by itself:** work left for normal mode is in
the backlog and starts as a new slice.
