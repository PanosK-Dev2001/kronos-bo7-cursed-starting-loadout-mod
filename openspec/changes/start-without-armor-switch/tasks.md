# Tasks

## 1. Prove the switch reaches the match (no armor change)

- [ ] 1.1 Find the lobby's parts with `tools/ui_inspector`: the widget that holds SELECT MATCH, its place, and which gamepad buttons the PLAY tab uses. Verify with `[uii]` lines in `poi_reg.log`; the user picks the gamepad button from the free ones
- [ ] 1.2 Build the switch in `cursed_vanilla_plus_menu_armor_switch_post.lua` (mouse first), writing the dvar `cvp_start_without_armor`, and one debug log line in `init()` with the value the match sees. Verify in `debug_zm_rb.json` with the switch ON and OFF
- [ ] 1.3 Remember the state as our entry in `kronos_bo6_var`. Verify with an offline Lua test that other entries stay untouched, and in-game that the switch is still ON after closing and starting the game
- [ ] 1.4 Write the results in `docs/NOTES.md` (menu to match, remembering, lobby widgets) and correct `design.md` where the log shows something else; verify that both name the log lines

## 2. Finish the switch

- [ ] 2.1 Add the gamepad button with its icon. Verify in-game that the switch changes and that SELECT MATCH, the tabs, challenges and voice buttons work as before
- [ ] 2.2 Set the place, size and text on the user's screenshots; verify that the user confirms it, with mouse and gamepad, and that Multiplayer does not show it
- [ ] 2.3 Extend the offline Lua test: click, gamepad button, state shown, lobby built again after a match. Verify that it passes
- [ ] 2.4 Add the new file and its settings to README and `docs/CODE_GUIDE.md`; verify that every setting at the top of the file is in both

## 3. The armor in standard and Survival

- [ ] 3.1 Test what dividing by vest level 0 does, with a small check in `tools/test_tools` that logs `int( 0 / 0 )`; if it stops the script, design the fix with the user before going on. Verify in the test tool's log
- [ ] 3.2 Start the armor part in `zm_rb` and `zm_rb_survival` when the switch is ON. Verify that the scripts compile with `acts.exe gscc`, and in-game in a standard match: no vest, no plates on the HUD, level I, II and III for 2500, 5000 and 10000 with blue, purple and orange chalk
- [ ] 3.3 Mark a vest from any source as earned after round 1 starts. Verify in the debug log, and that a bought vest is kept after going down and after a respawn
- [ ] 3.4 Saved matches: level I is for sale to a player saved without a vest, whatever the switch says. Verify in-game by saving without a vest with the switch ON and loading with it OFF, and with a level II vest
- [ ] 3.5 Update README (start without armor, settings), code guide, notes, devlog and the scope lines of `CLAUDE.md`; verify that they name the modes and the switch

## 4. Whole check

- [ ] 4.1 One Survival match with the switch ON; verify the same points as 3.2 with the user and in `debug_zm_rb_survival.json`
- [ ] 4.2 Nothing changes where it should not: a standard match with the switch OFF, a Directed match with it ON, and a Cursed match with it OFF. Verify the starting vest and wall price of each
- [ ] 4.3 One quest case: the Scarab boss attack, or a quest step the user can reach, with a player without a vest. Verify that the fight goes on
- [ ] 4.4 Co-op, if a second player is available: host ON, the other OFF. If not, write it in the "Still untested" list of `docs/NOTES.md`

## Workflow follow-up

- Archive the change once the user has confirmed it in-game and it is merged.
