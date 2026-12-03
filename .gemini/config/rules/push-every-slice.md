---
trigger: always_on
description:
  'When working on the main branch of a project, push after every verified slice
  of work.'
---

# Push After Every Slice on Main

When working on the `main` (default) branch of a project, commit and `git push`
immediately after every finished slice of work — once the coder–reviewer loop
has zero blockers and zero nits, the full workspace gate is green on the final
tree, and the attribution check passes — before starting the next slice.
