# Docs, Planning, Backlog, and Changelogs

## Backlog

Every repo we work on keeps **one** backlog, in `docs/backlog/`. **Anything
raised in a session and not finished goes in it before the session ends** —
otherwise the only record is a chat log nobody will open again, and the next
session re-derives it from nothing. Create it if it is not there. It is for us,
not for users: a changelog says what shipped, the backlog says what did not.

**It holds open work only.** What belongs in it:

- Work deferred or scoped out, a parked branch, and findings not fixed, with
  why, what blocks them, and what it would take to finish.
- Checks nobody has made yet and somebody should. Say plainly what was NOT
  reviewed, tested or verified.
- Decisions that need the user's call, with the options and the actual
  trade-off, so the question can be answered without re-doing the research.

**Never describe an unfixed security gap in a public repository**, or in
anything that ends up in one: not in the backlog, a plan, a topic doc, a
changelog, a comment, a test name, a commit message, a branch name, an issue or
a pull request. A name must not hint at it either: an item called "fix the login
bypass" tells it. A crash or finding that may be a security gap (a fuzzer crash,
say) counts as one until shown otherwise, its reproducer and corpus file
included. Tell the user right away, and record what is needed to fix it in a
private note outside every repository, in
`~/.local/share/private-notes/<project>/`, with the directory and the note open
to their owner only (modes 700 and 600, where the OS has them). A session checks
there before picking up work. This overrides the rule that every open finding
gets a backlog item.

Pushing the complete, reviewed fix is what makes it public: its commit message
and changelog entry then say what was fixed, without attack steps, and its
regression test is fine. The branch name stays neutral, and a red CI run on it
is fixed before any other work. The fix lands without delay, and the user is
asked for a release at once.

