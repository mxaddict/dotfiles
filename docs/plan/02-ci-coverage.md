# CI coverage

CI today proves that the files parse (`lint.yml`), that the tracked git config
parses (`lint.yml`'s `git-config` job), that `krypt link` puts each one where
its tool reads it on Linux, macOS and Windows and that the deployed PowerShell
profile and fish config load with their functions checked (`setup.yml` with
`test-setup.ps1`), that the deployed Hyprland config verifies in an Arch
container, headless and as a non-root user (`setup.yml`'s `hypr` job), that
every package resolves and `core` installs (`deps.yml`), that
`krypt system root` works on Arch (`setup.yml`'s `root` job) and that the agent
CLIs install (`agents.yml`). What it does not prove is the rest of this phase:
the Neovim config, the manifest cross-check and the setup wizard below.

Each step below is its own commit, pushed when green. Order is by value for the
effort.

## 1. Load the Neovim config

Start Neovim headless on the deployed config and fail on the errors it prints.
Checked locally in a throwaway home (2026-11-10):
`nvim --headless "+Lazy! sync" +qa` installs the plugins and exits in about 17
seconds, and **exits 0 even when the config raises an error**, so the job has to
read the output, not trust the exit code. A first attempt was backed out: on the
runners the plugin install is asynchronous (mason fetches `tree-sitter-cli`
after startup, and a non-interactive sync exits first), the injected broken spec
did not surface its error on Linux, and macOS reported a startup error never
seen here. Read `docs/backlog.md` for what CI showed before retrying.

## 2. Check the manifests agree with the tree

A script over `.krypt/*.toml` and `git ls-files`, run in `lint.yml`:

- every `${HOME}/.local/bin/...` script a `[[command]]` runs is deployed by a
  `[[link]]` (passes today; it is the check the `.swaync-test` rename needed);
- every `[[link]]` `src` exists and every `src_glob` matches a file (passes
  today);
- every tracked file is deployed, a `[[template]]` source, or on an explicit
  repo-only list (`.github/`, `docs/`, `.krypt*`, `.root/` and
  `.local/bin/.root-configs`, which `krypt system root` runs from the clone,
  README ...).

All four that failed the third check are handled now (2026-12-12):
`.config/hjkl/config.toml` is a `[[template]]` (hjkl persists `:set` and dock
changes to it), `.config/hrdr/config.toml` and `.codex/config.toml` are
`[[template]]`s as well (they hold values a machine changes — hrdr its model and
statusbar, codex its `[projects.*]` trust entries — which a link would report as
drift), and `.agents/` is untracked. The check can be built as written, with no
exception list.

## 3. Run the setup wizard non-interactively

`krypt setup --yes --skip-hooks` fills every prompt with its default and runs
the writers (`gitconfig`, `hypr_vars`, ...), which no CI job runs today. Run it
in `test-setup.ps1`'s sandbox and check what each writer produced, for example
that `~/.gitconfig.local` parses with `git config --file`.

## Not in this phase

Already in the backlog, with their reasons: running `krypt update` and its
post-update hooks in CI (they install packages, the agent CLIs and cargo tools,
so a run is long and needs network), installing every deps group rather than
only `core`, and PSScriptAnalyzer warnings.
