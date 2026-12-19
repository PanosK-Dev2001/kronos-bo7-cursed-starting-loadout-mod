| Leaving Aetherium during a match kept our look; only the other way round was live (found by the user) | We only stopped. Now each part notes the game's own values first and puts them back |
| Believed the game can't be asked for a widget's alpha, so nothing could be put back | Searched too few files. `GetAlpha` exists and our own first menu tool already used it |
# Dev log

## 2026-12-10: from idea to v0.1 (one session)

### The goal
In Cursed matches the game forces the 1911 and the knife. We wanted the
player's own pistol and melee, with their saved Gunsmith Zombie Build, chosen
before loading in.

### How it went

1. **Mapped the install.** Everything a mod needs is readable on disk:
   workshop mods (`mods/<id>/`, plain `.gsc` + `.lua`), Kronos's own scripts
   (`custom_scripts/`, mostly readable), and its storage files
   (`<store>/<file>.json`). The stock BO7 game scripts are **not** on disk.
   Found:
   - the full weapon list in `challenges.tsv` (camo challenges per weapon);
   - Kronos's storage API (`nengine_store_*`), which became our logging channel
     because the game writes no log files;
   - Kronos's loadout callback in `mp_bo6_loadout.gsc`.
2. **Read Cursed Reimagined's hook** (`addbaseattachments` wrapper, one-shot
   flags). Its comments say it was verified against a BO7 script dump we don't
   have.
3. **Changed the plan: no new menu.** Instead of building a pregame UI, read
   the pick from the normal Zombies loadout. This removed the hardest part of
   the original plan (Lua UI).
4. **Diagnostic mod, run 1 (standard match).** A pass-through mod that only
   logs. Proved:
   - the loadout callback fires in Zombies, with the exact pistol and its
     attachments (`loadoutPrimary`) and the melee in `loadoutTertiary`;
   - `favoriteweapons` is the same array Kronos fills;
   - the build lookup needs the `_mp` suffix.
   The Cursed run's report was overwritten by the standard run (one file for
   every mode) → reports became one file per mode.
5. **The single-1911 mystery.** The player got a single 1911 although their
   build is akimbo. Cause: Cursed Reimagined's optional "Zombie Builds = PaP",
   on by default, which moves build attachments aside until Pack-a-Punch. Not
   our bug.
6. **Diagnostic run 2 (Cursed).** Proved:
   - the loadout pick is still there in Cursed;
   - our hook sees the 1911 / knife request before Cursed Reimagined does
     (the log shows the nested re-entry clearly);
   - Cursed Reimagined had stripped the attachments into `builds_pap_att`.
7. **Mod v0.1 written.** Choice: full build at spawn. Tested in all three
   Cursed modes, with and without Cursed Reimagined, BO6 weapons, PaP up to III,
   rarity upgrades and going down: all as expected. BO6 picks and weapons with
   no saved build work through the "loadout weapon" fallback.
8. **The 1911 PaP akimbo is a stock rule.** A 1911 with no akimbo becomes
   akimbo when Pack-a-Punched (special `rec_pi_alcor_pap` receiver); a
   non-akimbo Jäger stays single. Kept on purpose: classic feel, and akimbo can
   be toggled in BO7.
9. **Polished by removing choices.** Non-pistol start → 1911 with your Zombie
   Build. Every on/off switch except `csl_debug` was removed at the user's
   request: fewer knobs, one behaviour.
10. **Repo.** Moved to `D:\Repositories\kronos-bo7-cursed-starting-loadout-mod`,
    MIT license, public on GitHub as PanosK-Dev2001, author shown as
    "AmazzingKappa (PanosK-Dev2001)".

### What worked well
- **Diagnostic first.** Every engine assumption was logged in-game before
  building on it. The real mod then worked on the first in-game run.
- **Pass-through hooks.** The diagnostic changed nothing, so its results showed
  true game behaviour.
- **One log file per mode** and clean numbered test steps made each test fast
  to run and easy to read.
- **Reading other mods' source** (Cursed Reimagined, Vega, Kronos) as a map of
  which builtins compile and which engine names mean what.

### Pitfalls and their fixes

**GSC / Kronos**
| Pitfall | Fix |
|---|---|
| `self.( name )` (dynamic field) is not valid GSC | Write each field explicitly |
| `struct` as a parameter name might be reserved | Renamed (now `loadout_struct`) |
| Edited `.gsc` but Kronos ran the old `.gscc` | Delete `scripts/compiled/*.gscc` (`deploy.ps1` does it) |
| One report file for every mode → overwritten | File name includes the gametype |
| Store keeps old keys after a shorter run | Read only up to `count` |
| `addbaseattachments` is called for ~60 non-player weapons at map load | Filter on `isplayer( self )`; cap log lines |
| Cursed Reimagined doesn't pass the 1911 / knife on to the previous hook | Install our wrapper after it (outermost) |
| Without Cursed Reimagined, waiting for it would delay our hook past the hand-out | Wait max 10 frames |
| BO6 Zombie Builds load ~3.5 s after spawn, the hand-out is at ~1.2 s | Fall back to the loadout's already-built weapon |
| A newly created mod folder isn't enabled automatically | Enable it in the launcher (stored in `mods.json`) |

**Windows / tooling**
| Pitfall | Fix |
|---|---|
| `gh --jq` quoting breaks in PowerShell 5.1 | Parse JSON with `ConvertFrom-Json` instead |
| `robocopy` exit code 1 looks like an error | 0–7 = success |
| Local `.ps1` scripts are blocked by default | `powershell -ExecutionPolicy Bypass -File .\deploy.ps1` |
| Moving a folder the session is running in | Copy, verify (`git fsck`), switch, then delete the old one |
| Claude's tools may not delete drive-root folders (`D:\Dev`) | The user removes them |
| First SSH connection to GitHub asks to trust the server | Compare `ssh-keyscan` with `gh api meta` fingerprints, then save |
| SSH key had a passphrase → non-interactive push failed | User removed it (`ssh-keygen -p`) |

