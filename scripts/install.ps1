# Copies the script from this repo into a game folder, for testing while developing.
# Works on Windows PowerShell 5.1 and PowerShell 7 (also on Linux, for Proton installs), e.g.:
#   ./scripts/install.ps1 -GameDir "F:\SteamLibrary\steamapps\common\MonsterHunterRise"
#   ./scripts/install.ps1 -GameDir ~/.local/share/Steam/steamapps/common/MonsterHunterRise
param(
    [Parameter(Mandatory = $true)][string]$GameDir
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $GameDir 'reframework/autorun'
if (-not (Test-Path (Join-Path $GameDir 'MonsterHunterRise.exe'))) { throw "MonsterHunterRise.exe not found in $GameDir" }
if (-not (Test-Path $dest)) { throw "$dest not found - is REFramework installed?" }
Copy-Item (Join-Path $root 'reframework/autorun/ProofOfAHeroWhenWeak.lua') $dest -Force
Write-Host "Installed to $dest. In game: REFramework menu > ScriptRunner > Reset scripts."
