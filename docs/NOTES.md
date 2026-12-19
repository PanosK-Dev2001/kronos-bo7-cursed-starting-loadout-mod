# Development notes

Findings from building and testing the mod (December 2026, Kronos BO7).
Everything here was checked in-game with `tools/starting_loadout_diag` or the
mod's own debug log, unless marked as a guess.

## How the starting weapons are handed out

1. **Spawn (t ≈ 0.2 s).** The game builds the player's loadout and calls the
   loadout-built callback `level.var_1f72e89d9af3c430` with `self` = player and
   the loadout struct. Kronos's `custom_scripts/mp_bo6_loadout.gsc` already
   sets this callback, so a mod must **wrap** it (call the previous one), not
   replace it. It fires in Zombies, Cursed modes included.
2. **~1 s after spawn.** In the Cursed modes the stock "starting weapon
   override" (`level.zm_mode_modifiers.var_a551bdc7e905a4fd` is true) builds
   `sat_pi_alcor_mp` (1911) and `sat_me_knife_mp` (knife) with
   `weapon::makeweaponwithdefaults()`, which passes each through
   `self [[ level.addbaseattachments ]]( weapon )`, then gives the result.
   Whatever the hook returns is what the player gets.
3. The loadout's own weapons are built first and then replaced by the override.

## Loadout struct fields (Zombies)

| Field | Holds | Example |
|---|---|---|
| `loadoutPrimary` | Starting weapon name (no `_mp`) | `sat_pi_timir` |
| `loadoutPrimaryAttachments` | Its attachments | `sat_stock_akimbo_pi_timir`, ... |
| `loadoutPrimaryVariantID` | Blueprint id | `0` |
| `var_94d0f8ea18599de3` | The built primary weapon object | `sat_pi_timir_mp` |
| `loadoutSecondary` | Unused in Zombies | `none` |
| `loadoutTertiary` | **Melee weapon** | `sat_me_ballisticknife` |
| `var_9dcef9a8722c3abb` | The built melee weapon object | `sat_me_ballisticknife_mp` |
| `loadoutMeleeSlot` | Unused in Zombies | `none` |

## Zombie Builds

- Saved builds are in `self.favoriteweapons[ "<weapon>_mp" ]`. Kronos's
  `zm_bo6_builds.gsc` writes to `self.var_9b26c9a8c154627`: it is the **same
  array** (same keys at the same time).
- Build entry fields: `.attachments` and `.attachmentvariantids` (17 slots,
  `"none"` / `0` when empty), `.variantid`, `.camoref`, `.reticle`,
  `.cosmeticattachment`, `.stickers`, `.chroma`.
- `weaponmetadata::function_c68204eff69ed046( "<weapon>_mp" )` builds the
  weapon from that entry, or returns `undefined` with no build. It needs the
  `_mp` suffix. Building re-enters `level.addbaseattachments`.
- Only weapons in the mode's weapon list get entries (47 BO7 weapons here).
- **BO6 (`t10_`) builds arrive ~3.5 s after spawn**, after the hand-out. For
  BO6 picks the mod uses the loadout's built weapon object instead, which
  already carries the BO6 build.
- Weapons with no saved build (e.g. `sat_me_maru`, a BO6 pickaxe) also fall
  back to the loadout's built weapon. Works fine.
- Wall-buys use the build. **Weapons from the Mystery Box do not**, in Cursed and in the standard mode: a weapon
  knocked out of the box lies there with `camo_none` and the box's attachments (log, 2026-12-15 and 16). See
  "Weapons picked up from the ground".

## Cursed Reimagined interaction

- It wraps `level.addbaseattachments` within a couple of frames of it being
  defined (`level.cursed_1911_build_hooked = 1`) and swaps the 1911 / knife
  for their Zombie Builds using one-shot flags
  `self.cursed_1911_build_pending` / `self.cursed_knife_build_pending`.
  Its wrapper does **not** call the previous hook for those two weapons, so our
  wrapper must be the outermost one: we wait (max 10 frames) for its flag.
- Optional "Zombie Builds = PaP" (`level.cursed_opt_builds_pap = 1`, on by
  default): moves every non-blueprint build's attachments to
  `.builds_pap_att` / `.builds_pap_ids` and adds them back in the
  `"on_add_pap_attachments"` callback, only those not already on the gun.
  The mod puts them back for its one build call, then restores the entry: for the starting pistol and melee,
  and for weapons picked up from the ground (the user wants the full build there).
- Its classic knife (Mocha Maul) code works with any melee; the classic
  hits-to-kill damage only applies to `sat_me_knife_mp`. The BO1-style 1911
  damage only applies to `sat_pi_alcor_mp`.

## Pack-a-Punch

- PaP rebuilds from the gun's own attachments and adds pack parts
  (`sat_zm_<weapon>_pack`, receivers).
- **Stock rule, 1911 only:** PaP adds `sat_stock_akimbo_pi_alcor` and
  `sat_rec_pi_alcor_pap`, so the 1911 becomes akimbo even with no akimbo in the
  build (tested with Cursed Reimagined off). Other pistols keep exactly their
  attachments (a non-akimbo Jäger 45 stayed single). Kept on purpose: it is
  the classic feel and akimbo can be toggled in BO7.

## Weapon names

Source: `cod25/kronos/challenges.tsv` (camo challenges per weapon) and Kronos's
UI Lua. In-game names are only listed where confirmed.

| | BO7 (`sat_`) | BO6 (`t10_`) |
|---|---|---|
| Pistols | `sat_pi_alcor` (1911), `sat_pi_timir` (Jäger 45), `sat_pi_atlas`, `sat_pi_orion` | `t10_pi_p12_paris30`, `t10_pi_p13_usugar9`, `t10_pi_p14_mable`, `t10_pi_p14_stiger`, `t10_pi_p42_pyork` |
| Melee | `sat_me_knife`, `sat_me_ballisticknife`, `sat_me_shockbaton`, `sat_me_maru`, `sat_me_castor`, `sat_me_nashira`, `sat_me_saiph`, `sat_me_wasat` | `t10_me_p15_knife`, `p16_bat`, `p30_cleaver`, `p31_drill`, `p36_skateboard`, `p37_katanas`, `p38_sais`, `p39_nunchaku`, `p40_bostaff`, `p48_keene`, `p51_pickaxe`, `p55_bgloves`, `p59_csaw` |

`sat_pi_ztronraygun` is a Wonder Weapon and is excluded from pistol picks.

## Kronos facts used

- Mods live in `cod25/kronos/mods/<id>/` (`mod.json`, `scripts/*.gsc`,
  `lua/*_post.lua`). Kronos compiles each `.gsc` to `scripts/compiled/*.gscc`
  on launch; delete the `.gscc` to force a rebuild. Enabled state is in
  `cod25/kronos/mods.json`.
- Kronos's client is the proxy DLL `cod25/XINPUT9_1_0.dll`. Its strings show
  how it compiles scripts: `gscc ... --name "custom_scripts/{}.gsc"`, i.e.
  every `.gsc` (Kronos's and mods') is compiled **on its own**, named
  `custom_scripts/<file>.gsc`, then linked (`not linked (unresolved imports)`
  on failure).
- **A mod can have several script files** (tested 2026-12-11): the main file
  writes `#using custom_scripts\<other_file>;` and calls the other file's
  non-private functions as `<its_namespace>::<function>( ... )`, including
  `&<its_namespace>::<function>` and callbacks registered from the other file.
  Kronos compiles mod scripts when a match loads, not at game start (one
  `.gscc` per file in `scripts/compiled/`). Because every file becomes
  `custom_scripts/<file>`, file names must be unique across all installed
  mods (guess: a clash would break one of them), so prefix them with the mod id.
- **Offline compile check:** Kronos ships the compiler it uses,
  `cod25/kronos/tools/acts.exe` (Atian tools). Same output as in-game:
  `acts.exe gscc <file>.gsc -o <out> -g bo7 -p bo7 --name "custom_scripts/<file>.gsc"`.
  Syntax errors come back with file, line and column and a non-zero exit code.
  It does not check links between files; only the game does that.
- **A mod can have several Lua files**, each named `<name>_post.lua` (Vega Menu
  has nine). They share data through a global table (`rawset(_G, ...)`); read
  it when needed, because the load order is not known.
- **Offline check for Lua files:** the game's menus run LuaJIT. OBS Studio
  ships the same engine (`C:\Program Files\obs-studio\bin\64bit\lua51.dll`);
  calling `luaL_loadfile` on it from PowerShell reports syntax errors with the
  line. With a few fake game tables the file can even be run.
- `cod25/kronos/crash/crash.txt` logs a "handled fault outside any module" in
  almost every session, since before this mod existed; the match carries on.
  With Kronos's Carry Forward option on (`settings.json` `game.carryForward`)
  the game crashed at the menu and showed "no player data" (2026-12-11), before
  any mod script was compiled. `cod25/poi_reg.log` is the client's own log
  (`cfwd:` lines are Carry Forward, `gsc:` lines the script loader).
- Storage API: `nengine_store_set( store, key, value )` /
  `nengine_store_save( store, file )` writes
  `cod25/kronos/<store>/<file>.json`; `nengine_store_load` / `_get` read it.
- Gametypes: `zm_rb_r_mod` (Cursed), `zm_rb_r_mod_survival`
  (Cursed Survival), `zm_rb_rh_mod` (Mister Peeks Mayhem), `zm_rb` (standard).
- Pregame loadout pages (Lua): `ZMLoadoutOverview`, `ZMLoadoutConfirmation`.

## UI (Lua) mods and the pre-match loadout lock

Found with `tools/loadout_menu_diag` (2026-12-11 to 2026-12-13, versions 0.1 to 0.22).

- **UI mods:** `mod.json` with `"type": "ui"` and `lua/<name>_post.lua`
  (name must not clash with a Kronos core Lua file). Kronos runs them in the
  game's menu Lua (LuaJIT). `KRONOS.log(text)` writes to `cod25/poi_reg.log`
  as `k1 mod: <text>`; that log is rewritten at every game start.
- **Every menu is built by `MenuBuilder.buildMenu(name, data)`.** Wrapping it
  (call the original, return its results) sees every menu open. Menu names
  arrive as hashes; compare with `xhash("ZMLoadoutOverview")`.
- **Screens:** Ready Up = `ZMLoadoutConfirmation`; its Edit Loadout =
  `ZMLoadoutOverview` (the main-menu Loadout is the same menu). The weapon
  picker opened from a slot is a menu whose name hash is `#x044300646996dd154`
  (another, `#x098656c93d636232b`, opened from other slots).
- **Game widgets are not plain Lua tables:** `pairs()` finds no fields and
  their ids are hashes, so listing widgets can't show which are visible.