11. **Consistent naming.** The mod is called "Cursed Starting Loadout", but its
    folders, script file and internal names said `cursed_start_loadout`. Renamed
    everything to `cursed_starting_loadout` (and the diagnostic tool to
    `starting_loadout_diag`) while only the author had it installed.

## 2026-12-11: readable code and a second file (branch `cleanup/readable-names`)

### The goal
Same behaviour, but code that someone who knows Black Ops 7 and basic coding
can read without knowing the engine.

### How it went
1. **Agreed the naming rules:** full words, `snake_case`, the `csl_` /
   `sld_` prefix, named constants instead of bare strings and numbers, and a
   plain-English comment on every game name we can't rename. GSC has no
   `const` we've seen compile, so constants are `level.csl_...` fields set
   once in `init()`.
2. **Renamed everything** in the mod and the diagnostic tool (e.g. `g` →
   `mode`, `ls` → `loadout_struct`, `csl_abba` →
   `csl_on_add_base_attachments`). Tested in all three Cursed modes, BO6 and
   BO7 picks, rifle start → 1911, PaP: same log lines as v0.1.
3. **Found an offline compiler.** Kronos's client (`XINPUT9_1_0.dll`) runs
   `tools/acts.exe gscc` on every script; we can run it ourselves to catch
   syntax errors without launching the game.
4. **Split the debug log into its own file.** The client's strings showed
   each script is compiled as `custom_scripts/<file>.gsc` and linked;
   `#using custom_scripts\cursed_starting_loadout_debug_log;` worked on the
   first in-game try (Cursed Survival, PaP on pistol and melee logged).
5. **A crash that wasn't ours.** With Carry Forward switched on, the game
   crashed at the menu and showed "no player data". Our scripts had not even
   been compiled (that happens at match load). With Carry Forward off,
   everything worked.

### Pitfalls and their fixes
| Pitfall | Fix |
|---|---|
| `git commit -F -` with a PowerShell here-string piped in fails in PS 5.1 | Write the message to a file, `git commit -F <file>` |
| A crash right after an update looks like ours | Check `scripts/compiled/`: no `.gscc` means our code never ran |

### Next
Merge the branch after review; push when the user says so. Ideas: a one-command
offline compile check, in-game self-tests for the small helper functions, and
co-op testing.

## 2026-12-11: unlocking the Cursed pre-match loadout (branch `diag/loadout-menu-lua`)

### The goal
In Cursed, the Ready Up screen's Edit Loadout shows the weapon, melee and
equipment slots locked. Unlock only the pistol and melee slots, and let the
primary slot pick pistols only. The GSC mod already hands out whatever the
loadout holds, so this is UI-only (Lua).

### How it went
1. **Learned UI mods from what was installed:** Kronos's own HUD themes
   (`bo3_hud`, ...) and Vega Menu (read only, no license). Both are Lua with
   `"type": "ui"`; Vega wraps `MenuBuilder.buildMenu` to change menus.
2. **0.1, list the widgets:** the hook worked first try and named the screens
   (`ZMLoadoutConfirmation` → `ZMLoadoutOverview`), but slot texts like
   "WEAPON LOCKED" exist whether or not a slot is locked. Dead end.
3. **0.2, trace the game modules:** wrapped 3,652 functions in `LOADOUT`,
   `CONDITIONS`, ... and logged calls. Too noisy (first 6 calls per function,
   both modes in one launch), but its survey found `Restrictions` and
   `LockState`.
4. **0.3, fair comparison:** each different call logged once, one mode per
   launch (Cursed run, save the log, Standard run). On the Ready Up screen
   only 3 of ~370 functions answered differently; 2 more per-slot ones on
   Edit Loadout.
5. **0.4, flip test:** forced the Standard answer for all 5. Unlocked, and
   the match started with the picked weapons, but the gamepad stopped
   working.
6. **0.5, narrow down:** only `CONDITIONS[#x0fa74a555af5ae806]`, tracer off.
   Unlocked, gamepad fine, picks reached the match. That check is the lock.
7. **0.6 to 0.7, who asks the lock:** flip #2 alone also opened tactical and
   lethal. Probing showed the two "per-slot" checks are gamepad button
   handlers, and that the lock only ever gets the controller number. But
   different game files ask it for different cards.
8. **0.8 / 0.8b, keep the lock for chosen code lines:** 0.8 never found the
   asking line (`debug.getinfo`), 0.8b did (`debug.traceback`), but the two
   lines we picked (10310, 10335) changed nothing on screen.
9. **0.9, keep the lock for the equipment card's file** (2026-12-13):
   tactical and lethal greyed out and closed, pistol and melee open. This is
   the rule to ship; the recipe is in `NOTES.md`.

