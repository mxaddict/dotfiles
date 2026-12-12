#!/usr/bin/env bash
# Checks the Hyprland config with `Hyprland --verify-config`, which parses the
# Lua config and every hl.* call in it without starting the compositor. Runs in
# an Arch container with `hyprland` installed and `krypt` on PATH; it deploys the
# dotfiles into a throwaway home first, because hyprland.lua requires the modules
# krypt seeds from their templates. Then it runs the same check against a copy
# with an undefined dispatcher, which must fail on that dispatcher: that mutation
# is what makes a green run mean the config was parsed rather than skipped.
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

# Hyprland refuses to run as root (NInit::isSudo() on euid 0), and a container
# step is root, so re-exec the script as an unprivileged user. PATH comes along:
# that is how the runner hands over the krypt binary from $RUNNER_TEMP.
if ((EUID == 0)); then
    for tool in useradd sudo; do
        command -v "$tool" >/dev/null || {
            echo "::error::$tool is missing, so the check cannot run as an unprivileged user" >&2
            exit 1
        }
    done
    user=verify
    id -u "$user" >/dev/null 2>&1 || useradd -m "$user"
    exec sudo -u "$user" env PATH="$PATH" \
        bash "$repo/.github/scripts/test-hyprland.sh"
fi

sandbox=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-hypr-XXXXXX")
trap 'rm -rf "$sandbox"' EXIT

# Point every home-derived location krypt resolves at the sandbox.
export HOME="$sandbox"
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME

# Hyprland exits 1 before it touches the config at all unless XDG_RUNTIME_DIR is
# set to a non-empty path. A container step has no session bus or login to set
# one, and verify mode never reads the directory, so an empty one will do.
export XDG_RUNTIME_DIR="$sandbox/run"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# Nothing here writes to the checkout, so the link is read-only for it.
(cd "$repo" && krypt link --config .krypt.toml)

hypr_dir="$HOME/.config/hypr"
config="$hypr_dir/hyprland.lua"

# hyprland.lua requires workspaces.lua, which no [[template]] seeds: it comes
# from .krypt.toml's `ensure-hypr-workspaces` hooks (post-setup and post-update),
# which only create it empty. This job runs `krypt link` and never a hook, so
# this `touch` mirrors the hook rather than going through it: the hook itself is
# not exercised here.
[[ -f "$hypr_dir/workspaces.lua" ]] || touch "$hypr_dir/workspaces.lua"

# Container steps run as root and Hyprland refuses root (NInit::isSudo() on
# euid 0), which the re-exec above avoids. Verify mode returns before it creates
# a display or a backend, so nothing compositor-shaped starts at all.
args=(--verify-config)

# The exit code and the parser's `config ok` are the same condition today, so
# the grep adds no coverage: it exists so an upstream wording change turns into
# a red run instead of a silent pass. Any failure to run at all (Hyprland
# missing, no permission) lands in the non-zero branch. The run's own output
# goes to stdout in every case, so a caller can read what it said.
verify_config() {
    local file=$1 output status=0

    # The re-exec above means this never holds; fail loudly if it ever does,
    # because Hyprland does not run past its euid check as root.
    if ((EUID == 0)); then
        echo "::error::Hyprland --verify-config would run as root" >&2
        return 1
    fi

    output=$(Hyprland "${args[@]}" -c "$file" 2>&1) || status=$?
    printf '%s\n' "$output"
    if ((status != 0)); then
        echo "::error::Hyprland --verify-config exited $status for $file"
        return 1
    fi
    if ! grep -qx 'config ok' <<<"$output"; then
        echo "::error::Hyprland --verify-config did not print 'config ok' for $file"
        return 1
    fi
}

verify_config "$config"
echo "the deployed Hyprland config parses"

# The file's dispatchers are built with hl.dsp.*, which hl.dispatch takes, so an
# unknown one is a nil field there. The copy sits beside the deployed config so
# its require() calls still resolve.
broken="$hypr_dir/hyprland-verify-broken.lua"
cp "$config" "$broken"
printf '\nhl.dsp.definitely_not_a_dispatcher()\n' >>"$broken"

# The rejection must be the mutation. A run that fails to start, or that trips
# over a missing module, also exits non-zero and would prove nothing about the
# dispatch table, so the failure has to name the dispatcher that was added.
broken_status=0
broken_output=$(verify_config "$broken") || broken_status=$?
printf '%s\n' "$broken_output"
if ((broken_status == 0)); then
    echo "::error::Hyprland --verify-config accepted a config with an undefined dispatcher"
    exit 1
fi
if ! grep -q 'definitely_not_a_dispatcher' <<<"$broken_output"; then
    echo "::error::the mutated config failed without naming definitely_not_a_dispatcher, so the rejection is not the mutation"
    exit 1
fi
echo "an undefined dispatcher is rejected"
