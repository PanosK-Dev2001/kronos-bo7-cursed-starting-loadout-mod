# Proposal

## Why

In Black Ops 6 Zombies you could use Smoke Grenades: zombies lost you while you stood in the smoke. In Black Ops 7 the grenade exists only outside Zombies, although most of the Zombies part is still in the game's scripts.

## What Changes

- In the Cursed modes a player can carry and throw the Smoke Grenade as a tactical.
- Zombies ignore a player inside the smoke, unless they are already very close. The game has the rules for this.
- The HUD shows the grenade's own icon and count, from the game.
- Players can get it at the workbench, like other tacticals.
- The "Smoked Out" medal works: five kills from inside smoke.

## Capabilities

### New Capabilities
- `zombies-smoke-grenade`: how players get the Smoke Grenade in the Cursed modes, and what its smoke does to zombies.

### Modified Capabilities

None.

## Impact

- One new script file in `mod/cursed_vanilla_plus/scripts/`, started from `cursed_vanilla_plus.gsc`.
- Probably one new Lua file for the workbench menu.
- The largest of the planned features, and the only one that may turn out impossible: it needs assets that the game may not load in Zombies. The first task answers that, before anything else is built.
- README, code guide, notes and devlog.