### Pitfalls and their fixes
| Pitfall | Fix |
|---|---|
| Widget lists can't show the lock (labels always exist) | Trace the functions behind the menu instead |
| Both modes in one launch blurred the comparison | One mode per launch; copy `poi_reg.log` between runs |
| Logging the first N calls depended on click order | Log each different call/result once per window |
| Summaries never printed | `Wait()` on a shared widget cancels earlier timers: use our own widget |
| Gamepad dead in the loadout menus (0.4) | Two of the forced checks were the button handlers, so every press was ignored (found in 0.6). Never flip a check without knowing what it is given |
| 0.11 found "no difference" between two cards that looked different | It compared only `GetAlpha()`. Compare `IsVisible()` and the text as well |
| The picker's list ignored two "answer pistol instead" tries (0.17, 0.18) | Stop guessing which question it listens to; do what a click does (0.20, 0.21) |
| Looking for the text "PISTOLS" on screen never matched | Game texts carry invisible marker characters; strip them with `gsub("%c", "")` |
| 0.8 silently did nothing | A `pcall` hid the failure. Log the error once instead of swallowing it |
| Commit message started with an invisible BOM | Write it with `UTF8Encoding($false)`, not `Set-Content -Encoding utf8` (PS 5.1) |
| Endless loop in the weapon picker: BUILDS and STORE threw the player back to the pistols | The game reuses the same tabs for other things. Act once, then leave them alone |

### Next
The menu part of the mod is written (2026-12-13,
`lua/cursed_starting_loadout_menu_post.lua`, about 380 lines with comments, its debug log in a file of its own) from the
proven parts only, in the same mod (`"type": "ui"`, v0.2). It passed a syntax
check and a run against a small fake game. Diagnostic 0.22 then
showed that PISTOLS can be the only tab: one `gain_focus` on it, 0.6 s after
the picker opens, lists the pistols. The mod does that now, so there is no
leftover tab to hide. Confirmed in-game the same day, and so are
matches with both parts in one mod: Cursed (rifle equipped, spawned with the
1911) and Mister Peeks Mayhem (1911 picked, also after Pack-a-Punch), both
with the picked melee and Zombie Builds.

The diagnostic stays in
`tools/` for later questions; never enable it together with the mod.

How the padlock was found: 0.13 compared the
whole screen with normal Cursed and found the real icon, a part that is switched
off; 0.14 switches it on, which works in Edit Loadout. 0.15 does the same on the
Confirm Loadout (Ready Up) screen.

## 2026-12-13: start without armor, buy level 1 first (branch `diag/armor-wallbuy`)

### The goal
v0.3 idea: spawn without a vest; the armor wall buy sells green, then blue, then
purple. Engine facts are in `NOTES.md`, "Armor and the armor wall buy".

### Pitfalls and their fixes
| Pitfall | Fix |
|---|---|
| Diagnostic 0.1 logged "undefined" for `x = self some_function()` inside a loop, though the same call worked elsewhere | Cause not found (the compiled code looks right). Keep such values in `level.` / `self.` fields, as Vega does |
| The 0.1 log stopped after 60 s, at 283 lines, before the purchases | Not proven: likely too much saving, it rewrote every line each second. 0.2 saves new lines only, and logs far fewer |
| "Deployed but switched off" was wrong | A mod the launcher has not listed in `mods.json` yet is loaded: new mods are on by default |
| Guessed a "Level I" title by name; the game showed the raw code name | Look the text up first (`localize/ens/` in the public data). It doesn't exist |
| Diagnostic 0.4 crashed twice with DEV ERROR 0x491B87DE, about 36 s in, and the green vest never reported | Cause not proven. Suspects: plain text as a hint title, or `ui_armor_current_level` 2 without a vest (due at about 36 s). 0.5 drops both and only tries the green vest, saving each step to the log before it runs |
| 0.4 tried several new things at once, so the crash had several suspects | One risky thing per test |
| Green outline around a vest model (0.5) worked but looked bad | A thin line is not chalk. 0.6 only uses the game's own chalk colours |
| 0.6: the side vests never changed colour, and one was much bigger | The big one floated in front of the wall and the other was inside it: a wall's `anglestoright()` points out of the wall. And each colour is an object of its own, not a state |
| 0.6: the Level I title was never replaced | The title source holds a hash in a match, not text. 0.7 rewrites the prompt widget |
| 0.7: the chalk of the older objects has another outline | Keep the real wall and change its colour, don't replace it |
| 0.7: the title part never found the prompt, and logged nothing about it | Log the failures too, not only the success |
| 0.8: the wall never got its orange look | Probably the local variable changed inside a `foreach`, which can come back undefined (as in 0.1; the compiled code looks right). 1.1 uses only `return` from inside the loop |
| Starting without a vest changed the blue drawing, and we took that for the normal one | Compare with an unmodded match first. Sending vest number 0 to the HUD probably picks another drawing than the normal 1 |
| 1.1: the wall stayed orange when gold was for sale | Our orange look was set once and never taken back. The look must follow what the wall sells now, gold included |
| With the gold-only relic and no vest, our title would have said Level I on a wall that sells gold | Step aside in the title part while that relic is on |
| 1.2: the gold look turned orange after buying gold | The rule only knew "gold is for sale", not "gold is owned". And with the relic the game repaints the wall itself, so 1.3 reads the wall's look instead of remembering what we sent |

### Moved into the mod (2026-12-14, branch `feature/start-without-armor`)
Diagnostic 1.3 passed in-game: normal Cursed, gold after level 3, and the
gold-only relic. The mod got the same code in files of its own, without the test
Essence. In normal Cursed it worked on its own (log: 2500, 5000, 10000). Different from
the diagnostic, and not checked in-game yet:

- Steps aside when Cursed Reimagined is on.
- Also takes the armor points and plates the game gives when a player respawns
  without a vest. Gold is never taken.
- Wraps the text function each wall has (the diagnostic asked the game for it).
- The title part only catches the prompt when it is built. The slower search
  through the screen is gone; the logs never needed it.

