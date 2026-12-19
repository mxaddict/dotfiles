# Backlog

## Agent CLIs (`krypt system agents`)

- **CI covers the install, not the hooks or the self-updates.** The `agents`
  workflow (`.github/scripts/test-agents.ps1`) runs `krypt system agents` twice
  on Ubuntu, macOS and Windows runners and checks each CLI's path and
  `--version`, codex's sandbox through the Windows shim, and that the fish
  config or PowerShell profile resolves each first on `PATH`. Not covered: the
  `agent-clis` hooks inside a real `krypt setup` or `krypt update`, and each CLI
  updating itself afterwards.
- **opencode's README and its served installer disagree.** The README says the
  install script honours `OPENCODE_INSTALL_DIR`, `XDG_BIN_DIR` and `~/bin`; the
  script served at `opencode.ai/install` (checked 2026-09-29) hardcodes
  `~/.opencode/bin`, and its self-update re-runs that script. If the script
  starts honouring them, installs move and the `!file_exists` step and the
  `PATH` lines miss them; the `agents` job would fail on that. opencode's docs
  give the script for macOS and Linux only (choco, scoop, npm or mise on
  Windows), but it handles Git Bash on Windows (`MINGW*` → `windows-x64`).
- **opencode cannot update itself on Windows.** Its self-update pipes
  `opencode.ai/install` into bare `bash`, which on Windows is the WSL launcher:
  with WSL installed, the install lands inside WSL. `krypt update` keeps it
  current instead (the Windows variant runs opencode's installer on every call).
  Option: put Git's `bin` ahead of `WindowsApps` on `PATH` in the PowerShell
  profile, which makes `bash` there mean Git Bash instead of WSL. Needs a
  decision.
- **codex's Windows installer adds its own bin dir to the user `PATH`**, ahead
  of `~/.local/bin`, so outside the PowerShell profile `codex` resolves there
  directly. Same binary as the shim, so harmless.
- **Declined: `CODEX_INSTALL_DIR=~/.local/bin` on Windows.** The installer turns
  its install dir into a junction to the current release, which would replace
  `~/.local/bin` and everything in it.
- **`windows-latest` ships no `unzip`.** The same image change that made
  `session`'s tmxr step expand its zip with `Expand-Archive` removed it, and
  opencode's installer unpacks its release zip with `unzip`: the Windows
  `agents` job failed at that step alone (run `48953406941`, 2026-12-12, where
  claude, codex and the codex shim each exited 0). `agents.yml` now installs
  scoop's `unzip` before the smoke test. A machine whose Git Bash has no `unzip`
  fails the same way, so the Windows `system agents` command now checks for it
  first and throws a message that says what is missing.
- **Shims, not symlinks, on Windows.** Windows gives a symlinked exe the link's
  path as its own: pwsh started through one looked for its DLLs beside the link
  and failed. A symlinked codex still ran its sandbox in a test, but the shim
  makes that independent of how codex finds `codex-resources` and `codex-path`.
  The shims use scoop's `kiennq` shim.exe, so they need scoop.

## Windows machine state

- **Elevated sessions cannot cross most of scoop's `current` junctions.** An SSH
  login (always elevated) is refused "The path cannot be traversed because it
  contains an untrusted mount point" (seen 2026-11-27 on Windows 11 Pro 26300
  with scoop 0.6.0). Which junctions fail is not predictable from their owner:
  `scoop`'s own, owned by the user, passed while 48 others owned by the user
  failed, and the elevated install's `tailscale` passed. The PowerShell profile
  works around it in elevated sessions (env vars rewritten to the versioned
  dirs, `~\scoop\shims-elevated` replacing `shims` on PATH); `krypt system sshd`
  sets `DefaultShell` to pwsh's versioned dir because sshd checks that path
  before any profile runs. What is not covered: programs started in an elevated
  session without the profile (`pwsh -NoProfile`, Windows PowerShell, cmd from
  Explorer's "Run as administrator"), and an elevated session that outlives a
  `scoop update` keeps the old versioned paths until its next start. Verified:
  an SSH login loads the profile with no errors and runs zoxide, rg, git, scoop
  and the uutils aliases; an unelevated pwsh keeps `shims` and `current`. Not
  tried: an elevated Windows Terminal tab. Considered and not used:
  `scoop config no_junction`, which would leave the Tailscale service, its tray
  startup entry and `CLAUDE_CODE_GIT_BASH_PATH` pointing at a removed version
  after each update.
- **`krypt system sshd` is verified on one machine only.** On the first Windows
  machine it installed the OpenSSH Server capability (one UAC prompt), the
  second run did nothing without a prompt, and a newer `~\.ssh\authorized_keys`
  timestamp made the next run copy it to `administrators_authorized_keys` (one
  prompt); a key login to `localhost` then worked. Not tried: a declined prompt,
  a non-admin account (the copy is skipped), the hooks through a real
  `krypt setup`/`krypt update`, or the versioned shell path being repointed
  after a pwsh update. CI does not run it.
- **SSH logins are elevated, and that is kept for now.** Windows OpenSSH gives
  an admin account its full token, with no setting to log in filtered, so
  starship's `username` module shows `Administrator` (its label for an elevated
  session; `whoami` is still the user). Deferred by the owner on 2026-11-27: a
  normal-user shell with a `sudo`, built on gsudo (scoop `main`): the profile of
  the elevated login starts `gsudo --integrity Medium pwsh`, authorizes it with
  `gsudo cache on --pid <pid>` (no UAC needed from an elevated parent, which
  matters as no UAC prompt can show over SSH), and aliases `sudo` to `gsudo`.
  Equivalent to NOPASSWD sudo: guards against accidents, not a security
  boundary. Unverified: whether gsudo's Medium token drops Administrators or
  only lowers the integrity level, and whether it can cross scoop's junctions
  (which would make `shims-elevated` unneeded over SSH). The other option, a
  separate standard account for SSH, cannot elevate at all over SSH (UAC needs
  the desktop).
