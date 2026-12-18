# Design

## Context

Read on 2026-12-17 in Kronos's own menu code (`cod25/kronos/Assets/Lua/ui/LUIFPSCounter.lua`), its log (`cod25/poi_reg.log`), the Vega Menu mod and the public copy of the game's menu Lua. Nothing of the tabs is seen in a match yet.

- **Where BO6 comes from.** Kronos's `settings.json` has `game.carryForward` and `game.bo6Operators` (both on for the user). Kronos adds the BO6 items to the game's own lists: the log says "65 BO7 + 72 BO6 operators", and "72 of 72 BO6 operators get a number after the 65 BO7 ones". BO6 weapons are added to the weapon lists under their own names.
- **How to tell the games apart.**
  - Weapons: BO6 weapon names start with `t10_`, BO7 ones with `sat_` (also in `docs/NOTES.md`).
  - Operators: two candidates, to be proven in the log: the "list of games" field of the operator details (`0xd55de59fd0461c20`, see `docs/NOTES.md`), and Kronos's numbering (BO6 operators after the 65 BO7 ones). The operator reference name may also differ per game.
- **The operator list.** One game function, `OPERATOR[0xf984b15da88608ac]`, builds the operator screen's list. `cursed_vanilla_plus_menu_operators_post.lua` already changes its answer through `cursed_vanilla_plus_menu_fix_runner_post.lua` (hidden operators, the user's order, then the others by name, BlackCell last). With BO6 on, the 72 BO6 operators fall into "the others".
- **The weapon list.** Not yet known which function fills a weapon category list in the Zombies loadout; Kronos wraps several weapon functions for BO6 (`WEAPON`, `GUNSMITH`, `LOOT` functions around line 3100 of its file).
- **The tabs in the user's screenshots** (BO7, BO6, MWIII, MWII, VG with a lock) look like the game's own Warzone tab strip, on Multiplayer/Warzone screens. The Vega Menu mod has no such code. It is not known whether that tab strip exists in the Zombies menus.
- **The right stick** in menus: input events reach widgets with a `button` and `qualifier`; `docs/NOTES.md` warns that changing the gamepad events once made the gamepad stop working in the menus ("Never flip them").

## Findings of task 1 (first run, 2026-12-17)

One Zombies lobby run with Carry Forward and BO6 Operators on, `tools/ui_inspector` in its menu settings and the operator list log on (`poi_reg.log`).

