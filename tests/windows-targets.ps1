# Read-only regression check for a native Windows checkout. Run with pwsh.
param([string]$Chezmoi = 'chezmoi', [switch]$Installed)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Requires Windows PowerShell Core' }
$root = Split-Path $PSScriptRoot
$targets = @(& $Chezmoi --source $root managed --refresh-externals=never)
if ($LASTEXITCODE) { throw 'chezmoi managed failed' }
$forbidden = $targets | Where-Object { $_ -match '^(\.ssh|\.local/|\.zsh|\.zprofile|\.tmux|\.p10k|\.config/(ghostty|tmuxai|litellm)|.*\.sh$|.*profile\.(linux|darwin)\.ps1$)' }
$removals = @(& $Chezmoi --source $root managed --include=remove --refresh-externals=never)
if ($LASTEXITCODE -or ($removals | Where-Object { $_ -ne '.gemini' })) { throw "Unexpected removal: $removals" }
if ($forbidden) { throw "Unexpected native Windows targets: $forbidden" }
foreach ($target in '.gitconfig','.config/opencode/AGENTS.md','.config/opencode/wiki-ctx.py','.config/opencode/plugins/wiki-context/index.js','.config/powershell/profile.windows.ps1','Documents/PowerShell/Microsoft.PowerShell_profile.ps1','install-packages.ps1') {
    if ($target -notin $targets) { throw "Missing target: $target" }
}
'Windows target selection OK'
if ($Installed) {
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
