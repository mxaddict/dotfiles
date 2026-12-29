#!/usr/bin/env python3
"""Choose which ci.yml jobs a push or pull request needs from its changed files.

Reads changed paths, one per line, on stdin. Prints a single step output:
`run=<json>` where each key is a job group in JOBS and its value is true (run
it) or false (skip it). Also writes a Markdown table of the choices and their
reasons to the file named by $GITHUB_STEP_SUMMARY when that is set.

`lint` is always true. A path no rule below recognises selects `setup` so
unclassified dotfiles cannot slip through untested, while docs and repo
metadata run `lint` only. `--all REASON` selects every job without reading
stdin (schedule, workflow_dispatch, or pushes without a reachable base commit).
`--self-test` checks the rules against fixed path lists and verifies ci.yml
reads every gated job id.
"""

from collections.abc import Sequence
from fnmatch import fnmatch
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import unittest

# Every job group ci-scope.py reports, in workflow order.
JOBS: tuple[str, ...] = (
    "lint",
    "setup",
    "hypr",
    "root",
    "deps",
    "agents",
    "session",
)

# Jobs in ci.yml gated on `fromJSON(needs.changes.outputs.run)['<job>']`.
# ci-result verifies every gated job ended as chosen here.
GATED_JOBS: tuple[str, ...] = (
    "setup",
    "hypr",
    "root",
    "deps",
    "agents",
    "session",
)

# Paths that affect every job group.
EVERYTHING: tuple[str, ...] = (
    ".krypt.toml",
    ".github/actions/krypt/**",
    ".github/workflows/ci.yml",
    ".github/scripts/ci-scope.py",
)

# Paths that only need lint (never fall through to `setup`).
LINT_ONLY: tuple[str, ...] = (
    "docs/**",
    "README.md",
    "CONTRIBUTING.md",
    "LICENSE",
    "screenshot.png",
    ".github/workflows/pr-closed.yml",
    ".github/ISSUE_TEMPLATE/**",
    ".github/PULL_REQUEST_TEMPLATE.md",
    ".github/CODEOWNERS",
    ".github/dependabot.yml",
)

# Per-job path rules. Evaluated cumulatively so a path can trigger multiple
# job groups (e.g. `.config/fish/config.fish` triggers setup, agents, session).
JOB_RULES: dict[str, tuple[str, ...]] = {
    "setup": (
        ".krypt/links.toml",
        ".config/**",
        ".gemini/**",
        ".claude/**",
        ".codex/**",
        ".local/**",
        "AppData/**",
        "Documents/**",
        ".gitconfig*",
        ".gitignore",
        ".gitattributes",
        ".editorconfig",
        ".prettier*",
        ".clang-format",
        ".gtkrc-2.0",
        ".github/scripts/test-setup.ps1",
        ".github/scripts/test_md2adf.py",
    ),
    "hypr": (
        ".config/hypr/**",
        ".krypt/links.toml",
        ".github/scripts/test-hyprland.sh",
    ),
    "root": (
        ".root/**",
        ".local/bin/.root-configs",
        ".krypt/commands.toml",
        ".krypt/deps.toml",
        ".github/scripts/test-root.sh",
    ),
    "deps": (
        ".krypt/deps.toml",
        ".local/bin/md2adf*",
        "Documents/PowerShell/**",
        ".github/scripts/test_md2adf.py",
        ".github/actions/scoop/**",
    ),
    "agents": (
        ".krypt/commands.toml",
        ".config/fish/config.fish",
        "Documents/PowerShell/**",
        ".github/scripts/test-agents.ps1",
        ".github/actions/scoop/**",
    ),
    "session": (
        ".krypt/links.toml",
        ".config/fish/config.fish",
        "Documents/PowerShell/**",
        ".config/tmxr/**",
        ".config/agents/skills/starting-claude-session/**",
        ".github/scripts/test-session*",
        ".github/scripts/claude-stub.ps1",
    ),
}


