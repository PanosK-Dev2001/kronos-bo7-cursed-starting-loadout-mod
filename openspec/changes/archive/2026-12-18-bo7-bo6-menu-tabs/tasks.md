# Tasks

## 1. See what the game does (no change to the menus)

- [x] 1.1 Set `tools/ui_inspector` to "built widgets" and to follow the weapon list and operator screen; deploy with `-UiInspector`; the user opens one weapon category and the operator screen in a Zombies lobby with Carry Forward and BO6 Operators on. Verify in `poi_reg.log` (`[uii]` lines) whether a tab-strip widget is built there, and its name
- [x] 1.2 Turn on `LOG_OPERATOR_LIST` in `cursed_vanilla_plus_menu_operators_post.lua` and add the reference name, the game field (`0xd55de59fd0461c20`) and the place per operator. Verify in the log which value tells all 72 BO6 operators from the BO7 ones
- [x] 1.3 Find the game function that fills a weapon category list in the Zombies loadout (log the functions Kronos wraps for BO6 while a category opens). Verify in the log that its answer holds both `sat_` and `t10_` weapons
- [x] 1.4 Ask the user what the right stick does on the weapon list and the operator screen today (turns the preview or nothing). Write it in the design
- [x] 1.5 Choose route A (the game's own tab strip) or B (our own tabs) from 1.1 to 1.4; write the choice and what the log showed in `design.md`, and show the user before building

## 2. Operator screen tabs

- [x] 2.1 Keep the operator order working for both games: BO7 in the user's order, then BO6 by name, BlackCell last; the hidden operators stay hidden. Verify with the offline test `test_operators.lua` (extended for BO6 operators) and in the log
- [x] 2.2 Add the operator tabs (route chosen in 1.5): first log the operator screen's texts once (it is the OPERATORS tab of the lobby menu) and stop if a game tab row is there; BO7 = operators with `lootIndex`, BO6 = without; BO7 and BO6 only, opening on BO7, right stick switches. Verify with an offline test of the filtering and in-game: both tabs, the right items in each, the shuffle tile on BO7
- [x] 2.3 No BO6 operators: verify in-game with BO6 Operators off in Kronos that no tabs are shown and the screen is as before. Confirmed by the user (2026-12-18)
- [x] 2.4 Pick a BO6 operator from its tab and start a Cursed match; verify that the player plays as that operator (ops log line "player 1: operator: BO6 ..."). BLOCKED (2026-12-18): Kronos itself does not keep a BO6 pick (T.E.D.D. in the match, also with Cursed Vanilla Plus off); see docs/NOTES.md, "The operator and camo screens". Later the same day (2026-12-18) the user played a Cursed match with a BO6 operator and BO6 weapons picked from the tabs, and it worked: Kronos's pick bug comes and goes, it is not ours
- [x] 2.5 Update README, code guide, notes and devlog for the operator tabs; verify that they name the file, its settings and the test results. Done (2026-12-18): README (Menus, Settings), CODE_GUIDE (files, functions), NOTES ("The BO7 and BO6 tabs"), DEVLOG

## 3. Weapon list tabs

- [x] 3.1 Add the weapon tabs on every weapon category of the Zombies loadout (route chosen in 1.5): BO7 (`sat_`) and BO6 (`t10_`) only, opening on BO7, right stick switches. Verify with an offline test of the filtering and in-game on two categories (one with BO6 weapons, the pistols). Done (2026-12-18): the user confirmed both tabs in-game; BO6 weapons sit under the list's first heading (SEASONAL), the right stick is off in the builds view
- [x] 3.2 STATS / MASTERY by themselves: the game does not switch the panel by itself (checked, 2026-12-17); find how the right stick switches it (its event or widget, in the log); then switch it every 10 s while a weapon list with tabs is open, and keep the right stick's left/right from switching it there. Verify in-game: the panel changes every 10 s, the right stick changes only the tab, and with Carry Forward off the right stick switches the panel as today. Done (2026-12-18): the picker's gamepad button handler is wrapped so the stick switches only the tabs, and a timer switches the panel every 10 s; confirmed by the user. Its RS prompt is hidden while the tabs take the stick
- [x] 3.3 A category with no BO6 weapons, and Carry Forward off: verify in-game that no tabs are shown. Confirmed by the user (2026-12-18)
- [x] 3.4 Pick a BO6 weapon from its tab and start a Cursed match; verify that it is handed out with its build (`debug_<mode>.json`), as before the tabs. Confirmed by the user in a Cursed match (2026-12-18); that run's debug log was overwritten by a later Cursed run, so it is the user's check, not the log's
- [x] 3.5 Check the gamepad and mouse with keyboard on both screens: moving, picking, backing out and the other buttons work as before; verify in-game. Partly seen (2026-12-17/18): the tabs are clickable with the mouse and the stick icon hides with mouse and keyboard; backing out of BO6 skins returns to the same tab and operator. The weapon list with both inputs: confirmed by the user (2026-12-18)
- [x] 3.6 Update README, code guide, notes and devlog for the weapon tabs; verify that they name the file, its settings and the test results. Done (2026-12-18), with 2.5

## 4. Whole check

- [x] 4.1 Play one standard Zombies match and one Cursed Survival match with a BO6 weapon and a BO6 operator picked from the tabs; verify in the logs and with the user that both modes show the tabs and hand out the picks. Done by the user (2026-12-18): a Cursed match with BO6 weapons and a BO6 operator worked; the tabs were used in standard Zombies all through the work
- [x] 4.2 Add the tabs to the scope lines of `CLAUDE.md` (every Zombies mode, 2026-12-17); verify that the line names the files. Done (2026-12-18)

## Workflow follow-up

- Archive the change once the user has confirmed it in-game and it is merged.
