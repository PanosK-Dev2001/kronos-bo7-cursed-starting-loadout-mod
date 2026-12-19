# Cursed Vanilla Plus

A Black Ops 7 Zombies mod for the [Kronos](https://github.com/Divity/kronos-data) offline client.

The normal Cursed modes, with a few improvements:

- **Your own starting weapons.** Cursed always starts you with the 1911 and the
  knife. Here you start with the pistol and melee weapon from your normal Zombies
  loadout, built with your saved Zombie Build (attachments, camo, everything).
- **Start without an armor vest** and buy your way up from level 1.
- **CVP OPTIONS in the Zombies lobby:** turn the start without armor and our HUD on for standard and Survival matches too, and the HUD for Rogue Run.
- **Other ammo crate prices,** lower in Mister Peeks Mayhem.
- **GobbleGums drop their power-up in front of you, in every Zombies mode,** as in BO6, instead of starting it at once.
- **Weapons from the ground get your Zombie Build, in every Zombies mode:** a weapon knocked out of
  the Mystery Box comes with your attachments and camo.
- **The map's own Wonder Weapon in the Mystery Box from the start, in every Zombies mode,** without
  doing its quest first. In Survival the box gives only the Ray Guns,
  except with Mister Peeks Mayhem.
- **Every permanent upgrade in Rogue Run from the first match:** the rare starting pistol, both extra portals, and Pack-a-Punch
  crystals, Aether Tools, armor upgrades and Wonder Weapons among the rewards. Nothing is saved to your progress.
- **The same Mystery Box weapons as in the standard mode:** Cursed adds the Ballistic Knife to its box; we
  take it out again. You can still pick it as your melee weapon.
- **A tidier HUD in the Cursed modes,** with the Aetherium theme: the area name without the compass, the self-revive icon on your
  portrait and the ammo count in the weapon circle. In standard, Survival and Rogue Run it is an option.
- **Two fixes beside the ammo, in every Zombies mode:** the Roman numeral boxes are all as bright, and the Pack-a-Punch tier
  sits opposite the ammo mod icon (Aetherium theme).
- **The game's own score feed in standard, Survival, Directed and Rogue Run:** kills in the middle of the screen again ("+150 Critical Melee Kill").
- **Tidier menus, in every Zombies mode:** maps in the right order, no broken or
  duplicate operators, the BO6 camos under their own name, the camo categories in our order (with
  Kronos's BO7 cut content split into BO7 Cut and BO7 PAP), and no level widget or mode box cluttering the menus.
- **GobbleGum HUD fixes, in every Zombies mode:** the START :: EQUIPPED frame and its text sit on the first three
  GobbleGums, and used GobbleGums leave no empty circle (in standard, Survival and Rogue Run only with the HUD option).
- **BO7 and BO6 tabs, in every Zombies mode:** with Kronos's Carry Forward and BO6 Operators on, each weapon
  class and the operator screen get a BO7 and a BO6 tab, switched with the right stick or a click.
- **Start in the Black Ops 7 menu** instead of Call of Duty HQ.

Called "Cursed Starting Loadout" up to v0.3.

## What it does

| Your pregame loadout | You spawn with |
|---|---|
| Starting weapon is a pistol (BO7 or BO6) | That pistol, with its full Zombie Build |
| Starting weapon is anything else | The 1911, with your 1911 Zombie Build |
| Melee weapon picked | That melee weapon, with its Zombie Build |
| No melee picked | The knife, with your knife Zombie Build |
| No Zombie Build saved for the weapon | The weapon as your loadout built it, or the plain default |

- Active in **Cursed**, **Cursed Survival** and **Mister Peeks Mayhem** only. In every other mode
  matches are untouched, unless you turn an option on (see CVP OPTIONS); only the menus, the HUD, the power-up GobbleGums, weapons picked up from the ground and the
  Mystery Box's Wonder Weapons change (see Menus, HUD, GobbleGums, Weapons from the ground and Wonder Weapons in the Mystery Box).
- Works **with or without** [Cursed Reimagined](https://github.com/MeowRaK/bo7-cursed-reimagined).
  With it, your starting pistol keeps its full build at spawn even when Cursed
  Reimagined's "Zombie Builds = PaP" option is on. So does a weapon you pick up from the ground. Everything else (Mystery Box,
  wall-buys, Pack-a-Punch) keeps Cursed Reimagined's behaviour.
- Pack-a-Punch, rarity upgrades and going down all work normally. The stock
  game still makes the 1911 akimbo when you Pack-a-Punch it.
- **Pick right before the match:** on the Confirm Loadout screen of a Cursed
  match, Edit Loadout now opens the pistol and melee slots. The pistol slot
  offers pistols only; tactical and lethal stay locked, as in normal Cursed.
- Your picks are saved in your normal Zombies loadout, so picking them in the
  Zombies menu works too.

### Start without armor

You spawn with no armor vest and no plates. The armor wall buy sells one level at a time:

| You own | The wall sells | Price | With Mister Peeks Mayhem | Chalk |
|---|---|---|---|---|
| No vest | Level I | 2500 | 2000 | Blue |
| Level I | Level II | 5000 | 4000 | Purple |
| Level II | Level III | 10000 | 8000 | Orange |
| Level III, when the match sells gold | Gold | 45000 | 45000 | Gold |

- The armor plates on the HUD are hidden until you own a vest. Plates can still drop and be crafted.
- **With Cursed Reimagined on, this part stays off:** that mod has its own start without armor.

### CVP OPTIONS

A button above SELECT MATCH in the Zombies lobby, for mouse and controller. Everything there is Off until you turn it on, and
stays as you left it after a restart.

| Option | When On |
|---|---|
| Armor - CVP rework in Standard | Standard and Survival matches also start without armor, with the wall prices 2500, 5000 and 10000 of the table above |
| HUD - CVP rework in Standard | Standard, Survival and Rogue Run matches also show [our HUD](#hud) (Aetherium theme only), and the points of a kill beside your player card as in Cursed (every theme) |

- The Cursed modes always start without armor and show our HUD, whatever the options say. Rogue Run follows the HUD option, but always keeps its own armor.
  Directed is always as standard with both options Off.
- **With the HUD option Off** standard, Survival and Rogue Run have the game's own HUD, empty GobbleGum slots and all. That includes its score feed: a kill shows in the
  middle of the screen. Kronos replaces that feed with the Cursed one; we put it back. Only three fixes
  stay: the place of the START :: EQUIPPED frame, the equally bright I / II / III boxes, and with the Aetherium theme the
  Pack-a-Punch tier (I, II, III) on the circle's edge, opposite the ammo mod icon.
- Co-op is not tested yet. The host's armor option counts for everybody. The HUD option is also read from the host, but
  the other players' screens may not follow it.
- A match saved without a vest can still buy level I when you load it with the option Off.

### Ammo crate prices

| Weapon | Cursed, Cursed Survival | Mister Peeks Mayhem |
|---|---|---|
| Not upgraded | 1000 | 500 |
| Pack-a-Punch 1 | 2500 | 1000 |
| Pack-a-Punch 2 | 5000 | 2500 |
| Pack-a-Punch 3 | 7500 | 5000 |
| Pack-a-Punch 4 | 10000 | 10000 |
| Wonder Weapon, any level | 10000 | 10000 |

Ammo bought from a weapon on the wall keeps the game's own prices. In Cursed Survival, the Mister Peeks
Mayhem prices count when you play it with Mister Peeks Mayhem on.

### Critical melee kills

Cursed gives 130 Essence for every melee kill, critical or not. With this mod a critical melee kill
(a head or neck hit) gives **150**, as in the standard modes.

| Melee kill | Essence | Double Points |
|---|---|---|
| Critical | 150 | 300 |
| Not critical | 130 (as before) | 260 |
| Zombie that gives 10 per kill | 10 (as before) | 20 |

- The Melee Macchiato augment keeps its bonus on top: 160 for a critical kill.
- Special, elite and boss zombies keep their own amounts.
- On Ashes of the Damned the bear quest reward still doubles melee kills: 300 for a critical one.

### GobbleGums

In Black Ops 7 these GobbleGums start their power-up at once. With this mod they drop it on the ground
in front of you, as in Black Ops 6, so you pick it up when you want it.

| GobbleGum | Power-up |
|---|---|
| Kill Joy | Insta-Kill |
| Who's Keeping Score | Double Points |
| Cache Back | Max Ammo |
| On the House | Free perk |
| Power Keg | Full Power |
| Immolation Liquidation | Fire Sale |

- The game looks for a safe spot in front of you first, so the power-up shows up about a second
  later. With no safe spot (a wall, a ledge), it starts at once, as before.
- Reign Drops and all other GobbleGums work as the game made them.
- In every Zombies mode: Cursed, standard and Survival (since 2026-12-17; before, Cursed only).
- The Z-Tron arcade game gives GobbleGums its own rules; there we leave them alone.

### Camos and reticles of BO6 Zombie Builds

With Carry Forward on, Kronos gives BO6 weapons from the Mystery Box the attachments of your Zombie Build, but not
the camo. This mod adds the camo of your saved build, in the box and from the ground. Charms and stickers are not
kept by Kronos. File: `lua/cursed_vanilla_plus_bo6_build_camos_post.lua`.

The reticle of your optic is kept the same way. The weapon you start with gets it a few seconds into the match. Kronos's match script cannot read
one, so a script of ours writes it into the build: `scripts/cursed_vanilla_plus_bo6_build_reticles.gsc`.

### Weapons from the ground

A weapon on the ground keeps the attachments it lies there with. A weapon knocked out of the Mystery Box
has random attachments and no camo, even when you have a Zombie Build for it. With this mod, picking it
up gives you your Zombie Build of that weapon: its attachments, camo and everything else.

- In **every Zombies mode**, the standard one too. Multiplayer is untouched.
- Always the full build, also when Cursed Reimagined's "Zombie Builds = PaP" option is on.
- Rarity and ammo stay as they were on the ground.
- Left as they are: weapons you have no Zombie Build for (Wonder Weapons too), Pack-a-Punched weapons
  (they keep their Pack-a-Punch parts, such as the 1911's explosive rounds), weapons from the
  Pack-a-Punch machine, and weapons a quest or challenge puts on the ground (such as the relic pistol
  on Ruby and the Hornet Easter egg weapons with their charms).

### Wonder Weapons in the Mystery Box

Each map has its own Wonder Weapon. In Black Ops 7 the Mystery Box only gives it after you finish that
weapon's quest; before that, the box gives the Ray Guns instead. With this mod the box can give the
map's own Wonder Weapon from the start.

- In **every Zombies mode**, the standard one too. Multiplayer is untouched.
- **Survival is the other way round:** there the box never gives the map's own Wonder Weapon, only the Ray Gun
  and the Ray Gun Mark II, also on the Locust lighthouse, which adds it without the mod. With **Mister Peeks Mayhem**
  on, Survival is like the other modes: the map's own Wonder Weapon can come out.
- The odds stay the game's own: a Wonder Weapon is rare, the map's own the rarest of them.
- The box's limits stay too: before the quest, one Mantis, Locust or Hornet Wonder Weapon at a time and
  two Ruby ones; Firefly and Scarab have no limit. The quests raise them as usual.
- The quests still work and give their reward. Main quests, upgrades and Easter eggs that need the
  Wonder Weapon accept one from the box. Steps that need the Wonder Weapon *quest* done still need it.
- On Ashes of the Damned the quest's reward can't be picked up while you hold a Firefly Wonder Weapon
  (the game's rule): swap the one from the box away first.
- **Cursed box = standard box:** Cursed has its own box whose weapons are the standard ones plus the
  Ballistic Knife. In the Cursed modes the box uses the standard list, so the Ballistic Knife is not in it.
  No quest needs it from the box.

### Pack-a-Punch

Fixes a bug of the game: in Mister Peeks Mayhem, akimbo pistols that you held as one pistol (select fire)
gave you a second gun at the Pack-a-Punch machine.

### HUD

Always in Cursed, Cursed Survival and Mister Peeks Mayhem; in standard, Survival and Rogue Run with the HUD option of
[CVP OPTIONS](#cvp-options); in no other mode. Made for the **Aetherium** HUD theme (the purple lightning), and only on with that theme.
With any other theme you get the game's normal HUD. To have them with every theme, set
`ONLY_WITH_AETHERIUM` to `false` (see Settings).

- **No compass.** When you enter another area, its name shows at the top of the screen for 5 seconds, with the compass effect of your HUD theme behind it.
- **The self-revive icon** (the cross) sits on the bottom right corner of your portrait, so there is no gap next to your player card.
- **The ammo count in the weapon circle.** With a gun, the circle at the bottom right shows your ammo
  instead of the gun's picture, centred, with the reserve under it (both numbers with an akimbo gun). The fire
  mode icons sit under the circle, the ammo mod icon and the Pack-a-Punch tier on its bottom edge, and the
  scorestreak icon left of the I / II boxes. Melee weapons keep their
  icon; the Ballistic Knife counts as a gun, since it has ammo.

**The Roman numeral boxes** beside the ammo (I, II and, with Mule Kick, III), in every Zombies mode, whatever the HUD option says, and with every
HUD theme: the box of the weapon in your hands lights up in its rarity colour, equally bright for every slot. The
game drew box III brighter: only box III got the small full-colour piece on its left edge. Boxes I and II get it too now.

**GobbleGums,** in every Zombies mode and with every HUD theme:

- **No empty slots** (standard, Survival and Rogue Run: with the HUD option). A GobbleGum you used leaves no empty circle on the right of the screen. The ones
  you still have stay where they are, and a slot shows again when it gets a GobbleGum back.
  Once every slot is empty, the "Open" prompt under them goes too, and D-pad left no longer opens an
  empty GobbleGum menu: it goes straight to your weapon (select fire, double tap to inspect).
- **The START :: EQUIPPED frame** in the overview (Select during a match) covers the first three
  GobbleGums. The game drew it 88 pixels too far left and 5 too low, over two and a half GobbleGums.
  Its "START :: EQUIPPED" text sits centred above the second GobbleGum, clear of the frame (the game
  left it behind, with the tail of the Q inside the frame).

### Menus

These fixes are always on, not only in the Cursed modes. The operator and camo screens may be
shared with the rest of the game, so you may see those two changes outside Zombies as well.

**Maps.** The Map Selection screen lists the maps in this order. Maps that are not named here keep their place.

| Mode | Order |
|---|---|
| Standard, Directed, Cursed | Ashes of the Damned, Astra Malorum, then the rest |
| Survival, Cursed Survival | Vandorn Farm, Exit 115, Zarya Cosmodrome, then the rest |
| Rogue Run | Endurance, then Kowakujo, Paradox Junction and Astra Malorum, each from Hardcore to Casual, then the rest |

**Operators.** The operator select screen hides eight operators: the empty and magenta placeholder tiles, two
robots, two soldiers in grey masks, and a monster without a name. They are only hidden, not locked.
The others are in our own order: the Zombies crew first, then a fixed list chosen by hand (see
[docs/OPERATOR_ORDER.md](docs/OPERATOR_ORDER.md)). An operator the game adds later comes after them, by name,
the BlackCell ones last. THE WARDEN and T.E.D.D., right after the crew, get the crew's purple
background, with its animated effect; so do KLAUS and BRUTUS on the BO6 tab. The lists are `HIDDEN_OPERATORS` and `OPERATOR_ORDER` in
`lua/cursed_vanilla_plus_menu_operators_post.lua`, and `BACKGROUND_OPERATORS` in
`lua/cursed_vanilla_plus_menu_operator_backgrounds_post.lua`.

**Camos.** In the Gunsmith, under Camos > Universal, the BO6 tile showed the BlackCell logo, so there
seemed to be two BlackCell tiles. It now says BO6 and looks like the other tiles.

The camo categories are in our order, read across the rows: Unlocked, Events, Prestige, Ranked Play, CDL,
BlackCell, Promotional on top; Weeklies, Other Camos, BO7 PAP, BO6, MWIII, MWII, BO7 Cut below. Kronos's
BO7 Cut Content is split in two: **BO7 Cut** keeps the 10 camos cut from the game, **BO7 PAP** has the maps'
34 Pack-a-Punch and relic camos (the one that is also in another category last). The `<` `>` arrows inside a
category follow the same order, through every category. The settings are at the top of
`lua/cursed_vanilla_plus_menu_camo_order_post.lua`.
On a BO6 weapon the camo categories have their own order, without Unlocked: Promotional, BO7 (Kronos's BO7 Cut,
named BO7 there), BO7 PAP, BO6, MWIII, MWII.

**BO7 and BO6 tabs.** With Kronos's Carry Forward on, each weapon class of the Zombies loadout (PISTOLS,
SHOTGUNS...) lists the BO7 and the BO6 weapons mixed together; with BO6 Operators on, so does the operator
screen. A small header above the list now has two tabs, **BO7** and **BO6**: push the right stick left or right,
or click a tab, to switch. The stick icon beside them shows only while you use a gamepad.

- The lists open on the game of the weapon or operator you have equipped. On the weapon lists the tab stays while you switch classes with the bumpers, and when you come back from the Gunsmith.
- The BO6 weapons all stand under one heading, the list's first (SEASONAL).
- A class without BO6 weapons, or the screens without Carry Forward or BO6 Operators, show no tabs and look as before.
- While a weapon's builds are open, the stick and clicks leave the tabs alone.
- Backing out of a BO6 operator's skins brings you back to the BO6 tab, on that operator.
- On a weapon list with tabs the right stick switches only the tabs; the STATS / MASTERY panel beside it
  switches by itself every 10 seconds instead (`SWITCH_PANEL_EVERY_MS`). Its RS prompt is hidden then. In the builds view, and without tabs,
  the stick switches it as in the game.
- Only BO7 and BO6: no MWIII, MWII or Vanguard tabs.
- The BO6 operators are in an order chosen by hand too, and four are hidden: CHOPPER, COMPETITOR, JACK and JILL
  (see [docs/OPERATOR_ORDER.md](docs/OPERATOR_ORDER.md)). They are recognised by their English names, so in another
  language the order and the hiding do not apply.
- Sometimes Kronos loads you as T.E.D.D. instead of the BO6 operator you picked, with or without this mod
  (seen 2026-12-18; it comes and goes, see `docs/NOTES.md`).

The files are `lua/cursed_vanilla_plus_menu_weapon_tabs_post.lua` and `lua/cursed_vanilla_plus_menu_operator_tabs_post.lua`;
the tab pictures are `images/cvp_tab_bo7.png` and `images/cvp_tab_bo6.png`.

**Top bar and main menu.** The level, prestige and XP widget in the menus' top bar is gone, with a gamepad and
with mouse and keyboard; the other two groups stay. The mode box at the bottom right of the Black Ops 7 main
menu is gone too. The list is `HIDDEN_PARTS` in `lua/cursed_vanilla_plus_menu_hidden_parts_post.lua`.

**Start in Black Ops 7.** The game starts in Call of Duty HQ; once its start-up popups are done, the mod opens
Black Ops 7 for you, once per game start. Not with Vega Menu on (it does the same), and not when the game is
told to start in Multiplayer or Warzone. File: `lua/cursed_vanilla_plus_boot_into_bo7_post.lua`.


**After a game or Kronos update** these fixes are built to step aside: if one no longer fits, you
get the menu as the game makes it. `cod25/poi_reg.log` then says why, in the lines with `[cvp]`.

## Install

**Manual:** copy `mod/cursed_vanilla_plus` into `cod25/kronos/mods/`, then
enable **Cursed Vanilla Plus** in the Kronos launcher.

**Coming from "Cursed Starting Loadout"?** Same mod, new name. Delete
`cod25/kronos/mods/cursed_starting_loadout`, so the two never run together.

**From this repo (PowerShell):** `deploy.ps1` copies the latest version from the
repo into the game. Run it from the repo folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

What it does:

- Copies `mod/cursed_vanilla_plus/mod.json`, `scripts/*.gsc`, `lua/*.lua` and `images/*.png` (only pictures
  that changed) into `cod25/kronos/mods/cursed_vanilla_plus/`.
- Deletes Lua files there that the repo no longer has (renamed or removed ones).
- Deletes the old compiled cache (`scripts/compiled/*.gscc`), so Kronos
  rebuilds the scripts on the next launch instead of running an outdated copy.
- Warns you if the mod is still installed under its old name as well.
- Touches nothing else in the game folder.

Options:

| Option | Does |
|---|---|
| `-Diag` | Also deploys the diagnostic tool (`tools/starting_loadout_diag`) |
| `-MenuDiag` | Also deploys the menu diagnostic (`tools/loadout_menu_diag`). Never enable it together with the mod |
| `-ArmorDiag` | Also deploys the armor diagnostic (`tools/armor_wallbuy_diag`). Never enable it together with the mod |
| `-TestTools` | Also deploys the test tools (`tools/test_tools`): Wonder Weapons from the box, Ballistic Knife counts, 900000 Essence and 50000 salvage, and a division by 0 as in the Scarab boss fight. Switches at the top of its script |
| `-UiInspector` | Also deploys the UI inspector (`tools/ui_inspector`), which logs HUD and menu parts. Changes nothing |
| `-KronosDir "<path>\cod25\kronos"` | Your Kronos install is not at the default `D:\Games\Kronos BO7\cod25\kronos` |

Why `-ExecutionPolicy Bypass`: Windows blocks local `.ps1` scripts by default.
This runs the script once without changing any Windows setting. If you have
allowed local scripts (`Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`),
plain `.\deploy.ps1` works too.

**Development loop:** edit in the repo → run `deploy.ps1` → start a Cursed match
→ check `cod25/kronos/cursed_vanilla_plus/debug_<mode>.json`.

## Settings

Each setting is at the top of its file:

| Setting | Default | Does |
|---|---|---|
| `level.cvp_debug` | `1` | Writes a log per mode to `cod25/kronos/cursed_vanilla_plus/debug_<mode>.json` |
| `level.cvp_self_revive_icon_on_portrait` in `scripts/cursed_vanilla_plus.gsc` | `1` | `0` leaves the self-revive icon next to the armor plates |
| `level.cvp_show_only_area_name` in the same file | `1` | `0` keeps the normal compass |
| `level.cvp_bright_weapon_slot_numerals` in the same file | `1` | `0`: the Roman numeral boxes I and II stay dimmer than III, as in Black Ops 7 |
| `level.cvp_critical_melee_kill_essence` in the same file | `150` | Essence for a critical melee kill, before Double Points; `130` is the game's own amount |
| `level.cvp_power_up_gums_drop_in_front` in the same file | `1` | `0`: GobbleGums start their power-up at once, as in Black Ops 7 |
| `level.cvp_picked_up_weapons_use_zombie_build` in the same file | `1` | `0`: weapons picked up from the ground stay as they lie there |
| `level.cvp_box_map_wonder_weapons` in the same file | `1` | `0`: the Mystery Box gives the map's own Wonder Weapon only after its quest, as in Black Ops 7 (and Survival as in Black Ops 7 too) |
| `level.cvp_box_same_weapons_as_standard` in the same file | `1` | `0`: in Cursed the box also gives the Ballistic Knife, as in Black Ops 7 |
| `level.cvp_box_survival_only_ray_guns` in the same file | `1` | `0`: in Survival the box can give the map's own Wonder Weapon, as in Black Ops 7. With Mister Peeks Mayhem it always can |
| `level.cvp_level_..._vest_price` in `scripts/cursed_vanilla_plus_armor.gsc` | see Start without armor | Armor prices, one set for Mister Peeks Mayhem and one for the other Cursed modes |
| `level.cvp_ammo_price_...` in `scripts/cursed_vanilla_plus_ammo_prices.gsc` | see Ammo crate prices | Ammo prices, one set for Mister Peeks Mayhem and one for the other Cursed modes |
| `ONLY_WITH_AETHERIUM` in `lua/cursed_vanilla_plus_hud_theme_post.lua` | `true` | `false` shows our HUD changes with every HUD theme |
| `CIRCLE_MIDDLE`, `FIRE_MODE_LEFT`, `SCORESTREAK_PLACE` in `lua/cursed_vanilla_plus_ammo_in_circle_post.lua` | see the file | Where the ammo numbers, the fire mode icons and the scorestreak icon go. Confirmed centred by hand: see `docs/NOTES.md` before changing them |
| `AMMO_MOD_MIDDLE`, `PAP_TIER_MIDDLE` in the same file | see the file | Where the ammo mod icon and the Pack-a-Punch tier sit on the circle's edge |
| `PAP_TIER_MIDDLE_GAME_LOOK` in the same file | `266, 195` | Where the Pack-a-Punch tier sits while the corner has the game's look |
| `MELEE_WITH_AMMO` in the same file | `ballisticknife` | Melee weapons that show their ammo in the circle instead of their icon |
| `SECONDS_VISIBLE` in `lua/cursed_vanilla_plus_area_name_post.lua` | `5` | How long the area name stays; `0` = always |
| `DISTANCE_FROM_TOP` in the same file | `33` | How far the area name is from the top, on a screen 1080 high |
| `THEME_EFFECT_SIZE` in the same file | `0.75` | Size of the HUD theme's effect behind the area name; `0` = none |
| `MAP_NAME_ORDER`, `SURVIVAL_CARD_ORDER`, `ROGUE_RUN_CARD_ORDER` in `lua/cursed_vanilla_plus_menu_map_order_post.lua` | see Menus | The order of the maps |
| `HIDDEN_OPERATORS` in `lua/cursed_vanilla_plus_menu_operators_post.lua` | 8 operators | Operators that are not shown. Remove a line to bring one back |
| `OPERATOR_ORDER` in the same file | 52 operators | The order of the screen, by loot id; see `docs/OPERATOR_ORDER.md` |
| `BO6_OPERATOR_ORDER` in the same file | see `docs/OPERATOR_ORDER.md` | The order of the BO6 tab, by English name |
| `HIDDEN_BO6_OPERATORS` in the same file | 4 operators | BO6 operators that are not shown, by English name |
| `SORT_OTHER_OPERATORS` in the same file | `true` | For operators in neither order list: `true` puts them in order of their names, BlackCell last; `false` keeps the game's order |
| `LOG_OPERATOR_LIST` in the same file | `false` | `true` writes all operators as the screen shows them, with place, name and id, to find the id of one |
| `HEADER_PLACE` in `lua/cursed_vanilla_plus_menu_operator_tabs_post.lua` and in `lua/cursed_vanilla_plus_menu_weapon_tabs_post.lua` | see the files | Where the BO7 / BO6 header sits and its size, in the screen's units (1920 x 1080) |
| `TAB_PICTURES` in the same two files | `cvp_tab_bo7`, `cvp_tab_bo6` | The tab pictures in `images/`; without them the tabs show "BO" and the number in its colour (`NUMBER_COLORS`) |
| `STICK_PUSHED`, `STICK_CENTERED` in the same two files | `0.6`, `0.3` | How far the right stick must go to switch tabs, and come back before the next switch |
| `NAME_STARTS` in `lua/cursed_vanilla_plus_menu_weapon_tabs_post.lua` | `sat_`, `t10_` | How a weapon's game name tells BO7 from BO6 |
| `SWITCH_PANEL_EVERY_MS` in the same file | `10000` | How often the STATS / MASTERY panel switches by itself while the tabs are shown, in milliseconds; `0` = never |
| `LOG_WEAPON_LIST` in the same file | `false` | `true` writes each weapon list to the log, weapon by weapon |
| `BACKGROUND_OPERATORS` in `lua/cursed_vanilla_plus_menu_operator_backgrounds_post.lua` | THE WARDEN, T.E.D.D. (`crew`) | Operators with a crew background: `crew` (the game's crew image, with its effect) or `plain` (only a colour of ours) |
| `BACKGROUND_BO6_OPERATORS` in the same file | KLAUS, BRUTUS (`crew`) | The same for BO6 operators, by English name |
| `PLAIN_BACKGROUND_COLOR` in the same file | crew purple | The colour of the `plain` background, red, green and blue from 0 to 1 |
| `TILE_ORDER` in `lua/cursed_vanilla_plus_menu_camo_order_post.lua` | see Menus | The order of the camo categories after Unlocked, as you read the screen. Categories not in it come after |
| `READ_ACROSS_ROWS` in the same file | `true` | `false`: the order goes down each column instead (the screen fills its two rows column by column) |
| `PAP_CAMO_NAMES` in the same file | `sat_camo_pap_`, `sat_camo_relic_` | Which camos of Kronos's BO7 Cut Content go to BO7 PAP; the rest stays in BO7 Cut |
| `LAST_PAP_CAMO_NAMES` in the same file | `sat_camo_pap_global_` | BO7 PAP camos shown last |
| `LOG_CAMO_TILES` in the same file | `false` | `true` writes the tile order and the split to the log |
| `TILE_ORDER_ON_BO6` in the same file | see Menus | The camo category order on a BO6 weapon |
| `HIDE_UNLOCKED_ON_BO6` in the same file | `true` | `false` keeps the Unlocked tile on BO6 weapons |
| `CUT_TILE_NAME_ON_BO6` in the same file | `BO7` | The name of the BO7 Cut tile on a BO6 weapon |
| `HIDDEN_PARTS` in `lua/cursed_vanilla_plus_menu_hidden_parts_post.lua` | top bar level, main menu mode box | Menu parts that are hidden. Remove a line to bring one back |
| `HIDE_EMPTY_SLOTS` in `lua/cursed_vanilla_plus_gobblegum_hud_post.lua` | `true` | `false` shows used GobbleGums as empty circles again |
| `HIDE_OPEN_PROMPT_WHEN_ALL_EMPTY` in the same file | `true` | `false` keeps the "Open" prompt when all GobbleGum slots are empty |
| `BLOCK_OPEN_WHEN_ALL_EMPTY` in the same file | `true` | `false` lets D-pad left open the GobbleGum menu with no GobbleGums (then your second press reaches the weapon) |
| `CENTRE_FRAME_ON_FIRST_THREE` in the same file | `true` | `false` leaves the START :: EQUIPPED frame where the game puts it |
| `CENTRE_LABEL_ON_FIRST_THREE` in the same file | `true` | `false` leaves the START :: EQUIPPED text where the game puts it |
| `LABEL_GAP_ABOVE_FRAME` in the same file | `5` | Pixels (on a screen 1080 high) between that text and the frame |
| `OPTION_ROWS` in `lua/cursed_vanilla_plus_menu_cvp_options_post.lua` | 2 options | The rows of the CVP OPTIONS page: name, description, and the name each is remembered under |
| `BUTTON_TEXT`, `PAGE_TITLE`, `ROWS_HEADING` in the same file | see the file | The texts of the button and the page |
| `BUTTON_PLACE`, `TEXT_SIZE` in the same file | see the file | Where the button sits in the lobby, and the size of its text |
| `DEBUG_LOG` in `lua/cursed_vanilla_plus_menu_debug_log_post.lua` | `true` | Writes `[cvp]` lines about the menus and the HUD to `cod25/poi_reg.log` |

## Repository layout

| Path | What |
|---|---|
| `mod/cursed_vanilla_plus/` | The mod |
| `tools/starting_loadout_diag/` | Diagnostic mod used during development. Changes nothing in-game; logs the loadout, the starting-weapon hand-out and Zombie Builds. Deploy with `.\deploy.ps1 -Diag` |
| `tools/loadout_menu_diag/` | Diagnostic used to find how the loadout menus work. Not part of the mod; don't enable both. Deploy with `.\deploy.ps1 -MenuDiag` |
| `tools/armor_wallbuy_diag/` | Diagnostic used to build the start without armor. Not part of the mod; don't enable both. Deploy with `.\deploy.ps1 -ArmorDiag` |
| `tools/test_tools/` | Test tools, every Zombies mode, five switches at the top of its script (1 = on). Not part of the mod. **Wonder Weapons:** every Mystery Box spin asks for the map's own Wonder Weapon (the box still checks its limit); in Survival (without Mister Peeks Mayhem) every spin is a Wonder Weapon roll. **Ballistic Knife:** a few seconds into a match it rolls the box's weapon lists 3000 times each, as the box does, and writes how many Ballistic Knives came out to `kronos/test_tools/rolls_<mode>.json`. **Essence:** every player gets 900000 Essence when round 1 starts, to check prices. **Salvage:** every player also gets 50000 salvage then, to craft. **Divide by 0:** two minutes into round 1 it divides by 0 once and writes the result to `kronos/test_tools/divide_<mode>.json`. Deploy with `.\deploy.ps1 -TestTools` |
| `tools/ui_inspector/` | Test tool for HUD and menu work. Changes nothing; writes `[uii]` lines to `cod25/poi_reg.log`. Settings at the top of its file: a part of the screen to log after each weapon switch or every few seconds; widgets to follow, hidden parts too; a list of every widget the game builds. Found why the Roman numeral boxes differ. Deploy with `.\deploy.ps1 -UiInspector` |
| `docs/NOTES.md` | Engine facts: hooks, loadout fields, Zombie Builds, weapon names, test results |
| `docs/CODE_GUIDE.md` | What every function and variable does, and the rules the code must keep |
| `docs/DEVLOG.md` | How the mod was built, and the pitfalls on the way |
| `docs/OPERATOR_ORDER.md` | The order of the operator screen, BO7 and BO6 |
| `openspec/` | Specs of the features, and the archived plans behind them |
| `CLAUDE.md` | Project guide for AI-assisted development sessions |
| `deploy.ps1` | Copies the mod into the Kronos mods folder |

## License

[MIT](LICENSE). Use it, change it, build something better on top of it: just
keep the copyright notice so the credit stays with the code.

## Credits

- Hook approach (wrapping `level.addbaseattachments` and the stock Zombie Build
  call) learned from MeowRaK's Cursed Reimagined. No code copied.
- Kronos and its built-in scripts for the loadout callback and the storage API.
