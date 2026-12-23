# Choose where cargo's config is deployed, or delete it

2026-09-15

`.config/cargo/config.toml` is linked to `${XDG_CONFIG}/cargo/`, where cargo
never reads it: cargo reads `$CARGO_HOME/config.toml` (by default
`~/.cargo/config.toml`), and nothing here sets `CARGO_HOME`. Its `jobs` setting
is overridden anyway by `CARGO_BUILD_JOBS`, which `config.fish` and the
PowerShell profile set.

- (a) Retarget the link to `~/.cargo/config.toml`.
- (b) Delete the file and its `[[link]]`.

Recommendation: (b), a suggestion and not an answer. The file has no effect
today and its one setting already comes from both shells.
