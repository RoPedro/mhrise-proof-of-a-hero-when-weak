# Builds dist\ProofOfAHeroWhenWeak-<version>.zip for Nexus / Fluffy Mod Manager / Vortex.
# Archive layout (paths relative to the game folder):
#   modinfo.ini
#   reframework/autorun/ProofOfAHeroWhenWeak.lua
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$lua  = Join-Path $root 'reframework\autorun\ProofOfAHeroWhenWeak.lua'

$m = Select-String -Path $lua -Pattern '^local VERSION = "([^"]+)"' | Select-Object -First 1
if (-not $m) { throw "VERSION not found in $lua" }
$version = $m.Matches[0].Groups[1].Value

$modinfo = (Get-Content (Join-Path $root 'modinfo.ini') -Raw) -replace '(?m)^version=.*$', "version=$version"

$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$zipPath = Join-Path $dist "ProofOfAHeroWhenWeak-$version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath }

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
try {
    # forward slashes in entry names: some mod managers mis-read backslashes
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $lua, 'reframework/autorun/ProofOfAHeroWhenWeak.lua') | Out-Null
    $e = $zip.CreateEntry('modinfo.ini')
    $w = New-Object System.IO.StreamWriter($e.Open(), (New-Object System.Text.UTF8Encoding($false)))
    $w.Write($modinfo); $w.Close()
} finally { $zip.Dispose() }

Write-Host "Built $zipPath"