- **Game modules are plain Lua tables** (`LOADOUT`, `CONDITIONS`, `GUNSMITH`,
  `WEAPON`, `Restrictions`, ...). Their function names are hashes
  (`CONDITIONS` has 1,527 functions, none with a readable name). A function
  can be replaced in its table, which is how Kronos's own Lua changes menus.
- **`Wait()` on the same widget cancels the previous timer.** Use a widget
  of your own (added to the root) as a timer.
- **THE CURSED LOCK:** `CONDITIONS[#x0fa74a555af5ae806](controller)` returns
  `true` in Cursed and `false` in Standard. Making it return `false` while
  the Ready Up / Edit Loadout menus are open unlocks the pistol and melee
  slots; picks made there reach the match, and this mod hands them out
  (tested: Orion pistol + knife, and a sniper pick → 1911 + Castor). The
  gamepad keeps working with only this change.
- With that check unlocked, the weapon picker offers **every** weapon class,
  not just pistols.
- **How the weapon picker can be filtered** (from the 0.3/0.4 call traces; 0.16
  tests it). While `#x044300646996dd154` is built, the game asks for every class
  `Restrictions[#x0d90a19e867ee86ba](class)` and for weapons
  `Restrictions[#x01a8455c98823a980](weapon)` (= `IsWeaponRestricted`). Both
  answered `false` every time we traced them.
  - Classes asked: `weapon_dm`, `weapon_assault`, `weapon_smg`, `weapon_sniper`,
    `weapon_shotgun`, `weapon_pistol`, `weapon_dmr`, `weapon_lmg`,
    `weapon_projectile`, `weapon_melee2`, `weapon_secondary_special`,
    `weapon_wonder`, `weapon_battle`, `weapon_melee`.
  - `WEAPON[#x06e2002df32e6fc3c](number, slot)` was asked with slot 1 in one
    picker opening and slot 3 in another; probably primary and melee (not proven).
  - **PROVEN (0.16, 2026-12-13): answering `true` hides the class.** With every
    class except `weapon_pistol`, `weapon_melee` and `weapon_melee2` restricted,
    the primary picker has one tab, PISTOLS. The melee picker is unaffected.
  - The picker's menu data says which slot it is for: `weaponSlot` 0 = primary,
    2 = melee.
  - The **list** starts in the class of the equipped weapon, not in the first
    tab. With an assault rifle equipped it showed only that rifle.
    The obvious questions are **not** what picks that class (tried, the
    answers were given and the list stayed the same):
    `WEAPON[#x05bc2faa8af806c59](weapon)` = class of a weapon (0.18; it only
    changed the label next to the weapon to "PISTOL"), and
    `LOADOUT[#x05332ce251602c7a1](controller, slot)` = name of the equipped
    weapon (0.17).
  - With only PISTOLS left the tab already counts as selected and cannot be
    clicked. The `gain_focus` event below does work on it.
  - **PROVEN (0.20, 2026-12-13): keep the equipped weapon's class as a second
    tab.** The picker then opens on that class (only the equipped weapon is in
    it), and clicking PISTOLS lists all pistols. Equipping one works, and the
    next time only the PISTOLS tab is there.
  - The class tabs are not a `TabManager`: no `SetTabs` call (0.19) and no
    part on the screen with `FocusTab` (0.20).
  - **PROVEN (0.21, 2026-12-13): switch to PISTOLS automatically** by giving
    the tab focus: `tab:processEvent({ name = "gain_focus", controller = 0,
    focusType = FocusType.Gamepad })`. `button_action` did nothing. The tab is
    the widget with id `#x0cb1a77bc71036960_<number>` (2 = second tab; also in
    its data as `index`), three levels below the menu: menu >
    `#x0d92753ef0779b5cd` > `#x0dc60d4695ff7ed49` > tab. 0.21 finds it by the
    English text "PISTOLS"; the mod itself should use the id or index, so it
    works in every language.
  - Texts read with `widget:getText()` carry invisible marker characters (codes
    30 and 31). Remove them (`text:gsub("%c", "")`) before comparing.
  - **The mod's own version (v0.2) works in-game** (2026-12-13, marksman rifle
    equipped: tabs `weapon_dmr`, `weapon_pistol`; switched by itself). The
    marksman tab could still be opened, though it held only the equipped rifle.
    Every tab hears which one was selected: event `#x0b286975db5a765b3` with
    `index`.
  - **The tabs are reused** (2026-12-13): once the player picks a weapon, the
    same row shows BUILDS and STORE. Sending the player back to PISTOLS
    whenever the first tab was selected therefore made an endless loop (44
    times in the log), and hiding the first tab (`SetVisible(false)`) did not
    last 250 ms. Both were removed.
  - **PROVEN (0.22, 2026-12-13, light machine gun equipped): no second tab is
    needed.** With PISTOLS as the only tab, one `gain_focus` on it (id
    `#x0cb1a77bc71036960_1`, 0.7 s after the picker opens) lists all pistols.
    The mod now does this, confirmed in-game (2026-12-13). Also seen: a tab's `SetAlpha(0, 0)` lasts, but the
    same tab then stays invisible as BUILDS.
