---
trigger: always_on
description:
  'When working on the default branch of a project, push after every verified
  slice of work.'
---

# Push After Every Slice on the Default Branch

When working on the default branch of a project (such as `main` or `master`),
commit and `git push` immediately after every finished slice of work — once the
coder–reviewer loop has zero blockers and zero nits, the full workspace gate is
green on the final tree, and the attribution check passes — before starting the
next slice. Watch CI for the exact pushed commit (`git rev-parse @{u}`).
