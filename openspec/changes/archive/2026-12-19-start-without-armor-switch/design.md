# Design

## Context

Read on 2026-12-18 in our own scripts, the mods and Kronos files on this PC, and the public copies of the game scripts (see `docs/NOTES.md`). Nothing of this change has been tried in-game yet.

- **What limits the armor part today:** only `init()` in `cursed_vanilla_plus.gsc`, which returns before `cvp_armor::start()` when the mode is not a Cursed one. `cursed_vanilla_plus_armor.gsc` itself asks for no mode. The armor wall is the same object on every map.
- **Mode names:** standard `zm_rb`, Survival `zm_rb_survival`, Directed `zm_guided` (its script starts with the standard one's `main()`, but the name differs). Rogue Run is most likely `zm_rb_echo`.
- **From the menu to the match:** dvars (named values the menus and scripts share). Our scripts already set dvars that our Lua reads. The other direction is used by others: Vega Menu writes with `Dvar.SetDvarString( xhashdvar( name ), value )`, and Kronos's match scripts read dvars with `getdvar( name, "" )`.
- **Remembering:** Vega Menu keeps its settings as `key=value;` entries inside the dvar `kronos_bo6_var`, which Kronos's `mp_bo6_store.gsc` saves to a file and loads again.
- **Clickable parts of our own** work in the menus (the BO7 / BO6 tabs). The lobby is menu `#x089e9918304f5ed42` (`ZMMainMenu`), and its PLAY tab the widget `0x7b4082f076a1aac5` (`ZMPlayMenu`, 1920 x 1080), with SELECT MATCH at 90 to 520, 857 to 946. In the user's screenshot the buttons G, 5, 1 and 3 are taken on the keyboard; the gamepad ones are not known yet.

- **The HUD changes today:** the area name, the self-revive icon and the ammo in the circle each ask `CursedVanillaPlusHudTheme.allows_our_hud()` (`cursed_vanilla_plus_hud_theme_post.lua`) again and again, and put the game's look back when it says no. That file only looks at the theme. The first two also wait for a dvar `init()` sets in every Zombies mode; the ammo in the circle has none. The Roman numerals have a dvar of their own, and the GobbleGum fixes ask nothing.

### Quests and scripts that use armor (checked 2026-12-18)

Every public Zombies script that uses the vest level (`platecarrierlevel`), armor points (`setarmorhealth`) or the armor purchase callback:

| Script | What it does | Without a vest |
|---|---|---|
| Scarab boss fight (`zm_sat_scarab_boss_fight`) | An attack takes one plate: `maxarmorhealth / platecarrierlevel` | Divides by 0, which gives 0 and does not stop the script (test tool, 2026-12-18) |
| `zm_armor`: using a plate, and the armor-regenerating Juggernog augment | The same division | The same: 0. A plate can't be used without a vest (seen in-game) |
| Scarab masks Easter egg | Repairs armor only when points are below the maximum | 0 of 0 points: does nothing |
| Scarab Oubliette | Fills armor to the maximum | Stays at 0 |
| Boss fights of Firefly, Hornet, Mantis, Ruby, Scarab, and a Locust script | Functions that hand out every perk, level 3 armor (level 2 in Directed on Scarab) and Essence, so probably a test or direct start | Give a vest; ours must not take it |
| Challenges (`zombie_challenges`) | Count armor purchases and the armor tier of a kill, 0 when there is none | Fine; one more purchase to count |
| Crafting table | Sells tier N only to a player with tier N - 1 | Level 1 would fit; not known if any Zombies map uses it |
| Saved matches (`zm_save`) | Save and give back the vest level, 0 too | See the decision below |
| Training course, Rogue Run (`zm_rb_echo`) | Their own armor steps | Not our modes |

The Cursed modes run the same scripts, so the Scarab question already exists there today.

## Goals / Non-Goals

**Goals:**
- Reuse the Cursed armor part as it is, so both behave the same and stay one piece of code.
- No trace of the armor part or the three HUD changes in a normal match while their switch is OFF.
- One place that decides where the HUD shows, so a later HUD change follows it by itself.

**Non-Goals:**
- Switches for other Cursed features, for the Cursed modes themselves, or for single HUD parts.
- Own prices for normal matches, or a switch in the pause menu.

## Decisions

- **Prove the link first.** The first build has only the armor switch and one log line in the match. No armor code is touched until the log shows that the match sees the switch.
- **The match reads the remembered entry itself** (`cvpnoarmor`, see below), once, at match load. The first test showed that the game refuses a new dvar made by a menu file (`match dvar false`, 2026-12-18), so there is no dvar for the match. In co-op the scripts run at the host, so the host's value counts without extra work.
- **The HUD decision sits in the theme file.** `allows_our_hud()` says yes when the theme is Aetherium and the match is a Cursed one, or it is standard or Survival and the HUD switch is ON. The three HUD files stay as they are. The file keeps its name.
- **The kind of match for the screen:** `init()` works it out and sets the dvar `cvp_our_hud`, first to 0, so nothing is left from the match before. Scripts run at the host, so in co-op another player's screen may not get it; that was already so for the other HUD parts.
- **`init()` reads the HUD switch too** (the entry `cvphud`) and puts the answer in the dvar `cvp_our_hud`, so one place decides. The host's switch counts for the match; the score feed can't differ per player anyway, since the script turns its text off for everybody.
- **The game's own HUD has one dvar too:** `cvp_game_hud` is 1 in standard and Survival with the switch OFF, else 0. The score feed file and the GobbleGum slots ask for it. The numeral boxes do not: after seeing them dim in a match, the user chose to keep that fix on everywhere. With the empty slots back, D-pad left opens the GobbleGum menu as the game has it. Directed and Rogue Run keep these two fixes, as before.
- **The Pack-a-Punch tier in the game's look** moves in the file that already places it for our HUD, with a place of its own, since our HUD's place would touch the weapon picture. It only needs the theme (`is_our_theme()`), not the mode: the place is wrong wherever the corner has the game's look, also with a melee weapon in Cursed.
- **The score feed: undo Kronos's two halves, don't draw our own.** Kronos's `cursedpointshud.gscc` sets `level.var_f5062c36d13e920c`, which makes the game's `killeventtextpopup()` return at once, and its `cursed_points_hud_post.lua` draws the points beside the player card. With the switch OFF, `init()` waits until that flag is set and clears it, and our menu file calls the `Disable()` that Kronos's file offers. With the switch ON we do nothing: Kronos's version is the Cursed look. No Kronos file is changed.
- **Both switches remembered in the settings of Kronos's BO6 Zombie Builds**, `kronos_bo6_zmb` to `kronos_bo6_zmb39`, as the entries `cvpnoarmor=1` and `cvphud=1` (`=0` for OFF). Kronos saves them at every change and loads them in the menus at game start, its menu code keeps entries it does not know, and its match script reads only those of `t10_` weapons. 26 of the 40 were empty (2026-12-18). A new entry goes into the last empty one: text in one that Kronos has not loaded yet would stop it from loading the builds there. We change only our own entries. Rejected: `kronos_bo6_var`, as Vega Menu does. It holds about 1000 characters, had 997 in use, and Kronos drops entries when it is full. Also rejected: a script and file of our own, since in the menus Kronos runs only its own `mp_bo6_store.gsc` (`poi_reg.log`, `frontend=1`). Task 1.3 proves the choice. If it does not work, the user is asked before the "After a restart" scenario of `lobby-settings` is changed
- **A list of modes that may, not of modes that may not:** `zm_rb` and `zm_rb_survival`. A mode we do not know, or a new one, then stays untouched.
- **Start the armor part from `init()`**, with one new check: Cursed mode, or an allowed mode with the switch ON. Its place stays before the walls are made, which the titles need.
- **Saved matches:** the game saves vest level 0 and gives it back. With the switch OFF the wall then has no price for level I. So in the allowed modes the armor part also starts when a saved match is being loaded and a player comes back without a vest. The part already leaves the vests of a loaded match alone. As built: the armor part does not touch such a match until round 1 runs and a player has vest level 0; the walls, already made by then, get our text through the game's own list of things you can use. If the check comes too late for the wall titles, the part starts for every loaded match in these modes, and only the prices wait for the check.
- **A vest from elsewhere counts as earned.** Today only a purchase or a saved match marks a vest as earned, so a vest from a quest could be taken at the next respawn. From the moment round 1 runs and our own taking is done, any vest level above 0 marks it.
- **If dividing by 0 breaks something** (task 3.1), the fix goes into the armor part, so the Cursed modes get it too. What it is depends on what the test shows; the user is told first.
- **A button and a page, not switches in the lobby** (the user's decision, 2026-12-18): the first test box could only be clicked, and the options should be able to grow. The page is the game's own settings screen (`0x62fef28ef5004504`), as Kronos's Debug Options use it. That screen asks `OPTIONS` for its pages (`0x8efe237d7efb0f68`, `0x907ea00bf5887c1f`) and for each row (`0xe7686f7a9907efd8`, `0x9f6c4b08602983fb`). While that screen is built after a press on our button, our page is added last, and we always answer for our own rows. The screen opens at our page with its page list hidden, as if by a shortcut: otherwise it brings up the settings drawer when it closes (seen in the second test, 2026-12-18, where the drawer also listed our page). So focus, rows, descriptions and back are the game's, for mouse and controller. Rejected: a menu built by us, which needs all of that again; a page among the game's settings, which the user would have to look for.
- **The place in the settings is put back** after our page (`menuIndex` and three others the screen remembers), or the game's settings would open where ours was left.
- **Controller in the lobby:** the button is the game's own button of LOADOUT and AUGMENTS (`0x5347348e83c176eb`, the user's choice, 2026-12-18), and up from SELECT MATCH leads to it. The tab keeps these routes in the `navigation` table of each button and writes them again at times, so a timer checks ours. Up from SELECT MATCH went to the party list before; now that is one step further. No button of the controller gets a new meaning.

## Risks / Trade-offs

- [The Scarab boss divides by 0] → Harmless: the result is 0 (test tool, 2026-12-18).
- [Writing into Kronos's builds settings could damage the player's BO6 builds] → Only add or replace our entries, test with existing entries offline, and compare the other entries before and after in-game.
- [A dvar set in the menu may be cleared when the match loads] → The first build proves it; the remembered entry itself is the fallback, since Kronos's match scripts read those settings too.
- [With Vega Menu on, the lobby has another layout] → Not part of this change; checked once that the switch does not break it, and it is hidden there if it overlaps.
- [The settings screen may not take a page that only we know, for example in its reset or favourite buttons] → The user tries every prompt on the page in the first test; a prompt that fails is looked at before the armor and HUD parts are built.
- [Players who liked the HUD in standard matches lose it with this version] → The README and release text say so, and one switch brings it back.
- [Armor ON with HUD OFF leaves a gap between the portrait and the self-revive icon, where the plates were] → Accepted: the icon on the portrait is part of the HUD switch. The user sees it in task 5.1.
- [A player forgets a switch is ON] → The lobby shows the state, and it is easy to see.
