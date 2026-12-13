# Code guide

A walk through the scripts: what happens during a match, what each function
and variable does, and the rules any rewrite must keep.
The scripts behave as in v0.1; v0.2 adds the menu part.

## Files

| File (`mod/cursed_starting_loadout/`) | Holds |
|---|---|
| `scripts/cursed_starting_loadout.gsc` | The mod: settings, constants, remembering the picks, the swap |
| `scripts/cursed_starting_loadout_debug_log.gsc` | The debug log only (namespace `csl_debug_log`). Changes nothing in the game |
| `lua/cursed_starting_loadout_menu_post.lua` | The menu part: opens the pistol and melee slots before a Cursed match. Kronos runs every `lua/*_post.lua` of a `"type": "ui"` mod in the menus |
| `lua/cursed_starting_loadout_menu_debug_log_post.lua` | The menu part's debug log only. Changes nothing in the game |

The main file loads the second with
`#using custom_scripts\cursed_starting_loadout_debug_log;` and calls it as
`csl_debug_log::add_line( ... )`. Kronos compiles every mod script on its own
under the name `custom_scripts/<file>.gsc`, which is why the path starts with
`custom_scripts`. File names must be unique across all installed mods, so they
all start with `cursed_starting_loadout`.

## Naming rules

The bar: someone who knows Black Ops 7 and basic coding should understand
every name without knowing the engine.

- **Our names** use `snake_case` and full words, and start with `csl_`
  (Cursed Starting Loadout; `sld_` in the diagnostic tool), so they never
  clash with the game or other mods on the shared `level` / player objects.
- **Constants** (mode names, weapon names, timings) are `level.csl_...` fields
  set once at the top of `init()`. GSC has no `const` keyword that we've seen
  compile, so this is the substitute: change a value there, nowhere else.
- **Names we can't change** (the game's, Kronos's, Cursed Reimagined's, and
  hashed `var_...` / `function_...` names) always get a comment saying what
  they are in plain terms. The tables below list them all.
- **The Lua files** follow the same rules. Their names are `local`, so they
  need no `csl_`; constants are `UPPER_CASE` at the top of the file. The list
  at the top of the menu file explains the game functions it uses.

## Timeline of one match

```
t = 0       init()                              constants; mode check; register callbacks; start threads
t ≈ 0.1 s   csl_hook_loadout_built_callback()   wraps the game's "loadout built" callback
t ≈ 0.1 s   csl_hook_add_base_attachments()     wraps level.addbaseattachments (on top of Cursed Reimagined)
t ≈ 0.2 s   csl_on_loadout_built()              game builds the loadout -> remember pistol + melee
t ≈ 0.2 s   csl_on_player_spawned()             player spawns -> arm the one-time swap (5 s window)
t ≈ 1.2 s   csl_on_add_base_attachments()       game builds the 1911 / knife
                -> csl_swap_weapon() -> csl_build_with_zombie_build()   return the chosen weapon instead
later       csl_debug_log::on_pack_a_punch()    Pack-a-Punch -> log only
every 1 s   csl_debug_log::save_every_second()  writes the debug log if anything changed
```

## Functions: `cursed_starting_loadout.gsc`

### Setup

| Function | Line | Does |
|---|---|---|
| `__init__system__()` | 33 | `autoexec`: registers the system so `init()` runs during level load |
| `init()` | 38 | Settings (`level.csl_debug`), constants, reads the gametype, stops outside Cursed modes, starts the debug log, registers the `player_spawned` callback, starts the hook threads |
| `csl_is_cursed_mode()` | 80 | True in Cursed, Cursed Survival and Mister Peeks Mayhem |
| `csl_is_pistol( weapon_name )` | 88 | Name contains `sat_pi_` or `t10_pi_`, and not `raygun` |
| `csl_is_melee( weapon_name )` | 97 | Name contains `sat_me_` or `t10_me_`, and not `fists` |
| `csl_mp_name( weapon_name )` | 108 | Adds `_mp` (built weapons and Zombie Build lookups use it) |

