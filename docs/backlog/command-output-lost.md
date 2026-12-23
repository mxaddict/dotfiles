# `system nproc` prints nothing and `system clearkeys` cannot prompt

2026-09-15

krypt pipes a `[[command]]` step's stdout and stderr and gives it no stdin
(`RealProcessExec` in krypt-core's `runner.rs`, read at v0.8.0), so output
survives only through `capture`. On every OS, `krypt system nproc` prints
nothing, and `krypt system clearkeys` cannot read its confirmation.

Blocked on krypt: "Steps cannot interact with the terminal" in
`kryptic-sh/krypt`'s `docs/backlog.md` holds the choice. If it becomes a
per-step opt-in, set it on these two commands.
