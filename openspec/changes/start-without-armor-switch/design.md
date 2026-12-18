# Design

## Context

Read on 2026-12-18 in our own scripts, the mods and Kronos files on this PC, and the public copies of the game scripts (see `docs/NOTES.md`). Nothing of this change has been tried in-game yet.

- **What limits the armor part today:** only `init()` in `cursed_vanilla_plus.gsc`, which returns before `cvp_armor::start()` when the mode is not a Cursed one. `cursed_vanilla_plus_armor.gsc` itself asks for no mode. The armor wall is the same object on every map.
- **Mode names:** standard `zm_rb`, Survival `zm_rb_survival`, Directed `zm_guided` (its script starts with the standard one's `main()`, but the name differs). Rogue Run is most likely `zm_rb_echo`.
- **From the menu to the match:** dvars (named values the menus and scripts share). Our scripts already set dvars that our Lua reads. The other direction is used by others: Vega Menu writes with `Dvar.SetDvarString( xhashdvar( name ), value )`, and Kronos's match scripts read dvars with `getdvar( name, "" )`.
- **Remembering:** Vega Menu keeps its settings as `key=value;` entries inside the dvar `kronos_bo6_var`, which Kronos's `mp_bo6_store.gsc` saves to a file and loads again.
- **Clickable parts of our own** work in the menus (the BO7 / BO6 tabs). The lobby is menu `#x089e9918304f5ed42`. In the user's screenshot the buttons G, 5, 1 and 3 are taken on the keyboard; the gamepad ones are not known yet.

### Quests and scripts that use armor (checked 2026-12-18)

Every public Zombies script that uses the vest level (`platecarrierlevel`), armor points (`setarmorhealth`) or the armor purchase callback:

| Script | What it does | Without a vest |
|---|---|---|
| Scarab boss fight (`zm_sat_scarab_boss_fight`) | An attack takes one plate: `maxarmorhealth / platecarrierlevel` | **Divides by 0. Must be tested** (task 3.1) |
| `zm_armor`: using a plate, and the armor-regenerating Juggernog augment | The same division | **The same question.** A plate can't be used without a vest (seen in-game); the augment is to be tested (task 3.1) |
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
- No trace in a normal match while the switch is OFF.

**Non-Goals:**
- Switches for other Cursed features. The menu file may make that easy later, but nothing is built for it now.
- Own prices for normal matches, or a switch in the pause menu.

## Decisions

- **Prove the link first.** The first build has only the switch and one log line in the match. No armor code is touched until the log shows that the match sees the switch.
- **One dvar for the match, `cvp_start_without_armor` ("1" or "0").** The menu writes it at every change and when the lobby opens. The script reads it once, at match load. In co-op the scripts run at the host, so the host's value counts without extra work.
- **Remembered in Kronos's saved settings dvar**, as an entry `cvpnoarmor=1` in `kronos_bo6_var`, the way Vega Menu does it. We change only our own entry and pass all others on untouched. Alternative: a file of our own with `nengine_store_save`; only scripts in a match are known to do that, so the menu could not read it after a restart. Task 1.3 proves the choice. If it does not work, the user is asked before the spec's "After a restart" scenario is changed.
- **A list of modes that may, not of modes that may not:** `zm_rb` and `zm_rb_survival`. A mode we do not know, or a new one, then stays untouched.
- **Start the armor part from `init()`**, with one new check: Cursed mode, or an allowed mode with the switch ON. Its place stays before the walls are made, which the titles need.
- **Saved matches:** the game saves vest level 0 and gives it back. With the switch OFF the wall then has no price for level I. So in the allowed modes the armor part also starts when a saved match is being loaded and a player comes back without a vest. The part already leaves the vests of a loaded match alone. If the check comes too late for the wall titles, the part starts for every loaded match in these modes, and only the prices wait for the check.
- **A vest from elsewhere counts as earned.** Today only a purchase or a saved match marks a vest as earned, so a vest from a quest could be taken at the next respawn. From the moment round 1 runs and our own taking is done, any vest level above 0 marks it.
- **If dividing by 0 breaks something** (task 3.1), the fix goes into the armor part, so the Cursed modes get it too. What it is depends on what the test shows; the user is told first.
- **The look:** a small box in the style of the lobby's own buttons, as wide as SELECT MATCH at most, with the text `START WITHOUT ARMOR` and `ON` / `OFF`. The user confirms the text and place on a screenshot.
- **Gamepad:** a free button with its icon in the switch, as the game does for its own (VOICE: ALL LOBBY). Alternative: moving the focus onto the switch; that means changing the lobby's own navigation, and changing gamepad events once broke the menus (`docs/NOTES.md`). Task 1.1 finds which buttons are free, and the user picks.

## Risks / Trade-offs

- [The Scarab boss divides by 0] → Tested before the armor part runs in normal matches (task 3.1).
- [Writing into a Kronos dvar could damage Kronos's own settings] → Only add or replace our entry, test with existing entries offline, and compare the other entries before and after in-game.
- [A dvar set in the menu may be cleared when the match loads] → The first build proves it; `kronos_bo6_var` itself is the fallback, since Kronos's match scripts read that one.
- [With Vega Menu on, the lobby has another layout] → Not part of this change; checked once that the switch does not break it, and it is hidden there if it overlaps.
- [A player forgets the switch is ON] → The lobby shows the state, and it is easy to see.