### Self-revive icon on the portrait (2026-12-14, branch `feature/self-revive-icon`)
| Pitfall | Fix |
|---|---|
| The first version changed nothing: the log said `icon: false` | The part with the fitting name, `StatusIconRevive`, isn't built in Zombies. The cross is the `BRHUDPlayerStatusIconRevive` widget. A name in the code is no proof that the mode uses it |
| The offline test failed though the code was right | The simulated icon compared a fractional size exactly. Allow a small difference |

### Renamed to Cursed Vanilla Plus (2026-12-14, branch `feature/rename-cursed-vanilla-plus`)
The mod outgrew "starting loadout": it also changes the armor and the HUD. The
user decided to keep everything in one mod that improves the normal Cursed modes.

| Old | New |
|---|---|
| Folder, file names, namespace `cursed_starting_loadout` | `cursed_vanilla_plus` |
| Prefix `csl_`, log lines `[csl]` | `cvp_`, `[cvp]` |
| Lua globals `CursedStartingLoadout...` | `CursedVanillaPlus...` |
| Debug log folder `cod25/kronos/cursed_starting_loadout/` | `cod25/kronos/cursed_vanilla_plus/` |

Older entries in this file keep the old names. To Kronos it is a new mod: turn it
on again in the launcher, and delete the old folder.

### Only the area name, no compass (2026-12-14, branch `feature/area-name-without-compass`)
The user wanted the compass gone but the area name kept. The name is inside the
compass, so hiding the compass as a whole would hide it too: we hide the parts
around it. Going through all parts, instead of a fixed list, can't miss one.
The first version left the name where it was (confirmed in-game). The second moves
it up and shows it for 5 seconds after entering an area, the user's idea.
The third brings back the compass's two HUD theme pictures (the user wanted the purple
lightning), instead of borrowing the player card's: the compass already has its own, and
every theme fills it. First it was half as big and under the name; the user preferred it
behind the name, then bigger (0.75), so long names don't cover all of it.

| Pitfall | Fix |
|---|---|
| A retest showed the old behaviour | The game keeps Lua files loaded. Close it completely after every deploy |
| The text looked a bit too high on the lightning | Measured in a screenshot: 3 units. The line isn't in the middle of its glow, so center on the two together |
| A bigger effect would have moved it away from the text again | Its middle is now a share of the picture's height, right at every size |

### HUD changes only with the Aetherium theme (2026-12-14, branch `feature/hud-only-with-aetherium`)
The user's idea: the look is made for one theme, so why change the others? The icon and
the area name now ask a small file of its own which theme is on.

| Pitfall | Fix |
|---|---|
| The icon could act on an old answer for up to a second, and then stay moved all match (found offline) | Check the switch and the theme right away for every new player card |

### Map Selection order (2026-12-14, branch `feature/menu-map-order`)
The user wanted the maps in their right order in every mode: the first menu fix, and the first
change outside Cursed. Menu fixes get one file each, all named `cursed_vanilla_plus_menu_<what>_post.lua`,
so the old `menu_post` became `menu_loadout_post`. Rogue Run followed after the first working test;
its cards were matched to their names with the log and Kronos's own labels.

| Pitfall | Fix |
|---|---|
| First test: nothing changed, "map list function was not found" | The game drops a zero at the start when it shows a hash as text. Ask it for the hash (`CLUA.PushXHash`), don't compare text |
| The offline test passed all the same | It used the same wrong spelling. A simulation only proves what we already know about the game |
| A renamed Lua file would have stayed in the game and run next to the new one | `deploy.ps1` now deletes Lua files the repo no longer has |

### Hidden operators (2026-12-14, branch `feature/menu-hide-operators`)
The user picked eight tiles from screenshots. Their places say nothing to the game, so one test only
logged all 60 operators; the number of skins on every tile matched the log, which gave the loot ids.
The code both menu fixes need moved to `menu_fix_runner`.

| Pitfall | Fix |
|---|---|
| After a menu reload the runner could keep using the old copy of a fix (found offline) | It looks the fix up on every call |
| "They still appeared" after the test that only logs | Expected, but say so more clearly before the test |

### Sorted operators (2026-12-15)
The user wanted the blonde woman in 8th place, and the operators after the first eleven in some order,
the game's own one if it has any. It has: a number stored with each operator, and that is the order we
saw all the time. So we sort by name and put BlackCell last. Offline test passed; the log of the first start shows the right order.

### The BO6 camo tile (2026-12-14, branch `feature/ui-improvements`)
The Camos screen seemed to have two BlackCell tiles; the second one was BO6. It took a wrong turn
to learn that nothing is wrong with BO6 itself: it inherits the look of a widget that was BlackCell.
All menu fixes were then put together on one branch.

| Pitfall | Fix |
|---|---|
| First try changed nothing: we took BO6 for a "premium" category | The log showed that only BlackCell is, and that Kronos adds the BO6 tile itself. Read what draws the tile, not only where its data comes from |
| The offline test passed all the same | It was built on the same wrong idea. The new one first shows the bug without the fix |
| The name was back, but yellow | The BlackCell look changes the colour too. Put back everything the look touches |

### "Level II" on a wall that sells level 1 (2026-12-14)
Found by the user in Mister Peeks Mayhem. The log had 2 lines "wall text wrapped", but 3 walls got
the orange look. The older diagnostic logs show the same in all three Cursed modes: 3 wrapped, 4 orange.
So on one wall the game's own text stayed, and that says "Level II" for level 1.

