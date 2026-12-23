# Add the other machines to the hrdr hub

2026-12-20

Only `mxaddict-pc` is a node of [the hub](../hrdr-hub.md). Adding `slowassdell`
or `mxaddict-x13` takes hrdr 0.32.0 there, its `hrdr hub --print-node`
fingerprint added as another `--allow-node` in the hub's unit, and the same
`[hub]` block in its hrdr config (the hub prints it on start).
