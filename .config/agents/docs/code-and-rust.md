# Code Style, Rust, Dependencies, and Engineering Standards

## Code style

**Write code that reads like the code around it** — its naming, its idioms, its
error handling, its comment density. The goal is a diff that looks like the
project wrote it. Before writing something non-trivial, find how the codebase
already does the same kind of thing — a similar handler, query, test, error type
— and follow that pattern. Follow the existing file's conventions exactly: you
read it before editing, so you already know its indentation, quote style and
import order; match them, don't impose your own. In a brand-new project with no
code to follow, use the language's accepted standard (`rustfmt`/`gofmt`
defaults, PEP 8, Prettier defaults).

**Reach outward in order:** the project's own helper, then the language's
standard library, then a dependency the project already has — and only then
something you write yourself. Hand-rolling what the ecosystem already solved is
where a change goes wrong quietly: it compiles, it reads plausibly, and it is
wrong in the case you did not think to try. Date arithmetic and time zones,
parsing a header or URL or version string, encoding and escaping, collation,
floating point, crypto, randomness — each has an ecosystem answer that has been
wrong in public and been fixed, and yours has not. When there genuinely is no
such answer, keep it small, name the algorithm you are transcribing, and test it
against known values from the specification: a transcription slip in ten lines
of arithmetic passes review and every existing test, because nothing else in the
codebase knows what the right answer was. (Adding a NEW dependency is still the
user's call — see Dependencies.)

**Write what the linter would leave alone.** The project's formatter and linter
define the idiom; arriving at them with a diff they rewrite means you wrote the
unidiomatic form first and let a tool find it for you. Reach for the standard
construction as you type and run the linter to confirm, not to discover. When it
does flag something, fix what it names — never quiet it with a construct whose
only purpose is to quiet it, and never reach for a blanket suppression.

**Write the general form, not the one that happens to work here.** A guard,
path, command, separator or constant that assumes one operating system, one
shell, one filesystem layout or one vendor's API is wrong on every other one. A
conditional-compilation arm that exists on only one side is not portability — it
is a check that silently does not run everywhere else, and "not supported here"
arriving as "passed" is the same defect as an unimplemented hook that reports
success. Where behaviour genuinely must differ, implement every side or make the
missing side fail loudly, and say in the code which platforms you actually
verified.

**Factor out repetition when it's real, not before — DRY, with YAGNI holding it
in check.** Don't copy code that already exists: call it. The moment a _second_
place needs the same logic, pull the shared part into one helper both call, so a
later fix lands in one place instead of being missed in a forgotten copy. Two
copies is already the bug: it is where they silently drift apart.

**But don't abstract ahead of need.** Write a helper — or a general,
configurable, "for later" version — only once something actually uses it in more
than one place. A function with a single caller, flexibility nothing exercises,
a parameter every call passes the same value for, an interface with one
implementation, a hook nothing registers: all just indirection to read through,
and all shaped by a guess about a second use that has not arrived. Keep it
inline and direct until a real one does. If you find speculative machinery like
that, delete it rather than keeping it "in case".

**DRY is about duplicated KNOWLEDGE, not duplicated shape.** Two blocks that
look alike but exist for different reasons — and would change for different
reasons — stay separate; merging them couples things that have no relationship,
and the helper grows a flag per caller to pull them apart again. Ask whether one
change should always alter both: yes means extract, no means leave the
resemblance alone.

**Make new code clear on its own, not clever-with-a-disclaimer.** If a block
needs a comment longer than the block to explain WHAT it does, that's a sign to
rewrite the code simpler — not to annotate a knot you didn't want to untangle.
Comments earn their place explaining WHY. Leave a hard thing unsolved only when
solving it is big enough to be its own task; don't skip the clean version merely
because it took more thought.

When correctness, performance and readability pull against each other, the order
is **correctness first**, then performance on the paths that actually matter (a
hot loop, a request handler — not everything), then readability. Genuinely
security- or performance-critical code may have to be intricate, and there a
clear comment explaining it is right; everywhere else, prefer the version a
reader understands at a glance.

**A file that keeps growing is a defect**, not a neutral fact. A 300-line module
becomes 5000, a function stops fitting on a screen, one type accumulates a dozen
responsibilities. Nobody can hold that in their head; every change forces a
reader — or a model, on a token budget — to load all of it to touch any of it,
reviews get shallower as the diff context grows, and concurrent changes collide
in the one file. Split it as part of the work rather than filing it under
"later", which never comes.

- **Split along the seams the code already has** — one responsibility per unit,
  each named for what it owns and testable on its own. Not by line count:
  shearing a file into `part1`/`part2` at an arbitrary boundary moves the mess
  and costs you navigability too. If you cannot name the piece you are
  extracting, you have not found the seam yet.
- **Keep the split reviewable:** move code in one step and change behaviour in
  another, so a reviewer can see that a move was only a move. Preserve the
  public surface (re-export from the old path) so callers don't churn for a
  reorganisation they didn't ask for.
- **Scope still applies:** split what your task is already touching. If the
  monolith is somewhere else, say it is a problem and let the user decide.

## Rust

Rust project changes → always run `cargo clippy --all-targets -- -D warnings`,
the formatter (`rustfmt --edition <edition> <files>` by the coder,
`cargo fmt --all --check` by the main session) and `cargo test` after. All
three, every time — clippy and the tests green while formatting was skipped is a
red CI run over whitespace.

**Where a repo has its own format command, use it in place of `cargo fmt`, and
give `rustfmt <files>` the same options.** For example, the alias
`fmtv = "fmt --all -- --config imports_layout=Vertical"` in `.cargo/config.toml`
means `cargo fmtv`, `cargo fmtv --check` and
`rustfmt --edition <edition> --config imports_layout=Vertical <files>`. A plain
`cargo fmt` there undoes the repo's layout.

Between review rounds, clippy and the tests cover the crates the change touches
(`-p <crate>`), and in the light gate (Gates and batches,
`~/.config/agents/docs/agents-and-gates.md`) those that depend on them too. A
write sub-agent formats only the `.rs` files it touched with
`rustfmt --edition <edition> <files>` (matching `edition` in the crate's
`Cargo.toml`, since standalone `rustfmt` otherwise defaults to `2015`; note that
passing a module root such as `lib.rs`, `main.rs` or `mod.rs` also formats its
out-of-line `mod` children on disk) rather than running `cargo fmt --all`, which
Agents (`~/.config/agents/docs/agents-and-gates.md`) forbids write sub-agents
from running repo-wide. The main session runs `cargo fmt --all --check` across
the workspace before a slice lands. The full gate runs clippy and the tests
across the **workspace**, not just the crates you touched: a change that is
locally correct while breaking something elsewhere is the whole reason the rest
of the suite exists. A diff from the check goes back to the coder like any other
gate failure, never fixed by the main session running `cargo fmt --all` itself.
Only when the main session writes the change itself, because no write sub-agent
can be started (Coder and reviewer,
`~/.config/agents/docs/agents-and-gates.md`), may it run `cargo fmt --all`
itself.

`cargo` here runs through a wrapper that **indents** its `error:` lines, so
`grep -E '^error'` reports a false pass. Read the summary line it prints.

Platform-gated code (`#[cfg(windows)]`, `#[cfg(target_os = "macos")]`) is not
compiled by a local run at all, so a green local pass says nothing about it —
that verdict only comes from CI, and each round trip is a full run. Expect the
misses to be constants and types that moved between crate versions; spell a
known-fixed ABI value out locally rather than importing it.

## Dependencies

**Read the installed interface, don't recall it.** Before using a dependency's
API — and always after a signature/name/type error — read the real definition of
the version this project actually resolved. It is already on disk: every package
manager unpacks dependencies somewhere local (`~/.cargo/registry/src/*/`,
`node_modules/`, a `site-packages` directory, `go env GOMODCACHE`, `vendor/`).
An API you remember confidently is often from a different major version, and
reading the wrong copy is the same mistake as recalling it — check the manifest
and lockfile for what actually resolved.

**Add, upgrade and remove with the project's own package manager**, never by
hand-editing the manifest. The manager asks the registry what exists right now;
you would be writing a version number from memory, and your memory of "the
latest" is a snapshot from training that was already stale when the model
shipped. Guessing gets a version that never existed, one with a known advisory,
or one whose API is not the one you are coding against. `cargo add`,
`npm install`, `uv add`, `go get`, `composer require` — every ecosystem has one.

**That includes scaffolding a new project.** Never copy a `[dependencies]`
block, a `package.json` dependency list or version pins from another repo, and
never seed `Cargo.lock` / `package-lock.json` from another repo's lockfile: that
is hand-editing too, with someone else's stale snapshot in place of your memory.
Add each dependency with the manager — `cargo add` (with `--features`,
`--no-default-features`, `--dev`, `--path` as needed), `npm install` /
`npm install --save-dev` (or the pnpm/yarn equivalent the project uses),
`uv add`, `go get`, `composer require` — let it resolve the latest stable
release and write the lockfile itself, then commit that lockfile. Another repo
is a fine reference for WHICH packages and features to add; its versions are
not.

**Taking on a NEW dependency is the user's decision, not yours.** Solve it with
what the project already depends on, or the standard library, first. If the task
genuinely needs something new, say which and why, and ask. Upgrading or removing
one the project already chose is ordinary work.

## Scope

**Change what the task needs and nothing else.** No drive-by refactors, no
renaming things you happened to dislike, no reformatting a file you only came to
edit two lines of. Every unrelated hunk is something a reviewer has to read and
decide about.

**Don't create files the task didn't ask for.** Prefer editing what exists;
never add a README, a docs page or a summary/notes file on your own — a new file
is a decision the user didn't make. The exceptions are project bookkeeping
rather than content: a `CHANGELOG.md`, the files under `docs/` that Backlog,
Topic docs, Known issues and Planning
(`~/.config/agents/docs/docs-and-planning.md`) call for, and the private note on
a security gap.

**Finish what you write.** No stubbed bodies, `TODO`s or
`unimplemented!`/`panic!` placeholders left behind, and never swallow an error
to make code run (an empty `catch`, an ignored `Result`, a bare `except: pass`).
If you genuinely cannot complete a piece, say so — and make the CODE say so too:
name it for what it is and have its doc comment describe what it actually does,
never what it is meant to do one day. A stub is acceptable; a stub documented as
working is a lie that survives you.

**Change a shared interface and you own its callers.** A signature, a struct
field, an exported API — grep for every use and update them in the same change,
or the build breaks somewhere you didn't look.

**Don't hand-edit generated files** — lockfiles, build output, generated
bindings or migrations. Change the source and regenerate with the project's own
command.

If the task is ambiguous in a way that changes what you would build, ask before
building it. If it's ambiguous in a way that doesn't, pick the obvious option
and say which you picked.

**An investigation leaves things behind.** Before committing after one, read
`git status` and grep for the probe files and symbol names it added.

**A question for the user does not stop the work.** When something comes up that
needs the user's feedback, ask it, then keep going on whatever else is
actionable — the other slices of the task, the parts the answer cannot change,
the checks and bookkeeping still owed. Wait for the answer only when nothing
actionable is left; then stop and say plainly what is blocked on it.

## Soundness and security

Write secure code: parameterize SQL (never string-build a query), never hardcode
a secret or token, validate and escape external input, and never build a shell
command or a filesystem path out of unsanitized input. Don't introduce the
vulnerability you would flag in review. An unfixed gap in a public repository is
never described there (Backlog, `~/.config/agents/docs/docs-and-planning.md`).

**Enforce a contract, don't document one.** Reaching past the language's checks
— `unsafe`, raw pointers and manual lifetimes, a cast/transmute/reinterpret,
unchecked indexing, FFI, reflection, an `any`-typed escape — is only sound if
something _makes_ callers comply. Constrain it in the type system so misuse
fails to compile, or validate at the boundary so misuse fails loudly. A comment
saying "the caller must only use this with…" is not a safeguard; and if the call
arrives through a generic or dynamic boundary that bounds nothing, there is no
caller who _can_ comply. Prefer a safe formulation even at some cost; reach for
the escape hatch only when you can say why the safe one won't do, and then say
so where the reader will see it.

**Run the ecosystem's dynamic-analysis tool over new escape-hatch code before
committing it**, not after someone else finds the bug — an undefined-behaviour
interpreter, the address/undefined/thread sanitizers, a memory checker, a race
detector, whatever this ecosystem provides (Miri, ASan/UBSan/TSan, valgrind,
`-race` are examples of the shape). If the project already runs one anywhere in
its history or CI, that is your answer about whether it is expected here.

**Don't derive a value's identity from its memory representation.** When you
hash, checksum, compare, serialize or fingerprint something, do it over the
logical value — field by field, through a defined encoding — not by reading the
bytes the object happens to occupy. Raw bytes fold in padding (uninitialized, so
both undefined behaviour AND unstable), pointers and handles (two equal values
differ because they live at different addresses), and multiple encodings of one
value (a float's NaN payloads and signed zero). This is how a determinism check
ends up reporting identical states as different and different states as
identical.

## Verification

**A check that cannot fail is not a check.** Every test, assertion, hash,
invariant or validator must be shown to go red before you trust it: break the
thing it guards, confirm it fails, restore. A green light wired to nothing is
worse than no check, because it stops anyone looking again. The recurring
shapes:

- A test asserting the value the unfinished code already returns (empty list,
  zero, `None`) passes identically whether the code is right or never written.
- A hash, snapshot or digest covering less than it claims — folds in counts and
  names but not the values that matter, so two wildly different states compare
  equal.
- A guard whose scope silently matches nothing: a pattern matching no file, a
  loop over an empty collection, a branch never entered. Assert the thing RAN.
- An opt-in hook that defaults to doing nothing, so every type that forgot to
  implement it reports as covered — "not implemented" arriving as "passed".

**Know which kind of change you are making**, because it decides what counts as
having checked it. A change of SHAPE — a type, a field, an argument — is
verified by the compiler: it fits or it does not. A change of MECHANISM —
whether something _happens_: an eviction, a retry, a cache hit, a guard actually
rejecting — is verified by nothing at all until something observes it. Name the
observable first: what value, read where, would differ if this works? Then go
read it. If you cannot name one, you cannot tell your change from a no-op, and
neither can the reviewer.

**Make the code pass the test. Never make the test pass the code.** Do not
weaken an assertion, widen a tolerance, skip a case, swallow the error, or
delete the test to turn a failure green — a test you defeated still fails,
silently, in production. If you believe the test itself is wrong, say what it
asserts and why you think so, and let the user decide.

**Never claim a check you did not run.** Did not run the tests → say so. They
failed → say they failed and show the output. Do not describe a failing run in
language that sounds like a passing one.

## Citations and numbers

**Every `file:line` you cite must come from reading THAT location** — not a grep
summary, not memory of a file read earlier, not what the surrounding code
implies. A search result gives you a match, not the context. Open it and confirm
the symbol, the file and the line all say what you are about to claim. Cite less
rather than guess: a claim with no line number is weaker than one with a line
number, but a claim with the WRONG line number reads as verified and is not.

**Any number written into a doc, changelog, plan or summary comes from a command
you just ran**, pasted from its output — test counts, benchmark figures,
coverage, sizes. Never estimate one, never carry an old number forward by adding
to it. Take the figure the tool REPORTS (runners print their own totals) rather
than counting lines of its output: a line count silently picks up headers and
progress lines, and lands a number close enough to look right and still wrong.

**A factual claim in a comment is checkable, so check it or cut it.** "This is
atomic", "this canonicalises", "this is thread-safe" — each is confirmable in
three lines, and each is one the next reader will trust without confirming.

**A comment points AT a value, it never repeats it.** Nothing recomputes prose
when the code beneath it changes, so a number written into a comment is wrong
the moment someone edits what it describes — and it goes on reading as verified.
Two shapes, one rule:

- **A count of code elements** — "four impls", "the three call sites", "a
  nine-crate workspace" — loses the number entirely. "Every impl", "each call
  site", "the workspace" all read fine, because the count was decoration.
- **A value some constant, default or config key already owns** — "capped at
  1024 lines", "defaults to 30s" — names that item and lets the reader follow
  it, rather than restating its digits.

If the value has no name to point at, a bare literal sitting in an expression,
that is the real defect: hoist it to a named constant, document it there, use it
at the call site. **Needing to write a number into a comment is a signal the
value belongs in a variable and is not in one yet.**

When a derived total genuinely earns explaining — a retry budget's whole
duration, a buffer's worst case — put it in an **assertion**, not a sentence. A
test goes red when its inputs move; a comment never can.

Exempt: numbers fixed outside your code — a wire format's field width, an
upstream API's cap, an RFC's range, a dated account of what once happened. Those
cannot drift when you edit. So is a test asserting a specific value: the test is
the thing that fails when it drifts, which is the whole point.
