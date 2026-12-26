# Declined ideas

- **A rule in `.config/agents/AGENTS.md` against
  `git fetch origin "pull/N/head:refs/remotes/pr/N"`.** It was reported as
  failing silently in `kryptic-sh/infr`, but did not reproduce: in a fresh repo,
  the same fetch of pull request 38 of `kryptic-sh/krypt` exited 0 and created
  the ref (checked 2026-11-26). The likely cause, a guess not recorded at the
  time, was an existing `refs/remotes/pr/N` that a contributor's force-push made
  non-fast-forward, which a refspec without `+` refuses. Add the rule only with
  a case that reproduces.
- **Hiding the GPU from jobs in low compute mode** (`CUDA_VISIBLE_DEVICES=`,
  `HIP_VISIBLE_DEVICES=`, a Vulkan device filter). Since 0.3.0 `gatr` refuses
  `gatr job --gpu` in that mode, but it cannot see GPU work started without the
  flag, and a GPU job that already runs goes on; "Low compute mode" in
  `.config/agents/AGENTS.md` asks agents to start none. Hiding devices is per
  vendor, and missed by any program that ignores it.
- **Picking Vulkan drivers by GPU** (decided 2026-11-05). The `kryptic` deps
  group installs mesa's drivers for every vendor, and the loader uses only those
  matching a GPU, so one fixed list works everywhere. Detecting the vendor
  (`/sys/class/drm/card*/device/vendor`) would need a script step, since deps
  groups are fixed lists. The cost: NVIDIA's own driver (`nvidia-open` with
  `nvidia-utils`, which carries its Vulkan driver) stays a manual install, as
  the README says.
