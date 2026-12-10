# Cursed Starting Loadout

A Black Ops 7 Zombies mod for the [Kronos](https://github.com/Divity/kronos-data) offline client.

The Cursed modes always start you with the 1911 and the knife. This mod lets you
start with **the pistol and melee weapon from your normal Zombies loadout**
instead, built with **your saved Zombie Build** (attachments, camo, everything).

## What it does

| Your pregame loadout | You spawn with |
|---|---|
| Starting weapon is a pistol (BO7 or BO6) | That pistol, with its full Zombie Build |
| Starting weapon is anything else | The 1911, with your 1911 Zombie Build |
| Melee weapon picked | That melee weapon, with its Zombie Build |
| No melee picked | The knife, with your knife Zombie Build |
| No Zombie Build saved for the weapon | The weapon as your loadout built it, or the plain default |

- Active in **Cursed**, **Cursed Survival** and **Mister Peeks Mayhem** only. Every other mode is untouched.
- Works **with or without** [Cursed Reimagined](https://github.com/MeowRaK/bo7-cursed-reimagined).
  With it, your starting pistol keeps its full build at spawn even when Cursed
  Reimagined's "Zombie Builds = PaP" option is on. Everything else (Mystery Box,
  wall-buys, Pack-a-Punch) keeps Cursed Reimagined's behaviour.
- Pack-a-Punch, rarity upgrades and going down all work normally. The stock
  game still makes the 1911 akimbo when you Pack-a-Punch it.
- No menu needed: pick your weapons in the normal pregame loadout.

## Install

**Manual:** copy `mod/cursed_start_loadout` into `cod25/kronos/mods/`, then
enable **Cursed Starting Loadout** in the Kronos launcher.

**From this repo (PowerShell):**

```powershell
.\deploy.ps1
```

Use `-KronosDir "<path>\cod25\kronos"` if your install is elsewhere.

## Settings

One setting at the top of `scripts/cursed_start_loadout.gsc`:

| Setting | Default | Does |
|---|---|---|
| `level.csl_debug` | `1` | Writes a log per mode to `cod25/kronos/cursed_start_loadout/debug_<mode>.json` |

## Repository layout

| Path | What |
|---|---|
| `mod/cursed_start_loadout/` | The mod |
| `tools/start_loadout_diag/` | Diagnostic mod used during development. Changes nothing in-game; logs the loadout, the starting-weapon hand-out and Zombie Builds. Deploy with `.\deploy.ps1 -Diag` |
| `docs/NOTES.md` | How it works, weapon names, test results |
| `deploy.ps1` | Copies the mod into the Kronos mods folder |

## License

[MIT](LICENSE). Use it, change it, build something better on top of it: just
keep the copyright notice so the credit stays with the code.

## Credits

- Hook approach (wrapping `level.addbaseattachments` and the stock Zombie Build
  call) learned from MeowRaK's Cursed Reimagined. No code copied.
- Kronos and its built-in scripts for the loadout callback and the storage API.
