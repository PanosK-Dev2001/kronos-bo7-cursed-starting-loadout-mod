# Code guide: `cursed_starting_loadout.gsc` (v0.1)

A walk through the current script: what happens during a match, what each
function and variable does, and the rules any rewrite must keep.
Line numbers refer to v0.1 (the script is unchanged since the first commit, `39f7cd7`).

## Timeline of one match

```
t = 0       init()                      mode check; register callbacks; start threads
t ≈ 0.1 s   csl_hook_loadout()          wraps level.var_1f72e89d9af3c430 (loadout callback)
t ≈ 0.1 s   csl_hook_abba()             wraps level.addbaseattachments (on top of Cursed Reimagined)
t ≈ 0.2 s   csl_loadout_built()         game builds the loadout -> remember pistol + melee
t ≈ 0.2 s   csl_on_spawned()            player spawns -> arm the one-shot swap (5 s timer)
t ≈ 1.2 s   csl_abba()                  game builds "sat_pi_alcor_mp" / "sat_me_knife_mp"
                -> csl_swap() -> csl_build()   return the chosen weapon instead
later       csl_on_pap()                Pack-a-Punch -> log only
every 1 s   csl_writer()                writes the debug log if anything changed
```

## Sections and functions

### Setup

| Function | Line | Does |
|---|---|---|
| `__init__system__()` | 29 | `autoexec`: registers the system so `init()` runs during level load |
| `init()` | 34 | Settings (`level.csl_debug`), reads the gametype, stops outside Cursed modes, registers the `player_spawned` and `on_add_pap_attachments` callbacks, starts the hook and writer threads |
| `csl_supported_mode()` | 57 | True for `zm_rb_r_mod`, `zm_rb_r_mod_survival`, `zm_rb_rh_mod` |
| `csl_is_pistol( name )` | 63 | Name contains `sat_pi_` or `t10_pi_`, and not `raygun` |
| `csl_is_melee( name )` | 68 | Name contains `sat_me_` or `t10_me_`, and not `fists` |

### 1. Remember the loadout picks

| Function | Line | Does |
|---|---|---|
| `csl_hook_loadout()` | 76 | Waits 2 frames (Kronos sets the callback in an autoexec), saves the old callback in `level.csl_prev_loadout_cb`, installs `csl_loadout_built` |
| `csl_loadout_built( ls )` | 85 | Calls the previous callback **first** (Kronos may rewrite BO6 slots), then stores the pick on the player. Pistol: `loadoutPrimary` if it is a pistol, else `"sat_pi_alcor"` (1911 Zombie Build). Melee: `loadoutTertiary` if it is a melee, else `"sat_me_knife"`. Also keeps the loadout's built weapon objects as a fallback |

### 2. Arm the swap at spawn

| Function | Line | Does |
|---|---|---|
| `csl_on_spawned( params )` | 128 | Only when the stock starting override is active and not loading a saved round: sets the one-shot flags `csl_pistol_pending` / `csl_melee_pending` and starts `csl_expire` |
| `csl_expire()` | 159 | After 5 s clears both flags (logs if the hand-out never came), so no later 1911 / knife (box, wall-buy) is ever swapped |

### 3. Swap the 1911 / knife

| Function | Line | Does |
|---|---|---|
| `csl_hook_abba()` | 176 | Waits for `level.addbaseattachments` (max 600 frames), then up to 10 frames for Cursed Reimagined's wrapper (`level.cursed_1911_build_hooked`), then wraps it so ours is the **outermost** |
| `csl_abba( weaponobj )` | 201 | The hook. If a flag is armed and the weapon is `sat_pi_alcor_mp` / `sat_me_knife_mp`: **disarm first**, then return `csl_swap(...)`. Otherwise, or if the swap failed: pass to the previous hook |
| `csl_swap( tag, name, loadout_obj )` | 235 | Turns off Cursed Reimagined's matching flag while building; tries `csl_build(name + "_mp")`, then the loadout's built weapon (must have the same basename); on failure restores Cursed's flags and returns `undefined` |
| `csl_build( key )` | 280 | Calls the stock Zombie Build function. If Cursed Reimagined moved the build's attachments to `builds_pap_att`, puts them back **for this one call only** and restores them right after |
| `csl_usable( w )` | 312 | Defined, a weapon, and not the null weapon |

### Pack-a-Punch log

