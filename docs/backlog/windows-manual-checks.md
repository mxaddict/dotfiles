# Check on a Windows machine what CI cannot

2026-09-21

CI never runs `krypt setup` on Windows and has no desktop terminal to type in.
Not tried on a machine:

- **Interactive keys.** Seen working in a real Alacritty with SendKeys on the
  first Windows machine: the grey history suggestion, → taking it, ↑ searching
  for the typed prefix, and Tab opening gh's completion menu. Not exercised:
  End, Alt+→, ↓, the `:q` Enter rewrite, and what the PSFzf bindings (Ctrl+T,
  Ctrl+R, Ctrl+F, Ctrl+G, Ctrl+S) do. CI checks only that Tab, ↑ and → are
  bound.
- **The profile's fnm branches.** fnm is in no deps group and no CI job has it;
  the `cargo-install-fnm` hook installs it on `krypt update`, and no run of
  those branches is recorded.
- **An elevated Windows Terminal tab**, against
  [the junction workaround](../windows.md#elevated-sessions-and-scoops-junctions).
- **The OSC 9;9 prompt hook under tmxr.** `Invoke-Starship-PreCommand` announces
  the directory so that tmxr's splits open there; nobody has split a pane with
  it. It only runs when starship draws the prompt.
- **`krypt system sshd`.** On the first Windows machine it installed the OpenSSH
  Server capability (one UAC prompt), a second run did nothing without a prompt,
  a newer `~\.ssh\authorized_keys` made the next run copy it to
  `administrators_authorized_keys` (one prompt), and a key login to `localhost`
  worked. Not tried: a declined prompt, a non-admin account (the copy is
  skipped), the hooks through a real `krypt setup` or `krypt update`, and the
  versioned shell path being repointed after a pwsh update.
- **The `developer-mode` hooks.** `krypt setup` turned Developer Mode back on
  through `post-setup` (one UAC prompt), and `krypt system devmode` exits
  without prompting when it is on. Not tried: `post-update` through a real
  `krypt update`, and a declined prompt.
- **How soon `gatr status` lists a new job.** gatr writes a job's entry before
  starting its command, so it should be at once; "Performance measurements" in
  `.config/agents/AGENTS.md` keeps a caveat until someone times a
  `gatr job -- <exe>` against `gatr status`. Drop the caveat if it is listed at
  once.
