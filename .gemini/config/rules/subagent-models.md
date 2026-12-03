---
trigger: always_on
description: 'Delegate coding work to NEON and code review work to CARBON.'
---

# Coder and Reviewer Model Assignment

- **Coding / write subagent**: Delegate coding work to **NEON** (Gemini 4 Neon —
  `Model: "pro"` in `invoke_subagent` / `run_workflow`, or `gemini-4-neon-*`
  where explicit model IDs are accepted).
- **Review subagent**: Run the independent read-only review agent on **CARBON**
  (Gemini 4 Carbon — `Model: "inherit"` when the parent session runs on Carbon,
  or `gemini-4-carbon-*` where explicit model IDs are accepted).
