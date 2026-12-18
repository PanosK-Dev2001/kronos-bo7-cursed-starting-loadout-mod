# Tasks

## 1. Prove a switch reaches the match (no armor or HUD change)

- [x] 1.1 Build the CVP OPTIONS button and its page with both options in `cursed_vanilla_plus_menu_cvp_options_post.lua`, and an offline Lua test. Verify in-game that the button and page work with the mouse and with a controller, and that the lobby and the game's own settings work as before
- [x] 1.2 One debug log line in `init()` with both options as the match sees them. Verify in `debug_zm_rb.json` with the options on and off
- [x] 1.3 Remember the options as our entries `cvpnoarmor` and `cvphud` in the settings of Kronos's BO6 builds (`kronos_bo6_zmb`). Verify with the offline test that other entries stay untouched, and in-game that an option is still On after closing and starting the game
- [x] 1.4 Write the results in `docs/NOTES.md` (menu to match, remembering, lobby widgets) and correct `design.md` where the log shows something else; verify that both name the log lines

## 2. Finish the button and page

- [ ] 2.1 Set the place, size and texts on the user's screenshots; verify that the user confirms them, and that Multiplayer does not show the button
- [x] 2.2 Add the file and its settings to README and `docs/CODE_GUIDE.md`; verify that every setting at the top of the file is in both

## 3. The armor in standard and Survival

- [x] 3.1 Test what dividing by vest level 0 does, with a small check in `tools/test_tools` that logs `int( 0 / 0 )`; if it stops the script, design the fix with the user before going on. Verify in the test tool's log
- [x] 3.2 Start the armor part in `zm_rb` and `zm_rb_survival` when the armor switch is ON. Verify that the scripts compile with `acts.exe gscc`, and in-game in a standard match: no vest, no plates on the HUD, level I, II and III for 2500, 5000 and 10000 with blue, purple and orange chalk
- [ ] 3.3 Mark a vest from any source as earned after round 1 starts. Verify in the debug log, and that a bought vest is kept after going down and after a respawn
- [ ] 3.4 Saved matches: level I is for sale to a player saved without a vest, whatever the switch says. Verify in-game by saving without a vest with the switch ON and loading with it OFF, and with a level II vest
- [x] 3.5 Update README (start without armor, settings), code guide, notes, devlog and the scope lines of `CLAUDE.md`; verify that they name the modes and the switch

## 4. The HUD by mode

- [x] 4.1 Let `init()` decide by mode and HUD switch and tell the screen files with the dvar `cvp_our_hud`. Verify that the script compiles
- [x] 4.2 Ask that dvar in `allows_our_hud()`, before the theme. Verify with the offline Lua test
- [x] 4.3 Verify in-game: a standard match with the switch OFF (the game's compass, self-revive icon and weapon corner and score feed; empty GobbleGum slots shown; the START :: EQUIPPED frame right) and one with it ON (all three HUD changes)
- [ ] 4.4 Play a Cursed match and then a standard one with the switch OFF, without closing the game. Verify that the first has the mod's HUD and the second the game's own
- [x] 4.5 Update README (HUD: the modes, the switch, and that it is no longer on everywhere), code guide, notes, devlog and the scope lines of `CLAUDE.md`; search for "every Zombies mode" and verify that each place is still right
- [x] 4.6 Score feed: with the switch OFF bring back the game's own in standard and Survival (script and `cursed_vanilla_plus_score_feed_post.lua`). Verify with the offline Lua test and the compile check
- [x] 4.7 Verify the score feed in-game: switch OFF, a critical melee kill shows its text in the middle and nothing beside the player card; switch ON, the other way round; Cursed as before
- [x] 4.8 With the switch OFF also leave the empty GobbleGum slots and D-pad left to the game, but not the START :: EQUIPPED frame or the numeral boxes. Verify with the offline Lua test
- [x] 4.9 Put the Pack-a-Punch tier opposite the ammo mod icon while the corner has the game's look. Verify with the offline Lua test
- [x] 4.10 The user confirms the tier's place on a screenshot

## 5. Whole check

- [x] 5.1 One Survival match with both switches ON, and one standard match with armor ON and HUD OFF; verify the points of 3.2 and 4.3 with the user and in the debug logs
- [ ] 5.2 Nothing changes where it should not: a standard match with both OFF, a Directed match with both ON, and a Cursed and a Mister Peeks Mayhem match with both OFF. Verify the starting vest, wall price and HUD of each
- [ ] 5.3 One quest case: the Scarab boss attack, or a quest step the user can reach, with a player without a vest. Verify that the fight goes on
- [ ] 5.4 Co-op, if a second player is available: host ON, the other OFF (the host's switches count). If not, write it in the "Still untested" list of `docs/NOTES.md`

## Workflow follow-up

- Archive the change once the user has confirmed it in-game and it is merged.
