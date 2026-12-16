# Proposal

## Why

In Black Ops 7 a GobbleGum that gives a power-up, such as Kill Joy (Insta-Kill), starts the power-up at once. In Black Ops 6 it dropped the power-up in front of you, so you could choose when to pick it up.

Two things on the screen also look wrong, in every Zombies mode:
- The GobbleGum slots on the match HUD stay on the screen as empty circles after you use the GobbleGum in them.
- In the GobbleGum overview the "START :: EQUIPPED" frame covers about two and a half GobbleGums instead of the first three.

## What Changes

- In the Cursed modes, these six GobbleGums drop their power-up in front of the player instead of starting it:
  - Kill Joy: Insta-Kill
  - Who's Keeping Score: Double Points
  - Cache Back: Max Ammo
  - On the House: free perk
  - Power Keg: Full Power
  - Immolation Liquidation: Fire Sale
- Where there is no safe place in front of the player, the power-up starts at once, as now.
- Reign Drops already drops its power-ups and stays as it is.
- Empty GobbleGum slots on the match HUD are hidden. The other slots stay where they are.
- The "START :: EQUIPPED" frame lines up with the first three GobbleGums.
- The two screen fixes work in every Zombies mode and with every HUD theme (the user's decision, 2026-12-15).

## Capabilities

### New Capabilities
- `power-up-gobblegums`: what happens when a player uses a GobbleGum that gives a power-up.
- `gobblegum-hud`: how the GobbleGum slots and the GobbleGum overview look.

### Modified Capabilities

None.

## Impact

- One new script file in `mod/cursed_vanilla_plus/scripts/`, started from `cursed_vanilla_plus.gsc`.
- Changes what the six GobbleGums run when they are used. Other GobbleGums are not touched.
- One Lua file per screen fix in `mod/cursed_vanilla_plus/lua/`.
- README, code guide, notes, devlog and `CLAUDE.md` (which so far allows only menu fixes in every mode).
