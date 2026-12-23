# Rotate the hrdr hub token

2026-12-20

The bearer token of [the hub](../hrdr-hub.md) was shown in a chat on 2026-12-20
and is owed a rotation: write a new random value to `/etc/hrdr/hub-token` (owner
`hrdr`, mode `0600`) and restart `hrdr-hub`. The hub's session list is
memory-only, so a restart empties it until nodes reconnect.
