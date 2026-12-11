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