### 1. Remember the loadout picks

| Function | Line | Does |
|---|---|---|
| `csl_hook_loadout_built_callback()` | 121 | Waits 2 frames (Kronos sets the callback in an autoexec), saves the old callback in `level.csl_previous_loadout_built_callback`, installs `csl_on_loadout_built` |
| `csl_on_loadout_built( loadout_struct )` | 135 | Calls the previous callback **first** (Kronos may rewrite BO6 slots), then stores the pick on the player. Pistol: `loadoutPrimary` if it is a pistol, else the 1911 (with its Zombie Build). Melee: `loadoutTertiary` if it is a melee, else the knife. Also keeps the loadout's built weapons as a fallback |

### 2. Arm the swap at spawn

| Function | Line | Does |
|---|---|---|
| `csl_on_player_spawned( params )` | 178 | Only when the mode forces starting weapons and no saved round is loading: sets the one-time flags `csl_pistol_swap_pending` / `csl_melee_swap_pending` and starts the 5 s window |
| `csl_mode_forces_starting_weapons()` | 210 | Reads the game's hashed "forced starting weapons" flag |
| `csl_is_loading_saved_round()` | 217 | Asks the game whether a saved round is loading |
| `csl_cancel_swap_after_window()` | 224 | After 5 s clears both flags (logs if the hand-out never came), so no later 1911 / knife (Box, wall-buy) is ever swapped |

### 3. Swap the 1911 / knife

| Function | Line | Does |
|---|---|---|
| `csl_hook_add_base_attachments()` | 246 | Waits for `level.addbaseattachments` (max 600 frames), then up to 10 frames for Cursed Reimagined's wrapper (`level.cursed_1911_build_hooked`), then wraps it so ours is the **outermost** |
| `csl_on_add_base_attachments( requested_weapon )` | 271 | The hook. If a flag is armed and the weapon is the 1911 / knife: **cancel the flag first**, then return `csl_swap_weapon(...)`. Otherwise, or if the swap failed: pass to the previous hook |
| `csl_swap_weapon( slot, weapon_name, loadout_weapon )` | 307 | Turns off Cursed Reimagined's matching flag while building; tries the Zombie Build, then the loadout's built weapon (must have the same name); on failure restores Cursed's flags and returns `undefined` |
| `csl_build_with_zombie_build( weapon_mp_name )` | 359 | Calls the game's Zombie Build function. If Cursed Reimagined moved the build's attachments to `builds_pap_att`, puts them back **for this one call only** and restores them right after |
| `csl_is_usable_weapon( candidate_weapon )` | 392 | Defined, a weapon, and not the "no weapon" placeholder |

## Functions: `cursed_starting_loadout_debug_log.gsc`

Called from the main file as `csl_debug_log::<name>`. The private ones are
only used inside this file.

| Function | Line | Does |
|---|---|---|
| `start_if_enabled()` | 15 | Called once by `init()`. Sets the log constants and an empty log; if `level.csl_debug` is on, registers the Pack-a-Punch callback and starts the saving thread |
| `add_line( message )` | 33 | Adds `"t<ms> <message>"` to `level.csl_log_lines` (max 200 lines) |
| `on_pack_a_punch( params )` | 46 | private. Logs the weapon, PaP level and its attachment list |
| `log_pack_a_punch_after_callbacks( params )` | 57 | private. One frame later logs the list again, after every PaP callback ran |
| `save_every_second()` | 69 | private. Every second, if there are unsaved lines: writes `count` and `l000`.. to store `cursed_starting_loadout`, file `debug_<gametype>` |
| `pad_to_three_digits( number )` | 90 | private. `7` → `"007"` (keys sort in order) |
| `to_text( value )` | 108 | Any value → text (`undefined`, `[array n]`) |
| `list_to_text( list )` | 122 | Array → `"a,b,c,"`, skipping `"none"` |

