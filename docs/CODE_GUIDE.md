# Code guide

A walk through the scripts: what happens during a match, what each function
and variable does, and the rules any rewrite must keep.
The scripts behave as in v0.1; v0.2 adds the menu part, v0.3 the start without an armor vest, v0.4 the HUD changes and the new name.
After v0.4 came the menu fixes and the GobbleGum HUD fixes. Parts that also work outside the Cursed modes, in every Zombies mode: the menu fixes (the BO7 and BO6 tabs among them), the GobbleGum HUD fixes, the numeral boxes, the place of the Pack-a-Punch tier, the power-up GobbleGums, picked-up weapons and the box Wonder Weapons. The start in the Black Ops 7 menu is for the whole game.
The area name, self-revive icon and ammo count in the weapon circle show in the Cursed modes, and in standard, Survival and Rogue Run with the HUD option of CVP OPTIONS; the armor part follows the armor option there.

## Files

| File (`mod/cursed_vanilla_plus/`) | Holds |
|---|---|
| `scripts/cursed_vanilla_plus.gsc` | The mod: settings, constants, remembering the picks, the swap |
| `scripts/cursed_vanilla_plus_armor.gsc` | The start without an armor vest (namespace `cvp_armor`), started by `init()` as `cvp_armor::start()` |
| `scripts/cursed_vanilla_plus_ammo_prices.gsc` | Our prices at the ammo crate (namespace `cvp_ammo_prices`), started by `init()` as `cvp_ammo_prices::start()` |
| `scripts/cursed_vanilla_plus_mister_peeks_mayhem.gsc` | One question, for the armor, the ammo prices and the box Wonder Weapons: is Mister Peeks Mayhem on? (`cvp_mister_peeks_mayhem::is_on()`) |
| `scripts/cursed_vanilla_plus_pack_a_punch_fix.gsc` | Fixes a bug of the game: no second gun from the Pack-a-Punch machine (namespace `cvp_pack_a_punch_fix`), started by `init()` |
| `scripts/cursed_vanilla_plus_melee_essence.gsc` | 150 Essence for a critical melee kill (namespace `cvp_melee_essence`), started by `init()` |
| `scripts/cursed_vanilla_plus_power_up_gums.gsc` | Six GobbleGums drop their power-up in front of you (namespace `cvp_power_up_gums`), started by `init()` |
| `scripts/cursed_vanilla_plus_weapon_pickup_builds.gsc` | Weapons picked up from the ground get the player's full Zombie Build, in every Zombies mode (namespace `cvp_weapon_pickup_builds`), started by `init()` |
| `scripts/cursed_vanilla_plus_box_wonder_weapons.gsc` | The map's own Wonder Weapon in the Mystery Box before its quest, in every Zombies mode; and in Cursed the standard box weapons (no Ballistic Knife) (namespace `cvp_box_wonder_weapons`), started by `init()` |
| `scripts/cursed_vanilla_plus_bo6_build_reticles.gsc` | Puts the reticle on the player's BO6 Zombie Builds, in every Zombies mode (namespace `cvp_bo6_build_reticles`), started by `init()` |
| `scripts/cursed_vanilla_plus_rogue_run_unlocks.gsc` | Every permanent upgrade of Rogue Run from the first match (namespace `cvp_rogue_run_unlocks`), started by `init()` in Rogue Run only |
| `scripts/cursed_vanilla_plus_debug_log.gsc` | The debug log only (namespace `cvp_debug_log`). Changes nothing in the game |
| `lua/cursed_vanilla_plus_menu_loadout_post.lua` | The menu part: opens the pistol and melee slots before a Cursed match. Kronos runs every `lua/*_post.lua` of a `"type": "ui"` mod in the menus |
| `lua/cursed_vanilla_plus_menu_map_order_post.lua` | The order of the maps on the Map Selection screen, in every Zombies mode |
| `lua/cursed_vanilla_plus_menu_operators_post.lua` | Hides and sorts operators on the operator select screen, in the user's order (`docs/OPERATOR_ORDER.md`) |
| `lua/cursed_vanilla_plus_menu_operator_backgrounds_post.lua` | Gives chosen operators the crew's purple background on the operator select screen |
| `lua/cursed_vanilla_plus_menu_fix_runner_post.lua` | What all menu fixes share: hooks the game function of each fix |
| `lua/cursed_vanilla_plus_menu_camo_categories_post.lua` | The BO6 tile on the Camos screen says BO6, without the BlackCell look |
| `lua/cursed_vanilla_plus_menu_camo_order_post.lua` | The camo categories in the user's order, and Kronos's BO7 Cut Content split into BO7 Cut and BO7 PAP; on a BO6 weapon BO7 Cut is called BO7, and the tiles have their own order without Unlocked |
| `lua/cursed_vanilla_plus_menu_hidden_parts_post.lua` | Hides the level widget in the menus' top bar and the mode box of the Black Ops 7 main menu |
| `lua/cursed_vanilla_plus_menu_operator_tabs_post.lua` | BO7 and BO6 tabs on the operator select screen, when Kronos adds BO6 operators, in every Zombies mode |
| `lua/cursed_vanilla_plus_menu_weapon_tabs_post.lua` | BO7 and BO6 tabs on each weapon class list of the Zombies loadout, when Kronos's Carry Forward adds BO6 weapons |
| `lua/cursed_vanilla_plus_menu_cvp_options_post.lua` | The CVP OPTIONS button in the Zombies lobby and the page it opens |
| `lua/cursed_vanilla_plus_bo6_build_camos_post.lua` | Adds the camo and reticle to the BO6 Zombie Builds Kronos keeps, so BO6 weapons from the box and the ground have them |
| `lua/cursed_vanilla_plus_boot_into_bo7_post.lua` | Starts the game in the Black Ops 7 menu instead of Call of Duty HQ (off with Vega Menu on) |
| `images/cvp_tab_bo7.png`, `images/cvp_tab_bo6.png` | The user's own pictures of the two tabs, used by both tab files |
| `lua/cursed_vanilla_plus_armor_title_post.lua` | Writes "Level I Armor Vest" on the purchase prompt during a match |
| `lua/cursed_vanilla_plus_self_revive_icon_post.lua` | Puts the self-revive icon on the character portrait |
| `lua/cursed_vanilla_plus_gobblegum_hud_post.lua` | Hides empty GobbleGum slots on the match HUD and centres the START :: EQUIPPED frame and its text, in every Zombies mode |
| `lua/cursed_vanilla_plus_score_feed_post.lua` | The game's own score feed in Directed, and in standard, Survival and Rogue Run with the HUD option off |
| `lua/cursed_vanilla_plus_weapon_slot_numerals_post.lua` | Makes the Roman numeral boxes I and II beside the ammo as bright as box III, in every Zombies mode |
| `lua/cursed_vanilla_plus_ammo_in_circle_post.lua` | With the Aetherium theme, a gun's picture in the weapon corner's circle is hidden, the ammo count is centred there and the fire mode icons go under it; melee weapons keep their icon, except the Ballistic Knife |
| `lua/cursed_vanilla_plus_area_name_post.lua` | Hides the compass, but keeps the name of the area |
| `lua/cursed_vanilla_plus_hud_theme_post.lua` | Tells the icon and area name parts if the HUD theme is Aetherium |
| `lua/cursed_vanilla_plus_menu_debug_log_post.lua` | The debug log of all Lua parts. Changes nothing in the game |

The main file loads the second with
`#using custom_scripts\cursed_vanilla_plus_debug_log;` and calls it as
`cvp_debug_log::add_line( ... )`. Kronos compiles every mod script on its own
under the name `custom_scripts/<file>.gsc`, which is why the path starts with
`custom_scripts`. File names must be unique across all installed mods, so they
all start with `cursed_vanilla_plus`.

## Naming rules

The bar: someone who knows Black Ops 7 and basic coding should understand
every name without knowing the engine.

- **Our names** use `snake_case` and full words, and start with `cvp_`
  (Cursed Vanilla Plus; `sld_` in the diagnostic tool), so they never
  clash with the game or other mods on the shared `level` / player objects.
- **Constants** (mode names, weapon names, timings) are `level.cvp_...` fields
  set once at the top of `init()`. GSC has no `const` keyword that we've seen
  compile, so this is the substitute: change a value there, nowhere else.
- **Names we can't change** (the game's, Kronos's, Cursed Reimagined's, and
  hashed `var_...` / `function_...` names) always get a comment saying what
  they are in plain terms. The tables below list them all.
- **The Lua files** follow the same rules. Their names are `local`, so they
  need no `cvp_`; constants are `UPPER_CASE` at the top of the file. The list
  at the top of the menu file explains the game functions it uses.

## Timeline of one match

```
t = 0       init()                              constants; Zombies check: debug log, picked-up weapons, box Wonder Weapons, power-up GobbleGums, HUD switches; Cursed check; register callbacks; start threads
t = 0       cvp_weapon_pickup_builds::start()   every Zombies mode: our function goes into the game's empty pickup slot
t = 0       cvp_box_wonder_weapons::start()     every Zombies mode: starts the box watch below
t ≈ 1 s     cvp_watch_the_box()                 the map's quest has turned the box switch on -> we turn it off (then every 1 s)
t ≈ 0.1 s   cvp_hook_loadout_built_callback()   wraps the game's "loadout built" callback
t ≈ 0.1 s   cvp_hook_add_base_attachments()     wraps level.addbaseattachments (on top of Cursed Reimagined)
t ≈ 0.2 s   cvp_on_loadout_built()              game builds the loadout -> remember pistol + melee
t ≈ 0.2 s   cvp_on_player_spawned()             player spawns -> arm the one-time swap (5 s window)
t ≈ 1.2 s   cvp_on_add_base_attachments()       game builds the 1911 / knife
                -> cvp_swap_weapon() -> cvp_build_with_zombie_build()   return the chosen weapon instead
t = 0       cvp_melee_essence::start()          our points change function goes into the game's slot
t ≈ 1 s     cvp_put_ours_back_if_replaced()     Ashes of the Damned: the map's function takes the slot -> ours back on top (then every 1 s)
t = 0       cvp_power_up_gums::start()          checks every 1 s: each of the six GobbleGums gets our function once its entry is there
t ≈ 1 s     cvp_change_gum_if_there()           Who's Keeping Score and Power Keg appear and get ours
t = 0       cvp_box_wonder_weapons::use_standard_weapon_list()   Cursed: starts the list watch below
t ≈ 1 s     cvp_keep_standard_weapon_list()     the box has filled in Cursed's own weapon list -> we put the standard one in (then every 1 s)
later       cvp_on_zombie_killed()              melee kill -> note critical / kind; then the game's callback ->
                cvp_points_change()             +20 (times Double Points) for a critical melee kill, then the map's function
later       cvp_drop_power_up()                 a power-up GobbleGum is used -> the game's drop in front of the player
later       cvp_on_weapon_pickup()              a weapon picked up from the ground -> the player's full build, unless it must stay as it is
later       cvp_debug_log::on_pack_a_punch()    Pack-a-Punch -> log only
every 1 s   cvp_debug_log::save_every_second()  writes the debug log if anything changed
```

## Functions: `cursed_vanilla_plus.gsc`

### Setup

