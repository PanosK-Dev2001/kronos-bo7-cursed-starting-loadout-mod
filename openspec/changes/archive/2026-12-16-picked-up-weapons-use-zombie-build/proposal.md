# Proposal

## Why

A weapon from the ground keeps the attachments it was dropped with. When a weapon is knocked out of the Mystery Box, or left by another player, you get random or foreign attachments, even if you have your own Zombie Build for that weapon.

## What Changes

- In every Zombies mode (the user's decision, 2026-12-15), a weapon picked up from the ground becomes the player's own Zombie Build of that weapon, if the player has one.
- Without a Zombie Build for it, the weapon stays as it is.
- Pack-a-Punch level, rarity, ammo mod and ammo of the weapon on the ground are kept.
- The full build, also when Cursed Reimagined's "Zombie Builds = PaP" is on (the user's decision).
- Wonder Weapons, quest weapons, Pack-a-Punched weapons and weapons a map script puts on the ground are left alone.

## Capabilities

### New Capabilities
- `weapon-pickup-builds`: which version of a weapon a player gets when picking it up.

### Modified Capabilities

None.

## Impact

- One new script file in `mod/cursed_vanilla_plus/scripts/`, started from `cursed_vanilla_plus.gsc`. It reuses the function there that builds a weapon from a Zombie Build.
- Cursed Reimagined's option "Zombie Builds = PaP" also decides when builds are used, and must keep working.
- README, code guide, notes and devlog.
