# Proposal

## Why

The start without an armor vest makes the Cursed modes harder and gives the first vest a meaning, but it only exists there. The user wants to play normal matches that way too, when they choose to (the user's idea, 2026-12-18). The mod's HUD is the opposite case: it shows in every Zombies mode, whether the player wants it there or not. Both become a choice in one place in the Zombies lobby (the user's decision, 2026-12-18).

## What Changes

- A small **CVP SETTINGS** box in the Zombies lobby, in the empty space above SELECT MATCH, with two switches that show ON or OFF. It works with the mouse and with a gamepad.
  - **Armor in standard:** standard and Survival matches start without an armor vest, and the armor wall buy sells level I, II and III, as in the Cursed modes today: the same prices (2500, 5000, 10000), titles, chalk colours and hidden armor plates.
  - **HUD in standard:** standard and Survival matches show the mod's HUD: the area name instead of the compass, the self-revive icon on the portrait, and the ammo count in the weapon circle.
- Both switches are OFF until the player turns them on, and they are remembered.
- **BREAKING:** the mod's HUD no longer shows in every Zombies mode. It shows in Cursed, Cursed Survival and Mister Peeks Mayhem always, in standard and Survival only with its switch ON, and in Directed and Rogue Run not at all.
- The HUD bug fixes stay in every Zombies mode, whatever the switch says: no empty GobbleGum slots, the START :: EQUIPPED frame, equally bright Roman numeral boxes.
- The mod's HUD still needs the Aetherium theme.
- The Cursed modes are exactly as today; the switches do not matter there.
- In co-op the host's armor switch counts for everyone. The HUD switch counts for the player's own screen.
- Nothing else from the Cursed modes comes along: no starting pistol, ammo prices, melee Essence or Pack-a-Punch fix.

## Capabilities

### New Capabilities
- `lobby-settings`: the CVP SETTINGS box in the Zombies lobby: place, mouse and gamepad, and how the switches are remembered.
- `start-without-armor`: the matches the armor switch applies to, and what the start without a vest is in those matches.
- `hud-by-mode`: in which modes the mod's HUD shows, and what its switch does.

### Modified Capabilities

None. `gobblegum-hud` and `weapon-slot-numerals` stay as they are, in every Zombies mode. The Cursed start without armor (v0.3) and the three HUD changes were built without a spec of their own.

## Impact

- New menu file `mod/cursed_vanilla_plus/lua/cursed_vanilla_plus_menu_lobby_settings_post.lua`: the box and its two switches.
- `scripts/cursed_vanilla_plus.gsc`: reads the armor switch and starts the armor part in standard and Survival too. Today `init()` stops before it outside the Cursed modes. It also tells the screen files which kind of match it is.
- `scripts/cursed_vanilla_plus_armor.gsc`: saved matches (see the design).
- `lua/cursed_vanilla_plus_hud_theme_post.lua`: the one question all three HUD changes already ask, "may we change the HUD now?", gets the mode and the switch.
- README, code guide, notes and devlog; the scope lines of `CLAUDE.md`, for both the armor and the HUD.