| Function | Line | Does |
|---|---|---|
| `__init__system__()` | 44 | `autoexec`: registers the system so `init()` runs during level load |
| `init()` | 49 | Settings (`level.cvp_debug`), constants, reads the gametype, switches the self-revive icon, area name and numeral box parts off. Stops outside Zombies; in every Zombies mode starts the debug log, the picked-up weapons file (and passes it `cvp_build_with_zombie_build`) the box Wonder Weapons file and the power-up GobbleGums, and sets the dvars of the HUD parts (`cvp_our_hud`: by mode and HUD option; `cvp_game_hud`: Directed, and standard, Survival and Rogue Run with the option off, where it also starts `cvp_bring_back_game_score_feed()`). Outside the Cursed modes it calls `cvp_start_armor_in_standard_modes()` and stops; there registers the `player_spawned` callback, starts the hook threads, the armor part, the ammo prices, the Pack-a-Punch fix, the melee Essence and the standard box weapon list |
| `cvp_is_zombies_mode()` | 176 | True when the gametype has `zm_` in its name (every Zombies mode; `zm_rb` is the standard one) |
| `cvp_is_standard_or_survival()` | 181 | True in the two modes the CVP OPTIONS page is about |
| `cvp_hud_option_decides()` | 197 | True in standard, Survival and Rogue Run: the modes where the HUD option counts |
| `cvp_shows_our_hud()` | 187 | True in the Cursed modes, and in standard, Survival and Rogue Run with the HUD option on. `init()` puts it in the dvar `cvp_our_hud` |
| `cvp_shows_game_hud()` | 198 | True in Directed, and in standard, Survival and Rogue Run with the HUD option off |
| `cvp_bring_back_game_score_feed()` | 212 | Where `cvp_shows_game_hud()` is true (Directed; standard, Survival and Rogue Run with the HUD option off): waits until Kronos has turned the text in the middle of the screen off, and turns it on again |
| `cvp_option( name )` | 249 | An option of the CVP OPTIONS page as the match sees it: "1", "0" or "none" |
| `cvp_start_armor_in_standard_modes()` | 232 | In the standard mode and Survival: starts the armor part when the armor option is on; with it off, only for a match saved without a vest |
| `cvp_is_cursed_mode()` | 266 | True in Cursed, Cursed Survival and Mister Peeks Mayhem |
| `cvp_is_pistol( weapon_name )` | 274 | Name contains `sat_pi_` or `t10_pi_`, and not `raygun` |
| `cvp_is_melee( weapon_name )` | 283 | Name contains `sat_me_` or `t10_me_`, and not `fists` |
| `cvp_mp_name( weapon_name )` | 294 | Adds `_mp` (built weapons and Zombie Build lookups use it) |

### 1. Remember the loadout picks

| Function | Line | Does |
|---|---|---|
| `cvp_hook_loadout_built_callback()` | 307 | Waits 2 frames (Kronos sets the callback in an autoexec), saves the old callback in `level.cvp_previous_loadout_built_callback`, installs `cvp_on_loadout_built` |
| `cvp_on_loadout_built( loadout_struct )` | 321 | Calls the previous callback **first** (Kronos may rewrite BO6 slots), then stores the pick on the player. Pistol: `loadoutPrimary` if it is a pistol, else the 1911 (with its Zombie Build). Melee: `loadoutTertiary` if it is a melee, else the knife. Also keeps the loadout's built weapons as a fallback |

### 2. Arm the swap at spawn

| Function | Line | Does |
|---|---|---|
| `cvp_on_player_spawned( params )` | 364 | Only when the mode forces starting weapons and no saved round is loading: sets the one-time flags `cvp_pistol_swap_pending` / `cvp_melee_swap_pending` and starts the 5 s window |
| `cvp_mode_forces_starting_weapons()` | 396 | Reads the game's hashed "forced starting weapons" flag |
| `cvp_is_loading_saved_round()` | 403 | Asks the game whether a saved round is loading |
| `cvp_cancel_swap_after_window()` | 410 | After 5 s clears both flags (logs if the hand-out never came), so no later 1911 / knife (Box, wall-buy) is ever swapped |

### 3. Swap the 1911 / knife

| Function | Line | Does |
|---|---|---|
| `cvp_hook_add_base_attachments()` | 432 | Waits for `level.addbaseattachments` (max 600 frames), then up to 10 frames for Cursed Reimagined's wrapper (`level.cursed_1911_build_hooked`), then wraps it so ours is the **outermost** |
| `cvp_on_add_base_attachments( requested_weapon )` | 457 | The hook. If a flag is armed and the weapon is the 1911 / knife: **cancel the flag first**, then return `cvp_swap_weapon(...)`. Otherwise, or if the swap failed: pass to the previous hook |
| `cvp_swap_weapon( slot, weapon_name, loadout_weapon )` | 493 | Turns off Cursed Reimagined's matching flag while building; tries the Zombie Build, then the loadout's built weapon (must have the same name); on failure restores Cursed's flags and returns `undefined` |
| `cvp_build_with_zombie_build( weapon_mp_name )` | 545 | Calls the game's Zombie Build function. If Cursed Reimagined moved the build's attachments to `builds_pap_att`, puts them back **for this one call only** and restores them right after. Also used by the picked-up weapons file, through `level.cvp_build_with_zombie_build_function` |
| `cvp_is_usable_weapon( candidate_weapon )` | 578 | Defined, a weapon, and not the "no weapon" placeholder |

## Functions: `cursed_vanilla_plus_armor.gsc`

Independent of the weapon swap. The main file calls only `cvp_armor::start()`
and, in a standard or Survival match with the option off, `cvp_armor::start_if_saved_without_vest()`.

| Function | Line | Does |
|---|---|---|
| `start()` | 39 | Called once. Constants, then the thread below |
| `start_if_saved_without_vest()`, `cvp_watch_for_saved_player_without_vest()` | With the armor option off: looks for a living player at vest level 0 in the first two minutes of round play, and then starts this part so the wall sells level I | Option off: looks for 30 s after a saved match is loaded, and calls `start()` when a player has no vest |
| `cvp_is_anyone_without_vest()` | 84 | True when a player has vest level 0 and no gold |
| `cvp_start_unless_cursed_reimagined_is_on()` | 100 | Gives Cursed Reimagined 10 frames to show up. If it is on: does nothing at all. Else registers the spawn and purchase callbacks and starts the threads |
| `cvp_is_cursed_reimagined_on()` | 131 | Looks for two values only that mod sets |
| `cvp_on_player_spawned( params )` | 141 | Starts the player's two match-long threads once, and takes the vest away (when a saved round loads: only checks it) |
| `cvp_is_loading_saved_round()` | 163 | Asks the game whether a saved round is loading |
| `cvp_check_saved_vest()` | 170 | Saved match: logs the vest that came back; at level 0 removes the room for armor points |
| `cvp_take_unearned_vest()` | 186 | Takes the vest every 0.1 s until round 1 starts, and once more 1 s later |
| `cvp_take_vest_if_unearned()` | 205 | Takes vest, armor points and plates, unless the player owns a vest that is not the starting one |
| `cvp_remove_armor_points()` | 228 | 0 points out of 0, which the game sees as full |
| `cvp_on_armor_purchased( params )` | 235 | Remembers that the player bought a vest |
| `cvp_choose_vest_prices()` | 249 | Settings: the prices with and without Mister Peeks Mayhem |
| `cvp_set_vest_prices()` | 272 | Waits for the game's price list, then sets our prices of level 1, 2 and 3 |
| `cvp_set_vest_price( vest_level, price )` | 292 | Puts our own entry in the price list. The repair price is the game's, but never more than buying |
| `cvp_give_new_walls_our_text()` | 318 | Puts our text function in the one place where the game gets it for every new armor wall. Once, before any wall exists |
| `cvp_on_wall_created( params )` | 337 | The game's callback for each new wall: remembers it |
| `cvp_is_armor_wall( interactable )` | 345 | True for an armor wall |
| `cvp_remember_walls_in_game_list()` | 352 | Second way to find walls: the game's list `level.interacts` |
| `cvp_remember_wall( armor_wall, found_by )` | 368 | Adds a wall to `level.cvp_armor_walls`, once. Gives it our text function if it has another one |
| `cvp_position_to_text( position )` | 388 | "x y" for the log |
| `cvp_wall_text( armor_wall, player )` | 394 | Calls the game's function first; without a vest, changes only the title |
| `cvp_send_vest_number_for_wall()` | 447 | Per player, every 0.25 s: the vest number for the chalk near a wall, the real one elsewhere |
| `cvp_vest_number_near_wall()` | 468 | The level the wall sells next; 3 for gold |
| `cvp_real_vest_number()` | 483 | What the game itself would send |
| `cvp_is_near_a_wall()` | 492 | Within 1000 units of an armor wall |
| `cvp_keep_wall_look_right()` | 505 | Every 0.25 s: looks for walls we don't know yet, then the look all walls should have |
| `cvp_is_orange_needed()` | 520 | True while level 3 is for sale, or after level 3 in a match without gold |
| `cvp_set_wall_look( look )` | 532 | Changes only walls that show something else now |
| `cvp_everybody_has_vest_level( vest_level )` | 552 | True when every player has at least this level |
| `cvp_has_gold_vest()` | 565 | Reads the game's gold flag of the player |
| `cvp_is_gold_only_relic_on()` | 572 | Reads the game's flag of the relic that removes all armor except gold |
| `cvp_hide_hud_armor_without_vest()` | 588 | Per player: shows the HUD plates only with a vest. Leaves it to the gold-only relic while that is on |
| `cvp_show_hud_armor( is_shown )` | 614 | The two steps that switch the plates on the player card |

| Setting / constant | Value | Meaning |
|---|---|---|
| `level.cvp_level_1_vest_price` | `2500`, with Mister Peeks Mayhem `2000` | Setting: price of the level 1 vest |
| `level.cvp_level_2_vest_price` | `5000`, with Mister Peeks Mayhem `4000` | Setting: price of the level 2 vest |
| `level.cvp_level_3_vest_price` | `10000`, with Mister Peeks Mayhem `8000` | Setting: price of the level 3 vest |
| `level.cvp_near_wall_distance` | `1000` | How close counts as "near a wall" |
| `level.cvp_max_frames_waiting_for_wall_text` | `600` | Wait for the game's wall text function |
| `level.cvp_max_seconds_waiting_for_prices` | `60` | Wait for the game's price list |
| `level.cvp_max_looks_per_wall` | `30` | Safety stop for changing a wall's look |
| `level.cvp_max_frames_waiting_to_step_aside` | `10` | Wait for Cursed Reimagined |

| Variable | Meaning |
|---|---|
| `self.cvp_has_earned_vest` | The player bought a vest, so don't take it |
| `self.cvp_is_starting_vest_gone` | The starting vest was taken (or a saved match gave its own back): from now on any vest is the player's to keep |
| `self.cvp_armor_threads_running` | The two match-long threads run already |
| `self.cvp_wanted_vest_number` | Vest number to send to the HUD now |
| `self.cvp_hud_armor_shown`, `self.cvp_wanted_hud_armor` | HUD plates: what we set last, and what they should be |
| `level.cvp_is_start_without_vest_on` | 1 once we know Cursed Reimagined is off. Until then our wall text passes everything on |
| `level.cvp_armor_walls` | All armor walls of the map |
| `level.cvp_game_wall_text` | The game's text function for armor walls |
| `armor_wall.cvp_previous_wall_text` | Only for a wall that had another text function: that function |
| `armor_wall.cvp_is_remembered`, `armor_wall.cvp_had_our_text`, `armor_wall.cvp_showed_level_1` | The wall is in our list; it had our text from the start; it showed the level 1 title (log) |
| `armor_wall.cvp_looks_set` | How often we changed this wall's look |

| Game name | What it is |
|---|---|
| `player.platecarrierlevel` | Vest level, 0 to 3 |
| `player.armorhealth`, `player.maxarmorhealth` | Armor points |
| `player.var_a1faa64d8c07872e` | Owns gold |
| `level.var_139e91e252a2df0c` | Armor price list, by vest level |
| `level.zm_relic_tier` | 1 or more: gold is for sale after level 3 |
| `level.zm_mode_modifiers.var_2dc492758425fa76` | The gold-only relic is on |
| `ui_armor_current_level` | Vest number the HUD gets; the wall picks its chalk from it |
| `ui_show_armor_global`, `"toggle_squad_armor"` | The switch and the event behind the HUD plates |
| the wall's part `"wallbuy"` | Its look: `"universal"` (normal) or `"orange"` |

Rules to keep:

