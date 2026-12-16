# Proposal

## Why

In the Cursed modes every melee kill gives 130 Essence, critical or not. In the standard modes a critical melee kill gives 150, so in Cursed a well-aimed melee hit is worth nothing extra.

## What Changes

- A critical melee kill on a normal zombie gives 150 Essence instead of 130, in all Cursed modes.
- A melee kill that is not critical stays at 130.
- The Melee Macchiato augment that gives extra Essence for melee kills keeps its full bonus, on top of the 130 or 150.
- Special, elite and boss kills keep their own amounts.
- Zombies that give 10 Essence per kill keep giving exactly 10, also for a critical melee kill.

What the user asked for, in their words:

> Cursed sets every melee kill to 130, even critical ones. The Melee Macchiato bonus is added separately, so it stays.

> just ensure that zombies that give 10 points per kill will always do even after the fix

## Capabilities

### New Capabilities
- `melee-kill-essence`: how much Essence melee kills give in the Cursed modes.

### Modified Capabilities

None.

## Impact

- One new script file in `mod/cursed_vanilla_plus/scripts/`, started from `cursed_vanilla_plus.gsc`.
- Uses the game's shared points function, which the map Ashes of the Damned also uses for one quest. That use must keep working.
- README, code guide, notes and devlog.
