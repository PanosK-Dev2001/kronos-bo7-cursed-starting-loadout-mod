# Design

## Context

Read in the public copy of the game's scripts (`zombie_mode_modifiers.gsc`, `points.gsc`); not yet seen in a match.

- The Cursed modes have their own points. `set_classic_points` adds one kill callback that picks the amount: 60 by default, 100 for a critical kill, then 130 for any melee kill. The melee line comes last and overwrites the critical one.
- After that the same callback still lowers some kills: zombies of a mission or quest (`kiastring` is `zombie_kia_mission_kill` or one of its variants) always give 10, trap kills 10, and equipment, perk and similar kills 50. The kill info still says "melee" for a 10-point zombie that was killed with melee, so "melee and critical" alone is not enough to decide.
- The Melee Macchiato augment (`m_mod_closing_argument`) adds its bonus right there, on top of the 130.
- The amount then goes through `points::zm_modify_points`, which applies Double Points and then asks the shared function `#"zombie"` / `#"hash_f2c6034e2393f380"` for a last change, if somebody registered it. It gets the kill info (with `smeansofdeath` for melee kills) and the points. Only Ashes of the Damned registers it, for one quest.

## Goals / Non-Goals

**Goals:** one "+150" on the screen, not "+130" and "+20".

**Non-Goals:** other Cursed amounts, such as 100 for a critical shot.

## Decisions

- **Change the amount in the shared function, do not replace the kill callback.** We register our own function there, which first calls the one that was registered before. Replacing the game's callback would mean copying all its rules. Giving 20 extra in a second step is the fallback: simpler, but the screen shows two numbers.
- **Add 20, times the player's multiplier.** The shared function runs after Double Points, so a plain 20 would be too little then.
- **Remember whether the kill was critical in our own kill callback.** The shared function is not told. Our callback is added before the game's, reads `last_dmg_struct.biscritical` and the enemy category, and the shared function uses it in the same moment and clears it.
- **Only add to a kill that really got the melee amount.** Two checks, both must pass: the zombie is not one of the 10-point kinds and not special, elite or boss; and the amount that arrives is at least 130 times the player's multiplier. The second check also covers every other case the game lowers to 10 or 50, and kinds we do not know yet. The first is needed because special and elite kills are above 130.
- **Use the game's own "critical" flag**, so the mod and the game never disagree on what is critical.

## Risks / Trade-offs

- [The game may never mark melee hits as critical in Cursed: `gamemodebundle.var_a6ddfde4d8752843` decides it] → The first step only logs the flag. If it stays off, look at the hit location instead and ask the user first.
- [Our callback may run after the game's] → The log shows the order. If so, use the fallback.
- [Ashes of the Damned registers its function after ours] → Register late, and keep calling the earlier one.