| Pitfall | Fix |
|---|---|
| The loop that looks for new walls every 5 s never reached the last one. First try: moved its `foreach` to a function of its own | Did not help. In Kowakujo one of the two walls was still wrong, and all logs show text lines from the first check only. The cause is still not known |
| Second try: search every 0.25 s, each check in a thread of its own | Did not help either (Kowakujo, log of 2026-12-15): the first check found 2 walls, no later check reported a third, yet after the purchases 3 walls got the orange look. In the user's screenshot the wrong wall also seems to have the outline for "no vest", so we probably did not know that wall at all. Why is still not known |
| We kept searching for walls that the game had already made | Third try: be there first. Each new wall takes its text function from one shared place; ours is put there when the match loads, and the game's callback for a new wall fills our list. The log names each wall and how we found it. **Works** (user and logs, 2026-12-15): 3 walls in Kowakujo and 5 in Survival, all with our text from the start. The missed wall was the first one the game makes, in both maps; why the search skipped it is still not known |
| The counts were in the logs since the diagnostic, and nobody compared them | Compare how many walls each step reached |

### Survival with Mister Peeks Mayhem had the wrong ammo prices (2026-12-14)
| Pitfall | Fix |
|---|---|
| We knew Mister Peeks Mayhem by its mode name, `zm_rb_rh_mod` | In Survival the name stays `zm_rb_r_mod_survival`. The log showed it: the game's own prices were those of Mayhem, and each upgrade wrote two Pack-a-Punch lines instead of one, as in Mayhem. We now read the rule behind that. The log of 2026-12-15 shows the right prices in Survival with Mister Peeks Mayhem |

### Two guns from the Pack-a-Punch machine (2026-12-14)
Found by the user: akimbo 1911, held as one pistol (select fire), gave a second gun. Akimbo in both hands was fine.

| Pitfall | Fix |
|---|---|
| It looked like our swapped 1911 | Read in the game's script: "one pistol out" is an alternate version of the weapon, and `items_weapon_removeweapon` ignores every weapon that is not "primary". So it is a bug of the game, for any such weapon, and only where the machine takes your gun. We call that function again with the normal version. Did not work, see the next line |
| The fix first asked `hasweapon( normal version )` and stopped: "the old gun was already gone" (log of 2026-12-15), while the user still had it | The game says no while the player holds the alternate version. We now look through the weapon list, and take the gun directly if the game's function doesn't. **Works** (user and logs, 2026-12-15, Mister Peeks Mayhem and Survival with it). The game's function did nothing both times, `takeweapon()` with the gun from the list took both versions at once |

## 2026-12-15: 150 Essence for critical melee kills (branch `feature/melee-critical-kill-essence`)

### The goal
In Cursed every melee kill gives 130 Essence, critical or not; in the standard modes a critical one gives 150.
The user's condition: zombies that give 10 per kill must keep giving 10.

### How it went
1. Read the game's Cursed kill callback in the public copy of its scripts: the melee line (130) overwrites the
   critical one (100). The amount then passes one shared function after Double Points, where one function fits.
2. Log only first: a new file logs each melee kill (critical, kind, 10-point kind) and the amount in and out of
   that shared function. One Cursed match showed all we needed: head hits are critical, our callback runs first,
   130 / 260 with Double Points, and the 10-point zombies are told apart.
3. Added the 20 (times Double Points) in that shared function. Log: 150 / 130, 160 / 320 with Melee Macchiato,
   10 / 20 on 10-point zombies. Standard mode unchanged (user).
4. Ashes of the Damned: the bear quest reward (double melee Essence) was lost. Fixed, see below. Log: 320 / 280
   with the reward and Melee Macchiato.

### Pitfalls and their fixes

| Pitfall | Fix |
|---|---|
| The check "is ours still in the shared place?" said no every second, although the game called ours all match. So it put ours back 5 times and gave up | Not a problem on most maps, but on Ashes of the Damned it was: the second time, it saved **our own** function as the earlier one, and the map's function (the quest reward) was gone. The user saw 150 / 160 with the reward |
| First fix: the reads in small functions without a wait. Still failed | `gscd -a` showed the local variable `function_in_slot` compiled without a name: the compiler takes `function_` for a hashed name. And in the first version a normal local in the waiting loop read as "not a function" |
| Second fix | The function from the slot goes into a `level.` field only, an empty read is never acted on, and ours is never stored as the earlier one. **Works** (log, Ashes of the Damned): the map's function took the place at 1 s, ours went back on top once, the reward doubled our 150 |
| The log nearly filled up (185 of its 200 lines): 2 lines per kill, plus a second call with 0 a moment after each melee kill | The 0 calls are not logged |
| PowerShell 5.1 split a commit message at its quotes and committed nothing | Write the message to a file and use `git commit -F` |

## 2026-12-15: GobbleGums drop their power-up, GobbleGum HUD fixes (branch `feature/power-up-gums-drop-in-front`)

### The goal
In Black Ops 7, GobbleGums like Kill Joy start their power-up at once; in Black Ops 6 it dropped in front of you. The user
also asked for two HUD fixes, in every Zombies mode: hide used GobbleGum slots instead of showing empty circles, and put the
START :: EQUIPPED frame over the first three GobbleGums (it covered about two and a half).

### How it went
1. Read the GobbleGum scripts in the public copy: each GobbleGum's activation is a field of its `level.bgb` entry, and the
   Black Ops 6 drop is still in the game (Reign Drops uses it). Changed Kill Joy only, with a log.
2. First match: no line from our function. Second match: it ran, and Insta-Kill dropped about a second after use.
   The first time, Kill Joy was probably not among the GobbleGums used; the logs could not tell.
3. A log-only Lua file caught the GobbleGum widgets as the game builds them and logged their data and places. One match
   showed how an empty slot looks in the data and that the frame was 88 too far left.
