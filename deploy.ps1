# Copies the mod from this repo into the Kronos mods folder.
#   .\deploy.ps1                         deploy the mod
#   .\deploy.ps1 -Diag                   also deploy the starting-loadout diagnostic (GSC)
#   .\deploy.ps1 -MenuDiag               also deploy the loadout-menu diagnostic (Lua UI mod)
#   .\deploy.ps1 -ArmorDiag              also deploy the armor wall buy diagnostic (GSC)
#   .\deploy.ps1 -TestEssence            also deploy the test tool that gives a lot of Essence (GSC)
#   .\deploy.ps1 -NumeralDiag            also deploy the HUD numeral diagnostic (Lua UI mod, logs the ammo corner of the HUD)
#   .\deploy.ps1 -TestBox                also deploy the Mystery Box test tool: Wonder Weapons / Ballistic Knife, switches in its script (GSC)
#   .\deploy.ps1 -KronosDir "E:\...\kronos"  other install location
# Copied: mod.json, scripts/*.gsc and lua/*.lua (whichever the mod has).
# Lua files in the game that the repo no longer has are deleted there.
# The old compiled cache is deleted so Kronos rebuilds the scripts on the
# next launch.
param(
    [string]$KronosDir = "D:\Games\Kronos BO7\cod25\kronos",
    [switch]$Diag,
    [switch]$MenuDiag,
    [switch]$ArmorDiag,
    [switch]$TestEssence,
    [switch]$TestBox,
    [switch]$NumeralDiag
)
$ErrorActionPreference = 'Stop'

$modsDir = Join-Path $KronosDir 'mods'
if (-not (Test-Path $modsDir)) {
    throw "Kronos mods folder not found: $modsDir (pass -KronosDir)"
}

function Copy-Mod([string]$Source, [string]$Id) {
    $dst = Join-Path $modsDir $Id
    New-Item -ItemType Directory -Force $dst | Out-Null
    Copy-Item (Join-Path $Source 'mod.json') $dst -Force

    # Game scripts (GSC)
    if (Test-Path (Join-Path $Source 'scripts')) {
        New-Item -ItemType Directory -Force (Join-Path $dst 'scripts') | Out-Null
        Copy-Item (Join-Path $Source 'scripts\*.gsc') (Join-Path $dst 'scripts') -Force
        $compiled = Join-Path $dst 'scripts\compiled'
        if (Test-Path $compiled) {
            Get-ChildItem $compiled -Filter *.gscc | Remove-Item -Force
        }
    }

    # UI scripts (Lua)
    if (Test-Path (Join-Path $Source 'lua')) {
        New-Item -ItemType Directory -Force (Join-Path $dst 'lua') | Out-Null
        # A file that was renamed or removed in the repo would keep running in the game
        Get-ChildItem (Join-Path $dst "lua") -Filter *.lua |
            Where-Object { -not (Test-Path (Join-Path (Join-Path $Source "lua") $_.Name)) } |
            ForEach-Object { Remove-Item $_.FullName -Force; Write-Host "Removed old file $($_.Name)" }
        Copy-Item (Join-Path $Source 'lua\*.lua') (Join-Path $dst 'lua') -Force
    }
    Write-Host "Deployed $Id -> $dst"
}

Copy-Mod (Join-Path $PSScriptRoot 'mod\cursed_vanilla_plus') 'cursed_vanilla_plus'
if ($Diag) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\starting_loadout_diag') 'starting_loadout_diag'
}
if ($MenuDiag) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\loadout_menu_diag') 'loadout_menu_diag'
}
if ($ArmorDiag) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\armor_wallbuy_diag') 'armor_wallbuy_diag'
}
if ($TestEssence) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\test_essence') 'test_essence'
}
if ($NumeralDiag) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\hud_numeral_diag') 'hud_numeral_diag'
}
if ($TestBox) {
    Copy-Mod (Join-Path $PSScriptRoot 'tools\test_box') 'test_box'
}
# The two box test tools before they became one (test_box).
foreach ($oldTool in 'test_box_wonder_weapons', 'test_box_knife') {
    if (Test-Path (Join-Path $modsDir $oldTool)) {
        Write-Warning "Old test tool still installed, now part of test_box. Turn it off or delete it: $(Join-Path $modsDir $oldTool)"
    }
}
# The mod's old name. Both copies on at once would do everything twice.
$oldCopy = Join-Path $modsDir 'cursed_starting_loadout'
if (Test-Path $oldCopy) {
    Write-Warning "The mod is also installed under its old name. Turn it off or delete it: $oldCopy"
}
Write-Host "Done. Enable the mod in the Kronos launcher if it is not already on."
