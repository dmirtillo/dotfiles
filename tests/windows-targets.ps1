# Read-only regression check for a native Windows checkout. Run with pwsh.
param([string]$Chezmoi = 'chezmoi', [switch]$Installed)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Requires Windows PowerShell Core' }
$root = Split-Path $PSScriptRoot
$base = Get-Content (Join-Path $root 'Winfile') | ForEach-Object { ($_ -split '#',2)[0].Trim() } | Where-Object { $_ }
$manifest = [xml](Get-Content (Join-Path $root 'Winfile.apps.config') -Raw)
$optional = $manifest.SelectNodes('/packages/package') | ForEach-Object { $_.GetAttribute('id') }
if (!$optional -or ($optional | Where-Object { $_ -notmatch '^[a-z0-9._-]+$' -or $_ -in $base })) { throw 'Invalid or redundant optional package' }
if (@($base) + @($optional) | Group-Object | Where-Object { $_.Count -gt 1 -or $_.Name -match '^(cuda|ollama)(\.|$)' }) { throw 'Duplicate or excluded Windows package' }
$ecc = 'design-system','frontend-design-direction','frontend-a11y','windows-desktop-e2e','e2e-testing','python-patterns','python-testing'
$files = @($ecc | ForEach-Object { "$_/SKILL.md" }) + 'frontend-design-direction/scripts/check-evidence.js'
$external = Get-Content (Join-Path $root '.chezmoiexternal.toml') -Raw | & $Chezmoi --source $root execute-template | Out-String
$entries = [regex]::Matches($external, '"https://raw.githubusercontent.com/affaan-m/everything-claude-code/([a-f0-9]{40})/skills/([^"]+)"')
if ($LASTEXITCODE -or $entries.Count -ne $files.Count -or $external.Contains('everything-claude-code.git')) { throw 'Unexpected Windows ECC manifest' }
$sources = $entries | ForEach-Object { $_.Groups[2].Value }
if (Compare-Object $files $sources -CaseSensitive) { throw 'Unexpected ECC source files' }
if ($entries | Where-Object { $_.Groups[1].Value -ne $entries[0].Groups[1].Value }) { throw 'Mixed ECC revisions' }
$targets = @(& $Chezmoi --source $root managed --refresh-externals=never)
if ('Winfile.apps.config' -in $targets) { throw 'Optional Windows apps must not be deployed to home' }
if ($LASTEXITCODE) { throw 'chezmoi managed failed' }
foreach ($file in $files) {
    if (".config/opencode/skills/ecc/$file" -cnotin $targets) { throw "Missing ECC target: $file" }
}
$forbidden = $targets | Where-Object { $_ -match '^(\.ssh|\.local/|\.zsh|\.zprofile|\.tmux|\.p10k|\.config/(ghostty|tmuxai|litellm)|.*\.sh$|.*profile\.(linux|darwin)\.ps1$)' }
$removals = @(& $Chezmoi --source $root managed --include=remove --refresh-externals=never)
if ($LASTEXITCODE -or ($removals | Where-Object { $_ -ne '.gemini' })) { throw "Unexpected removal: $removals" }
if ($forbidden) { throw "Unexpected native Windows targets: $forbidden" }
foreach ($target in '.gitconfig','.config/opencode/AGENTS.md','.config/opencode/wiki-ctx.py','.config/opencode/plugins/wiki-context/index.js','.config/powershell/profile.windows.ps1','Documents/PowerShell/Microsoft.PowerShell_profile.ps1','install-packages.ps1') {
    if ($target -notin $targets) { throw "Missing target: $target" }
}
'Windows target selection OK'
if ($Installed) {
    foreach ($file in $files) {
        $item = Get-Item -LiteralPath (Join-Path $HOME ".config/opencode/skills/ecc/$file")
        for ($dir = $item.Directory; $dir -and $dir.FullName -ne "$HOME\.config\opencode"; $dir = $dir.Parent) {
            if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked ECC directory: $dir" }
        }
        if ($item.LinkType -or !$item.Length) { throw "Invalid ECC file: $file" }
        if ($item.Name -eq 'SKILL.md' -and !(Select-String -LiteralPath $item.FullName -Pattern '^description: .+')) { throw "Missing description: $file" }
    }
    'ECC skills and supporting files OK'
    $names = @{ neovim = 'nvim'; ripgrep = 'rg' }
    foreach ($line in Get-Content (Join-Path $root 'Winfile')) {
        $pkg = ($line -split '#',2)[0].Trim()
        if (!$pkg) { continue }
        $name = if ($names.ContainsKey($pkg)) { $names[$pkg] } else { $pkg }
        Get-Command "$name.exe" -CommandType Application -ErrorAction Stop | Out-Null
    }
    Get-Command els,gpush,ll,z,projects -ErrorAction Stop | Out-Null
    'Winfile tools and profile commands OK'
}
