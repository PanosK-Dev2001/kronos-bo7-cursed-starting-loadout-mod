# Copies the mod from this repo into the Kronos mods folder.
#   .\deploy.ps1                         deploy the mod
#   .\deploy.ps1 -Diag                   also deploy the diagnostic tool
#   .\deploy.ps1 -KronosDir "E:\...\kronos"  other install location
# Only mod.json and scripts/*.gsc are copied. The old compiled cache is
# deleted so Kronos rebuilds the scripts on the next launch.
param(
    [string]$KronosDir = "D:\Games\Kronos BO7\cod25\kronos",
    [switch]$Diag
)
$ErrorActionPreference = 'Stop'

$modsDir = Join-Path $KronosDir 'mods'
if (-not (Test-Path $modsDir)) {
    throw "Kronos mods folder not found: $modsDir (pass -KronosDir)"
}

function Copy-Mod([string]$Source, [string]$Id) {
    $dst = Join-Path $modsDir $Id
    New-Item -ItemType Directory -Force (Join-Path $dst 'scripts') | Out-Null
    Copy-Item (Join-Path $Source 'mod.json') $dst -Force
    Copy-Item (Join-Path $Source 'scripts\*.gsc') (Join-Path $dst 'scripts') -Force
    $compiled = Join-Path $dst 'scripts\compiled'
    if (Test-Path $compiled) {
        Get-ChildItem $compiled -Filter *.gscc | Remove-Item -Force
    }
    Write-Host "Deployed $Id -> $dst"
}

Copy-Mod (Join-Path $PSScriptRoot 'mod\cursed_starting_loadout') 'cursed_starting_loadout'
if ($Diag) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\starting_loadout_diag') 'starting_loadout_diag'
}
Write-Host "Done. Enable the mod in the Kronos launcher if it is not already on."
