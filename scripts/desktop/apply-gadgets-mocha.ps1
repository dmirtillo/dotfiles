# Themes Rainmeter Gadgets widgets + Italian Monday-first Calendar with Catppuccin Mocha Glass.
# Run with -Restore to revert to the pre-theme backup.
param([switch]$Restore)
$ErrorActionPreference = 'Stop'
$res = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Rainmeter\Skins\Gadgets\@Resources'
$backup = Join-Path $env:LOCALAPPDATA 'Studio-OLED\20261218-093808\Rainmeter\Gadgets\@Resources'
if (!(Test-Path $res)) { throw "Gadgets @Resources not found: $res" }

if ($Restore) {
    if (!(Test-Path $backup)) { throw "Backup not found: $backup" }
    Copy-Item "$backup\*Variables.inc" -Destination $res -Force
    & 'C:\Program Files\Rainmeter\Rainmeter.exe' !RefreshApp
    Write-Host 'Restored original Gadgets palette.'
    return
}

$map = @{
    BgAlpha            = '215'
    BgStyle            = '0'
    ColorFontTitle     = '203,166,247' # Mauve
    ColorFontSubtitle  = '137,180,250' # Blue
    ColorFontSubtitle2 = '148,226,213' # Teal
    ColorInfoText1     = '205,214,244' # Text
    ColorInfoText2     = '166,173,200' # Subtext 0
    ColorTempCold      = '137,180,250' # Blue
    ColorTempCool      = '166,227,161' # Green
    ColorTempNormal    = '249,226,175' # Yellow
    ColorTempWarm      = '250,179,135' # Peach
    ColorTempHot       = '243,139,168' # Red
    PaletteColor1      = '137,180,250' # Blue
    PaletteColor2      = '166,227,161' # Green
    PaletteColor3      = '203,166,247' # Mauve (Today / accent)
    PaletteColor4      = '243,139,168' # Red
    PaletteColor5      = '148,226,213' # Teal
    'Clr.Bg'           = '24,24,37,215' # Mantle @ ~84%
    StartOnMonday      = '1'
    HideLastWeek       = '0'
    DayLabels          = 'D|L|M|M|G|V|S'
    MonthLabels        = 'Gen|Feb|Mar|Apr|Mag|Giu|Lug|Ago|Set|Ott|Nov|Dic'
}

$files = Get-ChildItem -LiteralPath $res -Filter '*Variables.inc' -File
foreach ($file in $files) {
    $lines = Get-Content -LiteralPath $file.FullName -Encoding UTF8
    $updated = foreach ($line in $lines) {
        if ($line -match '^([A-Za-z0-9_.]+)=(.*)$' -and $map.ContainsKey($Matches[1])) {
            "$($Matches[1])=$($map[$Matches[1]])"
        } else {
            $line
        }
    }
    Set-Content -LiteralPath $file.FullName -Value $updated -Encoding UTF8
}

& 'C:\Program Files\Rainmeter\Rainmeter.exe' !RefreshApp
Write-Host "Applied Catppuccin Mocha Glass to $($files.Count) Gadgets variable files."
