---
trigger: always_on
description:
  'Use Gemini 4 Neon across the main session and all subagents via Model:
  inherit, with Gemini 4 tier and agy subagent routing notes.'
---

# Gemini Model Policy and Subagent Routing

## Active Policy

- Use **Gemini 4 Neon** (`gemini-4-neon-*`) for everything: the main session,
  coding (write) subagents, and independent review (read-only) subagents.
- Always pass **`Model: "inherit"`** (the default) when calling
  `invoke_subagent` or `run_workflow` (`agent(...)`) so subagents inherit the
  session's **Neon** model directly.
- **Never pass `Model: "pro"`** on consumer Pro/Ultra accounts while `agy`
  (`1.5.23`) maps `"pro"` to `gemini-4-hydrogen-tiered-xhigh`: doing so silently
  downgrades the subagent from Neon to Hydrogen.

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