4. Built both HUD fixes from that log; the user then asked for the frame a little higher (it was also 5 too low).
5. Who's Keeping Score still started at once: its entry did not exist yet when we changed the GobbleGums at the start.
   Now we look every second, and all six were changed (log).
6. The user asked for a rule: before changing a mechanic, check the quests and Easter eggs it could touch (now in
   `CLAUDE.md`). Applied to the GobbleGums, it found the Z-Tron arcade game, which gives every GobbleGum its own function.
7. Standard mode (user): GobbleGums as in Black Ops 7, the HUD fixes work there too.

### Pitfalls and their fixes

| Pitfall | Fix |
|---|---|
| Our log line came after the call to the drop, so "no line" could mean "never called" or "stopped inside the call" | Log at the start of our function too, and log every GobbleGum the game starts (`on_gobblegum_activated`) |
| Some GobbleGum entries only exist a moment after the match starts | Look every second, the whole match |
| Looking every second would write over the Z-Tron arcade game's GobbleGums | Change a GobbleGum only while it still holds the game's own function |
| The frame is pinned left, the row in the middle: a wider pack moves only the row | Measure both on the screen and move the frame by the difference, in its own units |
| Turning a hash into text can stop a GSC script | Log a name only when `isstring()` says it is text |
| After all slots were empty and a GobbleGum came back, the D-pad up / down hint stayed on the screen | We had hidden it with the Open prompt, thinking it was a keyboard prompt. It is the open menu's hint, see-through while the menu is closed, and our "hide" wrote down 1 instead of its 0, so "show" made it visible. Now we never touch it, and "hide" keeps an alpha of 0 as 0 |
| Our "ready" lines never reached the log: our file runs before the log file loads | Lines wait until the log is there |
| The game opens the GobbleGum menu on D-pad left with no GobbleGum (its keyboard key checks) | Wrap `LUI.GobbleGumLayer.TrapsInput` and keep that one press from the game while every slot is empty |
| With every slot empty, select fire and inspect (D-pad left) stopped working (user, 2026-12-16) | Our wrapper answered `true`, "the HUD keeps this press", so the weapon never got it. In the game, the first press opens the menu and the second goes to the weapon; with no menu, every press was kept. Now it answers `false`: the menu stays shut and the press goes to the weapon |

## 2026-12-15 and 16: Weapons from the ground get your Zombie Build (branch `feature/picked-up-weapons-use-zombie-build`)

### The goal
A weapon knocked out of the Mystery Box, or left by another player, comes with random or foreign attachments, even when you
have a Zombie Build for it. Give the player their build instead.

### How it went
1. Read the weapon pickup in the public copy: it asks an empty shared function slot (`"favorite_builds"`) before it gives the
   weapon. Checked every script that looks at picked-up weapons (Hornet Easter egg charms, Cursed quest and carousel marks).
2. Log only first. The first log looked like the box already used the build: every weapon had a full attachment list.
   The user saw no camo and other attachments. With the camo in the log it was clear: box weapons have `camo_none`.
3. Gave the build back in the slot. Box weapons got the build and camo; a wall weapon without a build and a
   Pack-a-Punched weapon stayed as they were (log).
4. The user's decisions: every Zombies mode, and always the full build, also with Cursed Reimagined's "Zombie Builds = PaP".
   The quest check for every mode found Ruby's relic challenge; now only dropped weapons change. Standard mode: works (log).

### Pitfalls and their fixes

| Pitfall | Fix |
|---|---|
| A full attachment list in the log looked like the build, so we nearly closed the spec as "nothing to do" | Compare with the build, not with "has attachments". The camo told them apart; the user's eyes were right |
| Rebuilding a Pack-a-Punched weapon would lose its Pack-a-Punch parts (the 1911's explosive rounds live in the weapon) | Pack-a-Punched weapons and those from the machine stay as they are |
| Ruby's relic challenge puts a pistol on the ground without a quest mark and remembers that exact weapon | Only dropped weapons (with the game's dropped-weapon info) change; the relic weapon is also left alone by name |
| Testing a weapon without a build seemed to need hours at the box | A wall weapon goes through the same check: buy it, drop it, pick it up |

## 2026-12-16: The map's Wonder Weapon in the Mystery Box before its quest (branch `feature/wonder-weapons-in-box-without-quest`)

### The goal
In Black Ops 7 the Mystery Box gives a map's own Wonder Weapon only after its quest. Let the box give it from the start,
without breaking the quests.

### How it went
1. Read `magicbox.gsc`: one switch hides the map's weapon, and a limit per weapon. Searched every script that sets the
   switch or raises a limit: the six quests, Directed mode, Locust survival, a Firefly event.
2. Log only first (Mantis, Cursed): the quest turns the switch on 1 s in; the Mantis limit is 1 before the quest.
3. Turned the switch off every second with the game's own function. The Mantis Wonder Weapon came out of the box before
   the quest, without help. The user's decision: every Zombies mode, as with weapons from the ground.
