# Read-only regression check for a native Windows checkout. Run with pwsh.
param([string]$Chezmoi = 'chezmoi', [switch]$Installed)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Requires Windows PowerShell Core' }
$root = Split-Path $PSScriptRoot
$base = Get-Content (Join-Path $root 'Winfile') | ForEach-Object { ($_ -split '#',2)[0].Trim() } | Where-Object { $_ }
if ('OpenSSH.Client' -notin $base -or 'OpenSSH.Server' -notin $base) { throw 'Missing Windows OpenSSH capabilities' }
$manifest = [xml](Get-Content (Join-Path $root 'Winfile.apps.config') -Raw)
$optional = $manifest.SelectNodes('/packages/package') | ForEach-Object { $_.GetAttribute('id') }
if ($optional | Where-Object { $_ -in 'openssh','sharex','winrar','dbeaver','putty','windirstat','paint.net' -or $_ -like 'irfanview*' }) { throw 'Retired app in optional manifest' }
if ('neovim' -notin $base -or 'tabby' -notin $optional) { throw 'Missing editor or SSH client' }
$winget = (Get-Content (Join-Path $root 'Winfile.winget.json') -Raw | ConvertFrom-Json).Sources.Packages.PackageIdentifier
if (!$winget -or ($winget | Group-Object | Where-Object Count -gt 1)) { throw 'Invalid optional WinGet list' }
if (!$optional -or ($optional | Where-Object { $_ -notmatch '^[a-z0-9._-]+$' -or $_ -in $base })) { throw 'Invalid or redundant optional package' }
if (@($base) + @($optional) | Group-Object | Where-Object { $_.Count -gt 1 -or $_.Name -match '^(cuda|ollama)(\.|$)' }) { throw 'Duplicate or excluded Windows package' }
$external = Get-Content (Join-Path $root '.chezmoiexternal.toml') -Raw | & $Chezmoi --source $root execute-template | Out-String
if ($LASTEXITCODE -or $external.Contains('skills/ecc/')) { throw 'Legacy ECC subset still active' }
$targets = @(& $Chezmoi --source $root managed --refresh-externals=never)
if ('Winfile.apps.config' -in $targets -or 'Winfile.winget.json' -in $targets) { throw 'Optional Windows apps must not be deployed to home' }
if ($LASTEXITCODE) { throw 'chezmoi managed failed' }
if ('.config/opencode/plugins/ecc/index.js' -notin $targets) { throw 'Missing ECC hook entry' }
if ('AppData/Local/nvim/init.lua' -notin $targets -or !$external.Contains('catppuccin/nvim.git')) { throw 'Missing Neovim setup' }
$gitConfig = Get-Content (Join-Path $root 'dot_gitconfig.tmpl') -Raw | & $Chezmoi --source $root execute-template | Out-String
if ($LASTEXITCODE -or $gitConfig -notmatch '(?m)^\s*editor = (code --wait|notepad\.exe)\s*$') { throw 'Expected graphical Git editor' }
$forbidden = $targets | Where-Object { $_ -match '^(\.ssh|\.local/|\.zsh|\.zprofile|\.tmux|\.p10k|\.config/(ghostty|tmuxai|litellm)|.*\.sh$|.*profile\.(linux|darwin)\.ps1$)' }
$removals = @(& $Chezmoi --source $root managed --include=remove --refresh-externals=never)
if ($LASTEXITCODE -or ($removals | Where-Object { $_ -ne '.gemini' })) { throw "Unexpected removal: $removals" }
if ($forbidden) { throw "Unexpected native Windows targets: $forbidden" }
foreach ($target in '.gitconfig','.config/opencode/AGENTS.md','.config/opencode/wiki-ctx.py','.config/opencode/plugins/wiki-context/index.js','.config/powershell/profile.windows.ps1','Documents/PowerShell/Microsoft.PowerShell_profile.ps1','install-packages.ps1') {
    if ($target -notin $targets) { throw "Missing target: $target" }
}
'Windows target selection OK'
if ($Installed) {
    $ecc = "$HOME/.local/share/ecc"
    if (Test-Path "$ecc/.git") {
        foreach ($kind in 'skills','agents','commands') {
            $source = if ($kind -eq 'commands') { "$ecc/.opencode/commands" } else { "$ecc/$kind" }
            $expected = (Get-ChildItem -LiteralPath $source).Name | Where-Object { $_ -notin 'security-bounty-hunter','osint-investigation','web-perimeter-owasp-2025-audit' }
            $actual = (Get-ChildItem -LiteralPath "$HOME/.config/opencode/$kind/ecc").Name
            if (Compare-Object $expected $actual) { throw "ECC $kind drift" }
        }
        $planner = Get-Content "$HOME/.config/opencode/agents/ecc/planner.md" -Raw
        $rules = (($planner -split '(?m)^permissions: ')[1] -split '\r?\n')[0] | ConvertFrom-Json
        if ($planner -notmatch 'mode: subagent' -or 'shell' -notin $rules.action -or 'edit' -notin $rules.action -or ($rules | Where-Object effect -ne 'deny')) { throw 'Planner must remain read-only' }
        'ECC catalog matches upstream'
    }
    $names = @{ neovim = 'nvim'; ripgrep = 'rg' }
    foreach ($line in Get-Content (Join-Path $root 'Winfile')) {
        $pkg = ($line -split '#',2)[0].Trim()
        if (!$pkg) { continue }
        if ($pkg -in 'OpenSSH.Client','OpenSSH.Server') {
            $exe = if ($pkg -eq 'OpenSSH.Server') { 'sshd' } else { 'ssh' }
            if (!(Test-Path "$env:SystemRoot/System32/OpenSSH/$exe.exe")) { throw "Missing $pkg" }
            if ($exe -eq 'sshd') { Get-Service sshd -ErrorAction Stop | Out-Null }
            continue
        }
        $name = if ($names.ContainsKey($pkg)) { $names[$pkg] } else { $pkg }
        Get-Command "$name.exe" -CommandType Application -ErrorAction Stop | Out-Null
    }
    Get-Command els,gpush,ll,z,projects -ErrorAction Stop | Out-Null
    'Winfile tools and profile commands OK'
}