- **One mod can hold both GSC and Lua.** Vega Menu does: `"type": "ui"` with a
  `lua` and a `scripts` folder. Kronos's log also lists the `scripts` folder of
  our `"type": "ui"` diagnostic when it loads scripts ("gsc: custom scripts
  from ..."). Our own mod is built this way since v0.2 and both parts work in-game (2026-12-13).
- **HOW TO UNLOCK PISTOL + MELEE BUT KEEP TACTICAL + LETHAL LOCKED** (proven
  in-game with diagnostic 0.9, 2026-12-13). The lock is one yes/no for the
  whole mode and is never told which slot it is for, so look at who asks:
  1. Wrap `CONDITIONS[#x0fa74a555af5ae806]` while the Ready Up / Edit Loadout
     menus are open.
  2. On each call read the call chain with `debug.traceback("", 1)`.
  3. If the chain contains the **equipment card file `#x43864af90e0c92084`**,
     return the game's own answer (`true`, locked). Otherwise return `false`.

  Result: the tactical and lethal cards are greyed out and can't be opened;
  pistol and melee stay open. Only one chain needs to keep the lock:
  `#x4541b1f72c4f3396a:11637` (`PreExecute`: may this card's button run) ←
  `#x459cd0757d7411bd9:670` ← `:731` (`SetCommand`) ←
  `#x43864af90e0c92084:1108` (equipment card). The weapon card asks the same
  line from `#x466a622ece6906938:1705`, which is how the two are told apart.
  Missing with this alone: the small padlock icon on the two cards.
- **Equipment rule confirmed with 0.10** (2026-12-13): the pistol/melee picker
  and the field upgrade picker (`#x013b806f669a6bb82`) open, the
  tactical/lethal picker never does.
- **The padlock icon:** in 0.10 the only screenshot with padlocks was normal
  Cursed, where all four cards have one. Card widget ids inside Edit Loadout:
  tactical `#x055b8e2d341f05380`, lethal `#x0ad48027e9fe8a6e9`.
- **THE PADLOCK ICON** (found with 0.13, 2026-12-13): every card has a padlock
  part, id `#x01ffecc209dece68f`, directly under the card. It is switched off
  with `SetVisible(false)`; its alpha is always 1, so comparing `GetAlpha()`
  alone (0.11) missed it. On tactical and lethal it is the only part of the
  card that differs between our rule and normal Cursed. Show it with
  `icon:SetVisible(true)`: PROVEN in Edit Loadout (0.14), once per screen is
  enough. Confirm Loadout has the same card ids and needs the same step: PROVEN too (0.15).
- **The "locked look" animations** (0.11 log): `#x0c89dd680dd6134bc` and
  `#x08b6113fded6a4d91`. Played on a locked card, its details widget
  (`#x070095edf07506af0` weapons, `#x084685972b18fb049` equipment) and
  `#x065366faf6a291813`. Pistol and melee play them only in normal Cursed;
  tactical and lethal play them with our rule too.
- `soe_white` is a plain white image that ships with Kronos itself
  (`Assets/Images/soe_white.png`), usable for drawing simple shapes. 0.13 drew a small padlock on the cards with
  it (`LUI.UIImage`, `SetAnchorsAndPosition(1, 0, 0, 1, ...)` = measured from the
  top-right corner): that works, kept only as a fallback.
- Widget functions seen working in Kronos/Vega: `GetAlpha()`,
  `SetAlpha(alpha, milliseconds)`, `getFirstChild()`, `getNextSibling()`,
  `getParent()`, `addElement(widget)`; animations are played with
  `ACTIONS.AnimateSequence(widget, sequence)`.
- Keeping the lock for lines 10310 and 10335 instead (0.8b) changed nothing
  on screen and did not stop the equipment picker from opening.
- Unlocking for everyone (0.5) also opens tactical and lethal. Equipment
  picked there is still replaced in the match.
- **`CONDITIONS[#x0eed23599bb8b5035]` and `[#x0a39864d748316ee1]` are button
  handlers, not slot checks** (0.6 slot probe). They get `(widget, input)`,
  where input is a button-press table: `key="DPAD_DOWN"`, `"BUTTON_B"`,
  `"BUTTON_LSHLDR"`, `button`, `qualifier="dpad"/"gamepad"`, `controller`, and
  they return true when the press was handled. Test 0.4 forced them to false,
  so the menus ignored every press: that is why the gamepad died. Never flip them.
- **Who asks the lock:** only `CONDITIONS[#x08a484c7776ba5ac5](controller)`
  (game file `#x43a35fac483296bdf` line 10530), always with the controller
  alone, so the lock itself knows nothing about slots. #x08a484 is asked by:
  `GUNSMITH[#x015fbbb545075837e]` (can the item be edited), menu `build` and
  `PreExecute` functions, and several functions in game file
  `#x4541b1f72c4f3396a` around lines 9005-11637, among them
  `#x08914e42cf6d0c6ef` (lines 10383-10456; asks both the lock and the
  Gunsmith check, maybe once per slot).
  0.7 showed `#x08914e42cf6d0c6ef` lives in `LOADOUT` and is called as
  `(menu, controller, loadout)` once per Edit Loadout build (loadout data
  `name = "Custom Loadout 1"`): it sets up the whole overview, not one slot.
- The lock is asked from these places in game file `#x4541b1f72c4f3396a`
  (by line): 9005 (data subscriptions), 10335 (in a local function at 10319,
  run from #x08914e line 10383 while the menu builds), 10249/10273 (focus
  handler of the pistol and melee slots, which also asks the Gunsmith
  check), 10310 (another focus handler, seen only when tactical/lethal were
  focused), 11637 (`PreExecute` of a button command).
- `GUNSMITH[#x015fbbb545075837e](slot_widget, controller)` is asked only for
  the pistol and melee slots. The widget's data source holds the weapon:
  `widget:GetDataSource().ref:GetValue(0)` = `"sat_pi_alcor"` /
  `"sat_me_ballisticknife"`. Values in data sources are read with
  `:GetValue(controller)`.
- **Finding who called a game function:** `debug.traceback("", 1)` works and
  gives `#file:line` per game frame. `debug.getinfo(level)` found nothing in
  our test; Kronos only calls `getinfo` with a function.
- Slot widgets carry a `slotName` field (a userdata; `GetValue` gives nothing).
- Pickers: pistol and melee open menu `#x044300646996dd154`, tactical and
  lethal open a different one, `#x0df664ac2918b29f7`.
- `GUNSMITH[#x015fbbb545075837e](item, controller)` also differs (false in
  Cursed); it gets its answer from the lock, through #x08a484.

## Armor and the armor wall buy (for the v0.3 idea)

Read in decompiled scripts and tried in-game with `tools/armor_wallbuy_diag`
(results of 0.1, 2026-12-13, Cursed on one map, at the end of this section). The stock scripts are not on this PC, but public
decompiled copies exist on GitHub: `ate47/bo7-source` and
`ProjectHiNAtyu/CoDs_GSC_Wiki_Library_IW8Plus` (path `07_SAT/`). Read them for
facts only, never copy code. The files here are `mp/wallbuy.gsc`,
`mp/wallbuy_armor.gsc`, `mp/armor.gsc` and `mp/zm/systems/zm_armor.gsc`.

- **Vest level** = `player.platecarrierlevel` (1 green, 2 blue, 3 purple).
  Points: `player.armorhealth` out of `player.maxarmorhealth`. Spawning gives
  level 1 unless the player already has a level.
- **One wall, all maps.** Maps only mark the spot. Every armor wall is created by
  the same function, from one shared list (`zm_sat_wallbuys`), as the same
  object, `wallbuy_zm_sat_armor_universal`. No map script mentions it.
- **It sells vest level + 1** (at most 3; 4 = golden with a relic tier).
  Prices are in `level.var_139e91e252a2df0c[ level ].costbase`: level 2 = 4000,
  level 3 = 10000, **no entry for level 1**. The mod sets 2500 and 5000 (v0.3), and 2000 / 4000 / 8000 with Mister Peeks Mayhem.
- **Look:** part `"wallbuy"` of the object, normally `"universal"`; weapon walls
  use `"green"`, `"blue"`, `"purple"`, `"orange"`, `"base"`. Shared by all players.
- **Text:** the game's text for level 1 has the level 2 title.
- **New walls:** `wallbuy.gsc` takes the text function of every armor wall from the shared function
  `"wallbuy_armor"` / `"hash_eb2053cea864e5ab"`, and then runs the callback `"on_variant_wallbuy_spawn"` on the wall.
- **Plates without a vest** can be carried but not used: the game sees 0 of 0
  points as "armor full".
- The game's "no armor" mode (`zmmodenoarmor`) also changes what the wall buy
  does, so it is not the way to start without a vest.
- **Cursed Reimagined** already starts without armor and sells level 1 for 2500,
  then 4000, 10000 and golden for 25000. Ours must step aside when it is on.
- **In-game (0.1):** the player spawns with level 1, 50 of 50 points and 3 plates;
  later the mode's own points are 125 / 300 / 669. Taken away before round 1, the
  vest stays away. After adding a price entry for level 1, the wall offers it and
  the purchase works (seen by the user; the log stopped before it). A plate can't
  be used without a vest. One map can have several armor walls (3 here).
- **Purchases (0.2, log):** level 1 for 2500 gives 125 points, level 2 for 4000
  gives 300, level 3 for 10000 gives 669.
- **Look (0.2):** the wall has exactly six looks. `"universal"` is blue and changes
  by itself after a purchase; `"base"`, `"green"`, `"blue"`, `"purple"` and
  `"orange"` are all drawn **orange**. There is no green vest outline.
- **Wanted look (user, 2026-12-13):** green for level 1; if that is impossible,
  blue for level 1, purple for level 2, orange for level 3.
- **Green outline (0.5): works, rejected.** The vest model with the outline
  `outline_depth_green` showed up on all 4 walls without a crash, but it is a
  thin line, not chalk. The look must be the game's own chalk.
- **The older chalk objects (0.7, seen in-game):** `wallbuy_zm_t10_armor_rare`
  (blue), `_epic` (purple) and `wallbuy_zm_sat_armor_legendary` (orange) load
  fine, but have **another outline** than the real wall. Not usable. There is
  none for level 1, so probably no green chalk exists.
- **The real wall recolours itself (user, 0.7):** blue with no vest and with
  level 1, purple from level 2 on. It shows the colour of the NEXT vest in the
  stock order (level 2 blue, level 3 purple). It probably follows the per-player
  HUD number `ui_armor_current_level`; with relics (`ui_zm_relic_tier` 1+) the
  wall also sells the gold vest after level 3.
- **0.8 result (log, 2026-12-13):** sending HUD number 2 to a level 1 owner near
  a wall ran without a crash; its look on the wall and the HUD is not described
  yet. The orange step (the wall's own `"orange"` state from level 2 on) **never
  ran**, a bug in the tool.
- **The wanted blue (user, 2026-12-14):** the tall outline of a normal match. A
  normal match starts with vest level 1 (0.9 log), so HUD number 1. Our start
  without a vest sends 0, which draws another blue outline. So probably the
  drawing follows the number: 0 other blue, 1 tall blue, 2 and 3 tall purple.
- **Blue settled (1.0, user):** the real wall with HUD number 1. Sending 1 to a
  player without a vest ran several times without a crash.
- **Base flow settled (1.1, user, Cursed and Mister Peeks Mayhem):** near a wall
  (1000 units) send the vest level plus one: 1 blue, 2 purple. When everybody
  owns level 2, the walls get their own `"orange"` state. HUD and outline fine.
- **Gold vest:** for sale (45000) after level 3 when `level.zm_relic_tier` is 1 or
  higher, or as the only vest with the gold-only relic
  (`level.zm_mode_modifiers.var_2dc492758425fa76`). Owning it:
  `player.var_a1faa64d8c07872e`. **Gold look settled (1.2, user):**
  the normal look `"universal"` with HUD number 3 draws the real gold, also for
  the gold-only relic (where the game itself sets `"orange"`). 1.3 keeps it after
  the purchase too, by reading the wall's look and correcting it (confirmed by the user).
- **Hiding the armor plates on the HUD:** the gold-only relic sets the per-player
  `ui_show_armor_global` to 0 and runs the callback `toggle_squad_armor` (a struct
  with `player` and `activate`). 1.2 does the same while you own no vest; the plates
  come back with the first vest (log).
- **The gold-only relic also stops plates, with switches we don't use** (from the
  code): drops with `common_item::function_5734400f32ca9803( "armor", ... )`
  (undone by `function_134b9624f3886a06`), the crafting table with the omnvar
  `ui_show_armor_plates_crafting_bench`. So hiding the HUD plates leaves drops and
  crafting alone.
- **Wanted flow (user):** no vest, buy blue (level 1), the wall turns purple, buy
  it (level 2), the wall turns orange, buy it (level 3).
- **A wall's `anglestoright()` points out of the wall** (the stock upgrade
  effect uses it that way). 0.2 and 0.6 hung their extra vests along it, so one
  floated in front of the wall and the other was hidden inside it.
- Without a vest, don't send that HUD number: a suspect for the 0.4 crash.
- **Title:** the game has "Level II Armor Vest" and "Level III Armor Vest"
  (`shared_hintstrings/wallbuy_armor_hint_level_ii` / `_iii`) but no "Level I".
  The other family, "Armor Vest: Lv1." (`armor_vest_lv1_pickup`), has all three.
  We want the first. Plain text as a title is a suspect for the 0.4 crash,
  so only give the game text names until that is settled. Being tried:
  the GSC part sets "Armor Vest: Lv1." and a Lua file rewrites it on the prompt
  (widget `zminteractiveobjectbutton`, its part `text`) as the level 2 title with
  "II" changed to "I". 0.6 tried the value behind it
  (`_DataSources.cg.hud.hints.interactiveObject.title`) but that holds a hash,
  not text. 0.7 never found that widget. 0.8 catches it when the
  game builds it: that worked, the log
  shows the title being replaced.
- The game's English texts are in `ate47/bo7-source`, `localize/ens/` (Zombies:
  `ens_ingame_zm.json`). Look there before guessing a text name.

## Prices in the Cursed modes

Read in the decompiled scripts and data (`ammo_cache.gsc`, `wallbuy.gsc`, `gametypebundle`, version
2026-10-17), not all seen in-game:

- **Each mode names its own price lists.** Mister Peeks Mayhem has another ammo crate list
  (`zm_sat_ammo_cache_mpm_mod`) than Cursed and Cursed Survival (`zm_sat_ammo_cache_r_mod`), and
  another Pack-a-Punch list. That is the "discount".
- **Armor has no discount.** All three modes use the same list, `zm_sat_wallbuys_r_mod`. The log agrees:
  in Mister Peeks Mayhem level 2 was 4000 before our change and level 3 sold for 10000. Gold is 45000 in
  the only gold entry there is, for every mode.
- **Ammo crate:** Cursed has 500 / 1500 / 3500 / 7500 / 10000 (not upgraded, then Pack-a-Punch 1 to 4),
  Mister Peeks Mayhem 250 / 1250 / 3000 / 6000 / 8000, both with 10000 for Wonder Weapons (both seen in the debug log).
  In a match they are fields of `level._ammo_cache_info`. The crate asks the game whether a weapon is a
  Wonder Weapon, so no list of ours is needed.
- **Ammo from a weapon on the wall** has prices of its own (`level.var_a1e014d3b627d368`), from the
  wall list, so the same in all three modes. Not changed by us.
- **"Family Discount"**, an augment of the Mister Peeks field upgrade, makes ammo cheaper near the
  placed Mister Peeks, at the crate and the wall. It comes on top of our prices. The armor wall has no such code.

### Mister Peeks Mayhem in Survival

The mode name stays `zm_rb_r_mod_survival`; there is no Survival version of `zm_rb_rh_mod`. Only the rules
(`level.gametypebundle`) change. Seen in the log of one match: the crate had the Mayhem prices, and each
upgrade ran the Pack-a-Punch code twice, which happens when the machine takes your gun. That rule is
`var_2a42ba6a1a4e260d`: on in Mayhem, off in Cursed Survival (from the data).

### Alternate weapons at the Pack-a-Punch machine

