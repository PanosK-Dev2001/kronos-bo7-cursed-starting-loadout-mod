# Proposal

## Why

Until a map's Wonder Weapon quest is done, the Mystery Box does not offer that map's own Wonder Weapon. It only gives the general ones, such as the Ray Gun. The user wants to be able to get it from the box right away.

## What Changes

- In every Zombies mode (the user's decision, 2026-12-16), the Mystery Box can give the map's own Wonder Weapon from the start of the match, on every map that has one.
- In Survival (standard and Cursed) the other way round: the box keeps the map's own Wonder Weapon out and gives only the Ray Gun and the Ray Gun Mark II (the user's decision, 2026-12-16), except with Mister Peeks Mayhem on.
- The chance for a Wonder Weapon stays the same. Only which ones can come out changes.
- The Wonder Weapon quest can still be played and finished.

## Capabilities

### New Capabilities
- `mystery-box-wonder-weapons`: which Wonder Weapons the Mystery Box can give, and from when.

### Modified Capabilities

None.

## Impact

- One new script file in `mod/cursed_vanilla_plus/scripts/`, started from `cursed_vanilla_plus.gsc`.
- Touches the box's state that the Wonder Weapon quests of the maps also set.
- README, code guide, notes and devlog.

Also (the user's decision, 2026-12-16): in the Cursed modes the box gives the same weapons as in the standard mode, so the Ballistic Knife, which only the Cursed box's list adds, is out.
