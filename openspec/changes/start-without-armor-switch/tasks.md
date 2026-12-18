# Tasks

## 1. Prove a switch reaches the match (no armor or HUD change)

- [ ] 1.1 Find the lobby's parts with `tools/ui_inspector`: the widget that holds SELECT MATCH, its place, and which gamepad buttons the PLAY tab uses. Verify with `[uii]` lines in `poi_reg.log`; the user picks the gamepad buttons from the free ones
- [ ] 1.2 Build the box with the armor switch in `cursed_vanilla_plus_menu_lobby_settings_post.lua` (mouse first), writing the dvar `cvp_start_without_armor`, and one debug log line in `init()` with the value the match sees. Verify in `debug_zm_rb.json` with the switch ON and OFF
- [ ] 1.3 Remember the state as our entry `cvpnoarmor` in the settings of Kronos's BO6 builds (`kronos_bo6_zmb`). Verify with an offline Lua test that other entries stay untouched, and in-game that the switch is still ON after closing and starting the game
- [ ] 1.4 Write the results in `docs/NOTES.md` (menu to match, remembering, lobby widgets) and correct `design.md` where the log shows something else; verify that both name the log lines

## 2. Finish the settings box

- [ ] 2.1 Add the HUD switch (dvar `cvp_hud_in_standard`, entry `cvphud`) and the gamepad buttons with their icons. Verify in-game that each switch changes alone and that SELECT MATCH, the tabs, challenges and voice buttons work as before
- [ ] 2.2 Set the place, size and text on the user's screenshots; verify that the user confirms it, with mouse and gamepad, and that Multiplayer does not show it
- [ ] 2.3 Extend the offline Lua test: click, gamepad button, each switch alone, both states shown and remembered, lobby built again after a match. Verify that it passes
- [ ] 2.4 Add the new file and its settings to README and `docs/CODE_GUIDE.md`; verify that every setting at the top of the file is in both

## 3. The armor in standard and Survival

- [ ] 3.1 Test what dividing by vest level 0 does, with a small check in `tools/test_tools` that logs `int( 0 / 0 )`; if it stops the script, design the fix with the user before going on. Verify in the test tool's log
- [ ] 3.2 Start the armor part in `zm_rb` and `zm_rb_survival` when the armor switch is ON. Verify that the scripts compile with `acts.exe gscc`, and in-game in a standard match: no vest, no plates on the HUD, level I, II and III for 2500, 5000 and 10000 with blue, purple and orange chalk
- [ ] 3.3 Mark a vest from any source as earned after round 1 starts. Verify in the debug log, and that a bought vest is kept after going down and after a respawn
- [ ] 3.4 Saved matches: level I is for sale to a player saved without a vest, whatever the switch says. Verify in-game by saving without a vest with the switch ON and loading with it OFF, and with a level II vest
- [ ] 3.5 Update README (start without armor, settings), code guide, notes, devlog and the scope lines of `CLAUDE.md`; verify that they name the modes and the switch

## 4. The HUD by mode

- [ ] 4.1 Find out if the screen files can read the gametype themselves during a match, with one log line; otherwise set `cvp_match_kind` in `init()`. Verify in `poi_reg.log` for a Cursed and a standard match, and note it in `docs/NOTES.md`
- [ ] 4.2 Add the mode and the HUD switch to `allows_our_hud()`. Verify with an offline Lua test for every kind of match, switch state and theme, and that the GobbleGum and numeral fixes are not touched
- [ ] 4.3 Verify in-game: a standard match with the switch OFF (the game's compass, self-revive icon and weapon corner; empty GobbleGum slots still hidden) and one with it ON (all three HUD changes)
- [ ] 4.4 Play a Cursed match and then a standard one with the switch OFF, without closing the game. Verify that the first has the mod's HUD and the second the game's own
- [ ] 4.5 Update README (HUD: the modes, the switch, and that it is no longer on everywhere), code guide, notes, devlog and the scope lines of `CLAUDE.md`; search for "every Zombies mode" and verify that each place is still right

## 5. Whole check

- [ ] 5.1 One Survival match with both switches ON, and one standard match with armor ON and HUD OFF; verify the points of 3.2 and 4.3 with the user and in the debug logs
- [ ] 5.2 Nothing changes where it should not: a standard match with both OFF, a Directed match with both ON, and a Cursed and a Mister Peeks Mayhem match with both OFF. Verify the starting vest, wall price and HUD of each
- [ ] 5.3 One quest case: the Scarab boss attack, or a quest step the user can reach, with a player without a vest. Verify that the fight goes on
- [ ] 5.4 Co-op, if a second player is available: host ON, the other OFF, for both switches. If not, write it in the "Still untested" list of `docs/NOTES.md`

## Workflow follow-up

- Archive the change once the user has confirmed it in-game and it is merged.
