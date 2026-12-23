# hrdr hub

The hub on `crusty.page` is configured by hand and not tracked in any repo. Set
up on 2026-12-20:

- hrdr 0.32.0 from the release `.deb`, run by the systemd unit
  `hrdr-hub.service` as the `hrdr` system user, with state in `/var/lib/hrdr`.
- The bearer token is in `/etc/hrdr/hub-token` (mode `0600`). Its
  [rotation](backlog/hrdr-hub-token-rotation.md) is owed.
- The node listener is bound to crusty's tailnet address only. crusty joined its
  own headscale as `crusty` with `--accept-dns=false`, and ufw allows the node
  port only on `tailscale0`.
- The web UI is public at `https://hrdr.crusty.page` through a Caddy
  `reverse_proxy` site; the Caddyfile from before the change is at
  `/etc/caddy/Caddyfile.bak-2026-12-20`.

`mxaddict-pc` is a node, through the `[hub]` block with `auto_connect = true` in
its `~/.config/hrdr/config.toml`. That block is the machine's own: krypt seeds
the file from a `[[template]]` and does not overwrite it.
[Other machines](backlog/hrdr-hub-nodes.md) are not nodes yet.