4. The user asked whether a quest needs the weapon to come from its quest. Read every main quest, upgrade and Easter egg
   of the six maps: they check the weapon by name, or wait for the quest itself. One catch: Firefly's reward can't be
   taken while holding a Firefly Wonder Weapon (the game's rule).
5. A test tool for luck: first it made every spin a Wonder Weapon roll, which gave Ray Guns and legendary weapons. Then it
   forced the map's own weapon with the box's own field. With the names of all six limits in the log: none blocks a
   map's own weapon. Scarab (Cursed) and Firefly (standard) came out too.
6. The user's decision: Survival keeps the map's Wonder Weapon out, Ray Guns only. There the switch is never on without
   the mod (no quest runs), so we turn it on instead. The test tool makes every spin a Wonder Weapon roll there.
   Standard Survival and Cursed Survival: Ray Guns only (log). Then, the user's decision: not with Mister Peeks Mayhem.
   In Survival Mayhem is only a rule, so the box asks `cvp_mister_peeks_mayhem::is_on()` every second.
7. The Ballistic Knife came out of the Cursed box but never the standard one. The public game data shows why: Cursed
   has its own box, with the standard weapon list plus the knife. The user's decision: both the same. We put the
   standard list into the field the box reads at every spin.
   Forcing the knife would skip the list, so a test tool counts knives in 3000 rolls with the box's own roll (0 with the mod,
   26 in the Cursed list). Then the user asked to merge both box test tools into one, `tools/test_box`, a switch each.
8. On the way, the user found select fire and inspect (D-pad left) dead with every GobbleGum slot empty: a bug of our
   GobbleGum HUD fix (see the table).

### Pitfalls and their fixes

| Pitfall | Fix |
|---|---|
| The first test tool made every spin a Wonder Weapon roll, but it gave mostly Ray Guns and legendary weapons | Inside that roll the box picks by weight, and a pick at its limit or already held rolls again from the normal weapons. The tool now forces the map's own weapon (`level.var_a28a6b70b096f4e5`, as the training course does) |
| The log could name only 4 of the 9 limits (the names are hashed), so two `0/0` looked like Scarab and Ruby blocked | Guessed the names (`zm_sat_item_weapon_ww_<map>`), compiled them and compared the hashes: all matched. Ruby's limit is 2, Scarab has none |
| Each mode keeps only its last log, so a day of maps left one match to read | Test one map per mode, or read the log after each match |
| `perl s/(...)\d+/$1$m{$1}/`: inside the replacement `$1` is already the new match's, so the line numbers came out empty | Save the name in a variable before the substitution |
| A Perl replacement wrote `$N7` meaning "line break, then 7.": Perl read it as a variable `$N7` and the step ran into the one before | Write `${N}7`, and read the result back |

## 2026-12-17: The user's own operator order, and a crew background (branch `chore/standard-modes-gums-and-hud`)

### The goal

The user read out a whole new order for the operator select screen, as places of the old screen (shuffle tile = 1), and
asked that THE WARDEN and T.E.D.D. (places 10 and 11) get the crew's purple background, without its animated effect or
outline. The order is written down in `docs/OPERATOR_ORDER.md`, so it is never lost.

### How it went

1. The old log of 2026-12-14 had every loot id, but only hashed names, and many tiles share a skin count (five with 21,
   five with 1, four COMPETITORs). So one test build logged the screen's order with readable names and loot ids, which
   turned the user's places into loot ids. Checked by script: 52 ids, each once, equal to the spoken order.
2. In the public game scripts the tile (`ButtonOperatorSelect`) has a crew image behind the picture, shown only for
   operators made for this game. The same test build showed that image on THE WARDEN and a plain colour of ours on
   T.E.D.D. The crew image is background and effect in one, so the user's "only the background" is the plain colour.
3. The first colour was too blue. Measured on the user's screenshot (Windows' own decoder through WPF, no Python
   here): crew purple about 116, 68, 120; ours 142, 83, 224. The screen shows a colour about 1.5 times as bright as set,
   so the new one is set darker and redder.
4. Seeing the plain colour beside the crew, the user chose the crew's own image (with its effect) for both. The plain
   colour stays as the `plain` setting.

### Pitfalls and their fixes

| Pitfall | Fix |
|---|---|
| The user saw the test build's order unchanged and thought it had failed | The first build only logged the order; say so in the test steps in plain words, as the expected result |
| PowerShell variables ignore case: `$r` and `$R` were one variable, so every average came out 0 | Use different names (`$sum_red`, `$pixel_red`) |

## 2026-12-17: Camo categories in the user's order, BO7 Cut and BO7 PAP (branch `chore/standard-modes-gums-and-hud`)

The user asked to split Kronos's BO7 Cut Content (44 camos) into BO7 Cut (10 cut camos) and BO7 PAP (the maps'
Pack-a-Punch and relic camos, the duplicate last) and to put the categories in their own order.

1. A log-only build listed the camos by name (`sat_camo_exotic_`, `sat_camo_pap_`, `sat_camo_relic_`) and found
   that `debug.getupvalue` does not exist here, so Kronos's note of its wrapped functions can't be reached.
2. Kronos re-wraps its three camo functions before every widget build, so we change the tile list in place just
   before the Camos tab is built, and answer the tile-number, arrow and category-camos functions from our note.
3. Coming back from a category mixed the old and new order: the game fills the list again but
   `TAB[0xe48c3b2eb6514028]` keeps the open tab. The same step now also runs before that function.

| Pitfall | Fix |
|---|---|
| Our step hung on the tab's build, which doesn't happen when the tab is already open | Also run it before the tab function, which the Gunsmith calls after every fill |
| Kronos logs its fill a dozen times per weapon | Normal: count the fills against our log lines to find a missed path |

## 2026-12-17 and 18: BO7 and BO6 tabs, and menu and HUD tidy-ups (branch `feature/bo7-carry-forward`)

### The goal
With Kronos's Carry Forward and BO6 Operators on, the weapon lists and the operator screen mix both games. The
user wanted a BO7 and a BO6 tab on each, switched with the right stick, as in a video of Vega Menu. Only BO7 and
BO6, every Zombies mode, always opening on BO7. Planned as the OpenSpec change `bo7-bo6-menu-tabs`. On the way the
user asked for a start in the Black Ops 7 menu, a cleaner top bar and main menu, a BO6 camo order, and the ammo
count in the weapon circle.

