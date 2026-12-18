# Builds dist/ProofOfAHeroWhenWeak-<version>.zip for Nexus / Fluffy Mod Manager / Vortex / manual installs.
# Runs on Windows PowerShell 5.1 and PowerShell 7 (Windows, Linux, macOS).
#
# Archive layout (paths relative to the game folder):
#   modinfo.ini
#   reframework/autorun/ProofOfAHeroWhenWeak.lua
#
# -Version overrides the version baked into the zip (used by CI for dev builds, e.g. 0.5.0-dev.12.abc1234).
# Without it, the VERSION constant in the script is used.
param(
    [string]$Version = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$luaPath = Join-Path $root 'reframework/autorun/ProofOfAHeroWhenWeak.lua'
$versionPattern = '(?m)^local VERSION = "([^"]+)"'

$lua = [System.IO.File]::ReadAllText($luaPath)
$m = [regex]::Match($lua, $versionPattern)
if (-not $m.Success) { throw "VERSION not found in $luaPath" }
if (-not $Version) { $Version = $m.Groups[1].Value }
if ($Version -notmatch '^[0-9A-Za-z.\-]+$') { throw "Invalid version '$Version'" }
$lua = [regex]::Replace($lua, $versionPattern, "local VERSION = `"$Version`"")

$modinfo = [System.IO.File]::ReadAllText((Join-Path $root 'modinfo.ini'))
$modinfo = [regex]::Replace($modinfo, '(?m)^version=.*$', "version=$Version")

$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$zipPath = Join-Path $dist "ProofOfAHeroWhenWeak-$Version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$utf8 = New-Object System.Text.UTF8Encoding($false)
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
try {
    # forward slashes in entry names: some mod managers mis-read backslashes
    foreach ($entry in @(
            @{ Name = 'reframework/autorun/ProofOfAHeroWhenWeak.lua'; Text = $lua },
            @{ Name = 'modinfo.ini'; Text = $modinfo })) {
        $stream = $zip.CreateEntry($entry.Name).Open()
        $writer = New-Object System.IO.StreamWriter($stream, $utf8)
        $writer.Write($entry.Text)
        $writer.Close()
    }
} finally { $zip.Dispose() }

if ($env:GITHUB_OUTPUT) {
    Add-Content -Path $env:GITHUB_OUTPUT -Value "zip=$zipPath"
    Add-Content -Path $env:GITHUB_OUTPUT -Value "version=$Version"
}
Write-Host "Built $zipPath"