## Functions: `cursed_starting_loadout_menu_post.lua`

Runs in the menus, before the match. Independent of the scripts: it only lets
the player edit the normal Zombies loadout, which the scripts read later.

| Function | Does |
|---|---|
| `log_line( message )` | Passes a line to the log file's `add_line`, if that file is there |
| `get_field`, `call_method`, `run_safely` | Helpers: read or call things without ever throwing into the game |
| `is_screen_in_list( screen_name, names )` | Screen names arrive as text or as a hash; compares both |
| `keep_all_results( ... )` | Keeps everything a game function returned, not only the first value |
| `was_called_from( game_file )` | Is this game file among the callers? |
| `find_widget( start_widget, wanted_id )` | Searches down from a screen or card |
| `new_timer`, `run_later`, `keep_trying_on_screen` | Timers of our own; stop when the screen is gone |
| `find_game_function`, `call_game_function`, `wrap_game_function` | Find a game function by its hash, call it, or wrap it (once) |
| `answer_lock_check( is_locked )` | The lock: lifted, except when the tactical / lethal card's file asks. Also how we know it is Cursed |
| `show_padlocks( screen )` | Switches on the padlock icon of both cards |
| `answer_class_check`, `answer_weapon_check` | While the picker is open: restrict everything but pistols and melee. |
| `equipped_primary_class( controller )` | Class of the equipped primary, such as `weapon_assault` |
| `list_the_pistols( picker, picker_data )` | With a non-pistol equipped: gives the PISTOLS tab focus once, so the game lists the pistols. Never touch the tab after that: the game reuses it for BUILDS |
| `before_screen_is_built`, `after_screen_is_built`, `hook_build_menu`, `keep_trying_to_hook` | The hook on `MenuBuilder.buildMenu`; tries again until `MenuBuilder` exists |
| `state.stop()` | Undoes everything when the file is loaded again |

Constants (top of the file):

| Constant | Meaning |
|---|---|
| `LOADOUT_SCREENS`, `WEAPON_PICKER_SCREEN`, `SCREENS_AFTER_LEAVING` | The screens we act on, and those that mean the player has left them |
| `IS_LOADOUT_LOCKED`, `IS_WEAPON_CLASS_RESTRICTED`, `IS_WEAPON_RESTRICTED` | Hashes of the three game functions whose answer we change |
| `GET_EQUIPPED_WEAPON`, `GET_WEAPON_CLASS` | Hashes of the two game functions we only ask |
| `EQUIPMENT_CARD_FILE` | Game file of the tactical and lethal cards; when it asks, the lock stays |
| `EQUIPMENT_CARD_IDS`, `PADLOCK_ICON_ID`, `FIRST_TAB_ID` | Ids of the widgets we look for |
| `PRIMARY_SLOT` | `0`, the pistol slot in the picker's data (melee is 2) |
| `ALLOWED_WEAPON_CLASSES`, `ALLOWED_WEAPON_KINDS` | What the picker may show, by class and by the middle part of a weapon name |
| `SEARCH_RETRY_MS`, `MAX_SEARCH_TRIES`, `MAX_SEARCH_DEPTH` | How often, how many times and how deep to look for a widget |
| `FOCUS_TAB_AFTER_MS` | Pause before the PISTOLS tab gets focus |
| `HOOK_RETRY_MS`, `MAX_HOOK_TRIES` | How often and how many times to look for `MenuBuilder` at game start |

State (the `state` table, also the global `CursedStartingLoadoutMenu`):

| Field | Meaning |
|---|---|
| `active` | `false` once a newer copy of the file took over |
| `wrapped_functions` | The game functions we wrapped, by hash, to undo them |
| `screens_built` | Goes up with every screen, so a timer knows its screen is gone |
| `in_loadout_menus` | Confirm Loadout, Edit Loadout or a screen opened from them |
| `is_cursed` | The game said "locked" on the latest loadout screen |
| `picker_open` | The weapon picker is open, in Cursed |

Rules to keep:

1. **Wrap, call the original first, pass everything on.** All results, not
   only the first.
2. **Only act in Cursed.** The game itself says so: its lock check answers
   "locked" while the loadout screen is built. Other modes never get there.
3. **`was_called_from` sees a fixed number of callers.** Adding or removing a
   call between it and the wrapper (also `return f()`) shifts that number, so
   retest the tactical / lethal lock after such a change.
4. **Never read screen texts to decide something.** They differ per language.

## Functions: `cursed_starting_loadout_menu_debug_log_post.lua`

Lua files of a mod cannot include each other (no `#using`), so this one puts
its function in a global table, `CursedStartingLoadoutMenuLog`, and the menu
part looks it up every time it writes. The load order does not matter, except
that the first line (`menu part ready`) is missing if this file loads last.

| Function | Does |
|---|---|
| `add_line( message )` | Writes `[csl] <message>` to `cod25/poi_reg.log`, unless `DEBUG_LOG` at the top is `false` |

## Variables

### Constants (set once in `init()`)

| Variable | Value | Meaning |
|---|---|---|
| `level.csl_debug` | `1` | Setting: 1 = write the debug log |
| `level.csl_mode_cursed` | `"zm_rb_r_mod"` | Cursed |
| `level.csl_mode_cursed_survival` | `"zm_rb_r_mod_survival"` | Cursed Survival |
| `level.csl_mode_mister_peeks_mayhem` | `"zm_rb_rh_mod"` | Mister Peeks Mayhem |
| `level.csl_weapon_1911` | `"sat_pi_alcor"` | The forced pistol |
| `level.csl_weapon_knife` | `"sat_me_knife"` | The forced melee |
| `level.csl_pistol_prefix_bo7` / `_bo6` | `"sat_pi_"` / `"t10_pi_"` | Pistol name prefixes |
| `level.csl_melee_prefix_bo7` / `_bo6` | `"sat_me_"` / `"t10_me_"` | Melee name prefixes |
| `level.csl_not_a_pistol` | `"raygun"` | Wonder Weapon, never a pistol pick |
| `level.csl_not_a_melee` | `"fists"` | Never a melee pick |
| `level.csl_swap_window_seconds` | `5` | Swap only within this long after spawning |
| `level.csl_max_frames_waiting_for_game_hook` | `600` | Wait for `level.addbaseattachments` to exist |
| `level.csl_max_frames_waiting_for_cursed_reimagined` | `10` | Wait for Cursed Reimagined's wrapper |
| `level.csl_debug_store` | `"cursed_starting_loadout"` | Debug log folder under `cod25/kronos/` (set in the debug log file) |
| `level.csl_debug_max_lines` | `200` | Debug log size cap (set in the debug log file) |

### Level (shared, one per match)