| Function | Line | Does |
|---|---|---|
| `csl_on_pap( params )` | 320 | Logs the weapon, PaP level and its attachment list (debug only) |
| `csl_on_pap_after( params )` | 331 | One frame later logs the list again, after every PaP callback ran |

### Debug log

| Function | Line | Does |
|---|---|---|
| `csl_note( msg )` | 340 | Adds `"t<ms> <msg>"` to `level.csl_log` (max 200 lines) and marks it dirty |
| `csl_writer()` | 350 | Every second, if dirty: writes `count` and `l000`.. to store `cursed_starting_loadout`, file `debug_<gametype>` |
| `csl_pad( i )` | 370 | `7` → `"007"` (keys sort in order) |
| `csl_str( v )` | 383 | Any value → text (`undefined`, `[array n]`) |
| `csl_list( arr )` | 396 | Array → `"a,b,c,"`, skipping `"none"` |

## Variables

### Level (shared, one per match)

| Variable | Set by | Meaning |
|---|---|---|
| `level.csl_debug` | `init` | 1 = write the debug log |
| `level.csl_gametype` | `init` | Current gametype string |
| `level.csl_log`, `level.csl_dirty` | `csl_note` | Debug lines, "needs writing" flag |
| `level.csl_prev_loadout_cb` | `csl_hook_loadout` | Loadout callback we wrapped (Kronos's) |
| `level.csl_prev_abba` | `csl_hook_abba` | `addbaseattachments` we wrapped (Cursed's or stock) |

### Player (`self.`, one set per player)

| Variable | Meaning |
|---|---|
| `csl_pistol`, `csl_melee` | Weapon names to hand out, without `_mp` |
| `csl_pistol_obj`, `csl_melee_obj` | The loadout's own built weapons (fallback; undefined for the 1911 / knife defaults) |
| `csl_pistol_pending`, `csl_melee_pending` | One-shot "swap the next 1911 / knife" flags, armed at spawn, cleared on use or after 5 s |

### Engine names used (hashed, can't be renamed)

| Name | What it is |
|---|---|
| `level.var_1f72e89d9af3c430` | Loadout-built callback (`self` = player, arg = loadout struct) |
| `ls.var_94d0f8ea18599de3` | Loadout's built primary weapon object |
| `ls.var_9dcef9a8722c3abb` | Loadout's built tertiary (melee) weapon object |
| `level.zm_mode_modifiers.var_a551bdc7e905a4fd` | True when the mode forces the starting weapons |
| `weaponmetadata::function_c68204eff69ed046( name )` | Build `name` from the player's Zombie Build (`undefined` if none) |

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
4. **Disarm before building.** Building a weapon calls `addbaseattachments`
   again; the flag must already be off, or we recurse.
5. **Clear Cursed's flag while building, restore it only on failure.** Otherwise
   picking the 1911 makes Cursed swap inside our build call.
6. **Restore the Zombie Build entry synchronously.** No `wait` between putting
   the attachments back and restoring them, so the Box, wall-buys and PaP keep
   Cursed Reimagined's rule.
7. **One-shot and time-limited.** Only the first 1911 / knife after a spawn is
   swapped, and never after 5 s.
8. **Fail safe.** Any failure returns `undefined` → the request continues
   unchanged, so the worst case is the normal 1911 / knife.
9. **Mode gate.** Nothing is installed outside the three Cursed modes.

## Debug log format

File: `cod25/kronos/cursed_starting_loadout/debug_<gametype>.json`. Keys `l000` ..
`l<count-1>` are this run; the store can still hold older keys above `count`.

| Prefix | Written by | Example |
|---|---|---|
| `INIT` | `init` | `INIT mode=zm_rb_r_mod` |
| `HOOK` | `csl_hook_abba` | `HOOK installed, on top of Cursed Reimagined=0` |
| `LOADOUT` | `csl_loadout_built` | `... -> pistol=sat_pi_timir melee=sat_me_ballisticknife` |
| `SPAWN` | `csl_on_spawned` | `SPAWN <name> armed pistol=1 melee=1` |
| `SWAP` | `csl_swap` | `SWAP pistol -> sat_pi_timir_mp (zombie build)` or `(loadout weapon)` |
| `EXPIRE` | `csl_expire` | hand-out not seen within 5 s |
| `PAP` | `csl_on_pap(_after)` | weapon, level and attachment list before / after callbacks |