### How it went
1. The UI inspector and five runs showed the game's own tab rows exist but break in Zombies (a "Legacy Weapons"
   screen, a failed operator screen): route B, our own tabs (`design.md` has every run).
2. `lootIndex` tells BO7 operators from BO6 ones; the operator screen is rebuilt from its own `_operators` list.
3. The weapon list is cut in place just before the game shows it; a tab switch asks the game to fill it again.
4. The header went from text tabs to the user's own pictures, with the game's right-stick icon, clickable, hidden
   with mouse and keyboard, and was scaled down after screenshots.
5. Menus: the level widget and the main menu mode box were found with the inspector's widget chain and hidden by
   type; on a BO6 weapon the camo tiles got their own order without Unlocked.
6. The ammo circle: the gun picture hidden, the numbers centred by digit count (no text measuring in the game Lua),
   tuned on three rounds of screenshots until the user called it perfectly centred.

| Pitfall | Fix |
|---|---|
| The right stick did nothing at first: we listened for D-pad-like left/right | The stick comes as its own event with `rightStickYaw`; one switch per push, back to the middle before the next |
| Text tabs were not clickable | Our own buttons with the click event; then the user's PNG pictures |
| The stick switched tabs while a weapon's builds were open | No switching while the builds list has the focus |
| Back from a BO6 operator's skins landed on the BO7 tab | Remember the tab and operator on the skin screen's build |
| A BO6 operator pick loads T.E.D.D. | Kronos's own bug, also with our mod off (`docs/NOTES.md`); task 2.4 blocked |
| `deploy.ps1` failed while the game ran | The game holds the PNGs open: copy only pictures that changed |
| The level widget showed for a few seconds after start | The first top bar is built before our hook: also search the screen for 3 minutes |
| The ammo numbers sat left of the circle | They are one widget deeper than the dump suggested (`ZMAmmoCounterPanel` > `AmmoCounterPanel`), so 0 digits were read |
| The circle's middle is not the weapon picture's | Measured on screenshots: 222, 107 in the corner |
| The game's place flashed for 0.1 s after switching from the knife | Subscribe to the weapon name and check at once |
| The stick still switched tabs in a weapon's builds (branch `fix/weapon-tabs-stick`) | We guessed the view from the focus; the game has a value for the open view, read that |
| BO6 weapons from the box and the ground had their attachments but no camo | Not our pickup code: the build itself said `camo_none`. Kronos leaves the camo out of saved BO6 builds; we add it to its settings |
| The RS prompt beside STATS / MASTERY flashed at every tab switch | The game fades it in again when another weapon is selected; empty its text instead of only hiding it |
| After editing a BO6 weapon the list came back on BO7 | The game builds a new picker on the way back. The scoped data (`LUI.FlowManager.GetScopedData`) did not keep our tab either (no such line in the log, 2026-12-18), so a new picker also looks at the open view (a weapon's builds: the tab you left) and at the equipped weapon |

## 2026-12-18: CVP OPTIONS, and the start without armor in standard matches (branch `feature/start-without-armor-switch`)

1. A box above SELECT MATCH, only to prove that an option reaches the match. It worked with the mouse only, so it became a
   button that opens a page of our own in the game's settings screen.
2. The armor part was already free of any mode check; only `init()` kept it to the Cursed modes.
3. The HUD option: our HUD always in the Cursed modes, in standard and Survival only by choice, nowhere else. At the user's request
   the same option brings back the game's own score feed, which Kronos had replaced with the Cursed one.
4. The user's look at it in a match: the empty GobbleGum slots follow the option too; the START :: EQUIPPED frame and the bright
   numeral boxes stay on everywhere; and the Pack-a-Punch tier moved opposite the ammo mod icon (two tries, on screenshots).
5. Does the Scarab boss attack break without a vest? It divides by vest level 0: the test tool showed the game gives 0 and goes on.

| Pitfall | Fix |
|---|---|
| Kronos turns the game's score feed off in a later load step than our `init()` | Wait until its flag is set, then clear it |
| The match did not see a new dvar made by the menu | The game refuses it; the match reads the entry we keep in Kronos's BO6 build settings |
| The page opened when the button was only passed over | That event means "got the focus"; "pressed" is another one |
| Closing the page brought up the settings drawer | Open the screen "by shortcut" |
| Right after the lobby appeared the options read as empty | Kronos has not read its file yet: changes wait until it has |
| A vest from a quest would have been taken at the next respawn, in the Cursed modes too (read in the code) | Only the starting vest is taken; any later one is the player's |
| BO6 builds had no reticle either (the user) | Kronos leaves it out in the menus and sets "none" in the match: our menu file writes it down, our script puts it on the build |
| First version of that script wrote no log line at all | It had a `foreach` in the loop that waits, against our own rule, and the game gives no error, so the exact cause is not proven. Rewritten with counters in `level.` fields and a log line for each step |
| The weapon you start with never uses the build | The game makes its reticle "none" in its own check; we build that weapon once more in the loadout callback |
| With both in place no map could be booted | The log shows the reticles on the weapons, then the match drops. Third version does only what Kronos does with the camo: it writes the reticle into the build (the user's idea) |

## 2026-12-19: Rogue Run upgrades, and the HUD option there (branch `feature/rogue-run-unlocks`)

1. The game decides everything from one list on the player, so we fill that list instead of touching the pistol, portals or rewards.
2. Kronos's `challenges.tsv` was the first idea (the user): the launcher checks it by its hash, so a script it is.
3. The HUD option counts in Rogue Run too, the armor option does not: two separate questions in `init()` now.