| Variable | Set by | Meaning |
|---|---|---|
| `level.csl_gametype` | `init` | Current gametype string |
| `level.csl_log_lines`, `level.csl_log_has_unsaved_lines` | `csl_debug_log::add_line` | Debug lines, "needs writing" flag |
| `level.csl_previous_loadout_built_callback` | `csl_hook_loadout_built_callback` | Loadout callback we wrapped (Kronos's) |
| `level.csl_previous_add_base_attachments` | `csl_hook_add_base_attachments` | `addbaseattachments` we wrapped (Cursed's or stock) |

### Player (`self.`, one set per player)

| Variable | Meaning |
|---|---|
| `csl_pistol_name`, `csl_melee_name` | Weapon names to hand out, without `_mp` |
| `csl_pistol_loadout_weapon`, `csl_melee_loadout_weapon` | The loadout's own built weapons (fallback; undefined for the 1911 / knife defaults) |
| `csl_pistol_swap_pending`, `csl_melee_swap_pending` | One-time "swap the next 1911 / knife" flags, armed at spawn, cleared on use or after 5 s |

### Game names used (can't be renamed)

| Name | What it is |
|---|---|
| `level.addbaseattachments` | The "add base attachments" hook: called for every weapon build, returns the weapon to use |
| `level.var_1f72e89d9af3c430` | "Loadout built" callback (`self` = player, arg = loadout struct) |
| `loadoutPrimary`, `loadoutTertiary` | Loadout struct: starting weapon and melee names |
| `loadout_struct.var_94d0f8ea18599de3` | Loadout's built primary weapon |
| `loadout_struct.var_9dcef9a8722c3abb` | Loadout's built tertiary (melee) weapon |
| `level.zm_mode_modifiers.var_a551bdc7e905a4fd` | True when the mode forces the starting weapons |
| `self.favoriteweapons[ "<weapon>_mp" ]` | The player's saved Zombie Builds |
| `weaponmetadata::function_c68204eff69ed046( name )` | Build `name` from the player's Zombie Build (`undefined` if none) |
| `"on_add_pap_attachments"` | Callback run when a weapon is Pack-a-Punched |
| `nengine_store_set` / `nengine_store_save` | Kronos's storage functions (our log channel) |

### Cursed Reimagined names we touch

| Name | How |
|---|---|
| `level.cursed_1911_build_hooked` | Read: its hook is installed |
| `self.cursed_1911_build_pending`, `self.cursed_knife_build_pending` | Cleared while we build; restored if our swap fails |
| `favoriteweapons[...].builds_pap_att` / `.builds_pap_ids` | Read: attachments it moved aside; copied back for one build call |

## Rules any rewrite must keep

1. **Wrap, don't replace.** Both hooks save the previous function and call it.
   Kronos's BO6 loadout code lives in the loadout callback; Cursed Reimagined
   lives in `addbaseattachments`.
2. **Loadout callback: previous first.** Read the struct *after* Kronos's
   callback ran, or BO6 picks are missed.
3. **Outermost `addbaseattachments` hook.** Cursed Reimagined does not pass the
   1911 / knife on, so we must see them first. Without it, the hook must still
   be installed before ~1 s after spawn (the 10-frame cap).
4. **Cancel before building.** Building a weapon calls `addbaseattachments`
   again; the flag must already be off, or we recurse.
5. **Clear Cursed's flag while building, restore it only on failure.** Otherwise
   picking the 1911 makes Cursed swap inside our build call.
6. **Restore the Zombie Build entry synchronously.** No `wait` between putting
   the attachments back and restoring them, so the Box, wall-buys and PaP keep
   Cursed Reimagined's rule.
7. **One-time and time-limited.** Only the first 1911 / knife after a spawn is
   swapped, and never after 5 s.
8. **Fail safe.** Any failure returns `undefined` → the request continues
   unchanged, so the worst case is the normal 1911 / knife.
9. **Mode gate.** Nothing is installed outside the three Cursed modes.

## Debug log format

File: `cod25/kronos/cursed_starting_loadout/debug_<gametype>.json`. Keys `l000` ..
`l<count-1>` are this run; the store can still hold older keys above `count`.
The messages are the same as in v0.1, so old and new logs compare line by line.

| Prefix | Written by | Example |
|---|---|---|
| `INIT` | `init` | `INIT mode=zm_rb_r_mod` |
| `HOOK` | `csl_hook_add_base_attachments` | `HOOK installed, on top of Cursed Reimagined=0` |
| `LOADOUT` | `csl_on_loadout_built` | `... -> pistol=sat_pi_timir melee=sat_me_ballisticknife` |
| `SPAWN` | `csl_on_player_spawned` | `SPAWN <name> armed pistol=1 melee=1` |
| `SWAP` | `csl_swap_weapon` | `SWAP pistol -> sat_pi_timir_mp (zombie build)` or `(loadout weapon)` |
| `EXPIRE` | `csl_cancel_swap_after_window` | hand-out not seen within 5 s |
| `PAP` | `csl_debug_log::on_pack_a_punch` / `..._after_callbacks` | weapon, level and attachment list before / after callbacks |
