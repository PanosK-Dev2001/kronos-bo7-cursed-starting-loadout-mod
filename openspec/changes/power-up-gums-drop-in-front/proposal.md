# Proposal

## Why

In Black Ops 7 a GobbleGum that gives a power-up, such as Kill Joy (Insta-Kill), starts the power-up at once. In Black Ops 6 it dropped the power-up in front of you, so you could choose when to pick it up.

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

## Capabilities

### New Capabilities
- `power-up-gobblegums`: what happens when a player uses a GobbleGum that gives a power-up.

### Modified Capabilities

None.

## Impact

- One new script file in `mod/cursed_vanilla_plus/scripts/`, started from `cursed_vanilla_plus.gsc`.
- Changes what the six GobbleGums run when they are used. Other GobbleGums are not touched.
- README, code guide, notes and devlog.