- **fnm's profile branches have not run anywhere.** fnm is in no deps group. The
  other tools' branches do run: `deps.yml` dot-sources the profile after
  installing the scoop `core` group (checking only the coreutils aliases), and
  `test-setup.ps1` loads it without them.

## PowerShell profile

- **Interactive keys, partly verified.** Driven in a real Alacritty with
  SendKeys on the first Windows machine: the grey history suggestion, → taking
  it, ↑ searching for the typed prefix, and Tab opening gh's completion menu.
  Not exercised: End, Alt+→, ↓, the `:q` Enter rewrite, and what the PSFzf
  bindings (Ctrl+T, Ctrl+R, Ctrl+F, Ctrl+G, Ctrl+S) do once pressed; the profile
  check only proves they are bound. CI checks Tab, ↑ and → are bound.
- **Tool completions are cached** under `%LOCALAPPDATA%\PowerShell\completions`
  and printed again when the tool's exe is newer than its cache. cobra-based
  tools (gh, glab, doctl) print `Completion ended with directive: ...` on stderr
  for every completion; an interactive shell does not show it, but a
  `pwsh -Command` run whose stderr is captured does.
- **fzf.fish's variables (Ctrl+V) and processes (Ctrl+P) pickers have no PSFzf
  equivalent** and were not ported; those keys keep PSReadLine defaults.
- Left out as Linux-only: `MANGOHUD`, `GPG_TTY`, `PARU_PAGER`, `MANPAGER`, the
  `batcat` shim and the Homebrew `PATH` entries.

## krypt

- **`[[command]]` steps swallow output and have no stdin.** `RealProcessExec` in
  `krypt-core/src/runner.rs` pipes stdout/stderr and nulls stdin for every step;
  output survives only through `capture`. So `krypt system nproc` prints nothing
  and `krypt system clearkeys` cannot prompt — on every OS, not just Windows.
  Options: inherit stdio for steps without `capture`/`pipe` (hooks would then
  stream their output during `krypt update`), or add a per-step
  `interactive = true`. Needs a decision.
- **`${DOCUMENTS}` is `%USERPROFILE%\Documents` on Windows**
  (`Resolver::resolve_var_with_stack`). When Documents is redirected (OneDrive
  folder backup is common on Windows 11), the PowerShell profile deploys where
  PowerShell does not read it. Options: resolve the Documents known folder
  unless `HOME` is overridden (keeps sandboxed runs working), or set
  `[paths] DOCUMENTS` per machine. Not an issue on the current machine.
- **krypt's own open items** (notify backends, interactive steps, CI toolchain)
  are tracked in `kryptic-sh/krypt` under `docs/backlog.md`.