1. **Let the game sell.** We never give a vest or take Essence.
2. **Near a wall only.** The vest number also feeds the HUD, so away from walls
   the player gets the real one.
3. **Read the wall's look, don't remember it.** The gold-only relic changes it too.
4. **Only text names as a title** (`&"..."`), never plain text: a suspect in a crash.
5. **No local variable changed inside a loop** (`DEVLOG.md`): use `self.cvp_` /
   `level.cvp_` fields, or `return` from inside the loop. No
   `foreach` directly in a loop that waits either: put it in a function of its own.
6. **Stay out when Cursed Reimagined is on.**

## Functions: `cursed_vanilla_plus_ammo_prices.gsc`

Only the ammo crate, not ammo bought from a weapon on the wall. The crate picks the price and sells;
we only replace the numbers it reads. Also on together with Cursed Reimagined.

| Function | Line | Does |
|---|---|---|
| `start()` | 18 | Called once by `init()`. Starts the thread that sets the prices |
| `cvp_choose_ammo_prices()` | 26 | Settings: the prices with and without Mister Peeks Mayhem |
| `cvp_set_ammo_prices()` | 54 | Waits for the game's crate settings, logs its prices, then puts ours in |
| `cvp_log_ammo_prices( whose )` | 86 | Log only: all ten prices |

| Setting | With Mister Peeks Mayhem, also in Survival | Cursed, Cursed Survival |
|---|---|---|
| `level.cvp_ammo_price_not_upgraded` | `500` | `1000` |
| `level.cvp_ammo_price_pap_1` | `1000` | `2500` |
| `level.cvp_ammo_price_pap_2` | `2500` | `5000` |
| `level.cvp_ammo_price_pap_3` | `5000` | `7500` |
| `level.cvp_ammo_price_pap_4` | `10000` | `10000` |
| `level.cvp_ammo_price_wonder_weapon` | `10000` | `10000` |

`level._ammo_cache_info` is the game's crate settings. Its price fields have hashed names; the table
above `cvp_set_ammo_prices()` says which is which.

## Functions: `cursed_vanilla_plus_mister_peeks_mayhem.gsc`

| Function | Line | Does |
|---|---|---|
| `is_on()` | 12 | True in the mode Mister Peeks Mayhem, and in Cursed Survival with its rules on. Survival keeps its own mode name, so we read a rule: the Pack-a-Punch machine takes your gun |

## Functions: `cursed_vanilla_plus_pack_a_punch_fix.gsc`

With Mister Peeks Mayhem the machine takes your gun and you pick it up again. The game forgets to take
akimbo pistols that you hold as one pistol, so you ended up with two guns. We take the old one.

| Function | Line | Does |
|---|---|---|
| `start()` | 23 | Called once by `init()`. Registers the game's callback `on_pap_machine_purchase` |
| `cvp_on_upgrade_bought( params )` | 31 | Does nothing for a gun in its normal version. Else starts `cvp_take_old_gun()` |
| `cvp_machine_takes_the_gun()` | 48 | The same rule as in the ammo prices: `level.gametypebundle.var_2a42ba6a1a4e260d` |
| `cvp_take_old_gun( held_gun )` | 54 | One frame later, if the player still has the gun: asks the game's own function to take it. Still there: takes it directly. Logs the weapons after each step |
| `cvp_ask_game_to_take( gun )` | 82 | The same request the machine makes |
| `cvp_find_gun( gun )` | 93 | Looks for the gun in the player's weapon list, in either version. Not with `hasweapon()`, see `NOTES.md` |
| `cvp_log_weapons( moment )` | 113 | Log only: every weapon of the player |

## Functions: `cursed_vanilla_plus_melee_essence.gsc`

Cursed gives 130 for every melee kill, critical or not. The game's last "change the points" step
(the shared function `"zombie"` / `hash_f2c6034e2393f380`, below "the slot") runs after Double Points and
has room for one function. Ours sits there and adds 20 (times Double Points) to a critical melee kill.
Ashes of the Damned puts its own function in the slot about 1 s into the match, for the bear quest reward
(double Essence for melee kills). It keeps nothing, so we put ours back on top and call the map's after ours.

