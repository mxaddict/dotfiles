---
name: starting-claude-session
description: >-
  Start a Claude session in a project directory ("start a new session in <dir>")
  using the user's t (tmxr) and c (claude) aliases, handling trust prompts,
  verification, and reporting the attach command and remote-control URL.
---

# Starting a Claude session

**When the user says `start a new session in <dir>`** (or a Claude session for a
project), follow this flow and start it: a tmxr session made with the user's `t`
alias in that directory (or the one already there), and Claude started in it
with the user's `c` alias. Use the aliases, not a hand-built `tmxr new-session`
or a bare `claude`: `t` gives the session the user's naming, and `c` gives
Claude the user's flags.

- **`t`** is bare `tmxr`, which runs `new-session -A -s <directory name>` (a `:`
  in the name becomes `_`), so the session is named after the directory it is
  run in. From a shell with no terminal, such as an agent's, it creates the
  session and returns without attaching.
- **`c`** is `claude --continue`, falling back to a fresh `claude` when the
  directory has no conversation yet, and the `claude` shell function adds the
  flags the user runs with (`--dangerously-skip-permissions --remote-control`).
  `cw` is the same for the work account (`CLAUDE_CONFIG_DIR=~/.claude-work`).

All three exist under the same names on every OS: in the fish config on Linux
and macOS, in the PowerShell profile on Windows. They are shell functions, not
programs, so an agent runs `t` through the shell that defines it, and types `c`
into the session's own shell: tmxr panes start `$SHELL` on Unix, and `pwsh`
(else Windows PowerShell) on Windows, which loads the profile. The dotfiles'
`session` workflow runs this flow on Linux, macOS and Windows, for an existing
session and a new one, with a stub in place of claude.

1. **Use the session if it already exists.** It is named after the directory's
   last component (`ce.sickw` for `~/Projects/mxaddict/ce.sickw`), and
   `tmxr has-session -t <name>` exits 0 when one exists. Use that one rather
   than making another, and never kill it. Check its pane first, with
   `tmxr display-message -p -t <name> '#{pane_current_path} #{pane_current_command}'`:
   - **At the shell (`fish`, or `pwsh` on Windows) in the directory:** skip step
     2 and type `c` into it (step 3).
   - **Claude already running there:** start nothing; report it (step 6).
   - **Anything else**, another program or another directory: ask, since keys
     sent to it land in whatever is running there.
2. **Create it with `t` in the directory, and confirm where it landed:**

   ```bash
   # Linux, macOS
   fish -c 'cd <absolute dir>; and t'
   # Windows (from Git Bash or PowerShell; -NoProfile would leave t undefined)
   pwsh -Command "Set-Location -LiteralPath '<absolute dir>'; t"
   # Then, on any OS
   tmxr display-message -p -t <name> '#{pane_current_path} #{pane_current_command}'
   ```

3. **Start Claude:** `tmxr send-keys -t <name> 'c' Enter`. Then poll the screen
   with `tmxr capture-pane -p -t <name>` until the trust prompt or Claude's
   prompt shows, rather than sleeping a fixed time.
4. **Trust the folder, only one the user asked for.** A directory Claude has not
   opened before shows "Quick safety check" with **"No, exit" selected**, so
   Enter alone quits. Send `Down`, capture the pane and confirm
   `❯ Yes, I trust this folder` is the selected line, then send `Enter`.
5. **Verify, don't assume.** Capture the pane until Claude's interface has
   loaded, and check the trust was saved: `~/.claude.json`
   (`%USERPROFILE%\.claude.json` on Windows) has `hasTrustDialogAccepted` set to
   `true` in the directory's entry under `projects`. How that key spells a
   Windows path is unverified, so match it there rather than build it.
6. **Report** the session name, how to attach (`tmxr attach -t <name>`, or
   `ta -t <name>`), and the remote-control URL the pane shows.