def matches(path: str, patterns: Sequence[str]) -> bool:
    """Match a repo-relative POSIX path against patterns.

    `dir/**` matches everything under `dir/`; patterns containing `/` match
    the full path via fnmatch; patterns without `/` match root-level files only.
    """
    for pattern in patterns:
        if pattern.endswith("/**"):
            if path.startswith(pattern[:-2]):
                return True
        elif "/" in pattern:
            if fnmatch(path, pattern):
                return True
        elif "/" not in path and fnmatch(path, pattern):
            return True
    return False


def choose(paths: Sequence[str]) -> dict[str, list[str]]:
    """Return `{job: [reasons]}` for each job in JOBS; empty list means skip."""
    reasons: dict[str, list[str]] = {job: [] for job in JOBS}
    reasons["lint"].append("lint always runs")

    def select(names: Sequence[str], why: str) -> None:
        for name in names:
            if why not in reasons[name]:
                reasons[name].append(why)

    for path in paths:
        if matches(path, EVERYTHING):
            select(GATED_JOBS, f"`{path}` affects every job")
            continue

        matched_any = False
        for job, patterns in JOB_RULES.items():
            if matches(path, patterns):
                select((job,), f"`{path}` changed")
                matched_any = True

        if matched_any or matches(path, LINT_ONLY):
            continue

        select(("setup",), f"`{path}` matches no rule (defaulting to setup)")

    return reasons


def summary(reasons: dict[str, list[str]], header: str) -> str:
    """Render a Markdown summary table for $GITHUB_STEP_SUMMARY."""
    lines = [
        f"### Job scope\n\n{header}\n",
        "| job | runs | why |",
        "| --- | --- | --- |",
    ]
    for job in JOBS:
        why = reasons[job]
        status = "yes" if why else "skipped"
        detail = "; ".join(why) if why else "no changed file is an input of this job"
        lines.append(f"| `{job}` | {status} | {detail} |")
    return "\n".join(lines) + "\n"