A weapon can have an alternate version (a launcher under a rifle; akimbo pistols held as one, by select
fire). `weapon getnoaltweapon()` gives the normal version. The `inventorytype` of an alternate one is "altmode", not "primary", and
`item_weapon::items_weapon_removeweapon` returns without doing anything for such a weapon.
`hasweapon( held_gun getnoaltweapon() )` was false although the weapon list had both versions of the 1911, and
`items_weapon_removeweapon` with that same weapon did nothing (logs, 2026-12-15). So the weapon we worked out is
probably not quite the one in the list. `takeweapon()` with the gun taken from `getweaponslistall()` works, and takes both versions.

### White loot outlines in Cursed Survival (open, low priority)

Seen by the user on 2026-12-15 (Survival with Mister Peeks Mayhem): loot and mystery box items have a white outline
instead of their rarity color. Quick look, cause not found:
- Our mod sets no outline and no rarity.
- `common_item.gsc` picks a dropped item's state from `level.commonitem.raritydefs`. That list is loaded for every mode
  with an item list, and the Zombies modes in the game data that have one share the same one. So no difference per mode there.
- `..._magic_box_bunny_rarity_white` in the Mayhem scripts is only a smoke effect.
- Next step: compare with normal Survival, and with Cursed Survival without any mod.

## Kill Essence in the Cursed modes

From the public copy of `zombie_mode_modifiers.gsc` and `points.gsc`, all confirmed in the logs of 2026-12-15:

- **The kill callback** (`set_classic_points`, only in Cursed) picks the amount: 60 by default, 50 for legs and arms,
  70 for the upper torso, 100 for a critical hit, then **130 for any melee kill**. The melee line comes last, so a critical
  melee kill is 130 too. Later lines lower it again: 50 for explosives, equipment, vehicles, scorestreaks, field upgrades,
  ammo mods, augments and perks, 10 for traps. Special 250, elite 500, `hvt` 750, boss 1000 (all players who hurt it).
  Mission and quest zombies (`kiastring` `zombie_kia_mission_kill`, `_special`, `_elite` and `hash_2a7922a73e6eb69`)
  always give 10. Their `aicategory` is still `normal` (log).
- **Melee Macchiato** (`m_mod_closing_argument`) adds its bonus there, on top of the 130: **10** (log).
- **Every hit** that doesn't kill gives 10 too, through the same give-points function, with no score event info.
- **Critical:** `self.last_dmg_struct.biscritical`. Head and neck melee hits are critical, also a torso hit once (log);
  arms, torso and "none" mostly not.
- **Then `points::zm_modify_points`**: adds a GobbleGum bonus, multiplies by `self.zombie_point_scalar` (undefined until the
  first Double Points, then 1 or 2), then asks the shared function `"zombie"` / `hash_f2c6034e2393f380` for a last change
  (`self` = the player, args: the score event info, the points). The info has `smeansofdeath = "MOD_MELEE"` for a melee kill.
  The result is given once; the "+N" on the screen is drawn from that same amount.
- A moment (1 frame) after each melee kill the game calls that shared function again, with 0 and the melee info. Unknown why.
- **Order:** our `on_zombie_ai_killed` callback, added in our `init()`, runs **before** the game's (log, every kill).
- **Ashes of the Damned** (`zm_sat_firefly_bear_attack_quest.gsc`) puts its own function in that shared place about 1 s into
  the match and does not keep the one before. It doubles melee kills for players with the bear quest reward
  (`self.var_655852b1b8481deb`), rounded down to a 5. Ours adds the 20 first, so the reward doubles 150: 300, and 320 with
  Melee Macchiato (log).

### Two compiler traps (acts, found while doing this)

- A local variable that holds the function read with `utility::getsharedfunc` read as "not a function" in our
  checking loop (it has a `wait`), while the same read into a `level.` field, or in a function without a wait, saw it.
  Keep such a function in a `level.` field.
- A local variable named `function_...` (ours was `function_in_slot`) compiles **without a name** (`gscd -a` shows the
  empty name): the compiler takes `function_` for a hashed name. Never start a name with `function_` or `var_`.
- To see what the compiler made: `acts.exe gscd -a <name>.out.gscc -o asm`.

## GobbleGums that give a power-up

From the public copy of `bgb.gsc` (hashed `script_aa3bac81ad4fc8e.gsc`) and one file per GobbleGum, confirmed in the
logs of 2026-12-15:

- **Each GobbleGum** registers with `bgb::register( name, "activated", 1, ..., &validation, &activation )`, which makes
  the entry `level.bgb[ name ]`. Its field `var_eeaed1eb223197cd` is the activation; the game calls it on the player,
  without arguments, in `bgb::function_eee93a5975c3c02b`, then sends the callback `on_gobblegum_activated`
  (`params.name` is text, `params.rarity`). Changing the field changes what the GobbleGum does (log: our function ran).
- **Six start a power-up at once** (`powerups::powerup_activate`): Kill Joy (`insta_kill`), Who's Keeping Score
  (`double_points`), Cache Back (`full_ammo`), On the House (`free_perk`), Power Keg (`full_power`; only usable with a
  field upgrade), Immolation Liquidation (`fire_sale`).
- **The Black Ops 6 drop is still there**: the shared function `"bgb"` / `hash_6a2d092be9b7041e` (power-up, place, safe),
  also reached through `bgb::function_9ecd75f64d86a93f`. Reign Drops uses it. With no place and safe = 1 it tries spots
  about 100 units in front of the player on the navmesh, 6 times, and starts the power-up at once if none works; then
  `powerups::powerup_drop( ..., "gobblegum" )`. In a match the power-up lay on the ground about 1 s after use (log, Kill Joy).
- **Not every entry exists at the start.** In Cursed on Ashes of the Damned, Who's Keeping Score and Power Keg were missing
  at t = 0 and there about 1 s later (log). So we look every second.
- **Other scripts that touch GobbleGums** (checked 2026-12-15):
  - The **Z-Tron arcade game** (`ztron_gobblegums.gsc`) sets its own `var_eeaed1eb223197cd` on every GobbleGum when its
    game resets. We change a GobbleGum only while it holds the game's own function.
  - **Challenges** (`zombie_challenges.gsc`) count `on_gobblegum_activated` and power-ups picked up with source
    `"gobblegum"`; both still happen.
  - The **training course** (`training_course.gsc`) gives a pack with these GobbleGums; it isn't a Cursed mode.

## The GobbleGum HUD

From the public dump of the HUD Lua (`ProjectHiNAtyu/CoDs_Lua_Dump_IW8Plus`, `Sourcecode/SAT_S6_Last`) and the
`[cvp]` log of 2026-12-15 (screen 1920 x 1080):

- **The slots on the right** are `ZMGobbleGumModalList` (type `0x91ac3e89b457d0b1`; its list is the field
  `0x29dc929234996ed2`), with 3 items `ZMGobbleGumModalHUDItem` (`0x2b865f045351bbd5`), each 420 x 62, 64 apart.
- **An empty slot:** the item's data field `0x83cf8e8f9081468b` holds the game's "no GobbleGum" value
  (`GOBBLEGUM[0x145efcb6929e31e1]`, 10 in our matches), and `GOBBLEGUM[0xc1dbbf2e5176f527]( data, player )` is false.
  GobbleGums in the slots had values like 29, 5 and 93. The game draws an empty slot as a dark circle with an "x".
- **The START :: EQUIPPED frame** is `GobbleGumStartEquipped` (`0x5118c692e83630c8`). `GobbleGumPack` (695 wide) and
  `EditGobbleGumLoadoutButton` (688 wide) build it pinned to their left edge, and the row of five GobbleGums (field
  `0xda540426d753409c`) to their middle. In the menus they line up: the frame is 5 wider than the first three on each side.
- **In the overview of a match** (Select) the pack is `GobbleGumPack` drawn **870** wide: the row moved, the frame did not.
  It sat 88 too far left and 5 too low, its bottom on the pack's border. Moving it with `SetAnchorsAndPosition` works
  (log: 88 off, then 0).
- Hiding a slot with `SetAlpha( 0, 0 )` keeps the others where they are (log and user, Cursed and standard).
- **D-pad left** opens the GobbleGum menu in `LUI.GobbleGumLayer.TrapsInput` (Lua, not GSC): it sets the "menu open" value
  (`0xc79f52deef151ec9`) and tells the server, without asking whether the player has a GobbleGum. The keyboard key
  (`ToggleListExpansion`) does ask, and does nothing with none. `LUI.GobbleGumLayer[0x2a03d95d9e3a9a1c]( player )` says
  whether the menu is open. Using a GobbleGum goes to the server as `luinotifyserver` (bgb.gsc).
- **What `TrapsInput` answers** decides who gets the press: `true` = the HUD keeps it, `false` = it goes on to the weapon
  (select fire on D-pad left, a double tap inspects). With the menu closed the game opens it and answers `true`; with
  the menu open, D-pad left answers `false`, so the second press reaches the weapon (stock HUD Lua, 2026-12-16;
  in-game: answering `true` with every slot empty stopped select fire and inspect).
- **Beside the slots** (`0xbd508949ec3104f9`, a text) is the D-pad up / down hint of the open menu: see-through (alpha 0)
  while the menu is closed. D-pad right with the menu closed makes the whole slot list see-through, D-pad left brings it back.
- **Our Lua files load before the `[cvp]` log file**, so a line written in the first moments is lost unless kept until it is there.

## Zombie Builds of BO6 weapons (Kronos)

- Kept by Kronos, not the game: `Assets/Lua/bo6_zombie_builds_post.lua` writes them in the settings `kronos_bo6_zmb`,
  `kronos_bo6_zmb1`..`39` (900 characters each), `mp_bo6_store.gsc` saves those in `kronos\bo6zmb\builds.json`, and
  `zm_bo6_builds.gsc` puts them in the player's `favoriteweapons` in the match (result in `kronos\bo6zmbapply`).
- Entries: `<weapon>=<blueprint>;`, `@a` attachments, `@v` their blueprints, `@i` place in the list of saved builds,
  `@c` camo. For a saved build Kronos writes no `@c` (31 of 31 builds, 2026-12-18), so `camoref` was `camo_none` in the
  box and at a pickup (log). Charms and stickers have no entry at all.
- **Reticles:** Kronos writes none, and its match script sets `reticle` to "none" and skips entries it does not know. We write `@r`
  and set it on the build ourselves. The game's `buildweapon()` takes the same name as for a BO7 build (`reticledata:<name>`,
  public copy). A saved build gives it with `0x484d8b7ead300d6d`.
