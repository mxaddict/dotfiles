# Deploys the dotfiles with krypt into a throwaway home and checks that every
# file lands where the tools on this OS read it. Runs on Linux, macOS and
# Windows under PowerShell 7; `krypt` must be on PATH.

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$os = if ($IsWindows) { 'windows' } elseif ($IsMacOS) { 'macos' } else { 'linux' }

$sandbox = Join-Path ([IO.Path]::GetTempPath()) "dotfiles-home-$([guid]::NewGuid())"
New-Item -ItemType Directory -Path $sandbox | Out-Null
$manifest = Join-Path $sandbox 'krypt-manifest.json'

# Point every home-derived location krypt resolves at the sandbox.
$env:HOME = $sandbox
$env:USERPROFILE = $sandbox
$env:APPDATA = Join-Path $sandbox 'AppData/Roaming'
$env:LOCALAPPDATA = Join-Path $sandbox 'AppData/Local'
foreach ($var in 'XDG_CONFIG_HOME', 'XDG_DATA_HOME', 'XDG_STATE_HOME', 'XDG_CACHE_HOME') {
    Remove-Item "Env:$var" -ErrorAction Ignore
}

function Invoke-Krypt {
    & krypt @args
    if ($LASTEXITCODE -ne 0) { throw "krypt $args exited with $LASTEXITCODE" }
}

# The count after `<Label>:` in a `krypt link` report; 0 when the line is absent
# (krypt omits zero-valued lines other than the first).
function Get-ReportCount([object[]]$Report, [string]$Label) {
    $match = $Report | Select-String -Pattern "^\s*$([regex]::Escape($Label)): (\d+)$" | Select-Object -First 1
    if ($match) { [int]$match.Matches[0].Groups[1].Value } else { 0 }
}

$failures = [Collections.Generic.List[string]]::new()

function Assert-Deployed([string]$Destination, [string]$Source) {
    $dst = Join-Path $sandbox $Destination
    if (-not (Test-Path -LiteralPath $dst -PathType Leaf)) {
        $failures.Add("missing: $Destination")
    } elseif ((Get-FileHash -LiteralPath $dst).Hash -ne (Get-FileHash -LiteralPath (Join-Path $repo $Source)).Hash) {
        $failures.Add("differs from ${Source}: $Destination")
    }
}

function Assert-Absent([string]$Destination) {
    if (Test-Path -LiteralPath (Join-Path $sandbox $Destination)) {
        $failures.Add("deployed on $os but belongs to another OS: $Destination")
    }
}

