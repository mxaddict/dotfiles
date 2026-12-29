---
name: release
description: >-
  Run the BCTP release workflow ("BCTP", "cut", "cut release", "release", "cut a
  release") — updating dependencies, bumping semver, auditing and updating
  CHANGELOG.md, committing, tagging, pushing, and verifying CI publish.
---

# BCTP Workflow

Aliases: **cut** / **cut release** — alias for **BCTP**.

User says "**BCTP**" (or **cut** / **cut release**), execute in order:

1. **B**ump patch version (semver) in manifest, on dependencies brought up to
   date first. One coder and one reviewer do both, like any change (Defaults,
   below), in two parts with a commit each, so the work matches the commits:

   **First, update dependencies** to their latest compatible releases with the
   project's own manager (`cargo update`, `npm update`, `uv lock --upgrade`,
   `poetry update`, `composer update`, `go get -u ./... && go mod tidy`), and
   have the coder fix any code the update breaks. Once that review finds
   nothing, the main session runs the full gate on that tree and commits it as
   `build(deps): update dependencies`: the dependency manifest and lockfile
   changes together with the code fixes they force, so the commit builds on its
   own. It does not reach the default branch before the bump part is done: it
   lands together with the cut's last commit in step 5. In low compute mode
   (`~/.config/agents/docs/gatr.md`) its CI gate runs on the temporary branch,
   which is fast-forwarded onto the default branch only once the cut's last
   commit is green there too. If the update changed nothing, there is no such
   commit. A new major version is its own change, not part of a cut; the main
   session notes any that are waiting in the backlog, in a commit of its own
   where the backlog is tracked (Defaults, below, says when it is made).

   **Then the same coder bumps the version** and checks the regenerated lockfile
   before touching the changelog (step 2), which follows in the same part. The
   bump's lockfile change should be the project's own version only: if the
   regeneration changes anything else, that is dependency work. The coder
   reports it and undoes its own bump edits, setting the manifest's version back
   and regenerating the lockfile, so only the extra change is left; that change
   then goes through the first part (review, full gate) as an amend of the
   `build(deps)` commit, which is not on the default branch yet (above), or as
   that commit when there was none yet, and the bump is redone on top. Where the
   `build(deps)` commit is already on a temporary branch of our own, the amend
   updates it with the lease push Pushing (`AGENTS.md`) allows. Detect
   automatically:
   - Rust: `Cargo.toml` (regenerate `Cargo.lock` with `cargo generate-lockfile`
     if `Cargo.lock` is tracked; library crates that gitignore `Cargo.lock` skip
     the regen)
   - Node: `package.json` (regenerate lockfile:
     `npm install --package-lock-only`, `pnpm install --lockfile-only`, or
     `yarn install --mode=update-lockfile`, match project's package manager)
   - Python: `pyproject.toml` / `setup.py` / `setup.cfg` (regenerate `uv.lock` /
     `poetry.lock` if present)
   - Go: module `version` tag (no manifest bump; tag suffices)
   - PHP: `composer.json` (regenerate `composer.lock` with
     `composer update --lock`)
   - Generic: `VERSION` file or language equivalent

2. **Update CHANGELOG** in the same part as the bump (step 1), before it is
   committed. If `CHANGELOG.md` (or equivalent: `CHANGES.md`, `HISTORY.md`,
   `RELEASES.md`) exists in the repo:
   - **Audit `## [Unreleased]`, don't just move it.** Entries written as you go
     can contradict each other: one says request bodies may be compressed, a
     later change refuses them; a `Fixed` entry says responses are not
     compressed yet, a later `Changed` entry turns compression on. Read every
     entry against the others and against the code at the commit being tagged,
     and rewrite each to say what THIS release does compared with the previous
     one. Something added and removed within the cycle gets no entry; an entry a
     later change superseded is rewritten or deleted; a cross-reference
     ("replaced by X (above)") must still point at something true.
   - Move entries under `## [Unreleased]` to a new `## [X.Y.Z] - YYYY-MM-DD`
     heading, keeping `## [Unreleased]` empty above it.
   - **Update the link block at the bottom** — the half that gets forgotten.
     Where the file keeps reference links, add the new version's **own** compare
     link and **repoint** `[Unreleased]` at the tag you are about to create:

     ```
     [Unreleased]: https://…/compare/vX.Y.Z...HEAD     ← now the NEW version
     [X.Y.Z]:      https://…/compare/vPREV...vX.Y.Z    ← added
     ```

     Miss the repoint and `[Unreleased]` shows this release's own changes
     forever; miss the new link and the heading is dead. Before committing,
     confirm every `## [version]` heading has a matching `[version]:` reference
     — a release is when they drift and nothing else will flag it.

   - If `Unreleased` is empty or missing, draft entries from the unreleased
     commit log (`git log $(git describe --tags --abbrev=0)..HEAD`) using
     Keep-a-Changelog sections (`Added` / `Changed` / `Fixed` / `Removed` /
     `Deprecated` / `Breaking`). Be specific — name the APIs / files / behaviors
     that changed; don't just rephrase commit subjects.
   - Run `prettier --write` on the file per the markdown rule
     (`~/.config/agents/docs/docs-and-planning.md`).
   - Stage `CHANGELOG.md` alongside the manifest in step 3. If no changelog file
     exists, start one at this release rather than skipping it: the entries for
     THIS version drafted from the commit range, under an empty
     `## [Unreleased]` heading above them.

3. **C**ommit version bump with message `chore: bump version`, once the review
   of the bump and changelog finds nothing and the main session's full gate is
   green on that tree (Coder and reviewer,
   `~/.config/agents/docs/agents-and-gates.md`). Stage only manifest,
   lockfile(s), and changelog. It follows the `build(deps)` commit from step 1
   when there is one.
4. **T**ag commit as `vX.Y.Z` matching new version. The tree must be green first
   — a tag is not something you can take back, and never move or reuse one that
   already exists; cut the next version instead.
5. **P**ush the commits first, without the tag, wait for the bump commit's CI
   run on the default branch to go green, and only then push the tag.
6. **Watch the tag's CI run to completion, and confirm it published.** A push
   succeeding means the tag exists, nothing more. Release pipelines gate their
   publish jobs on the build jobs, so one red check does not fail loudly — it
   **skips** the publish steps and leaves a green-looking push, a tag on the
   remote, and nothing released. Enumerate the run's jobs rather than trusting
   its summary, then check the artifact actually landed (the release page, the
   registry). "Tagged and pushed" is not "released", and only one of them is
   what was asked.

## Defaults

- **A cut's writing is the coder's, never the main session's**, except where no
  write sub-agent can be started (Coder and reviewer,
  `~/.config/agents/docs/agents-and-gates.md`). The manifest bump, the lockfile
  regenerated with the project's own tool, the dependency update and any code
  fixes it forces, the changelog audit and move, and the link block all go
  through one coder and one reviewer, like any change, in the two parts step 1
  sets out: every file the `build(deps)` and bump commits change is the coder's.
  The main session does what it does for any slice (the full gate on each
  reviewed tree, the commits, the push and its CI) and the backlog notes the cut
  leaves, **and the tag is the main session's**: it creates the tag on the green
  bump commit, pushes it once that commit's CI is green, and watches the tag's
  release run to a confirmed publish (steps 3 to 6). A Go cut has no version
  bump, so the main session tags the cut's last commit once its CI is green: the
  `build(deps)` commit; a changelog-only commit, which takes the message
  `docs(changelog): release vX.Y.Z` in place of `chore: bump version`; or, when
  the cut changed no file and so had no slice, the default branch's `HEAD`.
  Every backlog commit the main session makes during a cut (a waiting major
  version, a deferred finding, a decision for the user) goes before the cut's
  first commit or after the tag is pushed, so the bump commit, or a Go cut's
  last commit, stays the tip that CI runs on.
- Patch bump unless user says minor/major — **except** that below 1.0 (`0.y.z`)
  a breaking change bumps the MINOR. A changed public signature counts, even
  when the caller is in the same workspace. A minor bump also means updating any
  internal dependency pins that name the old version, which a patch bump never
  surfaces.
- **No cut while a batch is open** (Gates and batches,
  `~/.config/agents/docs/agents-and-gates.md`): finish the batch first. **An
  urgent fix the user asks to release now is the exception:** cut it from the
  last tag, on a short branch that holds only the fix, the version bump and its
  changelog entry, with no dependency update. The branch gets the full gate and
  a green CI run in place of the default branch's (a repo whose CI does not run
  on such a branch cannot do this: ask), then the tag. Right after, bring the
  fix, the version bump and the changelog section with its links to the default
  branch, as a slice with its own gate.
- Every release prunes the backlog (Backlog,
  `~/.config/agents/docs/docs-and-planning.md`), in a slice of its own outside
  the cut's commits.
- Every cut updates dependencies (step 1), so they never fall far behind between
  releases. The condition is a green CI run on the default branch for the bump
  commit before the tag is pushed — the tag deploys code that no other run has
  tested.
- Never skip hooks or force-push: a cut happens on the default branch, which the
  force-with-lease exception in Pushing (`AGENTS.md`) never covers, and an
  urgent fix's branch is not rewritten once pushed either.
- No version field → ask before proceeding.
- CI/deploy triggered by version tags → push starts the release; step 6 is what
  finishes it. No manual deploy.