- **CI runs the published krypt release binary, whose highest required symbol is
  `GLIBC_2.39`.** That is the `x86_64-unknown-linux-gnu` asset, which
  `.github/actions/krypt` now downloads (`objdump -T` on the real v0.7.0 asset
  lists nothing newer). Everything in `.krypt` parses with that build, and the
  runners and container images CI uses are newer today, but nothing pins that:
  if a krypt release ever needs a newer glibc than an image provides, that image
  fails at the action's `krypt --version` step with no dotfiles change here,
  which is the point of the check. krypt also publishes
  `x86_64-unknown-linux-musl`, which would remove the coupling; nothing in this
  repo has run that build. Decided here: CI follows the newest release, resolved
  at run time, so a broken release reddens CI with no dotfiles change — an
  accepted trade, and what the weekly schedules exist to surface. Considered and
  declined: comparing the resolved tag against `krypt_min` (`.krypt.toml`)
  inside CI, which nothing does today, so nothing automated notices a floor
  bumped ahead of the newest release. Accepted, because a bash version
  comparison would duplicate the ordering krypt already implements for its own
  warning, and the exposure is a floor that only shows up in the warning the
  next `krypt update` prints.
- **The stow-era frozen copies are settled on the Arch machine (2026-12-12).**
  The `~/.files` clone was retired on 2026-10-21 (krypt's clone is
  `~/.config/krypt/repo`) and each `~ -> .files` symlink was replaced by the
  file it pointed to, so those files belong to krypt now:
  `.config/hjkl/config.toml` is a `[[template]]` seeded at the one path every
  platform uses (hjkl resolves it through XDG everywhere and persists `:set` and
  dock changes to it), while `.config/hrdr/config.toml` and `.codex/config.toml`
  are `[[template]]`s because each holds values a machine changes (hrdr's model
  and statusbar, codex's `[projects.*]` trust entries). A link would report
  every such edit as drift. `.config/nushell` was on the old list but is not a
  config here: `~/.config/nushell` holds only nushell's `history.txt`, so there
  is nothing to adopt. `.agents/` is untracked rather than managed: it is an
  install target for agent skills (`find-skills`), and the machine's copy is
  identical. Repo-meta (`docs`, `.krypt*`, `.gitignore`) stays deliberately
  unmanaged.

## Not ported to Windows

- `system clear`, `system clearkeys`, `menu mail`, `menu emoji-update` and
  `browser open` are gated to Linux/macOS (or Linux) and refuse on Windows, and
  their bash scripts are not deployed there. `env up`, `env down`,
  `system nproc` and `ollama pull-all` have PowerShell ports in
  `.local/bin/*.ps1`, which duplicate the bucket name, stage list and model
  lookup of their bash originals.
- **fish on Windows**: Alacritty and the profile use PowerShell 7 with uutils
  coreutils until a usable native fish build exists; fish and its config are
  Linux/macOS only.

## tmxr

tmxr replaced tmux: its built-in defaults are a port of the old `tmux.conf` and
its plugins, so the repo deploys no tmxr config, and `t` is a shell alias for
`tmxr`, whose bare form opens the session named after the current directory.

- **Considered and declined: keeping the old `t` script's three windows.** The
  `[hooks] session-created = ["new-window -d", "new-window -d"]` config tmxr
  documents for this also fires when tmxr restores a saved session at server
  start (`resurrect.rs` builds it through `Server::new_session`, which queues
  `session-created`). Verified with tmxr 0.9.0 on a scratch `-L` server: a
  three-window session came back with five, and would gain two more on every
  restart. Revisit once tmxr skips the hook on restore.
- **PowerShell's OSC 9;9 prompt hook is unverified under tmxr.** The profile's
  `Invoke-Starship-PreCommand` announces the directory so tmxr's splits open
  there on Windows, as tmxr's README describes; nobody has yet split a pane in
  tmxr on Windows with it. It only runs when starship draws the prompt.

## lyr

lyr replaced waybar and swaync on 2026-10-26: Hyprland starts it, and the
notification, Wi-Fi, audio and Bluetooth binds and the `krypt menu` commands run
`lyr` subcommands.

- **lyr is off by default on macOS and Windows**, by the owner's choice on
  2026-10-26: the `kryptic` group installs it there (`kryptic-sh/tap/lyr`,
  `kryptic-sh/lyr`), but nothing starts it, since only `hyprland.lua` runs it.
  Turning it on later would take a launchd agent on macOS (plus, under
  AeroSpace, an `exec-and-forget lyr event workspace` callback, as `lyr --help`
  describes) and a Startup-folder shortcut or scheduled task on Windows, each
  deployed by a `[[link]]`.
- **Existing `apps.lua` files keep `notify = "swaync-client"`.** It was dropped
  from `apps.template.lua`, but `krypt setup` renders that template once, so
  machines set up before keep the line. Nothing reads it any more; delete it by
  hand if wanted.

## hrdr hub (`crusty.page`)

- **The hub is hand-configured on `crusty.page`, not tracked anywhere.** Set up
  on 2026-12-20: hrdr 0.32.0 from the release `.deb`; the systemd unit
  `hrdr-hub.service`, run as the `hrdr` system user with state in
  `/var/lib/hrdr`; the bearer token in `/etc/hrdr/hub-token` (mode `0600`). The
  node listener is bound to crusty's tailnet address only. crusty was joined to
  its own headscale as `crusty` with `--accept-dns=false`, and ufw allows the
  node port only on `tailscale0`. The web UI is public at
  `https://hrdr.crusty.page` through a Caddy `reverse_proxy` site; the
  pre-change Caddyfile is at `/etc/caddy/Caddyfile.bak-2026-12-20`.
- **Only `mxaddict-pc` is a node so far.** Its `~/.config/hrdr/config.toml` (not
  deployed by krypt) has the `[hub]` block with `auto_connect = true`. Adding
  `slowassdell` or `mxaddict-x13` means hrdr 0.32.0 there, its
  `hrdr hub --print-node` fingerprint added as another `--allow-node` in the
  unit, and the same `[hub]` block (the hub prints it on start).
- **The token was shown in a chat on 2026-12-20 and is owed a rotation:**
  rewrite `/etc/hrdr/hub-token` with a new random value (owner `hrdr`, mode
  `0600`) and restart `hrdr-hub`. The hub's session list is memory-only, so a
  restart empties it until nodes reconnect.

## gatr (`kryptic-sh/gatr`)

- **One lock per home, not per machine:** WSL, VMs, containers and other users
  have their own `GATR_DIR` and do not see it, so `## Performance measurements`
  in `.config/agents/AGENTS.md` has heavy guest work launched from the host
  under the host's `gatr job`. A network home used from two machines does not
  share it dependably either: file locks there are the server's or client's, not
  the kernel's, and gatr warns on every call when `GATR_DIR` is on NFS, SMB,
  FUSE and similar filesystems.
- **Low compute mode does not pin jobs to CPUs on macOS:** macOS has no CPU
  affinity API, so a job there gets niceness 19 and the background band only,
  and says so; several jobs together can use more than `LOW_COMPUTE_CPUS` cores.
  `## Low compute mode` in `.config/agents/AGENTS.md` asks agents to start one
  heavy job at a time there.
- **GPU use in low compute mode is a rule only.** Nothing in `gatr` stops a job
  from using the GPU; `## Low compute mode` in `.config/agents/AGENTS.md` asks
  agents not to. Hiding devices from jobs (`CUDA_VISIBLE_DEVICES=`,
  `HIP_VISIBLE_DEVICES=`, a Vulkan device filter) was considered and not done:
  per vendor, and missed by any program that ignores them.
- **Unmeasured on Windows: whether a new job shows in `gatr status` at once.**
  gatr writes and locks a job's entry before starting its command, so the
  several-second lag agent-lock had there should be gone, but nobody has timed
  it on a Windows machine; `## Performance measurements` in
  `.config/agents/AGENTS.md` keeps the caveat until someone does. Time a
  `gatr job -- <exe>` against `gatr status` there and drop the caveat if it is
  listed at once.
- **Two Windows caveats in the rules wait on gatr.**
  `## Performance measurements` in `.config/agents/AGENTS.md` has agents run
  MSYS programs other than bash (Git's `sort`, `grep`, `find`) inside `bash -c`,
  since gatr ≥ 0.1.1 quotes only Git Bash's arguments for MSYS, and name a
  script on `PATH` with its extension, since `resolve::candidates` never tries
  an extensionless bare name as typed. That Git's other MSYS programs receive
  arguments like `it's` or `*.c` changed is read from the msys2 runtime (cited
  in `resolve::msys_arg`'s doc comment), not run: gatr's Windows tests check
  MSYS quoting only for bash. Both are in `docs/backlog.md` on gatr's `main`
  (not in the v0.1.1 tag's copy), as "msys tools other than bash still get std's
  quoting on Windows" and "Extensionless scripts are not found by bare name on
  Windows"; drop each caveat once a gatr release fixes it.
- **No dotfiles CI job runs gatr.** The deleted agent-lock tests ran the
  deployed lock on Linux, macOS and Windows; gatr's own CI tests it now, and
  `deps.yml` only checks that `gatr-bin`, `cargo:gatr`, `kryptic-sh/tap/gatr`
  and `kryptic-sh/gatr` resolve (`krypt deps --check`), installing just the core
  group. Running `gatr status` here would mean installing the kryptic group in
  CI, which was not done.
- **Each machine cuts over to gatr at once, by hand.** gatr shares no state with
  agent-lock (jobs, measurements or mode), so after `krypt update` (which prunes
  the deployed `agent-lock` and `agent-lock.ps1`) run `krypt deps` for the
  kryptic group to install gatr, and re-run `gatr mode low-compute` if the mode
  was on. `~/.cache/agent-locks` is left behind on every machine; remove it by
  name once no agent-lock job is running there.

## CI

- **PSScriptAnalyzer enforces only `ParseError` and `Error` severity** (the
  `psscriptanalyzer` job in `lint.yml`). Warning-level rules are not enforced;
  how many warnings the existing `.ps1` files raise has not been measured, so
  turning them on may need fixes or per-rule suppressions first.
- **`test-setup.ps1` never deletes its sandbox.** It creates
  `dotfiles-home-<guid>` under the temp directory, deploys into it and leaves it
  there, so every local run adds a directory; a runner discards it, so the cost
  is disk only. Removing it in the `finally` needs care, because the failure
  messages quote paths inside it.
- **`.github/scripts/*.sh` are not shellchecked.** `lint.yml`'s `shellcheck` job
  globs `.local/bin/*` only, so `test-root.sh`, `test-session.sh` and
  `test-hyprland.sh` are linted only when someone runs shellcheck by hand; none
  of them has been measured against the rules that would flag the rest of the
  tree.

## Coverage gaps

- **The README's `~/.files` migration misses chained links.** Step 3 resolves
  each link with `readlink -f`, which follows the whole chain, so a link into
  the clone whose target there is itself a link pointing outside it resolves
  outside `~/.files` and is not listed; deleting the clone then breaks it. No
  such link existed on `slowassdell`, so the snippet stayed simple. Fix if one
  turns up: resolve one hop (`readlink`, made absolute) instead of the chain.
- **Post-update hooks are not run anywhere in CI**: `krypt update` needs a repo
  it can pull, and `test-setup.ps1` uses `krypt link`.
- **Alacritty's macOS shell entry is unverified on a Mac.**
  `.config/alacritty/macos.toml` runs fish through `/usr/bin/env` with a PATH
  naming both Homebrew prefixes, because a configured shell is spawned with
  Alacritty's own environment (checked in `alacritty_terminal`'s `tty/unix.rs`)
  and apps started from Finder get launchd's PATH. Alacritty cannot run in CI.
- **The `developer-mode` hooks, partly verified.** On the first Windows machine,
  with Developer Mode switched off, `krypt setup` turned it back on through the
  `post-setup` hook (one UAC prompt), and `krypt system devmode` exits without
  prompting when it is already on. The `post-update` hook runs the same command
  but was not run through a real `krypt update`, and a declined UAC prompt was
  not tried. CI never runs `krypt setup` or the hooks.
- **The `session` workflow runs a stub, not Claude Code.** It checks the flow in
  AGENTS.md's "Starting a Claude session" with the real tmxr, `t`, `c` and shell
  configs, but `claude` is `.github/scripts/claude-stub.ps1`, since the CLI
  cannot log in in CI. Not covered: the real trust prompt's wording and keys,
  and how Claude Code spells a Windows path as its key in `.claude.json` (the
  stub writes `(Get-Location).Path`). Covering them needs a credential in CI,
  which is the owner's call.
- **Step 1's other existing-session branches are not tested.** The `session`
  workflow covers an existing session idle at the shell (`start_claude` in
  `.github/scripts/test-session.sh`), but not "Claude already running there" or
  "anything else, ask". The first can't be told apart there on Windows: the stub
  runs under `pwsh`, the same `#{pane_current_command}` as the shell. What real
  Claude Code shows there is unverified on Windows; on Linux it is `claude`.
- **Only the `core` group is installed in CI**; every other group is resolved
  with `krypt deps --check`, not installed.
- **The fish check misses `source` of a directory.** fish prints
  `source: Error while reading file '…'`, not the
  `Error encountered while sourcing file` line the check fails on, so a config
  that sources a directory still passes. Nothing in `config.fish` does that
  today.
- **The `ensure-hypr-workspaces` hooks are not exercised in CI.**
  `test-hyprland.sh` replicates the hook's `touch`, because the `hypr` job runs
  `krypt link` and no hook, so a broken or removed hook leaves that job green.
  Running the hook means running `krypt setup --yes`, which also runs the
  `kryptic-deps`, `agent-clis` and `root-configs` hooks.
- **The Neovim config is not loaded in CI.** An attempt on 2026-12-12 ran
  `nvim --headless "+Lazy! sync" +qa` against the sandboxed config in
  `test-setup.ps1`, and was backed out with `git revert` (see `3f4b4cf` and
  `685efa2` in the history). What CI showed, in order: LazyVim installs
  `tree-sitter-cli` through mason _after_ startup, and a non-interactive sync
  exits first, so nvim-treesitter's spec build reported unmet requirements until
  the CLI was installed up front; with that fixed, the deliberately broken
  config did not surface its error on `ubuntu-latest` (that run printed nothing,
  though the same shape worked here); and `macos-latest` reported a startup
  `stack traceback: [C]: in function 'error'` that has not been reproduced on
  Linux. Retrying needs a startup path that does not race mason's async installs
  and per-OS output that says what failed.

## Packages

- **`deps (macos)` fails on `gemini-cli` since 2026-12-19.** Homebrew disabled
  its `gemini-cli` formula (`disabled: true`, reason `unsupported`, last version
  0.74.0, per `formulae.brew.sh/api/formula/gemini-cli.json`), so
  `krypt deps --check` reports it missing; the run for `fb4d238` on 2026-12-17
  passed. Needs a decision: install it on macOS from npm (`@google/gemini-cli`,
  as on apt and dnf) or drop it there.

Gaps `krypt deps --check` confirmed against the distro repositories and
Homebrew/scoop catalogs, with no fix available inside the manifest:

- **Not packaged for apt or dnf, and not a crate**: `gemini-cli` (npm), `doctl`
  on apt, `lazygit` on dnf, and the kryptic-sh tools without a crates.io release
  (`pikr`, `buffr`, `inbx`, `hodl`, `krypt`). On Windows the kryptic-sh scoop
  bucket has pikr, buffr, hrdr, krypt, lyr and tmxr; `inbx`, `hodl` and
  `gemini-cli` are missing there. pikr and buffr publish `.deb`/`.rpm` release
  assets, which neither `krypt deps` nor apt/dnf can install by name. Options: a
  kryptic-sh apt/rpm repository, an npm source in krypt, or leaving them to the
  Arch/Homebrew lists.
- **Tailscale is installed on Arch and macOS only** (2026-11-27). Debian and
  Fedora ship no `tailscale` package; it comes from Tailscale's own apt/rpm
  repository, which krypt cannot add. scoop's `extras/tailscale` has a
  `pre_install` that errors unless the shell is elevated, while `krypt deps`
  runs scoop as the user, so listing it would fail every Windows install. The
  Windows machine has it from an elevated `scoop install`. Options: a
  `krypt system` step that adds the repository or elevates for this one package,
  or installing it by hand (`curl -fsSL https://tailscale.com/install.sh | sh`
  on Linux, an elevated `scoop install extras/tailscale` on Windows).
- **`cargo:` entries need a default Rust toolchain.** On apt, dnf and scoop,
  `cargo:hjkl` and friends (and `cargo:starship` and `cargo:dysk` on dnf) build
  with `cargo`, which Debian's and Fedora's `rustup` packages leave without a
  default toolchain until `rustup default stable` runs — and the
  `rustup-default-stable` hook only runs on `krypt update`, never on a manual
  `krypt deps`. So on a fresh apt or dnf machine the `kryptic-deps` post-setup
  hook (`cargo:gpur`, `cargo:hjkl`, ...) fails until the first `krypt update`,
  whose `kryptic-deps` hook runs after `rustup-default-stable`. Unverified: no
  apt/dnf machine has run either hook yet. On Windows, krypt 0.4.1 picks up the
  `PATH` a scoop `rustup` install adds, so the `cargo:` entries no longer need a
  second run; not yet seen on a fresh machine.
- **The kryptic-sh Homebrew tap must be trusted**
  (`brew trust --tap kryptic-sh/tap`) before Homebrew installs anything from it,
  including krypt itself. krypt does not trust taps on its own; the README and
  the macOS deps job do it explicitly.
- **Alacritty has no Homebrew install on macOS.** Homebrew disabled the
  `alacritty` cask on 2026-09-01 because it does not pass Gatekeeper, so it was
  dropped from the `core` brew list. Options: the signed DMG from Alacritty's
  GitHub releases by hand, `cargo:alacritty` (a binary without the `.app`
  bundle, so no Dock/Finder launch), or another terminal on macOS. The macOS
  entry point in `.config/alacritty/` still deploys for a manual install.

- **`.config/paru/paru.conf` replaces `/etc/paru.conf` instead of extending
  it.** It `Include`s the system config first; dropping that line silently turns
  off `PgpFetch`, `Devel`, `Provides` and `DevelSuffixes`. `RemoveMake` and
  `CleanAfter` are enabled there so paru no longer leaves build dependencies
  behind in the cache.

## Git

- **A clone made before `.gitattributes` still has CRLF.** `.gitattributes`
  (`* text=auto eol=lf`) now pins LF, but an existing Windows checkout made
  under Git for Windows' system `core.autocrlf = true` keeps its CRLF working
  tree, and `krypt link` copies those bytes out. Re-check it out once
  (`git rm -rq --cached . && git reset -q --hard` on a clean tree), then
  `krypt link`.
- **`core.excludesfile = ~/.gitignore` names a file nothing deploys.** The
  repo's `.gitignore` is repo-meta, not a global ignore list, so on a krypt-only
  machine git has no global ignores. Options: a dedicated global ignore file
  with a `[[link]]`, or drop the setting.
- **Claude Code rewrites the deployed `~/.claude/settings.json`.** Changing a
  setting through `/config` writes to that file, so `krypt diff` reports it
  drifted and `krypt link` skips it as a conflict until the change is pulled
  back with `krypt adopt ~/.claude/settings.json` or the file is replaced.
  Settings are meant to be changed in `.claude/settings.json` here instead.
- **`krypt setup` drops most template comments.** Writing `~/.gitconfig.local`
  from `.gitconfig.local.template` kept only the commented-out
  `; signingkey = ...` and `; gpgsign = true` lines; the explanatory comments
  and the `; [commit]` header above `gpgsign` are gone. Cosmetic here; belongs
  in krypt's own backlog (the `gitconfig` writer).
- **Declined for AGENTS.md: a rule against
  `git fetch origin "pull/N/head:refs/remotes/pr/N"`.** It was reported as
  failing silently in kryptic-sh/infr, but it did not reproduce: in a fresh
  repo, `git fetch -q origin "pull/38/head:refs/remotes/pr/38"` on
  kryptic-sh/krypt exited 0 and created the ref (checked 2026-11-26). The likely
  cause was an existing `refs/remotes/pr/N` that a contributor's force-push made
  non-fast-forward, which a refspec without `+` refuses. That was not recorded
  at the time, so it is a guess. Add the rule only with a case that reproduces.

## Root configs (`krypt system root`)

- **systemd 262 breaks TPM2 LUKS unlock sealed under older systemd.** It adds
  `systemd-pcrosseparator.service`, which runs in the initrd before
  `cryptsetup.target` and extends PCRs 0-7, 9 and 12-14 with `os-separator`. A
  `systemd-tpm2` token sealed to PCR 7 before the upgrade no longer matches, so
  `systemd-cryptsetup` logs "TPM policy does not match current system state" and
  falls back to the passphrase. Seen on the first boot after upgrading systemd
  261.2 to 262.2 (2026-11-27). The fix is to re-enroll from the running system,
  whose PCR 7 already includes the separator:
  `sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 <luks partition>`.
  Any other machine unlocking through the TPM needs the same after its upgrade.
  Nothing in this repo sets up TPM unlock; it is enrolled by hand per machine.
  Considered and not done: binding to a signed PCR 11 policy (a `ukify`-signed
  UKI), which would survive such changes but needs signing keys in the
  mkinitcpio preset.

- **Not carried over from the old `.local/bin/.deps`** (deleted in dfe7f99),
  which applied `.root/` before krypt did:
  - Signing fwupd's EFI binary with `sbctl sign` for Secure Boot, which
    `fwupd.conf`'s `DisableShimForSecureBoot` relies on. Needs sbctl keys
    enrolled first, so it is per machine.
  - `pass-secret-service` (a user unit) and the `vi`/`vim`/`v` → nvim symlinks
    in `/usr/local/bin`.
- **ufw opens SSH alone, by decision (2026-11-05).** The old script also allowed
  http, https, mdns (5353), 42069, 9993/udp (zerotier), 11434 (ollama) and
  Steam's 27031-27036/udp and 27040/tcp. The step does not remove rules a
  machine already has, so machines set up by the old script keep those ports
  until `sudo ufw delete` removes them.
- **Vulkan drivers are not picked by GPU, by decision (2026-11-05).** The
  kryptic group installs mesa's drivers for every vendor, and the loader uses
  only those matching a GPU, so one fixed list works everywhere. Detecting the
  vendor (`/sys/class/drm/card*/device/vendor`) would need a script step, since
  deps groups are fixed lists, and was declined. The cost: NVIDIA's own driver
  (`nvidia-open` with `nvidia-utils`, which carries its Vulkan driver) stays a
  manual install, as the README says.
- **`auto-power-profile` assumes a laptop.** It reads
  `/sys/class/power_supply/BAT0` and `AC`, and the step enables
  `power-check.timer` (every minute) and installs the udev rule everywhere. On a
  machine without those it fails each time it runs. Not checked on a desktop.
- **No microcode package.** `mkinitcpio.conf` has the `microcode` hook, but
  neither `intel-ucode` nor `amd-ucode` is in a deps group, since which one
  depends on the CPU. Without one the hook adds nothing.
- **Only the default clone path.** `krypt system root` runs the script from
  `${XDG_CONFIG}/krypt/repo`, because krypt has no variable for its repo path
  and `krypt setup` runs hooks before the first `krypt link`. A repo placed
  elsewhere with `krypt init --repo-path` has to run its own
  `.local/bin/.root-configs`.
- **Nothing reports drift in `/`.** `krypt update` does not reapply `.root/` (it
  would overwrite deliberate local changes and rebuild the initramfs), and
  `krypt diff` covers only `[[link]]` destinations, so a machine's `/etc` can
  drift unnoticed: `slowassdell`'s `/etc/gai.conf` lacked the repo's
  `precedence ::ffff:0:0/96 100` (prefer IPv4) until it was reinstalled on
  2026-11-11.

## Decisions needed

- **`.config/cargo/config.toml` is deployed where cargo never reads it.** cargo
  reads `$CARGO_HOME/config.toml` (`~/.cargo/config.toml`), and nothing here
  sets `CARGO_HOME`. Its `jobs = 16` is overridden by `CARGO_BUILD_JOBS` from
  the fish and PowerShell configs anyway. Options: retarget it to
  `~/.cargo/config.toml`, or delete it.
- **A machine that still has a `~/.files` clone needs its frozen copies handled
  before the clone goes.** Only the Arch machine is done (see `## krypt`). On
  machines set up the stow way, `~/.claude`, `~/.claude-work` and `~/.codex`
  were symlinks into the clone holding credentials and session state, so each
  one is per-machine work. Options: copy the symlink targets out of the
  `~/.files` clone and keep those files, or re-seed them from the repo — the
  `[[link]]`s deploy `.claude/settings.json`, the two `CLAUDE.md` copies and
  `.codex/AGENTS.md`, `.codex/config.toml` is a `[[template]]`, and each CLI
  logs in again to recreate its credentials. Needs a decision.
- **`~/.gitignore` is a drifted copy of the repo's `.gitignore`.** The
  `.gitconfig` names it as `core.excludesfile`, so every repo on the machine
  ignores what it lists, and nothing deploys it: it still carries the stow-era
  rules (Vieb, `.claude/statusline-command.sh`) and lacks the ones added since
  (`/.ssh/`, `.gemini/*`). Options: link the repo's `.gitignore` to it, keep a
  global excludes file of its own apart from the repo's, or drop the setting.
