# Desktop

## tmxr

tmxr replaced tmux: its built-in defaults are a port of the old `tmux.conf` and
its plugins, so the repo deploys no tmxr config, and `t` is an alias for `tmxr`,
whose bare form opens the session named after the current directory.

**Considered and declined: keeping the old `t` script's three windows.** The
`[hooks] session-created = ["new-window -d", "new-window -d"]` config tmxr
documents for this also fires when tmxr restores a saved session at server start
(`resurrect.rs` builds it through `Server::new_session`, which queues
`session-created`). Verified with tmxr 0.9.0 on a scratch `-L` server: a
three-window session came back with five, and would gain two more on every
restart. Revisit once tmxr skips the hook on restore; on tmxr's `main` it did
not yet (source read 2026-12-24).

## lyr

lyr replaced waybar and swaync on 2026-10-26: Hyprland starts it, and the
notification, Wi-Fi, audio and Bluetooth binds and the `krypt menu` `wifi`,
`audio` and `bluetooth` commands run `lyr` subcommands.

- **lyr is off by default on macOS and Windows**, by the owner's choice on
  2026-10-26: the `kryptic` group installs it there, but nothing starts it,
  since only `hyprland.lua` runs it. Turning it on would take a launchd agent on
  macOS (plus, under AeroSpace, an `exec-and-forget lyr event workspace`
  callback, as `lyr --help` describes) and a Startup-folder shortcut or
  scheduled task on Windows, each deployed by a `[[link]]`.
- **Machines set up before the switch keep `notify = "swaync-client"` in
  `apps.lua`**, since `krypt setup` rendered it once. Nothing reads it; delete
  it by hand if wanted.
