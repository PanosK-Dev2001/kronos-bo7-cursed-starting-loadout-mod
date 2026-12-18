# Proposal

## Why

The start without an armor vest makes the Cursed modes harder and gives the first vest a meaning, but it only exists there. The user wants to play normal matches that way too, when they choose to, with a switch in the Zombies lobby (the user's idea, 2026-12-18).

## What Changes

- A switch in the Zombies lobby, in the empty space above SELECT MATCH, that shows whether it is ON or OFF. It works with the mouse and with a gamepad.
- With the switch ON, **standard** and **Survival** matches start without an armor vest, and the armor wall buy sells level I, II and III, as in the Cursed modes today: the same prices (2500, 5000, 10000), titles, chalk colours and hidden armor plates on the HUD.
- The switch is OFF until the player turns it on, and it is remembered. With it OFF, normal matches are exactly as today.
- The Cursed modes always start without a vest, as today; the switch does not matter there.
- In co-op the host's switch counts for everyone.
- Only the armor changes: no starting pistol, ammo prices, melee Essence or Pack-a-Punch fix from the Cursed modes.
- Not in Directed, Rogue Run or any other mode.

## Capabilities

### New Capabilities
- `start-without-armor`: the lobby switch, the matches it applies to, and what the start without a vest is in those matches.

### Modified Capabilities

None. The Cursed start without armor (v0.3) was built before this project used OpenSpec and has no spec; it stays as it is.

## Impact

- New menu file `mod/cursed_vanilla_plus/lua/cursed_vanilla_plus_menu_armor_switch_post.lua`: the switch.
- `scripts/cursed_vanilla_plus.gsc`: reads the switch and starts the armor part in standard and Survival too. Today `init()` stops before it outside the Cursed modes.
- `scripts/cursed_vanilla_plus_armor.gsc`: saved matches (see the design).
- README, code guide, notes and devlog; the scope lines of `CLAUDE.md`, since this is a gameplay change outside the Cursed modes.
