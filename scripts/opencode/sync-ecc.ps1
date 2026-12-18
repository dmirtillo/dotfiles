# Run with PowerShell 7. Upstream stays untouched; only the three ecc/ subtrees are generated.
param([switch]$Update)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Use the Unix bootstrap outside Windows' }
$remote = 'https://github.com/affaan-m/everything-claude-code.git'
$repo = "$HOME/.local/share/ecc"
$config = "$HOME/.config/opencode"
if (!(Test-Path $repo)) {
    git clone --branch main --single-branch --depth 1 $remote $repo
    if ($LASTEXITCODE) { throw 'ECC clone failed' }
}
if ((git -C $repo remote get-url origin) -ne $remote -or (git -C $repo branch --show-current) -ne 'main') { throw 'Unexpected ECC checkout' }
$dirty = git -C $repo status --porcelain
if ($LASTEXITCODE -or $dirty) { throw 'Keep personal changes outside the ECC checkout' }
if ($Update) {
    git -C $repo pull --ff-only origin main
    if ($LASTEXITCODE) { throw 'ECC update failed' }
}
$revision = git -C $repo rev-parse HEAD
if ($LASTEXITCODE -or $revision -ne (git -C $repo rev-parse origin/main)) { throw 'ECC checkout diverged from origin/main' }
$oc = "$repo/.opencode"
$kinds = 'agents','commands','skills'
$stamp = "$repo/.git/opencode-revision"
$version = "$revision $((Get-FileHash -LiteralPath $PSCommandPath).Hash)"
if ((Test-Path $stamp) -and (Get-Content $stamp) -eq $version -and (Test-Path "$oc/dist/index.js") -and
    !($kinds | Where-Object { !(Test-Path "$config/$_/ecc") })) {
    Write-Host "ECC already deployed: $revision"
    return
}
$stage = Join-Path "$HOME/.local/share" ("ecc-stage-" + [guid]::NewGuid())
New-Item -Type Directory "$stage/agents","$stage/skills" | Out-Null
Copy-Item -LiteralPath "$oc/commands" -Destination "$stage/commands" -Recurse
foreach ($dir in Get-ChildItem "$repo/skills" -Directory) {
    if ($dir.Name -in 'security-bounty-hunter','osint-investigation','web-perimeter-owasp-2025-audit') { continue }
    if (Test-Path "$($dir.FullName)/SKILL.md") { Copy-Item -LiteralPath $dir.FullName -Destination "$stage/skills" -Recurse }
}
# Keep upstream prompts; replace Claude-only model/tool metadata with V2 subagent restrictions.
foreach ($file in Get-ChildItem "$repo/agents/*.md") {
    $parts = (Get-Content -LiteralPath $file.FullName -Raw) -split '(?m)^---\r?$', 3
    if ($parts.Count -ne 3 -or $parts[1] -notmatch '(?m)^description: (.+)$') { throw "Unsupported metadata: $file" }
    $description = $Matches[1].Trim()
    if ($parts[1] -notmatch '(?m)^tools: (.+)$') { throw "Missing tools: $file" }
    $tools = $Matches[1].Trim() -split ',\s*'
    $deny = @(
        if ('Bash' -notin $tools) { 'shell' }
        if ('Edit' -notin $tools -and 'Write' -notin $tools) { 'edit' }
    )
    $permissions = @($deny | ForEach-Object { @{action=$_; resource='*'; effect='deny'} })
    @"
---
name: $($file.BaseName)
description: $description
mode: subagent
permissions: $(ConvertTo-Json -InputObject $permissions -Compress)
---$($parts[2])
"@ | Set-Content -LiteralPath "$stage/agents/$($file.Name)" -Encoding utf8NoBOM
}
foreach ($kind in $kinds) {
    if (!(Get-ChildItem "$stage/$kind")) { throw "Empty ECC $kind" }
    if ((Get-Item "$config/$kind","$config/$kind/ecc" -Force -ErrorAction SilentlyContinue) | Where-Object LinkType) { throw "Refusing linked $kind directory" }
}
$backup = "$stage/previous"
New-Item -Type Directory $backup | Out-Null
Copy-Item "$oc/package.json","$oc/package-lock.json" -Destination $stage
npm.cmd ci --prefix $stage --include=dev --ignore-scripts --no-audit --no-fund
if ($LASTEXITCODE) { throw 'ECC dependency installation failed' }
Copy-Item "$oc/index.ts","$oc/tsconfig.json","$oc/tools","$oc/plugins" -Destination $stage -Recurse
node "$stage/node_modules/typescript/bin/tsc" -p "$stage/tsconfig.json"
if ($LASTEXITCODE) { throw 'ECC plugin build failed' }
$targets = [ordered]@{node_modules="$oc/node_modules"; dist="$oc/dist"}
foreach ($kind in $kinds) { $targets[$kind] = "$config/$kind/ecc" }
$moved = @()
try {
    foreach ($kind in $targets.Keys) {
        $target = $targets[$kind]
        New-Item -Type Directory (Split-Path $target) -Force | Out-Null
        if (Test-Path $target) { Move-Item -LiteralPath $target -Destination "$backup/$kind" }
        $moved += $kind
        Move-Item -LiteralPath "$stage/$kind" -Destination $target
    }
    Set-Content $stamp $version
} catch {
    foreach ($kind in $moved) {
        $target = $targets[$kind]
        if (Test-Path $target) { Move-Item -LiteralPath $target -Destination "$stage/$kind" }
        if (Test-Path "$backup/$kind") { Move-Item -LiteralPath "$backup/$kind" -Destination $target }
    }
    throw
}
Write-Host "ECC $revision deployed. Previous catalog: $backup"
