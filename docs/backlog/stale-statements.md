# Fix stale statements in the manifests and CONTRIBUTING.md

2026-12-24

- `.krypt/links.toml`: the comment on paru says it reads
  `~/.config/paru/paru.conf` on top of `/etc/paru.conf`; the header of
  `paru.conf` says it replaces that file, which it then includes.
- `.krypt/deps.toml`: Windows builds `cargo:sqeel`, though
  `kryptic-sh/scoop-bucket` now carries `sqeel.json` (2026-12-24).
- `CONTRIBUTING.md`:
  - it asks for quote-of-the-day commit subjects, while recent commits use
    Conventional Commits;
  - it lists `krypt validate` among `lint.yml`'s checks, but it runs in
    `setup.yml`, through `test-setup.ps1`;
  - it says `apt`, `dnf` and `brew` entries are not tested, but `deps.yml`
    resolves them and installs the `core` group;
  - its prompt example uses the writer `template`, which krypt does not have
    (`generic_template` is the one);
  - its keybind example is hyprlang, while the config is Lua.