This is for public repositories only. In a private repository an unfixed gap is
tracked like any other finding, in its backlog and, where the team has one, in
its ticket tracker (Jira or the like). Where the visibility isn't clear, check
it first (`gh repo view --json visibility`, or the host's equivalent) and treat
the repository as public until known. A private repository that is about to be
made public is checked for recorded gaps first, in its files, git history,
issues and pull requests.

**`docs/backlog/README.md` is the list:** one line per open item, its title
linked to its file. Where the item has a ticket, its number follows:
`- [Title](kebab-name.md) (#123)`, or `(ABC-123)`. Nothing else goes there,
since a status or a reason drifts from the file. Decisions waiting on the user
and the work queue (what to pick up next) come first; the rest is grouped by
area and sorted by file name.

**Each item is a file of its own**, `docs/backlog/<kebab-name>.md`. The name is
its id, and the file name has no number of its own, since its place in the list
changes and two sessions would take the same one. How to write it:

- A title, a date, and enough context to act on months later without the
  conversation that produced it. If it only makes sense to someone who was
  there, it is not written yet.
- What is open, what it would take, and the evidence in a line or two: what was
  actually verified versus what is a guess.
- **Symbol and file names, not line numbers** — line numbers rot within weeks,
  names survive a refactor.
- Past about 40 lines, part of it belongs in a topic doc or a plan.

**When an item is closed, delete its file and its line in the list**, in the
commit that closes it. Never mark it done: `git log` is the history. A partly
done item is cut down to what is left. First move what is worth keeping to its
topic doc, and search code, tests and docs for the item's name and fix what
cites it.

Keeping it lean:

- Re-verify an item before carrying it forward. Claims about a tree go stale,
  and a stale backlog is worse than a short one.
- Prune it at each release, and when its list no longer fits on a page or two,
  as a slice of its own: check each item against the tree, then delete it, move
  it or trim it. At a release it lands before the cut's first commit or after
  the tag is pushed. Moves come first, in a commit of their own, and a reviewer
  checks that nothing open was lost.

A repo still on `docs/backlog.md` or `docs/plan/00-index.md` is converted in a
change of its own: each open item gets a file, facts worth keeping move to topic
docs, the rest is deleted, and `00-index.md` becomes `README.md`. Until then,
new items go in the old file. Numbered plans lose the number (file name, title,
line in the list, done ones too) in a change of its own, with every reference to
them except in commit messages and released changelog entries.

## Topic docs

**Everything else worth keeping lives in the doc that owns its topic**,
`docs/<kebab-topic>.md`, created where none does: measurements, diagnosis, known
limits, behaviour that surprised us but is not a bug, decisions made, and ideas
**considered and declined**, with the reason, so that they are not proposed
again every few months. A declined idea without a topic goes to
`docs/declined.md`.

- **One home per fact.** Other places link to it and do not repeat it.
- A topic doc keeps what still binds or explains the code today. A superseded
  figure is deleted, not kept beside the new one.
- **The repo's AGENTS.md links the topic docs an agent needs**, from the rule
  each explains, or in a line that says when to read it (`docs/<topic>.md`:
  before changing …), so that it is read when it matters. A change that adds,
  moves or renames such a doc updates the link, and `docs/README.md` where there
  is one.
- **The list of a docs directory is always its `README.md`**:
  `docs/backlog/README.md`, `docs/plan/README.md`, and, where there is one,
  `docs/README.md` as the main one, which links the backlog, the plans and each
  topic doc.

## Known issues

**In the user's own repos, faults that we meet and cannot fix ourselves go in
`docs/known-issues.md`:** a bug in a compiler, linker, driver, operating system,
CI runner or dependency. Our own bugs stay in the backlog. Elsewhere, add the
file only where the project or the team has adopted it.

- One `##` section per issue, named for the fault: **Affects** (versions,
  platforms), **Looks like** (the message or symptom somebody would search for),
  **Cause** (what was seen, and what is only inferred), **Avoid it**,
  **Upstream** (link and state, "not reported" or "none known") and **Delete
  when** (the version or event that ends it, or "unknown, retry at the next
  upgrade"). Never fill in a guess.
- Keep an entry short. A long diagnosis lives in a topic doc that the entry
  links to, and neither repeats the other.
- **One home per fault:** where several repositories meet the same one, one of
  them holds the entry, and the others keep only its heading, **Looks like** and
  a link. A public repository never links to a private one: it holds an entry of
  its own. A file that already does this job is renamed or kept, not doubled.
- Create the file with its first entry, never empty. List it in `docs/README.md`
  where there is one, and link it from the repo's AGENTS.md: read it when a
  build, a link, a driver or CI fails in a way our code does not explain.
- Work we have to do because of one (an upgrade, a report, removing a workaround
  or an ignore) is a backlog item, and each links the other. A workaround in the
  code names the entry. The change that meets "Delete when" removes the entry,
  its backlog item and the workaround.
- When a toolchain, driver or dependency is upgraded, check the entries that
  name it; at a release, check them all.
- Reporting a fault upstream is the user's decision. In a public repository, a
  security gap that is not public yet goes in the private note instead (Backlog,
  above), whatever else the repo has. A published advisory, and in a private
  repository any gap, stays where the repo already records those (a
  `SECURITY.md`, a ticket tracker, `deny.toml`).

## Planning

Every project keeps its plans under `docs/plan/`, next to `docs/backlog/`. The
two split the work: **the plan says what we intend to build and in what order;
the backlog says what was raised and not done.**

- **`docs/plan/README.md` is the list of plans:** one line per phase, in build
  order, linking to its file, with its status.
- **Each phase gets its own file**, `docs/plan/<kebab-name>.md`. The name is its
  id, with no sequence number in the file name or the title, since the order
  changes. Other text cites the plan by its name, linked.

**A new project starts with both.** `docs/backlog/README.md`,
`docs/plan/README.md` and the first phase files are part of the initial
scaffold, not something added once the work gets messy.

**When a phase is completed, close it out:** move what it established to its
topic doc, delete the phase file, and mark its line in the list done, without
the link. **Retire a phase the same way when only a few of its items are still
open:** they move to the backlog first. A plan directory full of finished phases
is one nobody reads, and `git log` keeps the history.

**Only the backlog and open plans cite a plan's slice ids.** Code, tests, names
and lasting docs outlive the plan.

Run `prettier --write` on every file you touch under `docs/`, per the markdown
rule below.

## Changelog as you go

Check for a changelog before finishing work: `CHANGELOG.md`, or `CHANGES.md` /
`HISTORY.md` / `RELEASES.md`. If one exists, add the entry in the **same commit
as the change**, under `## [Unreleased]` in the matching Keep-a-Changelog
section (`Added` / `Changed` / `Fixed` / `Removed` / `Deprecated` / `Breaking`).
Stage it by name.

The point is that `[Unreleased]` is always complete, so **BCTP** step 2 (the
`release` skill) is an audit — moving finished entries under a version heading —
not the moment the changelog gets written. Writing it at release time means
reconstructing weeks of intent from commit subjects, which is where entries get
vague or missed.

- **Name what changed** — the API, file, flag or behavior — and why it matters
  to someone upgrading. Not a rephrased commit subject: the reader can already
  run `git log`.
- **Skip purely internal churn** a release note would not mention: a refactor
  with no outward effect, a test-only or docs-only change, a fix to unreleased
  code (fold that into the entry for the feature itself, which has not shipped
  yet either).
- **Fix the entry a change supersedes, don't argue with it.** When a change
  undoes or alters something already under `## [Unreleased]`, rewrite that entry
  in the same commit rather than adding a second one that contradicts it.
- **Start one if the project has none** and it ships something a user consumes:
  `CHANGELOG.md` in Keep-a-Changelog form with `## [Unreleased]` at the top. Say
  in your summary that you created it. A project that was always going to want a
  changelog is not the same call as a notes file nobody asked for.
- Run `prettier --write` on it, per the markdown rule below.

When a changelog exists and an entry is genuinely warranted, a change is not
done until it has one — same standing as the formatter and the test suite.

## Updating markdown files

Updating markdown → run `prettier --write {path_to_markdown_file}`.

**Prettier is the markdown standard, and it has no exceptions.** Every markdown
file you touch goes through it — including files something else reads
programmatically, like prompt templates or fixtures. It reflows prose to a
column limit and normalizes syntax (`*emphasis*` → `_emphasis_`), so the diff
will contain lines you did not edit. That is the formatter doing its job, not
damage.

**If a reflow breaks a test, fix the TEST.** Never carve the file out of the
formatter, add it to an ignore list, or hand-format it to keep an assertion
happy — the formatter is not the negotiable part. A test that fails when a
paragraph rewraps was asserting on layout, which is not what it meant to guard:
compare with soft wraps collapsed — read a newline plus its following indent as
a single space, on both sides of the comparison — so it tracks the words instead
of the columns. Done that way the assertion keeps its teeth: it still fails on a
real wording change, and stops failing on reformats. Verify both halves before
believing it.

**A scripted edit anchored on exact prose breaks the same way** once prettier
rewraps the paragraph: match the whitespace between words loosely (`\s+`).