class RulesTest(unittest.TestCase):
    def run_for(self, *paths: str) -> set[str]:
        return {job for job, why in choose(paths).items() if why}

    def test_workflow_gates_each_job(self) -> None:
        workflow = Path(__file__).parent.parent / "workflows" / "ci.yml"
        gated = re.findall(
            r"fromJSON\(needs\.changes\.outputs\.run\)\['([\w-]+)'\]",
            workflow.read_text(encoding="utf-8"),
        )
        self.assertEqual(sorted(gated), sorted(GATED_JOBS))

    def test_all_prints_everything_true(self) -> None:
        env = dict(os.environ)
        env.pop("GITHUB_STEP_SUMMARY", None)
        printed = subprocess.run(
            [sys.executable, __file__, "--all", "test"],
            env=env,
            check=True,
            capture_output=True,
            text=True,
        ).stdout
        outputs = dict(line.split("=", 1) for line in printed.splitlines())
        self.assertEqual(
            {k: json.loads(v) for k, v in outputs.items()},
            {
                "run": {
                    "lint": True,
                    "setup": True,
                    "hypr": True,
                    "root": True,
                    "deps": True,
                    "agents": True,
                    "session": True,
                }
            },
        )

    def test_docs_only_runs_lint_only(self) -> None:
        self.assertEqual(
            self.run_for(
                "docs/ci.md",
                "docs/backlog/ci-coverage-gaps.md",
                "README.md",
                "CONTRIBUTING.md",
                "LICENSE",
                "screenshot.png",
                ".github/workflows/pr-closed.yml",
            ),
            {"lint"},
        )

    def test_agents_md_and_skills_only_runs_lint_and_setup(self) -> None:
        self.assertEqual(
            self.run_for(
                ".config/agents/AGENTS.md",
                ".config/agents/skills/example/SKILL.md",
            ),
            {"lint", "setup"},
        )

    def test_starting_claude_session_skill_adds_session(self) -> None:
        self.assertEqual(
            self.run_for(
                ".config/agents/skills/starting-claude-session/SKILL.md",
            ),
            {"lint", "setup", "session"},
        )

    def test_hypr_only(self) -> None:
        self.assertEqual(
            self.run_for(".config/hypr/hyprland.lua"),
            {"lint", "setup", "hypr"},
        )
        self.assertEqual(
            self.run_for(".github/scripts/test-hyprland.sh"),
            {"lint", "hypr"},
        )

    def test_deps_only(self) -> None:
        self.assertEqual(
            self.run_for(".krypt/deps.toml"),
            {"lint", "root", "deps"},
        )
        self.assertEqual(
            self.run_for(".local/bin/md2adf"),
            {"lint", "setup", "deps"},
        )
        self.assertEqual(
            self.run_for(".local/bin/md2adf.ps1"),
            {"lint", "setup", "deps"},
        )
        self.assertEqual(
            self.run_for(".github/actions/scoop/action.yml"),
            {"lint", "deps", "agents"},
        )

    def test_agents_only(self) -> None:
        self.assertEqual(
            self.run_for(".github/scripts/test-agents.ps1"),
            {"lint", "agents"},
        )
        self.assertEqual(
            self.run_for(".krypt/commands.toml"),
            {"lint", "root", "agents"},
        )

    def test_session_only(self) -> None:
        self.assertEqual(
            self.run_for(
                ".github/scripts/test-session.sh",
                ".github/scripts/test-session-check.ps1",
                ".github/scripts/claude-stub.ps1",
            ),
            {"lint", "session"},
        )
        self.assertEqual(
            self.run_for(".config/tmxr/config.toml"),
            {"lint", "setup", "session"},
        )

    def test_root_only(self) -> None:
        self.assertEqual(
            self.run_for(".root/etc/mkinitcpio.conf"),
            {"lint", "root"},
        )
        self.assertEqual(
            self.run_for(".github/scripts/test-root.sh"),
            {"lint", "root"},
        )
        self.assertEqual(
            self.run_for(".local/bin/.root-configs"),
            {"lint", "setup", "root"},
        )

    def test_links_toml_triggers_deploy_jobs(self) -> None:
        self.assertEqual(
            self.run_for(".krypt/links.toml"),
            {"lint", "setup", "hypr", "session"},
        )

    def test_shell_configs_trigger_setup_agents_and_session(self) -> None:
        self.assertEqual(
            self.run_for(".config/fish/config.fish"),
            {"lint", "setup", "agents", "session"},
        )
        self.assertEqual(
            self.run_for("Documents/PowerShell/Microsoft.PowerShell_profile.ps1"),
            {"lint", "setup", "deps", "agents", "session"},
        )

    def test_ci_inputs_run_everything(self) -> None:
        all_jobs = set(JOBS)
        for path in (
            ".github/workflows/ci.yml",
            ".github/scripts/ci-scope.py",
            ".krypt.toml",
            ".github/actions/krypt/action.yml",
        ):
            self.assertEqual(self.run_for(path), all_jobs, path)

    def test_unknown_root_file_defaults_to_setup(self) -> None:
        self.assertEqual(
            self.run_for("docs/ci.md", "new-unclassified-file"),
            {"lint", "setup"},
        )


def main() -> None:
    args = sys.argv[1:]
    if args == ["--self-test"]:
        result = unittest.main(argv=[sys.argv[0]], exit=False).result
        sys.exit(0 if result.wasSuccessful() else 1)
    if args[:1] == ["--all"] and len(args) == 2:
        reasons = {job: [args[1]] for job in JOBS}
        header = f"Every job is selected: {args[1]}."
    elif not args:
        paths = [line.strip() for line in sys.stdin if line.strip()]
        reasons = choose(paths)
        header = f"Chosen from the changed files ({len(paths)})."
    else:
        sys.exit("usage: ci-scope.py [--all REASON | --self-test] < changed-paths")

    summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as f:
            f.write(summary(reasons, header))

    print(f"run={json.dumps({job: bool(reasons[job]) for job in JOBS})}")


if __name__ == "__main__":
    main()
