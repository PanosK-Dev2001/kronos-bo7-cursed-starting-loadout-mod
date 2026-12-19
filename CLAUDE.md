# Cursed Vanilla Plus: project guide

Black Ops 7 Zombies mod (GSC, plus Lua for the menus) for the Kronos offline client. It improves
the normal Cursed modes: the pistol and melee from the player's normal Zombies
loadout instead of the forced 1911 + knife, a start without an armor vest, and
HUD improvements. Everything goes into this one mod, and only the Cursed modes change.
With the option "Armor - CVP rework in Standard" (the CVP OPTIONS page in the Zombies lobby, Off at first, `lua/cursed_vanilla_plus_menu_cvp_options_post.lua`,
2026-12-18) standard and Survival matches start without a vest too; never Directed or Rogue Run.
Its second option, "HUD - CVP rework in Standard", does the same for our HUD (area name without the compass, self-revive icon
on the portrait, ammo in the weapon circle): always in the Cursed modes, in standard, Survival and Rogue Run (2026-12-19) only with the option, nowhere
else. With it Off the GobbleGum slots below are the game's own too (only the START :: EQUIPPED frame fix, the bright numeral boxes and the Pack-a-Punch tier opposite the ammo mod stay), and they get the game's own score feed back, kills in the middle of the screen
(`lua/cursed_vanilla_plus_score_feed_post.lua`); with it On Kronos's Cursed-style points stay.
Directed is always as standard with both options Off, whatever the options say (the user's decision, 2026-12-19).
The exception, at the user's request: menu fixes (`lua/cursed_vanilla_plus_menu_<what>_post.lua`,
one file per fix) may apply to every Zombies mode. They share their hook code:
`lua/cursed_vanilla_plus_menu_fix_runner_post.lua`, see "fix_runner" in `docs/CODE_GUIDE.md`.
The GobbleGum HUD fixes (`lua/cursed_vanilla_plus_gobblegum_hud_post.lua`) also work in every
Zombies mode and with every HUD theme (the user's decision, 2026-12-15).
So do the power-up GobbleGums that drop in front of you (the user's decision, 2026-12-17).
So do the equally bright Roman numeral boxes beside the ammo
(`lua/cursed_vanilla_plus_weapon_slot_numerals_post.lua`, with every HUD theme, 2026-12-17).
So do the BO7 and BO6 tabs on the weapon lists and the operator screen (`lua/cursed_vanilla_plus_menu_weapon_tabs_post.lua`,
`lua/cursed_vanilla_plus_menu_operator_tabs_post.lua`, 2026-12-17) and the hidden menu parts (`lua/cursed_vanilla_plus_menu_hidden_parts_post.lua`).
The places of the ammo count in the weapon circle (`lua/cursed_vanilla_plus_ammo_in_circle_post.lua`, Aetherium theme only,
2026-12-18), confirmed by the user, are in `docs/NOTES.md`. The start in the Black Ops 7 menu (`lua/cursed_vanilla_plus_boot_into_bo7_post.lua`)
works for the whole game.
Weapons picked up from the ground get the player's full Zombie Build in every Zombies mode too
(`scripts/cursed_vanilla_plus_weapon_pickup_builds.gsc`, the user's decision, 2026-12-15); Multiplayer is untouched.
So do the camos and reticles of BO6 Zombie Builds (`lua/cursed_vanilla_plus_bo6_build_camos_post.lua`, 2026-12-18): it adds what Kronos leaves out of its own
saved BO6 builds. The reticle also needs `scripts/cursed_vanilla_plus_bo6_build_reticles.gsc`, since Kronos's match script reads no reticle (written into the builds; the starting weapon is swapped some seconds into the match. A version that rebuilt it during loading and test-built every build made matches drop, see `docs/NOTES.md`).
Rogue Run: every player owns its eight permanent upgrades from the first match (`scripts/cursed_vanilla_plus_rogue_run_unlocks.gsc`, the user's decision, 2026-12-19); nothing is saved.
So does the map's own Wonder Weapon in the Mystery Box before its quest
(`scripts/cursed_vanilla_plus_box_wonder_weapons.gsc`, the user's decision, 2026-12-16); in Survival the box gives only the Ray Guns, except with Mister Peeks Mayhem.

## Read first

| Doc | Read it for |
|---|---|
| `docs/CODE_GUIDE.md` | What every function and variable in the mod does, and the rules the code must keep |
| `docs/NOTES.md` | Engine facts: hooks, loadout fields, Zombie Builds, Cursed Reimagined, weapon names, test results |
| `docs/DEVLOG.md` | How we got here, and every pitfall we hit |
| `docs/OPERATOR_ORDER.md` | The user's own order of the operator select screen (2026-12-17): keep it |

## How we work

- **Start every iteration's message with a short high-level overview** (the user
  asked for this, 2026-12-14): what we changed and how we are going about it.
  Name the real thing we use or look at, and what we want to learn from it.
  Not only the goal, not a code walkthrough, a few sentences at most.
  - Too vague: "I'm trying to get level 1 armor working."
  - Right: "The wall seems to pick its colour from the vest number the game
    sends to the HUD. I changed that number to 2 after you buy level 1, to see
    if the wall turns purple."
- **After every change or fix, explain it** (the user asked for this, 2026-12-15): a high-level
  technical explanation of what was wrong, why, and how the change solves it. Plain words, real names.
- **Investigate first, build in small steps.** The stock game scripts are not
  on disk, so nothing about the engine is assumed: prove it in-game first
  (diagnostic tool or debug log), then build on it.
- **The user tests in-game; Claude reads the logs.** Give clean numbered test
  steps: which mods are on in the launcher, which loadout, which mode, what to
  look for. One mode per test, so per-mode logs don't overwrite each other.
- **Check the quests and Easter eggs a game mechanic change could touch** (the user asked
  for this, 2026-12-15). Before changing a mechanic (points, Essence, power-ups, GobbleGums,
  weapons, perks...), search the public game scripts (see `docs/NOTES.md`) for every map
  script, quest and Easter egg that uses the same function, callback, slot or field, and keep
  their rewards working. Name what you checked in the change's design and test steps, and
  test one such case in-game. Why: our melee Essence change first wrote over the Ashes of
  the Damned bear quest reward (double melee Essence) without anyone noticing until a test.
- **Ask before** changing behaviour or settings, and before every push
  (the repo is public).

## Workflow

1. Edit in this repo (`mod/cursed_vanilla_plus/`).
2. Deploy to the game: `powershell -ExecutionPolicy Bypass -File .\deploy.ps1`
   (`-Diag` also deploys `tools/starting_loadout_diag`, `-MenuDiag` `tools/loadout_menu_diag`, `-ArmorDiag` `tools/armor_wallbuy_diag`, `-TestTools` `tools/test_tools` (box Wonder Weapons, Ballistic Knife counts, Essence, salvage), `-UiInspector` `tools/ui_inspector` (logs HUD and menu parts)). It clears the compiled
   cache so Kronos recompiles.
   The game keeps Lua files loaded: it must be closed completely and started again.
3. User plays a Cursed match (launcher: this mod on, others as the test says).
4. Read `D:\Games\Kronos BO7\cod25\kronos\cursed_vanilla_plus\debug_<mode>.json`.
   Only keys `l000` .. `l<count-1>` belong to the last run; older keys can linger.
   Menu part: lines with `[cvp]` in `cod25\poi_reg.log` (rewritten at every game start).
5. Commit; push only when the user says so.

## Paths

- Game: `D:\Games\Kronos BO7\cod25\kronos\` (mods in `mods\`, enabled state in `mods.json`).
- Installed mod id (folder name): `cursed_vanilla_plus` (before
  2026-12-14 `cursed_starting_loadout`, before 2026-12-10 `cursed_start_loadout`). Kronos keys the enabled state on it, so
  a rename means re-enabling the mod in the launcher. Avoid renaming once
  other people have it installed.
- Reference mods (read-only, learning only, no license): `mods\cursed_reimagined\`,
  `mods\vega_menu\`, Kronos's own `custom_scripts\`.

## GSC rules learned the hard way

- No dynamic field access (`self.( name )` is not GSC): write each field out.
- Avoid `struct` as an identifier.
- Wrap callbacks and hooks, never replace them: save the previous function,
  call it, and keep passing through when not acting.
- Only use builtins already seen compiling in Cursed Reimagined, Vega or
  Kronos's scripts; when unsure, grep those first.
- Weapon names compare as strings: `weapon.basename == "sat_pi_alcor_mp"`.
- Never start a name with `function_` or `var_`: the compiler takes it for a hashed name
  (a local `function_in_slot` compiled without a name). Check with `acts.exe gscd -a`.
- A function read with `utility::getsharedfunc` goes into a `level.` field, not a local
  variable: in a waiting loop the local read as "not a function".
- Zombie Build lookups need the `_mp` suffix.

## Tooling notes (this PC)

- Compile check for a script, without the game: copy the `.gsc` to a temp folder and run
  `"<cod25>\kronos\tools\acts.exe" gscc <name>.gsc -o <name>.out -g bo7 -p bo7 --name custom_scripts/<name>.gsc` there.
- Files are CRLF in the working copy: scripted edits must handle both line endings.
- PowerShell 5.1: no `&&`; `robocopy` exit code 1 means success. A commit message
  with quotes gets split into paths: write it to a file and use `git commit -F`.
- `git` / `gh` live in `C:\Program Files\Git\cmd` and `C:\Program Files\GitHub CLI`
  (sessions started before install may not have them on PATH).
- Commit identity is set per repo (GitHub noreply address). SSH key has no
  passphrase; pushing works non-interactively.