- **No game tab row in the Zombies weapon picker** (menu `#x044300646996dd154`). Every text on the screen, hidden ones too, was logged: the class tabs (PISTOLS, SHOTGUNS... switched with the bumpers), the list's section headings (SEASONAL, PROGRESSION) and the details panel. No BO7, BO6, MWIII, MWII or VG text. The MWIII/BO6 texts in the log are the camo category tiles. So route A is out for weapons: the tabs must be our own (route B).
- **The weapon grid mixes both games.** The picker's rows (`_DataSources[0x08a9...][0x41cb...][0xf5e2...][0x8c58...][0x5ecb...]`, count in `b1e5`, weapon name in `535b` of row `i`) hold `sat_` and `t10_` weapons side by side, plus empty rows for the section headings. Pistols: 9MM PM, 1911, Grekhova, GS45, Stryder .22, Gravemark .357 under SEASONAL, then Jäger 45, Velox 5.7, Coda 9 under PROGRESSION. The row past the count keeps an old weapon: read rows up to the count only.
- **Where the rows come from.** The picker reads weapon list bundle `#x4436f5e0ed611ed5` (188 entries: 103 BO7, 74 BO6, Kronos's additions marked with field `1a8f`) through `Engine[0xf06093d047200548]`, called from game file `#x4344031de12c5d48c` line 1109 (function `#x04bc11b23f71e3d36`), from line 16278 (function `#x0651a6c4adce94d00`), from a data `SetValue`. The table that holds `#x0651a6c4adce94d00` is still to be found; it is the function to filter (task 3.1).
- **The right stick is taken on the weapon picker:** left/right switches the details panel between STATS and MASTERY (prompt `[{button_stick_horizontal_r}]` next to them, seen by the user). The user's decision (2026-12-17): the right stick switches BO7 / BO6 instead, and STATS / MASTERY switch by themselves every 10 seconds, unless the game already does that.
- **Operators:** 132 in the game's list (124 shown, 8 hidden). Exactly 72 are not in `OPERATOR_ORDER` or `HIDDEN_OPERATORS`, matching Kronos's "72 BO6 operators". The "list of games" field (`0xd55de59fd0461c20`) does **not** tell them apart: many BO7 operators (REVENANT, VALKYRIE...) have none, and a few BO6 ones (CARVER, GREY) list two games. The BO6 ones are mixed into the game's own order, not added at the end. Lead: the first operator (DEMPSEY, BO7) has a `lootIndex` field and the last (BO6) has none; logged per operator in the next run.
- The operator screen did not show up as a menu of its own in the log (it may be a tab of the lobby menu), so what the right stick does there is still open.

## Findings of task 1 (second run, 2026-12-17)

- **`lootIndex` tells the games apart, proven:** all 52 BO7 operators on the screen have the field `lootIndex` (a number), all 72 BO6 ones have none (`nil`), no exception. That is the rule for the operator tabs: `lootIndex ~= nil` is BO7. (`status` is 1 for all, so it does not help.)
- **The operator screen is the OPERATORS tab of the lobby menu** `#x089e9918304f5ed42` (tabs WEAPONS, OPERATORS, CAREER, the same tab widget `#x0ff1a4d82e7b7be6b` as the weapon classes), not a menu of its own; the inspector takes its snapshots when a menu comes on top, so it has no snapshot of the operator grid yet.
- **The right stick does nothing on the operator screen** (the user, 2026-12-17): free for the tabs.
- **The STATS / MASTERY panel does not switch by itself** (the user, weapon list left alone for 30 s): the 10-second switch is ours to add (task 3.2).

## Findings of the third run and the game's own files (2026-12-17)

- **Order per game confirmed in-game** (the user): the BO7 operators in the user's order, then the BO6 ones from A to Z (task 2.1).
- **The game asks for the operator list once** when the OPERATORS tab opens, with options `{ 0xdae650b6438ac144 = true }`, from the operator grid file `#x418b681130b27a7ac` line 1466 (public dump file `hash_18b681130b27a7ac.lua`). It builds the grid `0x6f9269969df7d039` (138,710 to 1866,1002, 42 tiles) itself: `SetNumRows`, `SetNumChildren`, `SetRefreshChild`, `RefreshContent`. The grid sits in SoloOperatorSelect `0x6f5877a0229c03a2`, inside the lobby menu.
- **The right stick sideways** reaches the menus as event `#x0dbc220b2d867b42c` with `rightStickYaw` (and `rightStickPitch`, `rightStickMagnitude`).
- **The game has its own game tabs on both screens, switched off in Zombies.** The game's files (public dump) build a tab row `0x80d06d74ad5d2a5c` with BO7, BO6 and MW3 tabs (projects `0xf5f0fd190cf0cf85`, `0x2bbeb0192beef290`, `0x454072193a3e68f8`, plus a fourth, `0x822d97195cd5ebf7`) on the operator screen (`TabManager` with `useRightStick = true`) and on the weapon list WeaponBaseSelect `#x044300646996dd154` (`useDpad = true`; each tab shown only when the list has items of that game). Both are built only when `LOADOUT[0xfb636265a05082e6]()` says yes; the operator screen fills and filters its tabs only when `CONDITIONS[0x65b2cac5b9de3065]()` also says yes (then it loads the list through `OPERATOR[0x80d1c1a216f31770]`, not the function our order fix changes). Neither Kronos nor Vega touches these switches. So the first run missed route A only because the row is never built in Zombies: route A is open again, and the next run tests it (`FORCE_GAME_TABS` in `tools/ui_inspector`).
- **Fourth run, the tab-row switch forced on (2026-12-17):** the weapon lists showed BO7 weapons only and no tab row; the operator screen did not change (the operator filter switch was never forced: the game's Lua has no `debug.getinfo`, so the test tool could not see which file asked; it now reads `debug.traceback`). How the weapon list does it (game file `#x4344031de12c5d48c`, around line 13874): with the switch on it keeps only the weapons of the selected game (default BO7), collects which games the class has and calls the picker's `AddProjectFilterTabs`. The picker gives the row the BO7 / BO6 / MW3 tabs (each shown only when the class has that game) only when `...[0x8c58f68f1b37dd22][0xab55c08417b4a338]` (a per-controller flag, default false, turned off by a loadout screen) is true, else one other tab; the row is visible only when that flag is true and the picker mode `...[0xad24d66cac2db1e8]` is the weapon-list one. The same flag elsewhere only drops items of project `0x822d97195cd5ebf7` from one other list. The next run turns the flag on too.
- **Fifth run, the game's tabs fully forced (2026-12-17): route A tested and rejected.** With the several-games flag on, the weapon picker became the game's **Legacy Weapons** screen (title "LEGACY WEAPONS"): one BO6 tab, no BO7 tab (BO7 is the game's own list, project `0x822d97195cd5ebf7`, shown only with the flag off), a Warzone "Legacy Weapons" popup on classes without legacy weapons, and the player could not leave the menu. On the operator screen, the forced filter switch made the game's menu code fail: Kronos restarted the menu Lua (a second "ready" line) and the player landed back on the lobby tab. So the game's tabs are two modes (BO7 list, legacy list), not one BO7 | BO6 row, and they break in Zombies. `FORCE_GAME_TABS` stays off in the test tool.

## Route chosen (task 1.5)

**Route B, our own two tabs, on both screens** (confirmed by the fifth run, 2026-12-17). The game does have tab rows on both screens, but they switch between the BO7 list and a separate "Legacy Weapons" mode, and forcing them on in Zombies breaks the screens (see the fifth run). We use what the runs taught us: the operator grid is rebuilt from the screen's own `_operators` list and grid methods (`SetNumRows`, `SetNumChildren`, `RefreshContent`), and the right stick's sideways value is `rightStickYaw`.

## Goals / Non-Goals

**Goals:**
- BO7 and BO6 kept apart on every weapon category list and on the operator screen, in every Zombies mode.
- Built on top of Kronos's BO6 code, never replacing it, so a Kronos update keeps working.
- No change at all when there are no BO6 items.

**Non-Goals:**
- MWIII, MWII or Vanguard tabs.
- Remembering the last tab, or opening the tab of the equipped item.
- Changing which BO6 items Kronos adds, or Multiplayer menus.
- A user order for BO6 operators (later, by the user).

## Decisions

- **First prove, then build (task 1).** One run of `tools/ui_inspector` in Zombies, with "built widgets" on, while the player opens a weapon category and the operator screen. It tells whether the game builds a tab strip there (hidden) and its name. Plus a log of one weapon list and the operator list with name, reference, game field and Kronos number per item.
- **Route A, if the game's own tab strip is there:** show it, hide every tab but BO7 and BO6, and let the game do the filtering and the right stick. Least code, and it looks like the game.
- **Route B, if it is not:** our own two tabs.
  - Filtering: the list function is wrapped through the fix runner, like the operators; its answer is cut to the open tab's game. The open tab is a value of our own, set to BO7 each time the list is built new.
  - Header: two small text tabs ("BO7", "BO6") above the list, added with `addElementBefore`/`addElement` like our other menu parts; the open one is highlighted.
  - Right stick: watch the right stick's events on the list's menu, act only on left/right, pass every other event on untouched, and rebuild the list (the game's own refresh of that list, found in task 1).
- **Chosen between A and B after task 1**, written down here with what the log showed.
- **Route B on both screens** (task 1 and the fourth and fifth runs: the game's own tab rows are a separate legacy mode and break in Zombies).
- **The right stick on the weapon list:** our tabs take its left/right, and its STATS / MASTERY switch is not passed on while the tabs are shown. A timer of our own (an empty widget, like the other menu fixes) then switches the panel every 10 seconds while the weapon list is open, in the same way the right stick did (found in task 3.2). It is checked first that the game does not switch the panel by itself already. Without tabs the right stick and the panel are left alone.
- **Operator order stays in one place.** The operator fix first takes out the hidden operators and orders the BO7 ones as today, then the BO6 ones by name; the tab only cuts the ordered list. So `OPERATOR_ORDER` and `docs/OPERATOR_ORDER.md` stay as they are.
- **No BO6 item, no tab:** decided per list, from the list itself, not from Kronos's settings file, so it is right also if Kronos adds BO6 items differently.
- **Files:** one file per screen (`cursed_vanilla_plus_menu_weapon_tabs_post.lua`, `cursed_vanilla_plus_menu_operator_tabs_post.lua`), sharing the tab header code if route B needs it, following the project's "one menu fix, one file" layout.

## Risks / Trade-offs

- [The right stick also turns the 3D operator or weapon preview] → Check in task 1 what the right stick does on both screens today; if it turns the preview, ask the user before taking it over, or use the bumpers instead. Weapon list: it switches STATS / MASTERY; the user chose to take it over (see Decisions).
- [The panel switches while the player reads it] → 10 seconds, the user's choice; one setting at the top of the file to change it.
- [Changing gamepad events broke the menus once] → Pass every event on that is not right stick left/right, and test with the gamepad and with mouse and keyboard.
- [Kronos re-wraps functions when it sees another wrapper] → Same as the other fixes: the runner wraps once and never again (see "fix_runner" in `docs/CODE_GUIDE.md`).
- [Grids reuse their widgets while scrolling] → Like the camo tiles: anything we change on a tile must be changed back for the next one.
- [A list that is only built once per menu] → Switching tabs needs the game to build the list again; if it cannot be made to, filter by hiding tiles instead, decided after task 1.
- [An operator in both games] → Goes by the rule proven in task 1; logged once when it happens.

## Migration Plan

None: no saved data changes. Without the new files the menus are as before.

## Open Questions

- Does the game's own tab strip exist in the Zombies menus (route A or B)? Answered by task 1.
- Which field tells a BO6 operator from a BO7 one? Answered by task 1.
- What does the right stick do on these screens today? Answered by task 1.
