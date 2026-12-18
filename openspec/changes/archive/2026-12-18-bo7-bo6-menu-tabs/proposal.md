# Proposal

## Why

With Kronos's Carry Forward and BO6 Operators settings on, the Zombies menus show BO6 weapons and operators mixed into the BO7 ones: each weapon category is one long list, and the operator screen has 72 BO6 operators after the BO7 ones. The user wants them kept apart, as Warzone does it: a BO7 tab and a BO6 tab on top of the list, switched with the right stick (seen in a video of the Vega Menu mod, 2026-12-17).

## What Changes

- Each weapon category list in the Zombies loadout gets two tabs, BO7 and BO6. The BO7 tab shows only the BO7 weapons, the BO6 tab only the BO6 ones.
- The operator select screen gets the same two tabs.
- The right stick, pushed left or right, switches between the two tabs. On the weapon list it did switch the details panel between STATS and MASTERY; with the tabs shown, that panel switches by itself every 10 seconds instead, unless the game already does so (the user's decision, 2026-12-17).
- Only BO7 and BO6: no MWIII, MWII or Vanguard tab, even where the game's own tab strip has them (the user's decision, 2026-12-17).
- A list always opens on the BO7 tab, also when the equipped weapon or operator is a BO6 one (the user's decision, 2026-12-17).
- With Carry Forward off there are no BO6 items: then no tabs are shown and the lists are as today (the user's decision, 2026-12-17).
- BO6 operators are sorted by name for now; the user may give them an order of their own later, like the BO7 one (`docs/OPERATOR_ORDER.md`).
- The BO7 operator tab keeps the user's operator order, the hidden operators and the shuffle tile.
- Every Zombies mode, like the other menu fixes (the user's decision, 2026-12-17). Multiplayer is not touched.
- Not part of this change: booting straight into the BO7 menu instead of Call of Duty HQ (a separate small feature, `lua/cursed_vanilla_plus_boot_into_bo7_post.lua`).

## Capabilities

### New Capabilities
- `menu-game-tabs`: the BO7 / BO6 tabs on the Zombies weapon lists and the operator select screen: what each tab shows, how to switch, which tab opens, and when there are no tabs.

### Modified Capabilities

None. The operator order is not in a spec yet; this change keeps it as it is inside the BO7 tab.

## Impact

- New Lua menu fix files in `mod/cursed_vanilla_plus/lua/` (one per screen, or one shared file, decided in the design), registered through `cursed_vanilla_plus_menu_fix_runner_post.lua` where a list function is changed.
- `cursed_vanilla_plus_menu_operators_post.lua` (operator order and hidden operators) must work on each tab's list.
- Works on top of Kronos's own BO6 code (`Assets/Lua/ui/LUIFPSCounter.lua`), which adds the BO6 weapons and operators to the game's lists: we filter its result, we never replace it.
- A first diagnostic run with `tools/ui_inspector` in Zombies.
- README, code guide, notes and devlog; `CLAUDE.md` scope line for menu fixes.
