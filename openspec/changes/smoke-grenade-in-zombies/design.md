# Design

## Context

Read in the public copy of the game's scripts and data; not yet seen in a match.

**What is there**
- `smoke_grenade.gsc` is a common script, not a multiplayer one. It makes the smoke, and tells each player inside about it.
- `zm.gsc` listens to that (`smokeGrenade_playerGiveBlindeye`) and has the Zombies rules. While the smoke lasts, the player is ignored (`ignoreme`) if no enemy is within 60 units, about 1.5 metres.
- `points.gsc` counts kills from inside the smoke and gives the medal at five (`medal_smokedout`). The medal's picture is there too.
- The Zombies statistics script already looks for `equip_smoke`.
- Giving a tactical is one call, `equipment_mp::giveequipment( ref, "secondary" )`. Picked-up items and the workbench both use it.
- The multiplayer grenade is a tactical with a radius of 330 and 13 seconds of smoke.

**What may be missing**
- Other Zombies grenades have a weapon of their own that ends in `_zm`. For smoke the data has only `sat_smoke_grenade_mp` and `sat_smoke_grenade_ob`, and its list of modes does not name Zombies.
- Each mode loads its own equipment list into `level.equipment.table`. The public data does not show the names in those lists, so we do not know if `equip_smoke` is in the Zombies one.
- The workbench takes its items from a list in the game data (`purchasemenu`), used by both the script and the menu.
- In the Cursed modes the tactical card of the loadout is locked, and our mod keeps it locked on purpose.

## Goals / Non-Goals

**Goals:** use the game's own grenade, smoke, icon and Zombies rules.

**Non-Goals:** the loadout menu, standard Zombies, upgrades for the grenade, and balance changes of our own.

## Decisions

- **Prove it first with a test tool**, like the ones in `tools/`. It logs whether `equip_smoke` is in the equipment table and gives the player two. Everything later depends on the result:
  1. It is there and works: go on as planned.
  2. It is not in the table, but the weapon loads: add an entry of our own to the table, built like the game builds its own.
  3. The weapon does not load in Zombies: stop and decide together. An option is to let another grenade make the smoke, but then model and icon would not be right.
- **Do not write our own "zombies ignore you" code.** The game's rules run as soon as the smoke reports a player.
- **The workbench is how players get it**, since Cursed starts without equipment and the loadout card is locked. If its list cannot be extended, zombies drop the grenade like other equipment.

## Risks / Trade-offs

- [Weapon, model or smoke effect is not loaded in Zombies] → First task. No other work before its answer.
- [Adding a new weapon during a match can fail or crash the game] → Test only with the test tool at first, never in the mod that players install.
- [The workbench menu may not show an item that is not in its data] → Its own step, with the drop as the fallback.
- [Smoke is too strong at high rounds] → Start with the game's numbers and decide after playing.

## Open Questions

- Cursed modes only, as assumed here and as for the rest of the mod, or all Zombies modes? All modes would also need the loadout menu.
- Price at the workbench. Proposal: the same as the Stun Grenade.