- **The starting weapon** does not use the build: `class.gsc` builds it from the loadout, and `function_d6a06bf022cc9c90` first makes
  the reticle "none" when the optic's data has no `reticlecategory` (public copy). `function_4af0b444e167186d( weapon )` reads the
  reticle that is on a weapon. First test (17:40): the menu half worked (13 builds with `@r`), the match half did not.
  **Second test (17:51, Survival): the reticles were really on the weapons** (start weapon `scope0` -> `scope3`, all 13 builds `scope3`,
  none refused), **but the match dropped a few seconds after the start**, before the HUD was up; the user could not boot any map. No error
  text anywhere. Not known yet: the start weapon or the 13 test builds, and whether the reticle's files are loaded in a match.
  With the script off, Cursed and standard loaded again (17:55 and 17:57). Third version: only writes the reticle into the builds, as Kronos
  does with the camo; no new starting weapon, no test builds. **Confirmed in-game (2026-12-18, standard, user and log):** the map loads, the ABLE18
  starts with the optic's normal reticle, and after dropping it and picking it up it has the build's reticle (`cer_reticle_microreflex04_01_zm`).
  So the reticle itself is fine in a match; the drop came from the new starting weapon or the test builds. Not tested: from the box,
  after Pack-a-Punch.
- **Swapping a held weapon:** `zm_sat_hornet_ee_roll.gsc` (`function_f1adcf6e411f375b`) notes ammo, Pack-a-Punch level, ammo mod and rarity,
  then `takeweapon`, `giveweapon`, `switchtoweaponimmediate`, and puts them back. We do the same for the starting weapon, as soon as
  Kronos's builds are there (`self.zm_bo6_zb_ver`, about 4.0 s). **Confirmed in-game (2026-12-18, standard, user and log)** with 3 s more: swapped
  at 7.0 s, ammo 45 / 300 kept. The user wanted it faster, so that margin is gone: swapped at 3.6 s
  (log, standard). At that moment the weapon has no reserve ammo yet (45 / 0): `zm.gsc` `on_player_spawned` fills clip and reserve of every
  weapon in `self.primaryinventory` after `begin_round_logic`, so the new weapon is filled too (confirmed by the user: 300 in reserve).
  **Cursed (2026-12-19, user and log):** the Grekhova kept the normal reticle, without a `RETICLE start` line. The script only looked at the
  weapon in hand when the builds came; with the melee weapon out it found no reticle and stopped. Now it looks through all weapons carried. Confirmed by the user
  in Cursed, also after Pack-a-Punch (log: swapped at 8.5 s, with the Grekhova in hand; with the melee weapon in hand has no log of its own).
- **"Disconnected due to transmission error" while a map loads (2026-12-19):** Cursed with 2 relics, on Firefly and Locust, also after a restart. No
  match script had been linked yet (no `frontend=0` line in `poi_reg.log`, no debug log). Cursed loaded on both maps later that day with the
  same mod files. Cause not found. Searched the public scripts: no quest remembers the starting weapon; `primaryweaponobj` is only
  used for statistics and by a killstreak.
- A saved build: `WeaponBuildEntry.new( controller, WeaponBuildUtils[0x63f4d0aba52160b4]( place ) )`, with
  `0x296e1ad6c0c05ba1` valid, `0xe8d8971e4e50aed8` weapon, `0x8ba57ffc3d100343` camo (public copy, 2026-12-18).
- If the game refuses a build with its camo, Kronos drops the attachments too ("blueprint only" in `bo6zmbapply`).
- **Confirmed in-game (2026-12-18, user and logs):** 31 of 31 builds got their camo, none refused; right camo from the
  box and after a pickup. Later in that session 6 builds, all made from a blueprint, were "not found" in the saved list
  (why is not known). They keep the camo already written; a new camo on them may only follow after a restart.
- The BO7 / BO6 tabs opening on the equipped weapon or operator: confirmed in-game by the user the same day.

## Weapons picked up from the ground

From the public copy of the game's scripts (`common_item_weapon.gsc`) and our `PICKUP` log lines (2026-12-15 and 16):

- **Every pickup** runs `item_weapon::function_5be1bc100827adc7` on the player. Before it gives the weapon it asks the
  shared function `"favorite_builds"` / `hash_b2236b923c23b575` ( item, weapon ) and goes on with the `[ item, weapon ]`
  it gets back. Nobody in the game fills that slot. After it, the game puts the item's Pack-a-Punch level, ammo mod and
  rarity on the weapon, then calls `#"hash_9aafcac01b1facc6"` and `#"item_weapon_picked_up"` with the weapon given.
- The starting weapons, wall-buys, box knock-outs and dropped weapons all go through it. Dropped weapons and box
  knock-outs carry `item.var_6828becb300b1c44` (what the game keeps of a dropped weapon); a weapon a script puts down
  fresh (wall-buy, quest) does not.
- **A Pack-a-Punched weapon** carries Pack-a-Punch parts in the weapon itself (the 1911: `sat_zm_pi_alcor_pack`,
  `sat_rec_pi_alcor_pap`; the Heron: `sat_zm_ar_heron_pack`) and a Pack-a-Punch camo; the item holds only the level.
- `getweaponcamoname( weapon )` gives the camo; the build's is `favoriteweapons[...].camoref`.
- Wonder Weapons have no build (Ray Gun: `build=0`).
- **Game scripts that look at picked-up weapons:** the Hornet Easter egg "roll" (four charms: `cos_sat_327_beckcat`,
  `cos_sat_328_puffer`, `cos_sat_330_puppet`, `cos_sat_329_ninjakite`), the Cursed script (`item.from_quest`, carousel
  `item.var_b9ee5f4f2da11ed6`), Ruby's relic challenge (a random Atlas, Orion or Timir without a quest mark, remembered
  in `level.weapon_relic`), the relic knife (`from_quest`), Pack-a-Punch (`item.pap_owner`), Ruby's Wonder Weapon, the
  Hornet sword, the Locust crossbow, Z-Tron (own weapons) and Mule Kick (reads the weapon given).
- **Seen with the mod (log):** Otter, Vulture, Puma, Heron, Shepherd (Cursed) and Timir, Shepherd, Kara (standard) got
  the build and its camo; the Orion without a build and a Pack-a-Punched Heron stayed as they were.

## Wonder Weapons in the Mystery Box

From the public copy of the game's scripts (`magicbox.gsc`, the six maps' quest scripts) and our `BOX` log lines (2026-12-16):

- **One switch** hides the map's own Wonder Weapon: `level.var_20cf5eda0c956d52`, set with
  `magicbox::function_2e49cd8681e36211( 1 or 0 )`. While it is 1, the box's Wonder Weapon roll uses the general list
  (`wonderweaponitemspawnlist`: Ray Gun, Ray Gun Mark II) instead of the map's (`level.var_8b6bf63f61fe01f9`), and the
  spin leaves the map's weapon out. Only `magicbox.gsc` reads it.
- **Who sets it:** every map's Wonder Weapon quest turns it on about 1 s into the match (log, every mode) and off when
  done. Directed mode turns it on for the whole match. Locust survival and a Firefly start-room event turn it off.
- **How a spin picks:** a roll of 0 to 100 against `level.s_magicbox_scaling.var_e706c54ff9d8cadc` (per range of
  rounds: `supportchance`, `equipmentchance`, `ultrachance` = Wonder Weapons ...). Inside the Wonder Weapon roll, one
  item from the list by weight; the map's own is the rarest. When that item is at its limit or the player already
  holds it, the box rolls again from the normal weapons (`level.var_54989577c4e434aa`), up to 10 times.
- **Limits:** `level.var_8d848b3dc37f33a9[ item ]` with `itemmax` and `spawneditems`; players holding one count too.
  The same 9 on every map: Mantis, Locust, Hornet 1, Ruby 2, three others 1, two others 0 (log). Firefly and Scarab
  have none. `magicbox::function_6c4ffb8218367c4b( item, n )` raises one: the Hornet and Firefly quests by 4, Locust
  and Mantis by 3, Ruby and Scarab not at all.
- **Box item names:** `itemspawnentry:zm_sat_item_weapon_ww_<map>`. Compiled, they give the hashes the map scripts
  use: Mantis `hash_415cacfc80d21aab`, Firefly `hash_e5db3b642aea010`, Locust `hash_4e5e12b8328b46fd`, Scarab
  `hash_4844829b9d56a021` (a way to name a hashed item: guess, compile, compare).
- **A forced box result:** `level.var_a28a6b70b096f4e5` = an item name (without `itemspawnentry:`) replaces the roll;
  the limit still applies. The game's training course uses it; our test tool `tools/test_tools` too (Wonder Weapons switch; `tools/test_box` until 2026-12-17).
- **Quests that need the Wonder Weapon** check it by name (`weapon.basename == "sat_ww_mantis_zm"` ...), so a box copy
  counts: main quest kills and shots (Firefly, Hornet, Mantis, Ruby), Scarab's Pack-a-Punch step, the Mantis
  upgrade (`charge_the_weapon`), Scarab's anvil Easter egg and challenges. Others wait for the quest itself:
  Firefly's Pluto upgrade, Hornet (`completed_ww_step_6`) and Ruby (`ruby_wwq_complete`) main quests, Locust
  (`ww_step_07`, `ww_step_08`), Scarab (`WW_STEP_6_COMPLETE`, one of four ways in).
- **A quest's reward is that exact item** (Mantis, Scarab, Firefly), so a box copy never finishes a quest. Ruby ends on
  any Ruby Wonder Weapon not from the box (`loot_source != "magicbox"`), only once its reward lies there.
- **Firefly's reward** can't be picked up by a player who holds a Firefly Wonder Weapon (`hasweapon`), and the quest
  waits for that pickup.
