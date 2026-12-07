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
- **Package-manager opencode stays installed on existing machines.** opencode
  left the `dev` group (pacman, brew, scoop), but nothing uninstalls it, and
  opencode's installer skips when the `opencode` on PATH is already the latest,
  which makes `krypt system agents` fail with a message naming it. Remove it by
  hand (`sudo pacman -Rns opencode`, `brew uninstall opencode`); scoop's was
  removed on the first Windows machine.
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
- **Shims, not symlinks, on Windows.** Windows gives a symlinked exe the link's
  path as its own: pwsh started through one looked for its DLLs beside the link
  and failed. A symlinked codex still ran its sandbox in a test, but the shim
  makes that independent of how codex finds `codex-resources` and `codex-path`.
  The shims use scoop's `kiennq` shim.exe, so they need scoop.

## Windows machine state

- **Machines set up with winget keep those installs.** The Windows groups moved
  from winget to scoop, and nothing uninstalls the winget copies, so a machine
  that ran the old `krypt deps` has both (e.g. `Git.Git` under `Program Files`
  and scoop's `git`). Which one runs depends on `PATH` order; removing the
  winget ones is a manual `winget uninstall` per package. Done on the first
  Windows machine on 2026-09-21, which found: close winget's Alacritty and
  anything running its Git Bash first, since both are files in use (Claude
  Code's Bash tool is one: point `CLAUDE_CODE_GIT_BASH_PATH` at scoop's
  `apps\git\current\bin\bash.exe` before removing `Git.Git`). The Neovim and
  starship MSIs failed under `winget uninstall --silent` with 1603, but
  `msiexec /x {product-code} /qn` run elevated removed them (so did GitHub CLI
  and Node). Unverified: that Terminal's default `PowerShell` profile moves to
  scoop's pwsh once winget's `Microsoft.PowerShell` is gone. Two traps:
  - **rustup**: winget's uninstall runs `rustup self uninstall`, which deletes
    `~/.cargo` and `~/.rustup` (toolchains and `cargo install`ed tools). Scoop's
    rustup keeps both in `~/scoop/persist/rustup`, so move them there before
    `scoop install rustup`, then delete only the `Rustup` key under
    `HKCU\...\Uninstall` so winget forgets it.
  - **Thunderbird/Firefox**: a new install location is a new "install" to
    Mozilla, which makes itself a fresh profile. Before first start, point
    `Default=` for the install in `profiles.ini` and `installs.ini` at the
    existing profile (the install's hash only appears after one start, so start
    once, close, fix, start again).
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
- **Dotfiles CI builds krypt `main`** (`.github/actions/krypt`) because the
  manifests used features unreleased at the time: per-platform `[[command]]`
  overrides, `platform` lists, `cargo:` deps entries and `krypt deps --check`.
  Everything the manifests use has shipped as of krypt **0.4.1** (2026-09-21:
  scoop buckets and state, the recorded-repo lookup, `krypt adopt`), which is
  `krypt_min`, and it is on GitHub Releases, the tap, the scoop bucket and the
  AUR. `setup.yml` can switch from building `main` to that release binary.
  Tracking `main` unpinned still means a krypt commit can turn this repo's CI
  red with no dotfiles change; pinning a tag makes runs reproducible at the cost
  of no longer exercising new krypt changes. Needs a decision.
- **krypt's own open items** (notify backends, interactive steps, CI toolchain)
  are tracked in `kryptic-sh/krypt` under `docs/backlog.md`.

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
- **tmux stays installed on existing machines.** It left the `core` deps group,
  but `krypt deps` installs only; remove the package by hand where it is no
  longer wanted.
- **PowerShell's OSC 9;9 prompt hook is unverified under tmxr.** The profile's
  `Invoke-Starship-PreCommand` announces the directory so tmxr's splits open
  there on Windows, as tmxr's README describes; nobody has yet split a pane in
  tmxr on Windows with it. It only runs when starship draws the prompt.

## lyr

lyr replaced waybar and swaync on 2026-10-26: Hyprland starts it, and the
notification, Wi-Fi, audio and Bluetooth binds and the `krypt menu` commands run
`lyr` subcommands.

- **waybar's package stays installed until removed by hand on each machine.**
  The dotfiles dropped waybar on 2026-11-08, but `krypt deps` only installs, so
  machines that had it keep it; nothing starts it, so it is only disk space.
  `sudo pacman -Rns waybar` removes it. Done on `slowassdell` (2026-10-26) and
  `mxaddict-pc` (2026-11-08).
- **swaync's package stays installed until removed by hand on each machine.**
  The dotfiles dropped swaync on 2026-11-02, but `krypt deps` only installs, so
  machines that had it keep it, and with it a D-Bus activation file
  (`/usr/share/dbus-1/services/org.erikreider.swaync.service`): the first
  notification sent while nothing owns `org.freedesktop.Notifications` starts
  swaync, which keeps the name, and lyr leaves notifications to it. Removing it
  takes `sudo pacman -Rns swaync`, then `systemctl --user stop swaync` if it is
  running, then restarting lyr so it claims the name. Done on `slowassdell`
  (2026-10-26) and `mxaddict-pc` (2026-11-02). Not yet on `mxaddict-x13`, which
  still had waybar and swaync installed and running on 2026-11-27.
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
- **`deps (windows)` fails on every commit since 2026-12-04** (seen 2026-12-06
  on `f4237215`, `1fac437` and `718b3c6`; first failing run on `2175d75a`). The
  step "The profile handles TERM=dumb and tmux-256color cleanly" loads the
  PowerShell profile with `TERM=tmux-256color` and expects starship to be
  initialised after the fallback to `xterm-256color`; on the runner
  `STARSHIP_SHELL` stays empty, so the profile did not run starship's init on
  that path. The other platforms and workflows pass. Not investigated: whether
  the profile or the runner's starship install changed on 2026-12-04, and
  whether it reproduces on this machine. Until it is fixed every push here ends
  with one red job, which hides a new failure in the same workflow.

## Coverage gaps

- **The README's `~/.files` migration misses chained links.** Step 3 resolves
  each link with `readlink -f`, which follows the whole chain, so a link into
  the clone whose target there is itself a link pointing outside it resolves
  outside `~/.files` and is not listed; deleting the clone then breaks it. No
  such link existed on `slowassdell`, so the snippet stayed simple. Fix if one
  turns up: resolve one hop (`readlink`, made absolute) instead of the chain.
  The same scan also misses absolute links stored _inside_ a directory that step
  4 moves out of the clone, since step 3 prunes `~/.files`: on `mxaddict-x13`
  (2026-11-27) four links in the Claude plugin cache
  (`~/.claude/plugins/cache/caveman/…/compress/{scripts,SKILL.md}`) pointed at
  `/home/mxaddict/.files/.claude/…` and dangled after the move; they were
  repointed at `~/.claude/…` by hand. A one-hop scan of `$HOME` for targets
  containing `/.files` after step 4 finds these.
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

## Packages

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

### Arch machine package state (audited 2026-11-01)

An audit of the Arch machine removed every orphan `pacman -Qtd` reported (59
packages, ~940 MiB) after checking that no installed ELF file under `/usr/bin`,
`/usr/lib`, `/usr/lib32`, `/usr/libexec` or `/opt` names any of their sonames.
`.config/paru/paru.conf` now enables `RemoveMake` and `CleanAfter`, which was
the cause of most of them. That file replaces `/etc/paru.conf` instead of
extending it, so it `Include`s the system config first; dropping that line
silently turns off `PgpFetch`, `Devel`, `Provides` and `DevelSuffixes`. What the
audit raised and did not settle:

- **`sway` and `rofi` are installed but in no deps group.** The machine runs
  Hyprland (the `hyprland` group); `sway` pulls `wlroots0.20`, and `rofi` is
  configured under `.config/rofi/` while the `hyprland` group never names it.
  Decision: add both to a group, or uninstall them. `sway`'s old `wlroots0.19`
  was removed in the audit, so nothing depends on the leftover.
- **`wpebackend-fdo` and `libwpe` exist in no repository and no AUR package any
  more.** Both are marked foreign; `wpebackend-fdo` is explicitly installed and
  `libwpe` is its only dependant. No installed binary names
  `libWPEBackend-fdo-1.0.so`, so nothing uses them, and neither can be
  reinstalled or upgraded once removed. Probably left from a `webkit2gtk` WPE
  backend that moved on. Not removed: they were explicit, so the intent behind
  installing them is unknown.
- **`paru-debug` 2.1.0 is a stale debug package** from a local `paru` build;
  `paru` itself is 2.2.0, and no other `-debug` package is installed. Removable
  with no effect on `paru`.
- **`breeze` (38.79 MiB) is declared in the `apps` group, but only its
  `breeze-cursors` dependency is in use** — the `Breeze_Light` cursor named by
  `.config/gtk-3.0/settings.ini`, `.config/gtk-4.0/settings.ini`,
  `.config/dconf/user.ini` and `hyprland.lua`. Its other dependency,
  `breeze-icons`, is required by `kiconthemes` for `hyprqt6engine`, so it stays
  either way; nothing reads the Plasma style itself, since
  `QT_QPA_PLATFORMTHEME` is `hyprqt6engine`. Option: swap `breeze` for
  `breeze-cursors` in the group. Unverified: whether `hyprqt6engine` falls back
  to the Breeze style for anything.
- **`openbox` was installed by hand and removed in the audit** (it shipped
  eleven GTK2 themes under `/usr/share/themes` that nothing selects).
- **The caches were not cleaned**: `/var/cache/pacman/pkg` holds 5.1 GiB over
  1638 package files and `~/.cache/paru` 1.2 GiB. `CleanAfter` only covers paru
  builds from now on; the existing 1.2 GiB and the pacman cache need `paru -Sc`
  / `paccache -r` by hand. No retention policy is configured and no `paccache`
  timer is enabled.
- **Not reviewed:** the 181 packages `pacman -Qt` lists that are kept only by
  another package's `optdepends`. They are not orphans and were left alone; no
  judgement was formed about whether the optional features they serve are
  wanted.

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
  falls back to the passphrase. Seen on `mxaddict-x13` on the first boot after
  upgrading systemd 261.2 to 262.2 (2026-11-27). The fix is to re-enroll from
  the running system, whose PCR 7 already includes the separator:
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
- **Configs the old stow setup deployed but krypt does not are frozen copies.**
  On the Arch machine the `~/.files` clone was retired on 2026-10-21 (krypt's
  clone is now `~/.config/krypt/repo`), and each `~ -> .files` symlink was
  replaced by the file it pointed to. None of these is in `.krypt/links.toml`,
  so repo changes no longer reach them: `.config/nushell`,
  `.config/hjkl/config.toml`, `.config/hrdr/config.toml`, `.agents`,
  `.codex/config.toml`, plus repo-meta (`docs`, `.krypt.toml`, `.krypt`,
  `.gitignore`). Decision: add the real configs among these to `[[link]]`
  entries so krypt owns them, or leave them unmanaged deliberately. Repo-meta
  should stay out of krypt, and its copies in `$HOME` can go, except
  `~/.gitignore`: the `.gitconfig` names it as `core.excludesfile`, so every
  repo on the machine ignores what this repo ignores (`*.lock`, `*.log`,
  `.cache`, ...). It needs its own global excludes file, or the setting dropped.
  A machine that still has a `~/.files` clone needs the same treatment before
  the clone goes: `~/.claude`, `~/.claude-work` and `~/.codex` were symlinks
  into it holding credentials and session state. The README migration leaves
  `~/.krypt.toml` behind as a real file, and `krypt link` / `update` read
  `.krypt.toml` from the current directory first, so run from `~` they treat
  `$HOME` itself as the repo (a dry run there planned 899 writes instead of 92).
  The README should delete the repo-meta copies in its step 6. On `mxaddict-x13`
  the clone was retired on 2026-11-27 and `~/.krypt.toml`, `~/.krypt` and
  `~/.deps.lock` deleted with it. On the Arch machine and on `slowassdell`
  `~/.krypt.toml` and `~/.krypt` were deleted on 2026-12-08; on the Arch machine
  `~/docs` was already gone, and the rest of the list is still there.
