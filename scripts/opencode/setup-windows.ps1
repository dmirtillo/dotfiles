# Run explicitly after installing OpenCode Desktop, Node and @opengsd/gsd-core.
$ErrorActionPreference = 'Stop'
$cli = Join-Path $env:LOCALAPPDATA 'Programs/ai.opencode.desktop/opencode-cli.exe'
if (!(Test-Path -LiteralPath $cli)) { $cli = (Get-Command opencode.exe -CommandType Application).Source }

function Invoke-OpenCode {
    $output = & $cli @args
    if ($LASTEXITCODE) { throw "OpenCode failed: $($args[0]) $($args[1])" }
    $output
}

# Let the native CLI edit JSON/JSONC; preserve existing pins and server definitions.
if (!(Invoke-OpenCode plugin list | Select-String '^\s*ponytail\s')) {
    Invoke-OpenCode plugin add '@dietrichgebert/ponytail@latest'
}
if (!(Invoke-OpenCode mcp list | Select-String '\bgsd\b')) {
    $npmRoot = npm.cmd root -g
    if ($LASTEXITCODE) { throw 'Cannot locate npm global packages' }
    $server = Join-Path $npmRoot '@opengsd/gsd-core/bin/gsd-mcp-server.js'
    if (!(Test-Path -LiteralPath $server)) { throw 'Install @opengsd/gsd-core first' }
    Invoke-OpenCode mcp add gsd --global '--' node $server --no-prompts
}
& "$PSScriptRoot/sync-ecc.ps1"
Invoke-OpenCode plugin list
Invoke-OpenCode mcp list