- **Survival** (`zm_rb_survival`, `zm_rb_r_mod_survival`): the Wonder Weapon quests don't run there (Kronos turns them
  on only outside Survival), so without the mod the switch is never on and the map's own weapon can come out. The
  Locust lighthouse raises its limit by 3 and turns the switch off at `magicbox_ready`. Our mod keeps it on there
  (the user's decision): Ray Guns only. Not with Mister Peeks Mayhem on (the rule `var_2a42ba6a1a4e260d`): there
  the map's own weapon can come out, as in the other modes.
- **Ballistic Knife (public game data, scriptbundle `itemspawnlist/hashed/ingame_zm.json`):** Cursed has its own box,
  `magicbox:magicbox_sat_zm_r_mod`, named by the Cursed rules (`gametypebundle/zm_rb_r_mod.json`). Its weapon list is the
  standard one with one sub-list swapped: `zm_sat_items_magicbox_weapon_misc_list_r_mod` instead of `..._misc_list`, the
  same 8 entries plus `itemspawnentry:zm_sat_item_weapon_me_ballisticknife`. So the Ballistic Knife is in the Cursed box
  only. Not checked: which box Survival and Mister Peeks Mayhem use (their rules are not in the public data).
  The box reads the list from `level.var_54989577c4e434aa` at every spin (set in `magicbox::setup_magicbox_weapons`,
  from the box's own `weaponitemspawnlist` or else `level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist`).
  The user's decision (2026-12-16): the Cursed box gives the standard weapons, so we put the standard list in.
  Quests: the knife's other uses are damage only (`zombie_damage.gsc`, a Kowakujo enemy); none needs it from the box.
  **Seen (test tool, Cursed, Paradox Junction, 2026-12-17):** 3000 rolls of each list with the box's own roll: the Cursed
  list 26 Ballistic Knives, the standard list 0, and the list the box uses with the mod 0 (the same as standard).
- **Nothing else changes with the standard list in Cursed** (checked 2026-12-17 in the public data, for the user's
  question about the map-only Ultra weapons of Totenreich, Kowakujo and Rex Infernus). The standard box list
  (`hash_337bdd61e4585be`) and the Cursed one (`hash_ae08efc47d42818`) share the same seven sub-lists with the same
  weights; only the misc one differs, and `..._misc_list_r_mod` is `..._misc_list` entry for entry (same weights,
  same two entries without a weight) plus the Ballistic Knife: 55 against 56 weapons. The per-map item list files
  (`itemspawnlist/hashed/zm_sat_<map>.json`) replace none of these lists, and the per-map Wonder Weapon lists are
  the same in both boxes (Ray Gun, Ray Gun Mark II, the map's own). The box's other lists (support, equipment,
  Wonder Weapons, misc, the map's extra list) are not touched by this change.
  How the names were matched: the data keys lists by the game's FNV-1a hash (start `0x47F5817A5EF961BA`, prime
  `0x100000001B3`, lowercase, 63 bits) of `itemspawnlist:<name>`, and items of `itemspawnentry:<name>`.
- **Seen in Survival (log):** standard Survival on Astra Malorum and Cursed Survival on Paradox Junction: `Ray Guns only`
  from 0 s, and the box gave a Ray Gun and a Ray Gun Mark II.
- **Seen with the mod (log):** Mantis (Cursed, no test tool), Scarab (Rex Infernus, Cursed) and Firefly (Ashes of the
  Damned, standard, with the test tool): the switch was off from 1 s and the map's own weapon came out of the box.
- **A quest finished with a box copy in hand (log, Cursed, Mantis, with the test tool, 2026-12-17):** the first spin gave
  `sat_ww_mantis_zm` (27 s, limit 1/1). The user kept it through the quest; the reward appeared at 8.6 min (2/1: the
  quest spawns it itself, the box limit does not stop it), was picked up, and the limit went from 1 to 4 (the quest's +3
  when done). After that, each pickup of a Mantis raised the count: 3/4, 4/4, 5/4. It seems a dropped and picked-up
  weapon counts as a new copy; at or over the limit the box just rolls another weapon. The game's own counting, not ours.

## Test results (v0.1)

| Mode | Cursed Reimagined | Picks | Result |
|---|---|---|---|
| Cursed Survival | on | Jäger 45 akimbo + ballistic knife | Full build at spawn, PaP I keeps akimbo |
| Cursed | off | Jäger 45 akimbo + ballistic knife | Full build, PaP III on both |
| Mister Peeks Mayhem | off | 1911 akimbo + Maru | 1911 build, Maru via loadout weapon, PaP III |
| Cursed Survival | off | BO6 usugar9 + BO6 pickaxe | Both via loadout weapon, PaP III keeps akimbo |
| Mister Peeks Mayhem | off | AR + shock baton | 1911 kept, melee swapped |
| Cursed Survival | off | Jäger 45 single | Stays single after PaP I |
| any | off | 1911 without akimbo | Single at spawn, akimbo after PaP (stock) |
| any | off | AR (default 1911 build) | 1911 with Zombie Build |
| any | off | Going down | Keeps the swapped pistol and melee |

Still untested: see "Test results (armor and HUD)" below.

## Test results (armor and HUD)

2026-12-14, only this mod on, unless the row says otherwise:

| What | Mode | Result |
|---|---|---|
| Levels I to III | Cursed | Bought for 2500, 5000, 10000; wall blue, purple, orange |
| Gold after level III, gold-only relic | Cursed | Works in diagnostic 1.3 (same code), not tried with the mod itself |
| Self-revive icon on the portrait | Cursed | In place, gone after going down |
| Renamed mod | Cursed | Pistol and melee swap, no vest, prices and icon work |
| Area name, purple lightning theme | Cursed | Shows on entering an area, fades after 5 s, lightning behind the text. Size 0.75 chosen |
| HUD changes with another theme | Cursed | Off: the normal compass and icon |
| Changing the theme during a match | Cursed | Live both ways: the 19 hidden parts and the icon go back to the game's values (log) |
| Map order | Standard, Directed, Cursed, Survival, Cursed Survival | Right order (user, log) |
| Map order | Rogue Run | Right order (user) |
| Hidden operators | Operator select screen | The eight are gone (user, log) |
| Moved operators | Operator select screen | Cowboy and skeleton officer are blocks 10 and 11 (user, log) |
| Sorted operators | Operator select screen | 11 fixed, 41 by name, the 4 BlackCell ones last: Catalyst, Cipher, Revenant, Valkyrie (log). Replaced 2026-12-17 by the user's own order, `docs/OPERATOR_ORDER.md` |
| Operator names and loot ids | Operator select screen | All 52 shown ones logged with name, loot id and skins (log, 2026-12-17), in `docs/OPERATOR_ORDER.md` |
| Crew background | Operator select screen | The game's crew image on THE WARDEN: purple background and the animated effect in one image (user, screenshot). A plain colour of ours under the picture works; the first one was too blue (user, screenshot, 2026-12-17). The user then chose the crew image for both |
| BO6 camo tile | Gunsmith > Camos > Universal | Says BO6, normal frame, no logo (user, screenshot). Its name was still yellow; the fix for that ran without errors (log) |
| Camo category order, BO7 Cut and BO7 PAP | Gunsmith > Camos > Universal | The user's order across the rows, BO7 Cut 10, BO7 PAP 34, also after coming back from a category (user, screenshots, log, 2026-12-17). 1911, Ballistic Knife, Samar, Ray Gun; the Ray Gun has 56 in Kronos's category, 22 stay in BO7 Cut |

**CVP OPTIONS, confirmed by the user and the logs (2026-12-18):** standard with both options on, and with the HUD option off; Survival with both
on; Mister Peeks Mayhem with both off (still our HUD and no vest). Plain Cursed goes through the same check as Mayhem; no log of its own.

**Still untested from CVP OPTIONS (2026-12-19):** only co-op; the user tested the rest. The armor runs in the match scripts, at the host,
so the host's option counts. The HUD option is read there too, but reaches the screen through `setdvar( "cvp_our_hud" )` at the host: another
player's screen may not get it.

**Still untested:** co-op (2+ players); Cursed Reimagined on with a non-pistol starting
weapon, and with the armor and HUD parts; respawning without a vest; saved rounds; armor
purchases in Cursed Survival; buying a second self-revive (the icon should come back); the menu
fixes after a match, and the operator and camo screens outside Zombies.

## The player card and the self-revive icon

From the public dump of the game's screen files (`ProjectHiNAtyu/CoDs_Lua_Dump_IW8Plus`,
folder `Sourcecode/SAT_S6_Last`, facts only, no license). The icon's new place is confirmed in-game.

- **Card:** widget type `0xD30BF3E68FB029BB` (`BRHUDHealthAndArmorContainer`).
  Its parts are fields of it, by hash.
- **Armor plates:** field `0xA515856DFE7F1A41` (`BRHealthEquipment`).
- **Self-revive icon:** field `0xD33144CE9E24A5BB` (`BRHUDPlayerStatusIconRevive`),
  30 x 60; the cross is the picture `0xDD40200319D54E84` in it. The game's
  animations set the icon's position. Not `0xC1507E7953500A40`
  (`StatusIconRevive`): that one is never built in Zombies (log).
- **Teammate's card:** type `0xE54B4026FF46FE99` (`BRHealthAndArmorBarsPartyMember`),
  with the same icon and portrait fields. Where its cross ends up is in animation
  data the dump doesn't have, so the icon part logs it when such a card exists.
- **Portrait:** field `0x0CD5C9989138A349` (health bars), in it
  `0x489F6653667638E3` (`ZMOperatorPortrait`), in it the picture `0xB5A5CF4077B52CB2`.
- **Position:** `getCurrentGlobalRect()` gives a widget's place on the screen,
  `SetAnchorsAndPosition( 0, 1, 0, 1, left, right, top, bottom )` moves it, counted
  from its parent's top left corner.
- **Script to screen:** a dvar set with `setdvar( "name", "1" )` can be read in Lua
  with `Dvar.GetDvarString( xhashdvar( "name" ) )`.

## The compass and the area name
From a public copy of the HUD files. Checked in-game: hiding the parts (12 in the
compass, 9 in the heading) leaves only the area name.

- **Compass:** widget type `0x56CD14A086232B2F` (`Compass`), also a field of the Zombies HUD.
  Holds the bar, its glow and letters, and the heading.
- **Heading:** `0xDD1A75B992B1FD93` (`CompassDegree`), a field of the compass. Holds the
  degrees (`0x44577C32585CA330`, or `0x0996E7B69336EEDA` for N, E, S, W) and the area name.
- **Area name:** text `0x02BB694A8A1C1C5E` (the game's name: `LocationCallout`) in the heading.
  The game sets its text and color (the same color value as the degrees). In the
  game's own place it is at 912,62 to 1108,88 on a screen 1080 high.
- **Theme pictures:** fields `0xCA703C78CC727608` and `0x0865D1A8DDA4CC63` of the compass,
  912 x 128. The HUD theme fills them, so each theme has its own effect there. We show both:
  in Aetherium only `0x0865D1A8DDA4CC63` (the theme's `compass_backer_image`) should have
  a picture, going by the public data, so that one is the lightning.
  In Aetherium the line is about 5 percent of the picture's height above its middle,
  the middle of the glow about 3 percent (measured in screenshots). The heading is added
  after the pictures, so the area name is drawn in front.
- **Where the theme's pictures come from:** data source `hud_editor`, in it
  `current_theme_bundle` (the applied HUD theme), values `0xB6EEEB97D2C624F1` (first
  picture) and `compass_backer_image` (second). The compass only builds the two parts when
  `HUDEDITOR[ 0x21C0204DBBC3B668 ]()` is true. The player card has theme pictures too.
- **Files in the dump:** compass `hash_5c11773c444b9cf0.lua`, heading
  `hash_679627ad0bca0f28.lua`, HUD themes `hash_7ea203a34f74282e.lua` and
  `hash_4cb6a136fdecc4c7.lua`, player card `hash_13340336b3064395.lua`.
- **Reading a widget:** `GetAlpha()`, `GetScale()` and `GetAnchorsAndPosition()` (a table:
  `left`, `right`, `top`, `bottom` and `leftAnchor` ... `bottomAnchor`) exist, so what we
  change can be put back exactly. `IsVisible()` is false for an alpha of 0 too.
- Field `0x48EADE0F687544F8` of the compass seems to draw markers on the bar (a guess).
- Every part keeps its own name in field `0x08B72E07B55C3AC0`. `getFirstChild` and
  `getNextSibling` go through the parts of a widget. `SetAlpha( 0, 0 )` hides one at once.

## HUD themes
From the same public copies. Reading the number in a match works, also right after the
player picks another theme during the match (log, 2026-12-14).

- **Which theme is on:** `_DataSources.hud_editor.current_theme_bundle`, read with
  `:GetValue( controller )`; the controller is `Engine.GetFirstActiveController()`.
- **Each theme has a number**, its `lootid`: Aetherium 123282, Default 114130, Iris 123572,
  BlackCell 124811. The full list is in `ate47/bo7-source`,
  `src-2026-10-17/scriptbundle/hudtheme/`.
- The saved choice is the profile value `appliedhudthemeid`.

## The score feed
Read 2026-12-18 in Kronos's files and the public game scripts. Our change works in a standard match with the HUD option off
(`SCORE FEED the game's own is back, frames waited=1`, and confirmed by the user).

- **The game's own:** a kill shows in the middle of the screen ("+150 Critical Melee Kill"), from `killeventtextpopup()` in
  `scripts/mp/events.gsc`. It returns at once when `level.var_f5062c36d13e920c` is 1. The Cursed script (`zm_rb_r_mod`) sets that.
- **Cursed:** numbers beside the player card instead: the game's `ZMPlayerInfo` (`0xac6292508927d6f5`) gets one more part
  there (`0x5c4f58305b1b40d0`).
- **Kronos, in the other modes:** `custom_scripts\cursedpointshud.gscc` sets the same flag, once, at match load, in `zm_rb`, `zm_guided`,
  `zm_rb_survival`, `zm_rb_startroom`, `zm_rb_echo`, `zm_training_course` and `zm_rb_daisy`. `Assets\Lua\cursed_points_hud_post.lua`
  draws the numbers; its global table `LumenCursedPointsP2` has `enabled` and `Disable()`.
- **Directed (`zm_guided`, 2026-12-19):** it had Kronos's numbers too (user). It is now always as
  standard with both options off: `cvp_game_hud` = 1, so the empty GobbleGum slots show too. No option reaches it: tested with both on
  (user, and the log: `SCORE FEED the game's own is back, frames waited=1`, no `ARMOR` line).
- The flag only stops the text: Essence and score events are given elsewhere.

## The permanent upgrades of Rogue Run
From the public copy of `zm_rb_echo.gsc` (2026-12-19). Confirmed in a match on Kowakujo the same day, with both options on (user, and the
log: `owns 8 of 8` 15 s after the spawn): the better pistol, armor upgrades among the rewards, our HUD, Rogue Run's own armor.
Not seen yet: a Pack-a-Punch crystal (the rewards are random), and Rogue Run with the HUD option off.

- Eight upgrades, each tied to an online achievement in `level.var_d0ac5374bbc2b3a0`: `start_pistol_uncommon` (71018), `start_pistol_rare` (71020),
  `extra_portal` (71012), `extra_portal_2` (71007), `unlock_pap_crystals` (71011), `unlock_aether_tools` (71004),
  `unlock_armor_upgrade` (71019), `unlock_wonder_weapons` (71003).
- The two portals are separate (places 4 and 5 of the portal list), so owning both gives two more. The pistol is the better of its two.
- What a player owns: `self.var_e0b80cc615b06c35[ name ]` = 1. Only `zm_rb_echo.gsc` uses these two fields, no quest script.
- None of the eight is in Kronos's `challenges.tsv`. Adding them there is no way out: the launcher checks that file by its hash, and it is not part of a mod.
- The best weapon rarity and Pack-a-Punch level follow `level.zm_relic_tier` of the match, not these upgrades.

## The ammo count in the weapon circle
`lua/cursed_vanilla_plus_ammo_in_circle_post.lua`, Aetherium theme only, where our HUD shows.
Found with the UI inspector and the public dump (2026-12-18); the places below were tuned on
screenshots until the user called them **perfectly centred** (2026-12-18). Keep them.

- **The corner** is one game widget, `ZMHUDLoadoutWidget` (build type `0x05671cb57eb82497`,
  about 360 x 200, its origin at about 1533, 851 on a 2031 x 1080 screen). With Aetherium the
  game never moves its parts, so a place we set stays.
- **Weapon picture:** two copies (`0x1636f88bf5d83896` main, `0x69cee846c0c6d4aa` faint);
  guns show a rendered picture, melee weapons an icon in the same widget.
- **Ammo numbers:** `ZMAmmoCounterPanel` (`0x979c695fd683d45c`, game place -125..157, 40..120)
  > AmmoCounterPanel (`0xcc883c4f7bf18671`) > AmmoCounter (`0xbcc54b148b646f21`). Clip number
  right end at x 204.5 in the panel, the akimbo left clip's at 131; about 28 wide per clip
  digit, 12 per reserve digit. The game cannot measure text: we centre by digit count.
- **The centred places (final):**
  - middle of the numbers at **x 222, y 107** in the corner (the numbers' middle is 50 below
    the panel's top);
  - fire mode icons (`WeaponAltInstruction`, `0xaba06547da296214`, 100 x 27) at
    **left 183, top 198**;
  - scorestreak icon (`0x18b65747a92461e5`, inside the ammo panel) pinned at **left -15,
    middle y 80, 80 x 80**: just left of the I / II boxes.
  - ammo mod icon (`0x4126cc0e7b8196fd`, 32 x 32) and Pack-a-Punch tier (`0xe0b3b9f107fab685`, 20 x 20),
    both inside the ammo panel, right of the numbers (placed from the panel's right edge and middle):
    on the circle's edge at **195, 179** and **269, 179**, under the akimbo numbers (2026-12-18, the
    circle's edge about 81 from its middle; confirmed in-game by the user). They are not in the fire mode
    part (`WeaponAltInstruction`), which holds only the fire mode icons.
  - **while the corner has the game's look** (option off, melee weapon, other modes) only the tier moves, to
    **266, 195**: the game has it at 258, 190 and the ammo mod at 198, 196, not mirrored around the circle
    (looks centred at x 232). Both game places are in the game's own screen file. 191 was a little too high (the user, 2026-12-18).
  - The circle is not centred on the weapon picture (219, 112.5): the first try there and a
    second at 259, 122 were both off.
- **Melee weapons** (`<game>_me_...`) keep the game's look, except the Ballistic Knife, which
  has ammo and is treated as a gun (the user, 2026-12-18).
- **Weapon switches:** a check every 0.1 s alone showed the game's place for a moment after
  switching from a knife to a gun. We also subscribe to
  `DataSources.alwaysLoaded.player.currentWeapon.name` (`SubscribeToModel`, as the game's own
  WeaponImage does) and check at once.

## The operator and camo screens
From the same public copies, checked with the log (2026-12-14).

- **Operators:** `OPERATOR[0xf984b15da88608ac]( controller, options )` returns the sorted list and how
  many are unlocked. An entry has `lootID`, `ref` and `bundle`. The grid has 13 columns; its first
  tile is the shuffle tile, so the first operator is the second tile.
- **The game's own order** is by side (`superFaction`), then by a number stored with each operator
  (`displayOrder`). So there is no better default to fall back on: this is the order that looks random.
- **Is it a BlackCell operator?** `OPERATOR[0x8c28fc94b77fed2a]( ref, season )`, with the season from the
  operator's details, field `0x28dfd5e2759ba3f8`. The tile asks the same for its colour.
- **The operator tile** is widget `0x830b559187400e41` (`ButtonOperatorSelect`). Its picture is part
  `0x2ab612888528489a`; behind it, part `0x3281713f79b37c0c` is the crew image (purple background with
  an animated effect, one image). The tile function `0x5bd0e218f082370c`( tile, operator details ) shows it
  when `OPERATOR[0xb60abd1d0ee08560]( details )` is true: the operator's list of games (field
  `0xd55de59fd0461c20`) has this game in it. The game first calls `SetOperatorLootID`, so
  `tile._operatorLootID` is the operator's loot id by then. The part exists only in some modes (the
  condition `CONDITIONS[0x6597dbc5b9c78590]`, true in the Zombies menus).
- **Colours:** `SetRGB` takes `{ r, g, b }` from 0 to 1 (or the game's colour numbers). On the operator
  screen a colour shows about 1.5 times as bright as set. `a:addElementBefore( b )` puts `a` in `b`'s
  parent, just under `b`.
- **Camo categories:** `WEAPON_CAMO_CATEGORY[0x5edef36c87c43df4]` fills the list of tiles in
  `WEAPON_CAMO_CATEGORY[0x2931b7f8ff93f2af]`. Only BlackCell has `isPremium` there.
- **MWII, MWIII, BO6 and BO7 Cut Content are tiles Kronos adds**, in `LUIFPSCounter.lua`
  ("camo categories: cut content tiles" in the log).
- **Grids use their widgets again** while scrolling (`virtualizeDataSource`). A widget that changes
  its look for one tile must change it back for the next; the camo tile doesn't.
- **Kronos's extra camo categories** (`LUIFPSCounter.lua`, read 2026-12-17): each is a list of camo groups (one camo,
  its loot ids on all weapons); for a weapon it shows the groups none of whose ids is in another category. It runs its
  camo set-up before every widget the game builds and wraps three functions again when another one is there: the
  tile fill, `WEAPON_CAMO_CATEGORY[0xa5b4e3922e70bfe6]` (a category's camos) and `WEAPON_CAMO[0xb31cc9599692e6fd]`.
  It also wraps the tile-number function `WEAPON_CAMO_CATEGORY[0x9a9d38f26b83d305]`, answering for its own tiles by
  their place. Its notes are locals: this game's `debug` has `getinfo` and `traceback`, but no `getupvalue` (log).
- **BO7 Cut Content's camos by name** (log, 1911): `sat_camo_exotic_01`..`10` (cut from the game),
  `sat_camo_pap_<map>_01`..`03` and `sat_camo_relic_<map>_01`..`03` (the maps' Pack-a-Punch camos), and
  `sat_camo_pap_global_04`, also in another category.
- **The Camos tab** is widget `0x362dd8d6deed5589` (`CamoCategories`), a grid of 2 rows filled column by column. The
  Gunsmith fills the tile list and then calls `TAB[0xe48c3b2eb6514028]( menu, tab type, ... )`, which does nothing when
  that tab is already open: coming back from a category, the list is new but the tab is not.
- **Opening a tile:** the game asks `WEAPON_CAMO_CATEGORY[0x9a9d38f26b83d305]( controller, place - tiles before )`
  (`0x6c9c8cfe88a4825e` gives "tiles before", 1 for Unlocked) and then `WEAPON_CAMO[0xcc8ead9ead6e2a32]( controller,
  category )`, which fills `WEAPON_CAMO[0x5e80d963c7f29703]` and sets the grid's count. The `<` `>` arrows use
  `0xe3f525aa32807849` and `0x3b7ace65b86ba5d5` on the game's own categories only.
- `ACTIONS[0x52ba1b6fe5fa3c7b]( widget, controller, look )` gives a widget another look;
  `0x7ad14c6e7156b923` is the normal one.
- **Watching a value:** `widget:AddDataSourceSubscriber( target, get_value_from_data, on_value )`.
  It is called again when the widget gets other data.
- **The shuffle tile** (read in the public copies, 2026-12-19): `OPERATOR[0x28572aa1432e0304]( controller, kind, side )` picks the operator.
  Shuffling all asks the list we filter; shuffling favourites takes any saved favourite
  (`PLAYERPROFILE[0x7766374e6d556a11]`), so a favourite we hide can still come up, and it has no tile left to remove it with.
  The user got a hidden robot that way (the likely cause, not proven). The same saved list gives the place of a favourite when
  one is removed, so never filter it outside the shuffle.
- **Picking a BO6 operator does not work in Kronos (seen 2026-12-18, Cursed Vanilla Plus off, so not ours).**
  The pick is saved (Kronos's log line `lobby: local operators west <ref> east <ref>` changes with each pick;
  east was NIKOLAI, `6eb958c258f756f0`), but the lobby shows the operator picked before, and a match loads with
  T.E.D.D. instead. Once, after BO6 picks, no pick changed the saved operator at all, BO7 ones too, and a map load
  hung; later runs saved picks again without any change of settings (cause unknown). In the match log Kronos builds
  its BO6 skin table only after the match scripts link ("BO6 pack is loaded now - running the skin table build
  again"), which may be too late for the player's operator. A copy of the saves from that day is in
  `cod25\players_backup_2026-12-18_0049`. Kronos's settings have a match option "BO6 Operator" (`bo6_operator`) that
  switches to a BO6 operator during a match.
  Later the same day (2026-12-18) a BO6 operator picked from our tab did load in a Cursed match: the bug comes
  and goes.

## The BO7 and BO6 tabs
Proven in-game 2026-12-17 and 18 (`tools/ui_inspector`, our log lines, the public dump). The full story of the
runs is in `openspec/changes/archive/2026-12-18-bo7-bo6-menu-tabs/design.md`; the files are
`lua/cursed_vanilla_plus_menu_operator_tabs_post.lua` and `lua/cursed_vanilla_plus_menu_weapon_tabs_post.lua`.

- **The game's own tab rows can't be used in Zombies.** Both screens have a tab row `0x80d06d74ad5d2a5c` (BO7, BO6,
  MW3), built only when `LOADOUT[0xfb636265a05082e6]()` says yes. Forced on, the weapon list became the game's
  "Legacy Weapons" screen (one BO6 tab, no way out of the menu) and the operator screen's menu code failed. So the
  tabs are our own; where the game's row is on (Multiplayer, Warzone) our files stand aside.
- **Operators:** the screen is SoloOperatorSelect `0x6f5877a0229c03a2`, the OPERATORS tab of the lobby menu. It keeps
  its list in `_operators` and draws grid `0x6f9269969df7d039` from it (`SetNumRows`, `SetNumChildren`,
  `RefreshContent`). **A BO7 operator has the field `lootIndex`, a BO6 one has none** (all 52 / 72, no exception);
  the "list of games" field `0xd55de59fd0461c20` does not tell them apart. The skin screen is ItemDetails
  `0x2bf79e19a8b0091c`.
- **Weapons:** the weapon list screen is WeaponBaseSelect (`#x044300646996dd154`). `WEAPON[0x651a6c4adce94d00]( picker,
  controller )` fills its list each time the class changes, and as its last step hands the same table to
  `LOADOUT[0x2a4a8b69a4073ac3]( controller, list, blueprints )`, which shows it. A row's `bundleData` holds the weapon
  name (`0x89e9c01960f4c582`): `sat_` is BO7, `t10_` BO6. Heading rows (SEASONAL, PROGRESSION) have
  `0xe960b8e9adb741b0` true and their text in `0x39f7fcec8fcb623d`. Cutting that table in place just before it is
  shown keeps the picker, its scoped data and the screen in step. The builds list is `0x5021d169df7de2f8`.
  Which view is open is the game's value `_DataSources[0x08a94a07b5502cf8][0x41cbd901b87fabb6][0xf5e2f4190ce482de]`
  `[0x8c58f68f1b37dd22][0xad24d66cac2db1e8]`: 1 the weapon list, 2 the builds (table `WeaponBuildUtils[0xa8779724e5380640]`,
  public copy, 2026-12-18). The focus alone is no safe sign: the stick still switched tabs in the builds view.
- **The right stick** reaches the menus as event `0xdbc220b2d867b42c`, sideways in `rightStickYaw`. On the operator
  screen it did nothing before; on the weapon list it switches STATS / MASTERY (the panel does not switch by itself).
  Its prompt is `[{button_stick_horizontal_r}]`.
- **STATS / MASTERY** (public copy of WeaponBaseSelect, 2026-12-18): the picker hears the gamepad button event
  `0x13db0863509199a1` (its handler in `m_eventHandlers`), asks `CONDITIONS[0xa8fd4d43f1b91b42]` / `[0x52f6ced43ad4074f]`
  ( picker, event ) whether the right stick went left / right, and sets two on/off values with
  `DatasourceUtils[0x45c26814372f380e]( controller, value, on )`: off = STATS, on = MASTERY. The values are
  `_DataSources...[0x8c58f68f1b37dd22][0xc5afc092f2bf14c9]` and, when `MASTERY[0x73faf8416d26772b]()`,
  `_DataSources[0x65bd4931568b0af6][0x294fa1b3f0f5f070][0x5da8a0d5db28bc7e][0xc5afc092f2bf14c9]`.
  The panel is LoadoutItemDetails `0x354c9534d2cdc8b2` (a part of the picker); its RS prompt left of STATS is the
  text `0x356cf8ff6e7ead5b`, built only when MASTERY is shown, faded by the game's own animations.
- **Clicks and input:** a click on a widget is event `0xe6b5f268c17d0d24`; `0x63f8d1201ea0ad95` tells whether mouse
  and keyboard are in use (the stick icon hides then).
- **Pictures of our own:** `images/<name>.png` of the mod, used by name (`cvp_tab_bo7`). The game keeps them open
  while it runs, so `deploy.ps1` copies only pictures that changed.

## The CVP OPTIONS button and page (2026-12-18)

- First test box, log of 14:44: a click was remembered (`cvpnoarmor` in `kronos_bo6_zmb39`, written to Kronos's
  `builds.json`, all builds intact), but a new dvar made from the menu was refused (`match dvar false`). So the match has
  to read the remembered entry. It survived a restart (`remembered as 0 (setting 39)` in the next
  game start). The match sees it: `CVP OPTIONS: armor=1 hud=1` in `debug_zm_rb.json` (15:02).
- Right after the lobby appears the settings are still empty: Kronos's lobby script (`mp_bo6_store.gsc`) has not read
  its file yet. It fills all 40 at once, each only when empty, so a change written before that could replace what the
  file has. Our page waits until one has text, or 5 seconds in the lobby without any.
- The lobby's controller routes are in the `navigation` table (`up`, `down`, `left`, `right`) of each button. The game
  writes them again in `Lobby[0xb844a5a5b69a9834]` (public copy of the menu scripts).
- The settings screen (`0x62fef28ef5004504`) asks `OPTIONS` for its pages and rows; Kronos's Debug Options add rows
  the same way. `ACTIONS[0x8ae007e284e3fc26]` opens it at a page. Our own page in it works (second test, 2026-12-18).
- LOADOUT, AUGMENTS, ZOMBIES SKINS and FIRING RANGE are the widget `0x5347348e83c176eb` (`MPWeaponMenuButton`), its text the
  field `0x39f7fcec8fcb623d`. It needs no data of its own and takes any size (read in the public copy); CVP OPTIONS uses it.
- Button events: `0xb0a3c7cac3e03af5` is "got the focus" and `0xe7eefe998522ec88` is "pressed".
- The settings screen brings up the settings drawer when it closes, unless it was opened "by shortcut" (third value
  of the open function). A group of rows without a name is shown as UNAVAILABLE.

## A vest level of 0 in the game's own scripts (2026-12-18)

From the public copy of `zm_armor.gsc`, `zm_save.gsc` and `zm_sat_scarab_boss_fight.gsc`; only the division was tried in-game:
- The game gives level 1 only when a player has no level at all. After our part set 0, a respawn gives 0 again, so a level
  above 0 later on always comes from a purchase, a quest, a pickup or a GobbleGum.
- **Saved without a vest, loaded with the armor option off (2026-12-19, user):** no vest, the wall says level 1 for 0 and sells nothing: the
  game's price list has no level 1. Kronos's save file had no `armor_level` at all (it leaves out zeros). Our rescue
  (`start_if_saved_without_vest`) never started and the log does not say why; its check needed `is_loading_saved_round` and a level that
  equals 0. Rewritten: with the option off, any living player at level 0 starts it. It logs level, kind and the loading mark. Works (user).
  The other way round, saved with level II and loaded with the option on: level 2, 300 of 300 points (log, 2026-12-19).
- A saved match keeps level 0 and gives it back, but the room for armor points may then be that of level 1 (375). The
  armor part sets it to 0, or a plate would be divided over 0 levels.
- One Scarab boss attack takes `maxarmorhealth / platecarrierlevel`: 0 / 0 without a vest, in the Cursed modes too.
  **Harmless:** `tools/test_tools` tried it in a standard match (`divide_zm_rb.json`, 2026-12-18): `0 / 0` and `375 / 0` both
  give 0, and the script goes on.
- `#"is_loading_saved_round"` is the game's function `hash_8b52dcc4e869e5e5` (checked by compiling both names).

## Finding the real name behind a hash
The hashes in the screen files (Lua) are plain FNV-1a, 64 bit, of the name in lower case:
start at `0xCBF29CE484222325`; for each character, xor, then multiply by `0x100000001B3`.
So a guessed name can be checked without the game: `compass` gives `0x56CD14A086232B2F`.
The hashes in the public GSC and json data are made another way and don't match these.

**A hash that starts with a zero loses that zero as text** (2026-12-14): `0abec982187838da` shows as
`#x0abec982187838da`, not `#x00abec...` (the first digit after `#x` is the kind of hash). Searching a
module for the full text then finds nothing. Get the key from the game instead:
`rawget( Lobby, CLUA.PushXHash( "0x0abec982187838da" ) )`. Names of files (maps, cards): `CLUA.PushXHashAsset`.
