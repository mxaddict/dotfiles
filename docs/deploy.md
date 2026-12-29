# Deployment

## Files that drift

- **Claude Code rewrites the deployed `~/.claude/settings.json`** when a setting
  is changed through `/config`, so `krypt diff` reports it drifted and
  `krypt link` skips it as a conflict until the change is pulled back with
  `krypt adopt ~/.claude/settings.json` or the file is replaced. Settings are
  meant to be changed in `.claude/settings.json` here.
- **A clone made before `.gitattributes` still has CRLF.** The file pins LF, but
  a Windows checkout made under Git for Windows' system `core.autocrlf = true`
  keeps its CRLF working tree, and `krypt link` copies those bytes out. Re-check
  it out once (`git rm -rq --cached . && git reset -q --hard` on a clean tree),
  then `krypt link`.

## What is not managed

- **`.agents/`** is untracked in the repo root; shared agent skills deploy from
  `.config/agents/skills/` into `~/.agents/skills/` (alongside third-party
  skills like `find-skills`), `~/.claude/skills/`, and `~/.claude-work/skills/`.
- **`~/.config/nushell`** is not a config here: it held only nushell's
  `history.txt`, so there was nothing to adopt.
- **Repo-meta** (`docs`, `.krypt*`, `.gitignore`) is deliberately not deployed.
