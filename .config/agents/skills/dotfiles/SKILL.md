---
name: dotfiles
description: >-
  Rules for editing and deploying dotfiles managed by krypt from
  mxaddict/dotfiles — never edit deployed copies in $HOME, use krypt
  update/diff/adopt, and keep global agent rules machine-agnostic.
---

# Dotfiles

**The config files in `$HOME` are copies, deployed from the
[mxaddict/dotfiles](https://github.com/mxaddict/dotfiles) repo by
[krypt](https://github.com/kryptic-sh/krypt).** `AGENTS.md` is one of them: its
source is `.config/agents/AGENTS.md`, copied to `~/.claude/CLAUDE.md`,
`~/.claude-work/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md`
and `~/.gemini/config/AGENTS.md`. Shared agent skills under
`.config/agents/skills/` deploy to `~/.agents/skills/`, `~/.claude/skills/`, and
`~/.claude-work/skills/`, and topic docs under `.config/agents/docs/` deploy to
`~/.config/agents/docs/`. `.krypt/links.toml` maps every source to its
destinations.

**Change the repo, never the deployed copy.** An edit made in place never
reaches the other machines, and it blocks the next deploy of that file: krypt
skips a destination whose content differs from what it last wrote, so later
changes from the repo stop landing there. To change a dotfile:

1. Edit its source in a checkout of the repo (for example
   `~/Projects/mxaddict/dotfiles`).
2. Commit and push it, then wait for CI to go green.
3. Run `krypt update`: it fast-forwards krypt's own clone of the repo
   (`~/.config/krypt/repo`) and copies every changed file into place. Confirm
   the deployed copies now match the source.

`krypt diff` lists deployed files that differ from what krypt last wrote, and
`krypt adopt <path>` copies an in-place edit back into the repo when it has to
be kept. Some machines still have older symlinks into a `~/.files` clone of the
same repo (`~/.config/nvim`, `~/.local/bin`), so krypt writes through them into
that clone's tracked files; keep it fast-forwarded, or those writes show up
there as uncommitted changes.

**Keep global agent rules machine-agnostic.** Shared rule files tracked in this
repo (`.config/agents/AGENTS.md`, `.config/agents/skills/*`,
`.config/agents/docs/*`, `.gemini/config/rules/*` and any other global rule
files) must stay machine-agnostic so anyone using the dotfiles repo on any OS or
machine can use them unchanged. Never hardcode usernames, absolute home or
machine paths, hostnames or machine-local state in them; use `$HOME` / `~`,
repo-relative paths or tool-resolved paths instead. Concrete paths appear only
when clearly labeled as examples (like `~/Projects/mxaddict/dotfiles` above),
and machine-local settings stay in untracked per-machine files.
