# The global gitignore is a drifted copy nothing deploys

2026-09-21

`.gitconfig` sets `core.excludesfile = ~/.gitignore`, and no `[[link]]` deploys
that file: the repo's `.gitignore` is repo-meta, not a global ignore list. A
machine set up only with krypt has no global ignores. A machine from the stow
days keeps an old copy, so every repo on it ignores what that lists: on the Arch
machine it still has the Vieb and `.claude/statusline-command.sh` rules and
lacks `/.ssh/` and the `.gemini/*` ones (compared 2026-12-24).

- (a) Keep a global ignore file of its own, apart from the repo's, with a
  `[[link]]`.
- (b) Link the repo's `.gitignore` to `~/.gitignore`.
- (c) Drop the setting.

Step 7 of the README's migration says not to delete `~/.gitignore` while the
setting is there; change it with whichever is picked.

Recommendation: (a), a suggestion and not an answer. Every machine then gets the
same ignores, without the repo's own allow and deny rules applying everywhere.