Push-Location $repo
try {
    Invoke-Krypt validate .krypt.toml
    Invoke-Krypt link --config .krypt.toml --manifest $manifest --dry-run
    $firstLink = Invoke-Krypt link --config .krypt.toml --manifest $manifest
    $firstLink
    # A second run must find every destination tracked and nothing to fix:
    # it rewrites exactly what the first run wrote, all of it byte-identical.
    $secondLink = Invoke-Krypt link --config .krypt.toml --manifest $manifest
    $secondLink
    $firstWrote = Get-ReportCount $firstLink 'wrote'
    $secondWrote = Get-ReportCount $secondLink 'wrote'
    $idempotent = Get-ReportCount $secondLink 'idempotent re-deploys'
    if ($firstWrote -eq 0 -or $secondWrote -ne $firstWrote -or $idempotent -ne $secondWrote) {
        $failures.Add("second link was not idempotent: first wrote $firstWrote, second wrote $secondWrote with $idempotent idempotent re-deploys")
    }

    # Read from ~/.config on every OS (Alacritty's shared file on Windows
    # through the AppData entry point's import).
    Assert-Deployed '.gitconfig' '.gitconfig'
    Assert-Deployed '.config/starship.toml' '.config/starship.toml'
    Assert-Deployed '.config/alacritty/common.toml' '.config/alacritty/common.toml'
    $alacrittyEntry = @{ linux = '.config/alacritty/alacritty.toml'; macos = '.config/alacritty/macos.toml' }[$os]
    if ($alacrittyEntry) {
        Assert-Deployed '.config/alacritty/alacritty.toml' $alacrittyEntry
    } else {
        Assert-Absent '.config/alacritty/alacritty.toml'
    }
    Assert-Deployed '.config/opencode/AGENTS.md' '.config/agents/AGENTS.md'
    Assert-Deployed '.local/bin/md2adf' '.local/bin/md2adf'
    if (-not (Test-Path (Join-Path $sandbox '.gitconfig.local'))) { $failures.Add('missing: .gitconfig.local') }

    $windowsOnly = [ordered]@{
        'AppData/Roaming/alacritty/alacritty.toml'                = 'AppData/Roaming/alacritty/alacritty.toml'
        'AppData/Local/nvim/init.lua'                             = '.config/nvim/init.lua'
        'AppData/Local/lazygit/config.yml'                        = '.config/lazygit/config.yml'
        'AppData/Roaming/bat/config'                              = '.config/bat/config'
        'AppData/Roaming/GitHub CLI/config.yml'                   = '.config/gh/config.yml'
        'AppData/Roaming/tealdeer/config/config.toml'             = '.config/tealdeer/config.toml'
        'Documents/PowerShell/Microsoft.PowerShell_profile.ps1'   = 'Documents/PowerShell/Microsoft.PowerShell_profile.ps1'
        '.local/bin/.envup.ps1'                                   = '.local/bin/.envup.ps1'
        '.local/bin/md2adf.ps1'                                   = '.local/bin/md2adf.ps1'
    }
    # ~/.config copies of tools that read a native folder on Windows, and
    # shell tooling Windows has no use for.
    $unixOnly = [ordered]@{
        '.config/nvim/init.lua'     = '.config/nvim/init.lua'
        '.config/bat/config'        = '.config/bat/config'
        '.config/gh/config.yml'     = '.config/gh/config.yml'
        '.config/mpv/mpv.conf'      = '.config/mpv/mpv.conf'
        '.config/tealdeer/config.toml' = '.config/tealdeer/config.toml'
        '.config/fish/config.fish'  = '.config/fish/config.fish'
        '.local/bin/.nproc'         = '.local/bin/.nproc'
    }
    $macosOnly = [ordered]@{
        'Library/Application Support/lazygit/config.yml' = '.config/lazygit/config.yml'
    }
    $linuxOnly = [ordered]@{
        '.config/hypr/hyprland.lua'    = '.config/hypr/hyprland.lua'
        '.config/lazygit/config.yml'   = '.config/lazygit/config.yml'
        '.gtkrc-2.0'                   = '.gtkrc-2.0'
        '.local/bin/grimblast'         = '.local/bin/grimblast'
    }
    $expected = @(
        @{ Entries = $windowsOnly; On = @('windows') }
        @{ Entries = $unixOnly; On = @('linux', 'macos') }
        @{ Entries = $macosOnly; On = @('macos') }
        @{ Entries = $linuxOnly; On = @('linux') }
    )
    foreach ($set in $expected) {
        foreach ($entry in $set.Entries.GetEnumerator()) {
            if ($os -in $set.On) { Assert-Deployed $entry.Key $entry.Value } else { Assert-Absent $entry.Key }
        }
    }

    # md2adf from the deployed bin folder, found on PATH the way a shell finds
    # it: by its shebang and executable bit on Unix, as md2adf.ps1 on Windows.
    $bin = Join-Path $sandbox '.local' 'bin'
    $savedPath = $env:PATH
    $env:PATH = $bin + [IO.Path]::PathSeparator + $env:PATH
    try {
        $command = Get-Command md2adf -ErrorAction Ignore
        $expectedName = if ($os -eq 'windows') { 'md2adf.ps1' } else { 'md2adf' }
        if (-not $command -or $command.Source -ne (Join-Path $bin $expectedName)) {
            $failures.Add("md2adf resolves to '$($command.Source)', not the deployed $expectedName")
        } else {
            $sample = Join-Path $sandbox 'md2adf-sample.md'
            Set-Content -LiteralPath $sample -Value "## Title`n`n- item with **bold**"
            $json = & md2adf $sample
            $exit = $LASTEXITCODE
            $json
            $types = if ($exit -eq 0) { (($json | Out-String) | ConvertFrom-Json).content.type -join ',' }
            if ($types -ne 'heading,bulletList') {
                $failures.Add("deployed md2adf exited $exit with top-level nodes '$types'")
            }
        }
    } finally {
        $env:PATH = $savedPath
    }

    # Commands: the per-OS entry runs, and a Linux-only one refuses elsewhere.
    Invoke-Krypt system nproc
    if ($os -ne 'linux') {
        # Any failure would exit non-zero (the script it runs is not deployed
        # here either), so require krypt's own platform refusal.
        $refusal = & { $ErrorActionPreference = 'Continue'; & krypt browser open 2>&1 | ForEach-Object { "$_" } }
        $refusal
        if ($LASTEXITCODE -eq 0 -or -not ($refusal -match 'restricted to linux')) {
            $failures.Add("krypt browser open on $os did not refuse as linux-only")
        }
    }
    if ($os -eq 'windows') {
        # Gated by a platform list, so the refusal names both platforms.
        $refusal = & { $ErrorActionPreference = 'Continue'; & krypt system clear 2>&1 | ForEach-Object { "$_" } }
        $refusal
        if ($LASTEXITCODE -eq 0 -or -not ($refusal -match 'restricted to linux, macos')) {
            $failures.Add('krypt system clear on windows did not refuse as linux/macos-only')
        }
    }

    # Installing and resolving packages is the deps workflow's job; here only
    # that the included deps file is read for this OS's managers.
    $managers = @{ windows = @('scoop'); macos = @('brew'); linux = @('pacman', 'apt', 'dnf') }[$os]
    foreach ($manager in $managers) {
        $plan = Invoke-Krypt deps --config .krypt.toml --dry-run --manager $manager
        $plan
        if (-not ($plan -match '^would install: .+')) { $failures.Add("krypt deps queued nothing for $manager") }
    }

    if ($os -eq 'windows') {
        $profilePath = Join-Path $sandbox 'Documents/PowerShell/Microsoft.PowerShell_profile.ps1'
        pwsh -NoProfile -NonInteractive -Command {
            param($ProfilePath)
            $ErrorActionPreference = 'Stop'
            . $ProfilePath
            # Each of these shadows a built-in alias the profile must remove.
            foreach ($name in 'h', 'gl', 'nv') {
                if ((Get-Command $name).CommandType -ne 'Function') { throw "$name does not resolve to the profile function" }
            }
            if ((Get-Command t).Definition.Trim() -ne 'tmxr @args') { throw 't is not the tmxr alias' }
            if ((Get-Command ta).Definition.Trim() -ne 'tmxr attach @args') { throw 'ta is not the tmxr attach alias' }
            if ((Get-Command tn).Definition.Trim() -ne 'tmxr new @args') { throw 'tn is not the tmxr new alias' }
            if ((Get-PSReadLineOption).EditMode -ne 'Vi') { throw 'vi mode is not enabled' }
            $bound = Get-PSReadLineKeyHandler -Bound
            foreach ($key in @{ Tab = 'MenuComplete'; UpArrow = 'HistorySearchBackward'; RightArrow = 'ForwardChar' }.GetEnumerator()) {
                $functions = ($bound | Where-Object Key -eq $key.Key).Function
                if ($key.Value -notin $functions) { throw "$($key.Key) is not bound to $($key.Value)" }
            }
        } -args $profilePath
        if ($LASTEXITCODE -ne 0) { $failures.Add('PowerShell profile failed to load cleanly') }

        $termOut = pwsh -NoProfile -NonInteractive -Command {
            param($ProfilePath)
            $ErrorActionPreference = 'Stop'
            $env:TERM = 'tmux-256color'
            . $ProfilePath
            if ($env:TERM -ne 'xterm-256color') { throw "expected TERM=xterm-256color, got '$($env:TERM)'" }
        } -args $profilePath 2>&1
        if ($LASTEXITCODE -ne 0) { $failures.Add("PowerShell profile tmux-256color TERM fallback failed: $termOut") }
    }

    # Load the fish config the way a shell does: fish inherits the sandboxed
    # HOME, so it reads the deployed ~/.config/fish/config.fish. Only problems
    # go to stdout, as `check: ...`, followed by the `fish-config-check-ran`
    # marker the script ends with: nothing prints that by accident, so its
    # presence is the proof the whole check ran to its end. stderr is printed
    # either way, but a config fish could not load is reported on its own: fish
    # marks that with `config.fish (line N):` and `from sourcing file
    # .../config.fish`, and a config that failed leaves every function it
    # defines missing, so the checks then report that one cause again. A
    # `source` the config runs of a file that is not there is not that failure:
    # the config loaded and its lines after the failed `source` ran, so it is
    # reported on its own and the checks still say what they find. Other stderr
    # is not a failure, since the tools it probes may complain on a bare runner.
    if ($os -ne 'windows') {
        if (-not (Get-Command fish -ErrorAction Ignore)) {
            $failures.Add('fish is not installed')
        } else {
            $fishCheck = @'
set -l required h hj hjk gl cat l cl n nv vi gg s q nav tree
set -l failed 0
set -l names 0
for name in $required
    set names (math $names + 1)
    if not functions -q $name
        echo "check: missing function: $name"
        set failed 1
    end
end

# Parity with the PowerShell profile check: the tmxr wrappers run tmxr, and ls,
# la and ll are eza wrappers. fish ships its own functions under some of these
# names, so presence alone proves nothing there: fish's `# Defined in ...`,
# `function ...` and `end` lines are dropped and the rest must be exactly one
# line equal to the call, the way the profile check compares the whole
# Definition. So an empty body, an extra line or an extra argument fails.
set -l bodies t:'tmxr $argv' ta:'tmxr attach $argv' tn:'tmxr new $argv' \
    ls:'eza --group-directories-first $argv' \
    la:'ls -aF -- $argv' \
    ll:'ls -alF -- $argv'
set -l checked 0
for body in $bodies
    set checked (math $checked + 1)
    set -l fields (string split -m 1 : -- $body)
    set -l name $fields[1]
    set -l call $fields[2]
    if not functions -q $name
        echo "check: missing function: $name"
        set failed 1
        continue
    end
    set -l lines (functions $name \
        | string match -v -r '^\s*# Defined ' \
        | string match -v -r '^\s*function ' \
        | string match -v -r '^\s*end$' \
        | string trim \
        | string match -v '')
    if not test (count $lines) -eq 1; or test "$lines" != "$call"
        echo "check: $name does not run '$call'"
        set failed 1
    end
end

# The end marker, so the caller can tell the checks ran at all: nothing prints
# this line by accident, so its presence proves the whole script ran to its end.
echo "fish-config-check-ran $checked bodies, $names names"
exit $failed
'@
            $fishStderr = Join-Path $sandbox 'fish-config.stderr'
            $fishOut = @(& fish -c $fishCheck 2> $fishStderr | ForEach-Object { "$_" })
            $fishExit = $LASTEXITCODE
            $fishOut | ForEach-Object { $_ }
            $configLines = @(Get-Content -LiteralPath (Join-Path $sandbox '.config' 'fish' 'config.fish') -ErrorAction Ignore)
            $loadFailed = $false
            $sourceFailures = @{}
            foreach ($line in Get-Content -LiteralPath $fishStderr) {
                "fish stderr: $line"
                # A `source` of a file that is not there fails without naming
                # this config, and it is not a load failure: the config loaded,
                # so its lines after the failed `source` ran. Sourcing the same
                # missing file again repeats the line, so key the failure on the
                # file it names and report each one once.
                if ($line -match 'Error encountered while sourcing file') {
                    $sourceFile = if ($line -match "'([^']*)'") { $Matches[1] } else { $line }
                    if (-not $sourceFailures.ContainsKey($sourceFile)) {
                        $sourceFailures[$sourceFile] = $true
                        $failures.Add("fish could not source a file the config asks for: $line")
                    }
                    continue
                }
                # fish abbreviates $HOME to `~`, so the sandbox path never
                # appears literally: match the path below the home rather than
                # the file name alone, and only the first line that names it —
                # the trailer and the source-line echo that follow are the same
                # failure.
                if ($loadFailed -or $line -notmatch '\.config/fish/config\.fish') { continue }
                # fish prints the offending source line just after its
                # `config.fish (line N):` prefix; read it from the file so the
                # failure quotes what broke.
                $detail = $line
                if ($line -match 'config\.fish \(line (\d+)\)') {
                    $lineNo = [int]$Matches[1]
                    if ($lineNo -le $configLines.Count) { $detail = "$line $($configLines[$lineNo - 1].Trim())" }
                }
                $failures.Add("fish failed to load the deployed config: $detail")
                $loadFailed = $true
            }
            $problems = @($fishOut | Where-Object { $_ -like 'check: *' })
            # A config that failed to load leaves every function it defines
            # missing, so the checks report that same cause again. A failed
            # `source` is not that: the config loaded, so its checks stand.
            if (-not $loadFailed) { $problems | ForEach-Object { $failures.Add($_.Substring(7)) } }
            # A config that replaced the shell (`exec true`), redirected its
            # output or exited early leaves no marker, so a silent pass proved
            # nothing. `exit` inside config.fish does not end the `-c` script,
            # which is why the exit status alone cannot say whether the check
            # ran: one failure for both, since the missing marker is the cause.
            if (-not ($fishOut -match '^fish-config-check-ran \d+ bodies, \d+ names$')) {
                $failures.Add("the fish config check did not run to its end (no 'fish-config-check-ran' marker in its output; fish exited $fishExit)")
            }
        }
    }

    # Load the Neovim config the way a user's nvim does: nvim inherits the
    # sandboxed HOME, so it reads the deployed ~/.config/nvim and installs its
    # plugins below the sandbox. No lazy-lock.json is deployed, so this is the
    # install a fresh user gets: each plugin at whatever its default branch
    # holds when the sync runs.
    if ($os -ne 'windows') {
        # `Lazy! sync` exits 0 even when the config raises (checked on Neovim
        # 0.13.0, 2026-11-10), so the output decides. These are the shapes a
        # config or plugin that failed writes: a startup/runtime error header,
        # a Vim error code, a Lua error, an `Error in <config file>` header,
        # the Lua traceback, and what lazy.nvim prints around a plugin whose
        # `config` raised: `Failed to run `config` for <plugin>` and its
        # `# stacktrace:` (not Neovim's `stack traceback:`).
        #
        # Every pattern is anchored to the start of a line, and `Error in
        # command line:` is deliberately not one: on a healthy exit Mason
        # aborts its tool installs and prints `[mason.nvim] ...` with a
        # tree-sitter message appended to the same line, then `Error in command
        # line:` as a line of its own. Matching either fails every healthy run.
        $configErrorPattern = '^(Error detected while processing |E\d+: |Error executing lua|Error in .*\.(lua|vim):$|stack traceback:|Failed to (run `config`|load `plugins)|# stacktrace:)'
        # A cold run clones every plugin and compiles tree-sitter parsers.
        $syncTimeoutSeconds = 900

        $nvim = Get-Command nvim -ErrorAction Ignore
        if (-not $nvim) {
            $failures.Add('nvim is not installed')
        } else {
            $nvim = $nvim.Source

            # Run nvim with HOME at $HomeDir and print what it wrote, returning
            # its exit code with the lines that look like config errors. Each
            # matched header is reported with the next non-blank line, so a
            # failure names the plugin and the Lua error below the header, not
            # only the `Error in command line:` line above it. DataHome, when
            # given, becomes XDG_DATA_HOME so a later run loads the plugins an
            # earlier one installed instead of cloning all of them again.
            # HOME and XDG_DATA_HOME are restored in the finally, so the broken
            # sandbox below leaves the script on the deployed one.
            function Invoke-NvimSync {
                param(
                    [string]$HomeDir,
                    [string]$Label,
                    [string]$Arguments,
                    [string]$ErrorPattern,
                    [int]$TimeoutSeconds,
                    [string]$DataHome
                )
                $stdout = Join-Path $HomeDir 'nvim-sync.stdout'
                $stderr = Join-Path $HomeDir 'nvim-sync.stderr'
                $savedHome = $env:HOME
                $savedData = $env:XDG_DATA_HOME
                $exitCode = $null
                try {
                    $env:HOME = $HomeDir
                    if ($DataHome) {
                        $env:XDG_DATA_HOME = $DataHome
                    } else {
                        Remove-Item 'Env:XDG_DATA_HOME' -ErrorAction Ignore
                    }
                    $process = Start-Process -FilePath $nvim -ArgumentList $Arguments -NoNewWindow -PassThru `
                        -RedirectStandardOutput $stdout -RedirectStandardError $stderr
                    if ($process.WaitForExit($TimeoutSeconds * 1000)) {
                        $exitCode = $process.ExitCode
                    } else {
                        Stop-Process -Id $process.Id -Force -ErrorAction Ignore
                        $failures.Add("${Label}: nvim did not finish within $TimeoutSeconds s")
                    }
                } finally {
                    $env:HOME = $savedHome
                    if ($null -eq $savedData) {
                        Remove-Item 'Env:XDG_DATA_HOME' -ErrorAction Ignore
                    } else {
                        $env:XDG_DATA_HOME = $savedData
                    }
                }
                $out = @(Get-Content -LiteralPath $stdout -ErrorAction Ignore)
                $err = @(Get-Content -LiteralPath $stderr -ErrorAction Ignore)
                $combined = @($out) + @($err)
                $errors = for ($i = 0; $i -lt $combined.Count; $i++) {
                    if ($combined[$i] -notmatch $ErrorPattern) { continue }
                    $detail = $combined[$i]
                    for ($j = $i + 1; $j -lt $combined.Count; $j++) {
                        if ($combined[$j].Trim()) { $detail += " $($combined[$j].Trim())"; break }
                    }
                    $detail
                }
                [pscustomobject]@{
                    ExitCode = $exitCode
                    Lines    = @($out) + @($err | ForEach-Object { "nvim stderr: $_" })
                    Errors   = @($errors)
                }
            }

            $deployed = Invoke-NvimSync -HomeDir $sandbox -Label 'the deployed config' `
                -Arguments '--headless "+Lazy! sync" +qa' -ErrorPattern $configErrorPattern `
                -TimeoutSeconds $syncTimeoutSeconds
            $deployed.Lines | ForEach-Object { $_ }
            if ($null -ne $deployed.ExitCode -and $deployed.ExitCode -ne 0) {
                $failures.Add("nvim exited $($deployed.ExitCode) on the deployed config")
            }
            $deployed.Errors | ForEach-Object { $failures.Add("nvim reported a config error: $_") }

            # The filter above must be able to fail on the shape this check
            # exists for: a plugin whose `config` raises. nvim and lazy.nvim
            # exit 0 on it too, so only the output can tell. The spec has no
            # event, keys or cmd, which makes a plain `+qa` load it during
            # startup; it points at a directory inside the copied config, so
            # nothing is cloned, and the run reuses the deployed run's data dir
            # instead of installing every plugin again.
            $brokenHome = Join-Path $sandbox 'nvim-broken'
            $brokenConfig = Join-Path $brokenHome '.config' 'nvim'
            New-Item -ItemType Directory -Path (Split-Path -Parent $brokenConfig) -Force | Out-Null
            Copy-Item -LiteralPath (Join-Path $sandbox '.config' 'nvim') -Destination $brokenConfig -Recurse
            New-Item -ItemType Directory -Path (Join-Path $brokenConfig 'deliberate-plugin' 'lua') -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $brokenConfig 'lua' 'plugins' 'deliberate.lua') -Value @'
return {
  {
    dir = vim.fn.stdpath("config") .. "/deliberate-plugin",
    name = "deliberate",
    config = function()
      error("deliberate-config-error")
    end,
  },
}
'@
            $broken = Invoke-NvimSync -HomeDir $brokenHome -Label 'the deliberately broken config' `
                -Arguments '--headless +qa' -ErrorPattern $configErrorPattern `
                -TimeoutSeconds $syncTimeoutSeconds -DataHome (Join-Path $sandbox '.local' 'share')
            # Only the lines that show it was caught: the plugin install log is
            # the same noise the deployed run already printed.
            $broken.Errors | ForEach-Object { "broken config: $_" }
            if (@($broken.Errors | Where-Object { $_ -like '*deliberate-config-error*' }).Count -eq 0) {
                # A red run has to show what nvim printed: the marker is the
                # only thing that proves the filter caught the error.
                $broken.Lines | ForEach-Object { "broken config: $_" }
                $failures.Add('nvim did not report a deliberate error in a copy of the deployed config, so the config-error check proves nothing')
            }
        }
    }
} finally {
    Pop-Location
}

if ($failures.Count) {
    $failures | ForEach-Object { Write-Host "::error::$_" }
    throw "$($failures.Count) setup check(s) failed on $os"
}
Write-Host "dotfiles setup verified on $os"
