---
trigger: always_on
description:
  'Route planning, independent reviews, and complex shader/architecture work to
  Gemini 4 Neon (Model: inherit), and routine coding, docs, and codebase
  scouting to Gemini 4 Hydrogen.'
---

# Gemini Model Policy and Subagent Routing

## Active Policy

- **Gemini 4 Neon (`Model: "inherit"`):** Use for the main session, planning,
  independent code reviews, and complex shader, kernel, or architecture work.
- **Gemini 4 Hydrogen (`Model: "Gemini Hydrogen (High)"` or
  `"Gemini Hydrogen (Medium)"`):** Use for routine or mechanical coding,
  boilerplate wiring, doc updates, and codebase scouting / research.
- **Never pass `Model: "pro"`** on consumer Pro/Ultra accounts while `agy`
  (`1.5.23`) maps `"pro"` to `gemini-4-hydrogen-tiered-xhigh`: be explicit
  (`"inherit"` for Neon, `"Gemini Hydrogen (High)"` /
  `"Gemini Hydrogen (Medium)"` for Hydrogen) instead of relying on `"pro"`.

## Gemini 4 Model Tiers (Reference)

- **Gemini 4 Neon** (`gemini-4-neon-{low,medium,high,xhigh}`): Newest frontier
  model (512K context, up to `Extra`/`xhigh` thinking); used in both the Planner
  and Executor roles.
- **Gemini 4 Carbon** (`gemini-4-carbon-{low,medium,high}`): Frontier
  Planner-only model tuned for long-horizon software engineering, architecture,
  and security/code review.
- **Gemini 4 Hydrogen** (`gemini-4-hydrogen-{low,medium,high,xhigh}`): Fast,
  lightweight Flash-class model (Free/Plus default, and default Executor in
  Orchestrator mode).
- **Gemini 4 Argon** (`gemini-4-argon-*`): Enterprise / `GEMINI_API_KEY`
  frontier model.