| Function | Line | Does |
|---|---|---|
| `start()` | 28 | Called once by `init()`. Constants, registers the game's callback `on_zombie_ai_killed`, starts `cvp_keep_our_points_change_installed()` |
| `cvp_on_zombie_killed( kia_params )` | 52 | Runs before the game's own kill callback (log). For a melee kill by a player: notes in `level.cvp_melee_kill_...` the time, the player, critical, 10-point kind, special / elite / boss. Logs the kill |
| `cvp_is_ten_point_kind()` | 84 | `self.kiastring` is one of the four mission kinds the game always pays 10 for |
| `cvp_is_special_elite_or_boss()` | 99 | `self.aicategory` is `special`, `elite`, `hvt` or `boss` (their own amounts, 250 and up) |
| `cvp_has_melee_macchiato()` | 108 | Log only: asks the game whether the player has the Melee Macchiato augment |
| `cvp_points_multiplier()` | 119 | `self.zombie_point_scalar`, 1 while undefined (before the first Double Points) |
| `cvp_text_if_text( value )` | 130 | Log only: text as it is, a hash never joined to text |
| `cvp_keep_our_points_change_installed()` | 159 | Puts ours in the slot (saving what was there as the earlier one), then every second `cvp_put_ours_back_if_replaced()`; stops after 5 put-backs |
| `cvp_put_ours_back_if_replaced()` | 182 | Reads the slot into a level field (twice if the first read is empty). A function that is not ours: it becomes the earlier one and ours goes back on top. Never acts on an empty read |
| `cvp_points_change( score_event_info, points )` | 208 | The function in the slot. Adds the 20 if `cvp_is_critical_melee_kill_to_raise()`, then calls the earlier function (the map's) with that amount. A guard stops it from going round more than once |
| `cvp_is_melee_event( score_event_info )` | 245 | `smeansofdeath` is `MOD_MELEE` |
| `cvp_is_critical_melee_kill_to_raise( score_event_info, points )` | 257 | All must hold: a melee kill noted by our callback for this player in this same moment; critical; not a 10-point kind, not special / elite / boss; the amount is at least 130 times Double Points |

## Functions: `cursed_vanilla_plus_power_up_gums.gsc`

Six GobbleGums start a power-up at once in Black Ops 7. Each GobbleGum is an entry `level.bgb[ "<name>" ]`
whose field `var_eeaed1eb223197cd` is the function the game runs on the player when it is used. We put our
own function there; it calls the game's Black Ops 6 drop (the shared function `"bgb"` / `hash_6a2d092be9b7041e`),
which puts the power-up on a safe spot in front of the player, or starts it at once if there is none.
Not every entry exists when the match starts (Who's Keeping Score and Power Keg come about 1 s later), so we
look every second for the whole match.

| Function | Line | Does |
|---|---|---|
| `start()` | 31 | Called once by `init()` in every Zombies mode; acts if `level.cvp_power_up_gums_drop_in_front` is 1. Constants, starts `cvp_keep_power_up_gums_changed()`, registers `on_gobblegum_activated` for the log |
| `cvp_keep_power_up_gums_changed()` | 49 | Logs which of the six exist at the start. Then every second: reads the drop function (into a level field) and calls `cvp_change_gum_if_there()` for each of the six |
| `cvp_gum_exists( gum_name )` | 81 | The entry is there and holds a function |
| `cvp_change_gum_if_there( gum_name, our_use )` | 91 | Saves the game's function and puts ours in, if the entry is there and still holds the game's own function. If something else changed it after us (the Z-Tron arcade game), leaves it alone and logs it once |
| `cvp_use_kill_joy()` ... `cvp_use_immolation_liquidation()` | 116 to 141 | One per GobbleGum, because the game calls them without a name: `cvp_drop_power_up( <GobbleGum>, <power-up> )` |
| `cvp_drop_power_up( gum_name, power_up )` | 146 | Calls the drop (no place, "safe" on) and logs it. Without the drop: the game's own function, so a GobbleGum is never lost |
| `cvp_on_gum_used( params )` | 163 | Log only: every GobbleGum the game starts, by name |

## Functions: `cursed_vanilla_plus_bo6_build_reticles.gsc`

The match half of the reticles, in every Zombies mode. Kronos gives every BO6 build the reticle "none" and skips the `@r`
entries our menu file writes, so we write them into the builds (`favoriteweapons`), the way Kronos does with the camo.
The game builds the weapon you start with from the loadout; we swap that one for the build as soon as the builds
are there (about 4 seconds in). Settings: `level.cvp_bo6_build_reticles`, `level.cvp_bo6_starting_weapon_reticle`. Log lines: `RETICLE ...`. The loops keep their counters in `level.` fields and use no `foreach` (see the armor rules).

| Function | Does |
|---|---|
| `start()` | Called once by `init()`: constants, starts the loop |
| `cvp_read_reticles_if_changed()`, `cvp_read_reticles()`, `cvp_read_entry( entry )`, `cvp_setting_text( index )` | Read the `@r` entries of Kronos's 40 settings, again when they change |
| `cvp_keep_reticles_on_builds()`, `cvp_put_reticles_on_all_players()`, `cvp_put_reticles_on_builds()` | Every second (four times a second in the first 10 seconds): all players, all builds with a reticle |
| `cvp_put_reticle_on_build( weapon_mp_name )` | Writes the reticle into the build, nothing more |
| `cvp_check_starting_weapon()` | At every check, per player: waits for the builds, then swaps the starting weapon once per match |
| `cvp_find_starting_weapon()` | The first weapon you carry that has a saved reticle, in hand or not |
| `cvp_swap_starting_weapon()` | Takes the weapon and gives the build, with its ammo and rarity, as the game does in Hornet's Easter egg "roll" |
| `cvp_reason_not_to_swap( old_weapon, new_weapon )` | Leaves it alone when more than the reticle would change: charm, stickers, fewer attachments, akimbo, Pack-a-Punched |
| `cvp_is_usable_weapon( candidate_weapon )` | Helper |

## Functions: `cursed_vanilla_plus_weapon_pickup_builds.gsc`

Every pickup of a weapon runs `item_weapon::function_5be1bc100827adc7` on the player. Before it gives the weapon, it asks
the shared function `"favorite_builds"` / `hash_b2236b923c23b575` ( item, weapon ) and goes on with the item and weapon it gets
back. The game leaves that slot empty; we fill it. Pack-a-Punch level, rarity and ammo are put on the weapon after
that, from the item. A weapon knocked out of the Mystery Box lies there with no camo and random attachments
(seen in the log), so the player gets their full build instead. In every Zombies mode.

| Function | Line | Does |
|---|---|---|
| `start()` | 45 | Called once by `init()` in every Zombies mode, if `level.cvp_picked_up_weapons_use_zombie_build` is 1. Keeps a function another mod put in the slot (we call it first), puts ours in, logs it |
| `cvp_on_weapon_pickup( item, weapon )` | 63 | The slot function (`self` = player). Logs the pickup, asks `cvp_reason_to_leave_alone()`, builds the full build with `level.cvp_build_with_zombie_build_function` (the game's own build call if that is missing), and gives it back unless it could not be made, is already the weapon, or has an Easter egg charm. Always returns `[ item, weapon ]`: the game uses both |
| `cvp_reason_to_leave_alone( item, weapon )` | 136 | Why a weapon stays as it is: no build (Wonder Weapons have none), quest weapon, Ruby relic weapon, not a dropped weapon (a quest's or a wall-buy's), from the Pack-a-Punch machine, Pack-a-Punched, carousel weapon, Easter egg charm. `undefined` = it may get the build |
| `cvp_has_easter_egg_charm( weapon )` | 180 | The weapon has one of the four charms the Hornet Easter egg "roll" counts |
| `cvp_log_pickup( item, weapon )` | 198 | Log only: one line with what the weapon on the ground carries |
| `cvp_value_text( value )` | 240 | Text for the log: only text and numbers are written out, never a hashed name |

## Functions: `cursed_vanilla_plus_box_wonder_weapons.gsc`

The Mystery Box leaves the map's own Wonder Weapon out while one switch is on, `level.var_20cf5eda0c956d52`
(set with `magicbox::function_2e49cd8681e36211( 1 or 0 )`): then its Wonder Weapon roll uses the general list (Ray
Guns) and the spin leaves the map's weapon out. Every map's Wonder Weapon quest turns it on about 1 s into the
match and off when the quest is done. We turn it off again whenever it is on, with the game's own function. The
box's limits (how many of a weapon may exist at once) stay the game's: none blocks a map's own weapon. In every
Zombies mode. In Survival the other way round: the switch is kept **on**, so the box gives only the Ray Guns; not with
Mister Peeks Mayhem on (`cvp_mister_peeks_mayhem::is_on()`, asked every second).

Also, in the Cursed modes only: the box gives the same weapons as in the standard mode. Cursed has its own box,
whose weapon list is the standard one plus the Ballistic Knife. The box reads its list from
`level.var_54989577c4e434aa` at every spin; we put the standard list in, `level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist`.

| Function | Line | Does |
|---|---|---|
| `use_standard_weapon_list()` | 55 | Called once by `init()` in the Cursed modes. Sets its constant and, if `level.cvp_box_same_weapons_as_standard` is 1, starts the list watch |
| `cvp_keep_standard_weapon_list()` | 67 | Every second, the whole match: once the box's list and the standard one are there, logs whether they are the same (once), and puts the standard one in whenever the box's is another |
| `start()` | 95 | Called once by `init()` in every Zombies mode, if `level.cvp_box_map_wonder_weapons` is 1. Sets the constants, notes whether this is Survival (with `level.cvp_box_survival_only_ray_guns` on) and starts the watch |
| `cvp_watch_the_box()` | 122 | Every second, the whole match: Ray Guns only = Survival and not Mister Peeks Mayhem (logged when it changes); turns the switch off when it is on (with Ray Guns only: on when it is off), logs each time, and logs the switch and the limits when they change |
| `cvp_limits_text()` | 173 | Log only: every box limit as `<weapon>=<in use>/<limit>` |
| `cvp_weapon_label( item_entry )` | 194 | Log only: the name of a map's own Wonder Weapon entry (`zm_sat_item_weapon_ww_<map>`), else `other` |
| `cvp_value_text( value )` | 224 | Text for the log: only text and numbers are written out, never a hashed name |

## Functions: `cursed_vanilla_plus_rogue_run_unlocks.gsc`

How Rogue Run keeps its upgrades: `docs/NOTES.md`, "The permanent upgrades of Rogue Run".

| Function | Does |
|---|---|
| `start()` | Called once by `init()` in Rogue Run; acts if `level.cvp_rogue_run_all_upgrades` is 1. The eight names, the callbacks and the thread below |
| `cvp_on_player_connect( params )` | A player joins: `cvp_own_all_upgrades()`, and a log line |
| `cvp_own_all_upgrades()` | Writes 1 for all eight in the game's own list on the player |
| `cvp_count_owned_upgrades()` | How many of the eight are owned, for the log |
| `cvp_stop_achievement_check()`, `cvp_clear_achievement_numbers()` | Waits for the game's list of upgrades and sets their achievement numbers to 0, so no answer can lock one again |
| `cvp_on_player_spawned( params )`, `cvp_log_upgrades_later()` | Log only: how many are owned 15 s after a spawn |

## Functions: `cursed_vanilla_plus_armor_title_post.lua`

Runs during the match. Catches the purchase prompt when the game builds it, and
every 50 ms checks whether its title is the level 1 pickup text. If so it writes
the game's level 2 title with "II" changed to "I". When anything fails the prompt
says "Armor Vest: Lv1.".

| Function | Does |
|---|---|
| `log_once( message )` | Passes a line to the shared log, once per message |
| `to_hash`, `get_field`, `call_method`, `is_name`, `keep_all_results` | Helpers: read or call game things without ever throwing |
| `hook_widget_builder()` | Wraps `MenuBuilder.BuildRegisteredType` and keeps the prompt's `text` part |
| `read_title_source()` | The hash of the title the prompt shows |
| `make_level_1_title()` | Level 2 title with "II" changed to "I"; nothing in a language that doesn't write "II" |
| `show_level_1_title()` | Writes the title when needed |
| `state.stop()` | Undoes the wrapper when the file is loaded again |

## Functions: `cursed_vanilla_plus_debug_log.gsc`

Called from the main file as `cvp_debug_log::<name>`. The private ones are
only used inside this file.

| Function | Line | Does |
|---|---|---|
| `start_if_enabled()` | 15 | Called once by `init()`. Sets the log constants and an empty log; if `level.cvp_debug` is on, registers the Pack-a-Punch callback and starts the saving thread |
| `add_line( message )` | 33 | Adds `"t<ms> <message>"` to `level.cvp_log_lines` (max 200 lines) |
| `on_pack_a_punch( params )` | 46 | private. Logs the weapon, PaP level and its attachment list |
| `log_pack_a_punch_after_callbacks( params )` | 57 | private. One frame later logs the list again, after every PaP callback ran |
| `save_every_second()` | 69 | private. Every second, if there are unsaved lines: writes `count` and `l000`.. to store `cursed_vanilla_plus`, file `debug_<gametype>` |
| `pad_to_three_digits( number )` | 90 | private. `7` → `"007"` (keys sort in order) |
| `to_text( value )` | 108 | Any value → text (`undefined`, `[array n]`) |
| `list_to_text( list )` | 122 | Array → `"a,b,c,"`, skipping `"none"` |

## Functions: `cursed_vanilla_plus_menu_loadout_post.lua`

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

State (the `state` table, also the global `CursedVanillaPlusMenu`):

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

## Functions: `cursed_vanilla_plus_menu_fix_runner_post.lua`

A menu fix changes what one game function answers. Each fix file puts a table in the global
`CursedVanillaPlusMenuFixes`, under its name. This file hooks them all. So a new menu fix is
one small file with its settings and its change, and nothing about hooks.

It does not run the fixes one after the other. At game start it connects each fix to its own game
function, and from then on a fix only runs when the game calls that function:

```
game start   the fix files put themselves in CursedVanillaPlusMenuFixes
             the runner wraps the game function of each one ("ready" in the log)
later        you open Map Selection     -> the game asks for its maps      -> map order
             you open the operators     -> the game asks for its operators -> operators
             you open Camos             -> the game builds its tiles       -> camo categories
                                        -> just before the tab is built    -> camo order
             back from a camo category  -> just before the tab function    -> camo order (open tab)
             (operator screen)          -> the game builds its tiles       -> operator backgrounds
```

| Field of a fix | Meaning |
|---|---|
| `module_name` | The game module the function is in, such as `Lobby` |
| `function_hash` or `function_name` | The name of the function: as a hash, or as text for the few that have one |
| `only_for` | Optional hash. Calls with another first argument are left alone; needed for functions the game uses everywhere |
| `change_answers( answers, log_line, ... )` | Optional. Changes the list `answers`, which holds all the function returned. `...` is what the game gave the function |
| `before_call( log_line, ... )` | Optional. Runs just before the game function, with what the game gave it |
| `own_answer( log_line, ... )` | Optional. When it returns something, the game gets that and its own function is not called |
| `game_hash` | Filled in by the runner, see below |

| Function | Does |
|---|---|
| `game_hash( kind, name )` | The game's hash of a name: `PushXHash` for functions, `PushXHashAsset` for files. Fixes get it as `fix.game_hash` |
| `new_log( fix_name )` | A log function that writes each message once; the game asks for its lists many times |
| `hook_fix( fix_name, fix, log_line )` | Wraps the game function. The fix changes a copy of the answers, so a failing fix changes nothing |
| `keep_trying_to_hook()` | Tries again until the game's modules exist. Always looks twice: a fix may load after this file |
| `state.stop()` | Undoes everything when the file is loaded again |

Rules to keep:

1. **Wrap once, never again.** Kronos wraps some of the same functions and goes back on top
   whenever it sees another wrapper there. Two parts doing that would never stop.
2. **Look the fix up on every call.** Its file may have been loaded again in the meantime.
3. **Step aside.** An error in a fix, or a game function that is gone, means the game's own answer.
   The function is looked for during 2 minutes; then the log says "gave up" and what was missing.

## Functions: `cursed_vanilla_plus_menu_cvp_options_post.lua`

Test build of the OpenSpec change `start-without-armor-switch`: the armor option works, the HUD option does nothing yet.
The page is the game's own settings screen. It asks the `OPTIONS` module for its pages and for the data of each row;
while our page is open we answer with ours. A new option is one line in `OPTION_ROWS`.

| Function | Does |
|---|---|
| `find_entry( entry )`, `is_on( option )` | Looks an option up in Kronos's BO6 build settings (`kronos_bo6_zmb`..`39`); `is_on` takes a change that still waits first |
| `are_settings_loaded()` | True once Kronos has filled its settings, or after 5 seconds in the lobby without any |
| `remember( option, value )` | Changes only our own entry there, and tells Kronos to read its settings again |
| `remember_wanted()` | Writes the changes in `shared.wanted` once the settings are loaded; tries again when the game refuses |
| `log_loaded_options()` | Log, once: what the options were |
| `game_table( fields )` | Turns our fields into a table the settings screen can read |
| `new_page()`, `page_groups()`, `row_data( option )` | The page, its one group of rows, and one row with its name, description, and how to read and change it |
| `open_page( player )` | Keeps what the settings screen remembers, then opens it at our page |
| `check_page()` | Timer: notices that the page was closed, and calls `put_back_memory` |
| `build_button( player )` | The CVP OPTIONS button: the game's own button of LOADOUT and AUGMENTS, at our size and with our text |
| `link_button()` | Controller: up from SELECT MATCH goes to our button, down goes back |

## Functions: `cursed_vanilla_plus_menu_operators_post.lua`

The game function `OPERATOR[0xf984b15da88608ac]` returns the operators of the operator select
screen and how many are unlocked. We leave the hidden ones out, lower that count, and put
the rest in our own order. With a hidden operator equipped, the game should put the focus on the
first tile (read in the code, not tried).

| Name | Meaning |
|---|---|
| `HIDDEN_OPERATORS` | Setting. The loot ids to hide; not places, those change when operators are added |
| `OPERATOR_ORDER` | Setting. The order of the screen, by loot id: the user's own choice, also in `docs/OPERATOR_ORDER.md`. Keep the two the same |
| `SORT_OTHER_OPERATORS` | Setting. For operators not in `OPERATOR_ORDER`: `true` sorts them by name, BlackCell last; `false` keeps the game's order |
| `LOG_OPERATOR_LIST` | Setting. `true` logs every operator as the screen shows it: place (shuffle tile = 1), name, loot id and number of skins, to find a loot id |
| `skin_count( operator, controller )` | How many skins an operator has, as the game counts them on the tile |
| `log_operators( operators, log_line, controller )` | Writes our finished list, once |
| `leave_out_hidden( operators )` | The list without the hidden ones, and how many of those were unlocked |
| `readable_name( operator )` | The name in the player's language, in capitals; empty if the game has none |
| `is_blackcell( operator )` | Asks the game's own check, the one that also colours the tile |
| `sort_by_name( operators, log_line )` | The others by name, BlackCell last. Same name: the game's order. Writes the names to the log |
| `put_in_our_order( operators, log_line )` | `OPERATOR_ORDER` first, then the others. One of the list that is not there is skipped |

## Functions: `cursed_vanilla_plus_menu_operator_backgrounds_post.lua`

Every operator tile (widget `0x830b559187400e41`) has a crew image (part `0x3281713f79b37c0c`) behind the
operator's picture. The game shows it only for operators made for this game, the Zombies crew: the tile
function `0x5bd0e218f082370c` decides, each time the tile gets an operator. That image is the purple
background and an animated effect in one. `crew` shows that image (the user's choice); `plain` puts a colour of our own
under the picture instead, for the background without the effect. We wrap that tile function on every tile the game builds
(`MenuBuilder.BuildRegisteredType`, only for that widget); the screen reuses its tiles while you scroll,
so it runs again for every operator a tile gets.

| Name | Meaning |
|---|---|
| `BACKGROUND_OPERATORS` | Setting. `[loot id] = "plain"` (only our colour) or `"crew"` (the game's crew image, with its effect) |
| `PLAIN_BACKGROUND_COLOR` | Setting. `{ r, g, b }` from 0 to 1. The screen shows it about 1.5 times as bright |
| `plain_background_of( tile )` | Our background, made once per tile, under the picture (`addElementBefore`) |
| `give_background( tile, log_line )` | After the game's choice: the look for the operator the tile shows now (`tile._operatorLootID`); hides ours again for any other |
## Functions: `cursed_vanilla_plus_menu_camo_categories_post.lua`

The Camos screen uses its tile widgets again while you scroll. The BlackCell look hides the name,
paints it yellow, shows the logo and changes the frame, and the game never undoes that when the
widget gets a normal tile. BO6 was the one that got the old BlackCell widget. We add a watcher to
every camo tile the game builds (`MenuBuilder.BuildRegisteredType`, only for that widget).

| Function | Does |
|---|---|
| `key( hash )` | The game's hash of a function or field name |
| `undo_premium_look( tile, controller )` | Name visible and in its normal colour, logo hidden, frame normal |
| `tile_name( tile, controller )` | The name the tile shows, for the log |
| `on_new_tile( is_premium )` | The watcher. Undoes the look when a normal tile follows a premium one (or the first time, when we can't know) |

Rule to keep: **don't hook the function that builds the list of tiles**
(`WEAPON_CAMO_CATEGORY[0x5edef36c87c43df4]`). Kronos wraps it to add its own tiles, and does it again
when it finds another wrapper on top: its tiles could then be there twice.

## Functions: `cursed_vanilla_plus_menu_camo_order_post.lua`

When the Camos tab opens, the game fills the tile list `WEAPON_CAMO_CATEGORY[0x2931b7f8ff93f2af]` (Unlocked,
then its categories), Kronos adds MWII, MWIII, BO6 and BO7 Cut Content at the end, and the tab is shown. We
change that list in place just before the tab shows: two runner fixes call the same step, `camo order` before the tab
`0x362dd8d6deed5589` is built, and `camo order (open tab)` before `TAB[0xe48c3b2eb6514028]`, which keeps the open tab
when you come back from a category (the game fills the list again then). Then four game functions that turn a
tile's number into its category answer from our note, while the screen shows our list. Kronos wraps the
tile-number function too, so each time the tab shows we put ours back on top if needed (`keep_on_top`), outside
the runner.

| Name | Meaning |
|---|---|
| `TILE_ORDER` | Setting. The categories after Unlocked in reading order: the game's by their `ref` (`event`, `special`...), Kronos's and ours by their tile name |
| `READ_ACROSS_ROWS`, `ROWS` | Setting. The screen fills its 2 rows column by column; `true` places the tiles so `TILE_ORDER` reads across the rows |
| `PAP_CAMO_NAMES`, `LAST_PAP_CAMO_NAMES` | Setting. Lua patterns on the camo's name in the game files: to BO7 PAP, and last in it |
| `LOG_CAMO_TILES` | Setting. `true` logs the split and the finished list |
| `PAP_CATEGORY` | BO7 PAP's category: a table of our own (global, so a reloaded file keeps the same one) |
| `screen` | What the screen shows now: our list, the tiles before category number 1, number -> category, the reading order, positions, Kronos's BO7 Cut Content category |
| `shows_our_list()` | True while the game's tile list is still the one we put in order |
| `split_camos( camos, get_camo )` | Kronos's camos as BO7 Cut and BO7 PAP, the last ones moved to the end |
| `count_text( kronos_text, owned, total )` | Kronos's coloured "44/44" with our numbers |
| `make_tile( kronos_tile, name, category, camos, controller )` | A tile like Kronos's: preview of 5, counts, its command |
| `put_tiles_in_order( controller, log_line )` | Splits the tile, orders the list, writes it back into the game's table, fills `screen` |
| `category_at( previous )` | Our `WEAPON_CAMO_CATEGORY[0x9a9d38f26b83d305]`: tile number -> its category |
| `neighbour_category( previous, step )` | Our arrows (`0xe3f525aa32807849` back, `0x3b7ace65b86ba5d5` on): through every category in reading order, round at the ends |
| `show_category_camos( previous, log_line )` | Our `WEAPON_CAMO[0xcc8ead9ead6e2a32]`: BO7 Cut and BO7 PAP get Kronos's camos, then `keep_camos_of` keeps the right ones and sets the grid's count |
| `keep_on_top( module_name, function_hash, make_ours, log_line )` | Puts our function on top unless it is already |
| `before_the_tab_shows( log_line, controller )` | The step both fixes run |

## Functions: `cursed_vanilla_plus_menu_map_order_post.lua`

The game function `Lobby[0x0abec982187838da]` builds the rows of the Map Selection screen for
the mode you picked. We wrap it and change the order of the rows it returns. The order lists at
the top (`MAP_NAME_ORDER`, `SURVIVAL_CARD_ORDER`, `ROGUE_RUN_CARD_ORDER`) are the only thing to
edit for another order. Log lines: `[cvp] map order: ...`, with the game's list and ours.

| Function | Does |
|---|---|
| `read_row_detail( row, detail_name, controller )` | A row's `mapName` or `playMenuRef` (its card) |
| `place_in_order( order, wanted_name )` | Place of a name in an order list, or nil. Accepts text and hashes |
| `put_in_order( rows, order, detail_name, controller )` | The rows we know swap places among themselves, the others stay. Nil when fewer than two are known, or when two rows are the same |
| `describe_rows( rows, controller )` | The list as text, for the log |
| `fix.change_answers( answers, log_line, controller )` | Tries the card orders, then the map names |

Rule to keep: **only change the order of the rows, never the playlist data under them.** Kronos
looks maps up there by position; moving them could start the wrong map. A row carries its own playlist.

## Functions: `cursed_vanilla_plus_self_revive_icon_post.lua`

Runs during the match, and only acts when our script has set the dvar
`cvp_self_revive_icon_on_portrait` to 1 (setting
`level.cvp_self_revive_icon_on_portrait`; shows where `allows_our_hud()` says yes). The game still
decides when the icon shows.

The card's scale is unknown and the game moves the icon back when its state
changes. So every 50 ms the file measures the cross and the portrait on the
screen, and corrects the icon's place until it fits.

| Function | Does |
|---|---|
| `log_line( message )` | Passes a line to the shared log, at most 20 per match |
| `to_hash`, `get_field`, `call_method`, `keep_all_results` | Helpers: read or call game things without ever throwing |
| `measure( widget )` | Where a widget really is on the screen, or nothing while it isn't |
| `is_same_rectangle`, `distance_between`, `describe` | Compare two such rectangles; write one in the log |
| `remember_card( card )`, `portrait_picture( portrait )` | Keeps the new player card, its cross and its portrait |
| `remember_teammate_card( card )`, `measure_teammate_cards()` | Log only: where the game puts the cross on a teammate's card |
| `hook_widget_builder()` | Wraps `MenuBuilder.BuildRegisteredType` to catch the cards |
| `read_switch()` | Reads the dvar |
| `put_icon( place )` | Moves and scales the icon, counted from the card's top left corner |
| `wanted_rectangle( portrait )` | The portrait's bottom right corner, with `CROSS_SIZE` and `CROSS_OVERHANG` |
| `remember_game_place()`, `put_back()` | Note the icon's own place and scale before we move it; give it back when switched off |
| `keep_cross_on_portrait()` | One check: put back, correct, or leave alone |
| `state.stop()` | Undoes the wrapper when the file is loaded again |

Look settings at the top of the file: `CROSS_SIZE` (part of the portrait's width)
and `CROSS_OVERHANG` (how much of the cross sticks out of the corner).

## Functions: `cursed_vanilla_plus_gobblegum_hud_post.lua`

Two GobbleGum fixes, in every Zombies mode and with every HUD theme; in standard, Survival and Rogue Run with the HUD option off
(dvar `cvp_game_hud` = 1, `wants_game_hud()`) only the frame, and `show_all_again()` gives hidden slots back. The file catches two widgets when the
game builds them (`MenuBuilder.BuildRegisteredType`): the slot list on the match HUD (`ZMGobbleGumModalList`)
and the START :: EQUIPPED frame (`GobbleGumStartEquipped`). Every 100 ms it hides empty slots and centres
each frame on the first three GobbleGums of its row, and its START :: EQUIPPED text (`0x00c5df7b7eff8b6a`, a sibling of the frame) above them.

| Function | Does |
|---|---|
| `log_line( message )` | Passes a line to the shared log, at most 200 per match. Lines from before the log file is loaded wait for it |
| `to_hash`, `get_field`, `call_method`, `keep_all_results` | Helpers: read or call game things without ever throwing |
| `measure( widget )`, `describe( rectangle )` | Where a widget really is on the screen; write it in the log |
| `move_on_screen( widget, rectangle, distance, distance_down )` | Moves a widget by screen pixels: scales the distance to its own units first (the screen may scale it). False when it has no usable place |
| `place_label( entry, parent, first_three, frame_rectangle )` | Centres the START :: EQUIPPED text on the first three GobbleGums (so above the second) with its bottom `LABEL_GAP_ABOVE_FRAME` above the frame. The game centres it on the frame's first place, so it stayed behind and the tail of the Q reached inside the frame. Gives up after 20 moves in a row |
| `children_of( widget )`, `keep( list, entry )` | A widget's children in order; keep at most 6 caught widgets of a kind |
| `hook_widget_builder()` | Wraps `MenuBuilder.BuildRegisteredType` to catch the slot list (with its player) and the frames |
| `slot_has_gobblegum( slot, player )` | true / false / nil (can't tell). Asks the game's own check (`GOBBLEGUM`, `0xc1dbbf2e5176f527`), else compares the slot's GobbleGum with the game's "no GobbleGum" value |
| `hide( widget )`, `show( widget )` | Make a slot or prompt see-through (its own alpha kept first, also 0, set again every check); give that alpha back |
| `hide_empty_slots()` | Every check: hides each empty slot and shows a slot that has a GobbleGum again; slots are never moved. When every slot is empty, also hides the "Open" prompt (`0x5f77d88236631736`). The D-pad up / down hint beside the slots (`0xbd508949ec3104f9`) is never touched: the game shows it only while the menu is open |
| `centre_frame( entry )` | Measures the frame and the first three GobbleGums (sorted from left to right). Calls `place_label` first. More than 1.5 off: moves the frame by the difference, side to side and up and down, with `move_on_screen`. Gives up after 20 moves in a row |
| `all_slots_empty( player )` | The player's newest slot list has slots, and every one is empty |
| `is_open_press_to_block( layer, event )` | A D-pad left press, the GobbleGum menu closed, every slot empty: logs it and says skip the menu |
| `hook_open_button()` | Wraps `LUI.GobbleGumLayer.TrapsInput`, where the game opens the menu on D-pad left without asking whether you have a GobbleGum (its keyboard key does ask). That one press skips the game's function and gets `false` (not the HUD's), so it reaches the weapon: select fire, a double tap inspects. `true` would take it from the weapon too (2026-12-16). Everything else, the release too, goes to the game |
| `state.stop()` | Undoes both wrappers and shows hidden slots again when the file is loaded again |

Settings at the top of the file: `HIDE_EMPTY_SLOTS`, `HIDE_OPEN_PROMPT_WHEN_ALL_EMPTY` (needs the first), `BLOCK_OPEN_WHEN_ALL_EMPTY`, `CENTRE_FRAME_ON_FIRST_THREE`, `CENTRE_LABEL_ON_FIRST_THREE` and `LABEL_GAP_ABOVE_FRAME`.

## Functions: `cursed_vanilla_plus_weapon_slot_numerals_post.lua`

The Roman numeral boxes beside the ammo (I, II, and III with Mule Kick), in every Zombies mode, whatever the HUD option says, and with every HUD theme,
while our script has set the dvar `cvp_bright_weapon_slot_numerals` to 1 (setting `level.cvp_bright_weapon_slot_numerals`).
The game's widget `HudActiveWeapon` (`0x9caf71225181fa24`) draws each box as three parts: the box in the rarity colour
at 40 percent, the numeral, and a small piece in the full rarity colour on the box's left edge. The game shows box III's
piece (`0xcc78ab6175bb65bb`) but hides those of boxes I (`0x103cc972c3535ea9`) and II (`0x6e181d2f481b0b91`): each
follows a different setting. So box III looked brighter (found with the HUD numeral diagnostic, now `tools/ui_inspector`, 2026-12-17). We only make
the two pieces visible; the game still colours them and fades them with the selected box.

| Function | Does |
|---|---|
| `log_line`, `to_hash`, `get_field`, `call_method`, `keep_all_results` | The same helpers as in the GobbleGum HUD file (at most 100 lines) |
| `read_switch()` | true while the dvar is 1 |
| `describe( part )` | "shown 1.00", "hidden" or "-", for the log |
| `hook_widget_builder()` | Wraps `MenuBuilder.BuildRegisteredType` to catch `HudActiveWeapon` (at most 6 kept) |
| `brighten( entry )` | Every 100 ms: the piece of box I and of box II is visible exactly while its numeral (`0x2404156586a83911`, `0xf771aff3d07c0099`) is: no weapon in that slot, no piece. Logs when a piece shows or hides |
| `undo()` | Switched off (another mode, or the file loaded again): hides the pieces we showed |
| `state.stop()` | Undoes the wrapper and the pieces when the file is loaded again |

## Functions: `cursed_vanilla_plus_area_name_post.lua`

Hides the compass at the top of the screen, except the name of the area. Runs
only while our script has set the dvar `cvp_show_only_area_name` to 1 (setting
`level.cvp_show_only_area_name`; shows where `allows_our_hud()` says yes). The name is a text inside
the compass, so the file hides everything around it, part by part, every 50 ms:
the game's animations can show a part again. It moves the name up, shows it for
5 seconds when you enter another area, then fades it out. The game fills in the
name and its color. Settings at the top of the file: `SECONDS_VISIBLE` (0 = always),
`DISTANCE_FROM_TOP`, `FADE_IN_MS`, `FADE_OUT_MS`.
The two pictures the HUD theme fills (purple lightning, for example) show and fade
with the name, smaller and behind it: `THEME_EFFECT_SIZE` (0 = none),
`THEME_EFFECT_BELOW_NAME`. When switched off, everything is put back the way the game had it. Log lines: `[cvp] area name: ...`, at most 60 per game start.

| Function | Does |
|---|---|
| `log_line`, `to_hash`, `get_field`, `call_method`, `keep_all_results` | As in the self-revive icon file |
| `measure( widget )`, `describe( rectangle )` | Where a widget is on the screen; the same as text for the log |
| `hook_widget_builder()` | Wraps `MenuBuilder.BuildRegisteredType` to catch the compass |
| `remember_compass( widget )` | Keeps a new compass |
| `read_switch()` | Reads the dvar our script sets, every second |
| `remember_alpha( hidden_parts, part )` | Notes how solid the game had a part before we hide it (the most solid value seen) |
| `hide_parts_except( widget, parts_to_keep, hidden_parts )` | Goes through everything directly inside the widget and makes it see-through, except the parts to keep |
| `put_back( compass )` | Gives the compass back to the game: alphas, places, and no fade of ours left |
| `new_item( title, widget, ... )`, `find_items( compass, heading )` | The things we move and show: the name and the theme pictures, with their boxes |
| `wanted_middle( item, rectangle )` | Where the middle of an item should be on the screen |
| `keep_in_place( item )` | Moves an item and corrects its place until it fits, then repeats it |
| `start_showing( compass )` | Starts the 5 seconds, then the fade. A newer name cancels the older wait |
| `start_showing_when_area_changes( compass )` | Compares the text with the area shown last |
| `update_item( compass, item )` | Places an item, and shows or hides it as the phase says (visible, fading, hidden) |
| `show_only_area_name( compass )` | Hides the rest of the compass and the heading, then all of the above |
| `update_compasses()` | Every 50 ms: the above for each compass on the screen; forgets closed ones |
| `state.stop()` | Takes our wrapper out again when the file is loaded a second time |

## Functions: `cursed_vanilla_plus_menu_operator_tabs_post.lua`

Splits the operator grid in two tabs, BO7 and BO6, when Kronos's BO6 Operators setting adds BO6 operators.
A BO7 operator has the field `lootIndex`, a BO6 one has none. The screen (SoloOperatorSelect
`0x6f5877a0229c03a2`) keeps its list in `_operators`; we keep the whole list and give the screen only the open
tab's part, then redraw its grid (`SetNumRows`, `SetNumChildren`, `RefreshContent`). The order stays the one of
`cursed_vanilla_plus_menu_operators_post.lua`. Opens on the tab of the equipped operator; no BO6 operator, no tabs. Where the game's own
tab row is on (Multiplayer, Warzone), it stands aside. Hooks through the fix runner: the screen's build, and the
skin screen's (ItemDetails), so backing out of a BO6 operator's skins comes back to the BO6 tab and that operator.
Settings at the top: the header's place and size, the tab pictures, colours, and how far the right stick must go.
Offline test: `test_operator_tabs.lua` (53 checks). Log lines: `[cvp] operator tabs: ...`.

| Function | Does |
|---|---|
| `key( hash )`, `game_function( module, hash )` | A game name as the game's tables use it; a game function by module and hash |
| `is_bo6( operator )`, `has_bo6( operators )`, `operators_of_tab( operators, tab )` | Which game an operator is from; whether a list has BO6 ones; the part of the list for a tab |
| `shuffle_tiles( screen )` | How many tiles the grid has before the first operator (the shuffle tile) |
| `new_text(...)`, `tab_left( tab )`, `draw_tab_text( button, tab )` | The tab's look without its picture: "BO" in white and the number in its colour |
| `build_tab(...)`, `build_header( screen, log_line )` | The header: the stick icon, two clickable tabs and the line under the open one |
| `show_chosen_tab( header, tab )`, `show_stick_icon( screen, state )` | Highlights the open tab; shows the stick icon only while a gamepad is in use |
| `redraw_grid( screen, state, operators, first_time )`, `place_of( wanted )` | Gives the grid the open tab's operators and redraws it; finds an operator's tile |
| `show_tab( screen, state, tab, first_time )` | Opens a tab |
| `check_screen()` | Every 150 ms: a new list from the game is kept and cut again |
| `can_switch( screen )`, `on_click( screen, tab )`, `on_stick( screen, event )` | A click on a tab, or a right stick push left or right, switches tabs (once per push) |
| `fix.change_answers`, `details_fix.change_answers` | The two fix runner hooks: the operator screen and its skin screen |

## Functions: `cursed_vanilla_plus_menu_weapon_tabs_post.lua`

Splits each weapon class list (PISTOLS, SHOTGUNS...) of the Zombies loadout in two tabs, BO7 (`sat_` weapons) and
BO6 (`t10_`), when Kronos's Carry Forward adds BO6 weapons. The game fills the list with
`WEAPON[0x651a6c4adce94d00]( picker, controller )`, which hands it to `LOADOUT[0x2a4a8b69a4073ac3]( controller,
list, blueprints )` to show it. Just before that, we cut the list in place to the open tab's weapons and drop
headings with nothing under them; on the BO6 tab all weapons stand under the list's first heading (SEASONAL, or
PROGRESSION in a class without it). A tab switch asks the game to fill the list again. Opens on the tab of the equipped weapon, or on the tab you left when you come back from the Gunsmith (see `opening_tab`); the
open tab stays while switching classes with the bumpers; a class without BO6 weapons has no tabs. In the builds
view (a weapon's builds open) the tabs take no stick and no clicks. While the tabs are shown, the right stick no
longer switches the STATS / MASTERY panel (the picker's gamepad button handler is wrapped); the panel switches by
itself every `SWITCH_PANEL_EVERY_MS` (10 s) instead, as the stick would. Settings as in the operator tabs,
plus `NAME_STARTS`, `LOG_WEAPON_LIST` and `SWITCH_PANEL_EVERY_MS`. The RS prompt beside STATS / MASTERY is hidden then: every part of the picker with that prompt's text (our header left out), on every check, since hiding the named part once was not enough. Offline test: `test_weapon_tabs.lua` (39 checks). Log lines:
`[cvp] weapon tabs: ...`.

| Function | Does |
|---|---|
| `key( hash )`, `game_function( module, hash )` | As in the operator tabs |
| `is_heading( row )`, `weapon_name( row )`, `tab_of( row )` | A heading row (SEASONAL...); a row's weapon name; its tab from the name |
| `has_bo6( list )`, `bo6_rows( list )`, `rows_of_tab( list, tab )` | Whether a list has BO6 weapons; the BO6 rows under one heading; the rows of a tab |
| `text_of( value )`, `log_list( list, log_line )` | Writes a list to the log, weapon by weapon (`LOG_WEAPON_LIST`) |
| `new_text(...)`, `tab_left`, `draw_tab_text`, `build_tab`, `build_header`, `show_chosen_tab`, `show_stick_icon` | The header, as in the operator tabs |
| `game_tabs_on( picker )` | Is the game's own tab row on? Then we stand aside |
| `fill_fix.before_call`, `fill_fix.change_answers` | Around the game's fill: keeps the picker, builds the header, starts the state of a new picker |
| `show_fix.before_call( log_line, controller, list )` | The first time with tabs it asks `opening_tab`. Cuts the list to the open tab just before the game shows it |
| `equipped_tab( picker, controller )` | The tab and name of the equipped weapon: the picker's `_equippedWeapon`, else the loadout |
| `opening_tab( picker, state, scoped )` | The tab a new picker opens on, and why (for the log): the remembered tab (`cvp_open_tab` in the screen's scoped data), the tab you left when the builds are open, the equipped weapon's tab, BO7 |
| `show_tab( picker, state, tab )` | Opens a tab and remembers it: the game fills the list again. On an error the tabs go and the whole list comes back |
| `in_builds_view( picker )`, `can_switch( picker )` | No switching while a weapon's builds are open: the game's own value of the open view (`OPEN_VIEW`), or the focus on the builds list |
| `value_at( path )`, `stick_switches_panel( picker, event )` | A game value by its path; would the game switch STATS / MASTERY on this event? |
| `panel.take_over_stick( picker, state )` | Wraps the picker's gamepad button handler once: a right stick push left or right stops there while the tabs are shown |
| `switch_panel( state )`, `on_screen( picker )`, `panel.count( picker, state )` | Every 10 s, on the weapon list with tabs (not the builds view): STATS / MASTERY to the other side, as the stick would |
| `find_prompts( picker, state )`, `hide_prompt( prompt, hide )`, `panel.show_prompt( picker, state )` | Finds every RS prompt in the picker (again every second) and, while the tabs take the stick, hides it and empties its text, so the game has nothing to fade in. Gives the text back in the builds view and without tabs |
| `on_click( picker, tab )`, `on_stick( picker, event )` | A click or a right stick push switches tabs |
| `check_again()` | Every 150 ms: stick back in the middle, stick icon shown or hidden |

## Functions: `cursed_vanilla_plus_menu_hidden_parts_post.lua`

Hides two parts of the menus, in every mode: the level widget in the top bar (type `0xddc1f7838e9f0e4e`) and the
mode box at the bottom right of the Black Ops 7 main menu (type `0x3a8b7ba4b90a9302`). One fix runner fix per part,
on `MenuBuilder.BuildRegisteredType` with `only_for`. The first top bar can be built before the hook is ready, so
for 3 minutes after start the screen is also searched once a second for these parts, by their id and their
parent's id. The list is `HIDDEN_PARTS`. Offline test: `test_hidden_parts.lua` (8 checks).

| Function | Does |
|---|---|
| `call_method( object, name, ... )` | Calls a widget method if it has it, errors caught |
| `hide( widget )` | Hides a part: not visible, see-through, no mouse |
| `fix.change_answers( answers, log_line )` | Hides the part the game just built |
| `to_hash( name )`, `id_of( widget )` | A name as the game's hash; a widget's id |
| `look_through_screen()`, `look_again()` | Searches the screen for parts built before the hook; again every second until all are found or 3 minutes passed |

## Functions: `cursed_vanilla_plus_ammo_in_circle_post.lua`

With the Aetherium HUD theme, where our HUD shows (`allows_our_hud()`): the weapon corner (`ZMHUDLoadoutWidget`) shows the ammo count
in the circle instead of the gun's picture, the fire mode icons under the circle, the ammo mod and Pack-a-Punch tier on its edge, and the scorestreak icon left of
the I / II boxes. Melee weapons keep the game's look, except those in `MELEE_WITH_AMMO` (the Ballistic Knife). The
numbers are centred by their digit count (the game cannot measure text). The places, confirmed by the user, are
in `docs/NOTES.md`, "The ammo count in the weapon circle". Offline test: `test_ammo_in_circle.lua` (25 checks).
While the corner has the game's look, only the Pack-a-Punch tier moves, opposite the ammo mod icon (`PAP_TIER_MIDDLE_GAME_LOOK`), in every Zombies mode.
Log lines: `[cvp] ammo in circle: ...`.

| Function | Does |
|---|---|
| `log_line`, `to_hash`, `get_field`, `call_method`, `keep_all_results`, `player_number` | As in the self-revive icon file |
| `weapon_in_hands()` | The game name of the weapon in the player's hands |
| `keeps_its_icon( weapon_name )` | A melee weapon without ammo: keeps the game's look |
| `theme_allows()` | Is the Aetherium theme on (`CursedVanillaPlusHudTheme`)? |
| `digits_of( part )` | Digits of a shown number; 2 when the game gives no text |
| `hook_widget_builder()` | Wraps `MenuBuilder.BuildRegisteredType` to keep each weapon corner |
| `show_pictures( entry, shown )` | Hides or shows both copies of the weapon picture |
| `place_ammo_panel( entry, left, top )` | Moves the ammo numbers, and pins the scorestreak icon |
| `ammo_place_in_circle( entry )` | Where the numbers go so their middle is the circle's |
| `is_our_theme()` | Is the Aetherium theme on, whatever the match? |
| `place_tier_in_game_look( entry, opposite_the_ammo_mod )` | The tier opposite the ammo mod, or back where the game has it |
| `place_fire_mode( entry, under_the_circle )` | The fire mode icons under the circle, or back |
| `put_back( entry )`, `update( entry, weapon_name )` | The game's look back; or our look for the weapon in hands |
| `check_now()`, `follow_weapon_switches()`, `check_again()` | Checks at once on a weapon switch (subscribed to the weapon name), and every 100 ms |
| `state.stop()` | Undoes everything when the file is loaded again |

## Functions: `cursed_vanilla_plus_bo6_build_camos_post.lua`

Every 2 s in the menus. The text format of Kronos's settings is at the top of the file and in `docs/NOTES.md`.

| Function | Does |
|---|---|
| `log_once`, `key`, `setting_hash` | Helpers; hashes are made once and kept |
| `read_settings()`, `read_builds( texts )` | The 40 settings, and the same as a list of weapons with their entries |
| `PARTS` | What we add to a build: camo (`@c`) and reticle (`@r`), each with the game function that gives it |
| `read_saved_build( weapon, place, part )` | The camo or reticle the game keeps in a saved build; nil when that place holds another weapon |
| `fix_part( build, part )`, `fix_build( build )` | Adds, changes or removes the entry of one part, or of both; true when something changed |
| `settings_text( builds )`, `write_settings( old, new )` | Shares the builds out over the settings (900 characters each), writes the changed ones and tells Kronos's Lua to read again |
| `check_builds()`, `check_again()` | One round; if the game refuses the text, the old text goes back and the file stops |

## Functions: `cursed_vanilla_plus_boot_into_bo7_post.lua`

Once per game start, when Call of Duty HQ (menu `mainmenu`) is on top and its start-up popups are done, it uses the
game's own launch action for Black Ops 7 (menu `gamemainmenu`). It does nothing with Vega Menu on (Vega does the
same), or when the game is told to start in Multiplayer or Warzone. Coming back to Call of Duty HQ later is left alone.

| Function | Does |
|---|---|
| `log_once`, `to_hash`, `get_field`, `call_function`, `is_name` | Helpers, as in the other Lua files |
| `topmost_menu()` | The menu on top (`LUI.FlowManager.GetTopmostMenu()`) |
| `hq_popups_done( controller )` | Has Call of Duty HQ finished its start-up popups? |
| `forced_to_other_game()` | Is the game told to start in Multiplayer or Warzone? |
| `check_once()`, `check_again()` | Launches Black Ops 7 once, when all of the above allow it |
| `state.stop()` | Stops when the file is loaded again |

## Functions: `cursed_vanilla_plus_hud_theme_post.lua`

Our HUD changes show only in some matches and only with the Aetherium theme. This file checks both: the dvar
`cvp_our_hud`, which `init()` sets for the mode and the HUD option, and which theme is on. It
answers for the self-revive icon, the area name and the ammo in the weapon circle. They ask when the game
builds their widget and then five times a second, in `theme_allows_it()`. Without this file,
or when the theme can't be read, the HUD stays normal. Setting: `ONLY_WITH_AETHERIUM`.
Changing the theme during a match works both ways: leaving Aetherium, each part puts
back what it changed (`put_back`). Log lines: `[cvp] HUD theme: ...`.

| Function | Does |
|---|---|
| `get_field( object, name )` | Reads a field by its name's hash, or nil |
| `read_value( data_source )` | What one of the game's data sources holds for you |
| `read_loot_id()` | The number of the theme that is on (Aetherium: 123282), or nil |
| `is_match_with_our_hud()` | True when the dvar `cvp_our_hud` is 1. Logs a change |
| `hud_theme.is_our_theme()` | True with the Aetherium theme, whatever the match |
| `hud_theme.allows_our_hud()` | True when the three parts may change the HUD. Logs the theme when it changes |

## Functions: `cursed_vanilla_plus_score_feed_post.lua`

The game's own score feed in Directed, and in standard, Survival and Rogue Run with the HUD option off. Kronos replaces it in two halves
(`docs/NOTES.md`, "The score feed"). The script undoes the first (`cvp_bring_back_game_score_feed()`) and sets the
dvar `cvp_game_hud` to 1; this file switches off the second, the points beside the player card.
Log lines: `[cvp] score feed: ...`.

| Function | Does |
|---|---|
| `wants_game_feed()` | True when the dvar is 1 |
| `check()` | Calls `Disable()` of Kronos's `LumenCursedPointsP2` when it should be off, and switches it on again in a later match, only if we switched it off |
| `check_again()` | Runs `check()` four times a second; stops when a newer copy of this file runs |

## Functions: `cursed_vanilla_plus_menu_debug_log_post.lua`

Lua files of a mod cannot include each other (no `#using`), so this one puts
its function in a global table, `CursedVanillaPlusMenuLog`, and the menu
part looks it up every time it writes. The load order does not matter, except
that the first line (`menu part ready`) is missing if this file loads last.

| Function | Does |
|---|---|
| `add_line( message )` | Writes `[cvp] <message>` to `cod25/poi_reg.log`, unless `DEBUG_LOG` at the top is `false` |

## Variables

### Constants (set once in `init()`)

| Variable | Value | Meaning |
|---|---|---|
| `level.cvp_debug` | `1` | Setting: 1 = write the debug log |
| `level.cvp_critical_melee_kill_essence` | `150` | Setting: Essence for a critical melee kill, before Double Points |
| `level.cvp_power_up_gums_drop_in_front` | `1` | Setting: 1 = six GobbleGums drop their power-up in front of you |
| `level.cvp_picked_up_weapons_use_zombie_build` | `1` | Setting: 1 = a weapon picked up from the ground gets your full Zombie Build (every Zombies mode) |
| `level.cvp_box_map_wonder_weapons` | `1` | Setting: 1 = the Mystery Box can give the map's own Wonder Weapon before its quest is done (every Zombies mode) |
| `level.cvp_box_survival_only_ray_guns` | `1` | Setting: 1 = in Survival the box keeps the map's own Wonder Weapon out (Ray Guns only), not with Mister Peeks Mayhem |
| `level.cvp_box_same_weapons_as_standard` | `1` | Setting: 1 = in Cursed the box gives the same weapons as in the standard mode (no Ballistic Knife) |
| `level.cvp_seconds_between_list_checks` | `1` | How often we look at the box's weapon list (set in the box file) |
| `level.cvp_seconds_between_box_checks` | `1` | How often we look at the box switch (set in the box file) |
| `level.cvp_survival_mode_marker` | `"survival"` | In the name of the Survival gametypes (`zm_rb_survival`, `zm_rb_r_mod_survival`) (set in the box file) |
| `level.cvp_zombies_mode_marker` | `"zm_"` | In the name of every Zombies gametype, in no Multiplayer one |
| `level.cvp_max_pickups_logged` | `40` | Pickups logged per match at most (set in the picked-up weapons file) |
| `level.cvp_seconds_between_gum_checks` | `1` | How often we look for the GobbleGum entries (set in the GobbleGum file) |
| `level.cvp_melee_means_of_death` | `"MOD_MELEE"` | The game's name for a melee kill (set in the melee file) |
| `level.cvp_cursed_melee_kill_essence` | `130` | What Cursed gives for every melee kill (set in the melee file) |
| `level.cvp_melee_macchiato` | `#"m_mod_closing_argument"` | The Melee Macchiato augment (set in the melee file) |
| `level.cvp_seconds_between_points_change_checks` / `level.cvp_max_points_change_rewraps` | `1` / `5` | How often we check the slot, and how often at most we put ours back (set in the melee file) |
| `level.cvp_mode_cursed` | `"zm_rb_r_mod"` | Cursed |
| `level.cvp_mode_cursed_survival` | `"zm_rb_r_mod_survival"` | Cursed Survival |
| `level.cvp_rogue_run_all_upgrades` | `1` | Setting: 1 = every player owns the eight permanent upgrades of Rogue Run |
| `level.cvp_mode_rogue_run` | `"zm_rb_echo"` | Rogue Run: follows the HUD option, never the armor option |
| `level.cvp_mode_directed` | `"zm_guided"` | Directed: always the game's own HUD |
| `level.cvp_mode_standard`, `level.cvp_mode_survival` | `"zm_rb"`, `"zm_rb_survival"` | Standard and Survival: the armor part only with the armor option of CVP OPTIONS |
| `level.cvp_mode_mister_peeks_mayhem` | `"zm_rb_rh_mod"` | Mister Peeks Mayhem |
| `level.cvp_weapon_1911` | `"sat_pi_alcor"` | The forced pistol |
| `level.cvp_weapon_knife` | `"sat_me_knife"` | The forced melee |
| `level.cvp_pistol_prefix_bo7` / `_bo6` | `"sat_pi_"` / `"t10_pi_"` | Pistol name prefixes |
| `level.cvp_melee_prefix_bo7` / `_bo6` | `"sat_me_"` / `"t10_me_"` | Melee name prefixes |
| `level.cvp_not_a_pistol` | `"raygun"` | Wonder Weapon, never a pistol pick |
| `level.cvp_not_a_melee` | `"fists"` | Never a melee pick |
| `level.cvp_swap_window_seconds` | `5` | Swap only within this long after spawning |
| `level.cvp_max_frames_waiting_for_game_hook` | `600` | Wait for `level.addbaseattachments` to exist |
| `level.cvp_max_frames_waiting_for_cursed_reimagined` | `10` | Wait for Cursed Reimagined's wrapper |
| `level.cvp_debug_store` | `"cursed_vanilla_plus"` | Debug log folder under `cod25/kronos/` (set in the debug log file) |
| `level.cvp_debug_max_lines` | `200` | Debug log size cap (set in the debug log file) |

### Level (shared, one per match)

| Variable | Set by | Meaning |
|---|---|---|
| `level.cvp_gametype` | `init` | Current gametype string |
| `level.cvp_log_lines`, `level.cvp_log_has_unsaved_lines` | `cvp_debug_log::add_line` | Debug lines, "needs writing" flag |
| `level.cvp_previous_loadout_built_callback` | `cvp_hook_loadout_built_callback` | Loadout callback we wrapped (Kronos's) |
| `level.cvp_previous_add_base_attachments` | `cvp_hook_add_base_attachments` | `addbaseattachments` we wrapped (Cursed's or stock) |
| `level.cvp_melee_kill_time`, `_player`, `_is_critical`, `_is_ten_point_kind`, `_is_special` | `cvp_on_zombie_killed` | The note about the last melee kill, read by `cvp_points_change` in the same moment |
| `level.cvp_earlier_points_change` | `cvp_keep_our_points_change_installed` / `cvp_put_ours_back_if_replaced` | The function that was in the slot before ours (the map's), called after ours |
| `level.cvp_points_change_in_slot` | `cvp_put_ours_back_if_replaced` | The last read of the slot. A level field on purpose, see rule 10 |
| `level.cvp_points_change_rewraps`, `level.cvp_points_change_empty_reads` | the same | How often ours was put back; how often a first read was empty (log) |
| `level.cvp_in_points_change` | `cvp_points_change` | Set while we call the earlier function, so we never go round twice |
| `level.cvp_game_gum_use[ name ]` | `cvp_change_gum_if_there` | The game's own function of each GobbleGum we changed |
| `level.cvp_gum_left_alone[ name ]` | the same | 1 once something else (Z-Tron) changed that GobbleGum after us and we logged it |
| `level.cvp_gum_drop_power_up` | `cvp_keep_power_up_gums_changed` | The game's drop function. A level field on purpose, see rule 10 |
| `level.cvp_earlier_pickup_function` | `cvp_weapon_pickup_builds::start` | A function another mod put in the pickup slot before us (called first), or `undefined` |
| `level.cvp_build_with_zombie_build_function` | `init` | Our `cvp_build_with_zombie_build`, for the picked-up weapons file |
| `level.cvp_pickups_logged` | `cvp_on_weapon_pickup` | Pickups logged so far |
| `level.cvp_box_switch_seen`, `level.cvp_box_limits_seen` | `cvp_watch_the_box` | The switch and limits as last logged (log only) |
| `level.cvp_box_weapon_list_checked` | `cvp_keep_standard_weapon_list` | 1 once the box's list was compared with the standard one (log once) |
| `level.cvp_box_is_survival` | `cvp_box_wonder_weapons::start` | 1 in Survival when the setting is on |
| `level.cvp_box_keep_map_weapon_out` | `cvp_watch_the_box` | 1 = keep the switch on (Survival, not Mister Peeks Mayhem), 0 = keep it off |
| `level.cvp_box_switch_turned_off`, `level.cvp_box_switch_turned_on` | `cvp_watch_the_box` | How often we turned the switch off, or on in Survival (log) |

### Player (`self.`, one set per player)

| Variable | Meaning |
|---|---|
| `cvp_pistol_name`, `cvp_melee_name` | Weapon names to hand out, without `_mp` |
| `cvp_pistol_loadout_weapon`, `cvp_melee_loadout_weapon` | The loadout's own built weapons (fallback; undefined for the 1911 / knife defaults) |
| `cvp_pistol_swap_pending`, `cvp_melee_swap_pending` | One-time "swap the next 1911 / knife" flags, armed at spawn, cleared on use or after 5 s |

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
| `"on_zombie_ai_killed"` | Callback when a zombie dies (`self` = the zombie; `eattacker`, `smeansofdeath`). Ours runs before the game's |
| `"zombie"` / `hash_f2c6034e2393f380` | Shared function: the last change of the points, after Double Points (`self` = player; args: score event info, points) |
| `"zombie"` / `hash_3930894d8d2f0ee6` | Shared function: does the player have this augment |
| `self.last_dmg_struct.biscritical`, `.shitloc` | The zombie's last hit: critical (head and neck hits), body part |
| `self.aicategory`, `self.kiastring` | The zombie's kind (`normal`, `special`, `elite`, `hvt`, `boss`); the kind of kill (a hash; mission kinds pay 10) |
| `self.zombie_point_scalar` | The player's points multiplier, 2 during Double Points |
| `self.var_655852b1b8481deb` | Ashes of the Damned bear quest reward: double Essence for melee kills |
| `level.bgb[ "<name>" ].var_eeaed1eb223197cd` | A GobbleGum's use function (`self` = player, no arguments) |
| `"bgb"` / `hash_6a2d092be9b7041e` | Shared function: drop a power-up (power-up name, place, safe). No place and safe = in front of the player, or at once |
| `"on_gobblegum_activated"` | Callback after a GobbleGum is used (`self` = player, `params.name`) |
| `"favorite_builds"` / `hash_b2236b923c23b575` | Shared function slot the weapon pickup asks ( item, weapon ) -> `[ item, weapon ]`. Empty in the game |
| `item.var_6828becb300b1c44` | What the game keeps of a dropped weapon (box knock-outs too); missing on a weapon a script put down |
| `item.var_951c89546ec50477`, `item.pap_owner` | The item's Pack-a-Punch level; set on a weapon from the Pack-a-Punch machine |
| `item.from_quest`, `item.var_b9ee5f4f2da11ed6` | Quest weapon; Cursed carousel weapon (set by the Cursed script) |
| `level.weapon_relic` | Ruby's relic challenge weapon (the item, then its weapon) |
| `weapon.charmscriptbundle.charmref` | The weapon's charm (`cos_sat_327_beckcat` ...) |
| `getweaponcamoname( weapon )`, `favoriteweapons[...].camoref` | A weapon's camo; the build's camo |
| `level.var_20cf5eda0c956d52` | The Mystery Box switch: 1 = the map's own Wonder Weapon is left out (the Wonder Weapon roll uses the general list) |
| `level.var_54989577c4e434aa` | The box's normal weapon list, read at every spin; set while the map loads from the box's own list (Cursed: `magicbox_sat_zm_r_mod`) or else the standard one |
| `level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist` | The standard box weapon list (from the game's weapon data) |
| `magicbox::function_2e49cd8681e36211( value )` | Sets that switch; the quests use it too |
| `level.var_8d848b3dc37f33a9[ item ].itemmax`, `.spawneditems` | The box's limit per item, and the copies it put out; at the limit (players holding one count too) the box rolls again from the normal weapons |
| `itemspawnentry:zm_sat_item_weapon_ww_<map>` | A map's own Wonder Weapon as a box item (Firefly, Hornet, Locust, Mantis, Ruby, Scarab) |
| `level.mapname` | The map, such as `zm_sat_mantis` |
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
9. **Mode gate.** Nothing is installed outside the three Cursed modes. The menu fixes and the
   GobbleGum HUD fixes are the exception: they only touch menus and the HUD, and work everywhere. So are
   picked-up weapons, the box Wonder Weapons and the power-up GobbleGums (the user's
   decisions): every Zombies mode, never Multiplayer (`cvp_is_zombies_mode()`).
10. **Never lose the map's points change function.** Never store ours as the earlier one, and never act on
    an empty read of the slot. Keep what you read from the slot in a `level.` field, not in a local variable
    (one read as "not a function" while the slot held ours), and never name a variable `function_...`
    (the compiler takes it for a hashed name). Breaking this cost the Ashes of the Damned quest reward.
11. **Leave a GobbleGum alone once something else changed it.** Change its function only while it
    holds the game's own one: the Z-Tron arcade game gives GobbleGums its own functions.
12. **Only dropped weapons get the build, and the pickup always gets an item and a weapon back.** A weapon
    a script put on the ground (a quest, a challenge, a wall-buy) may be remembered as that exact weapon:
    Ruby's relic challenge does. On any doubt, give back what came in.
13. **Only the box switch changes, never a quest** (off, or on in Survival). Turn it off with the game's own function, and set no
    quest flag and no limit: every quest still turns the switch on and off, raises its limit and gives its
    reward. Main quests, upgrades and Easter eggs check the Wonder Weapon by name, so a box copy counts.

## Debug log format

File: `cod25/kronos/cursed_vanilla_plus/debug_<gametype>.json`. Keys `l000` ..
`l<count-1>` are this run; the store can still hold older keys above `count`.
The messages are the same as in v0.1, so old and new logs compare line by line.

| Prefix | Written by | Example |
|---|---|---|
| `INIT` | `init` | `INIT mode=zm_rb_r_mod` (every Zombies mode) |
| `HOOK` | `cvp_hook_add_base_attachments` | `HOOK installed, on top of Cursed Reimagined=0` |
| `LOADOUT` | `cvp_on_loadout_built` | `... -> pistol=sat_pi_timir melee=sat_me_ballisticknife` |
| `SPAWN` | `cvp_on_player_spawned` | `SPAWN <name> armed pistol=1 melee=1` |
| `ARMOR` | the armor file | `ARMOR <name> bought level 1 for 2500` |
| `SWAP` | `cvp_swap_weapon` | `SWAP pistol -> sat_pi_timir_mp (zombie build)` or `(loadout weapon)` |
| `EXPIRE` | `cvp_cancel_swap_after_window` | hand-out not seen within 5 s |
| `PAP` | `cvp_debug_log::on_pack_a_punch` / `..._after_callbacks` | weapon, level and attachment list before / after callbacks |
| `MELEE KILL` | `cvp_on_zombie_killed` | `MELEE KILL <name> critical=1 category=normal body_part=head ten_point_kind=0 macchiato=1 multiplier=1 quest_double_melee=1` |
| `MELEE POINTS` | `cvp_points_change` | `MELEE POINTS <name> in=140 added=20 out=320` (out after the map's function) |
| `MELEE points change` | the slot functions | `ours installed, earlier one there=0`, `another function took the place, ours is back on top and calls it` |
| `PICKUP` | the picked-up weapons file | `PICKUP sat_sm_otter_mp build=1 camo=camo_none build_camo=... attachments=... source=... pap(item)=- ...`, then `PICKUP sat_sm_otter_mp -> your build: camo=...` or `PICKUP sat_pi_orion_mp left alone: no build for it` |
| `BOX` | the box Wonder Weapons file | `BOX weapon list the same as standard=0`, `BOX weapon list: the standard one now, no Ballistic Knife`, `BOX map=zm_sat_mantis survival=1`, `BOX Ray Guns only=1 (survival=1, Mister Peeks Mayhem=0)`, `BOX Survival: map's Wonder Weapon kept out, Ray Guns only (time 1)`, `BOX map's Wonder Weapon hidden=1`, `BOX map's Wonder Weapon shown again (time 1)`, `BOX limits 9: ... mantis_ww=0/1 locust_ww=0/1 ruby_ww=0/2 hornet_ww=0/1` |
| `GUMS` | the GobbleGum file | `GUMS at the start: kill_joy=1 whos_keeping_score=0 ...`, `GUMS kill_joy now drops its power-up`, `GUMS <name> used kill_joy: insta_kill dropped (or started, if no safe spot)`, `GUMS game started a GobbleGum: slaylist` |
