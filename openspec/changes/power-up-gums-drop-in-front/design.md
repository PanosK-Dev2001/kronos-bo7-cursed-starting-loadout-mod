# Design

## Context

Read in the public copy of the game's scripts (the six GobbleGum files, `bgb`, `bgb_zm`, `powerups.gsc`); not yet seen in a match.

- Each of the six has a file of its own that registers it with `bgb::register` and one line that runs on use: `powerups::powerup_activate( "insta_kill" )`, or `double_points`, `full_ammo`, `free_perk`, `full_power`, `fire_sale`.
- The game keeps that function in `level.bgb[ name ].var_eeaed1eb223197cd` and calls it on the player at each use.
- The game still has the drop from Black Ops 6: shared function `#"bgb"` / `#"hash_6a2d092be9b7041e"` ( power-up, place, safe ). Reign Drops uses it. Without a place and with "safe" on, it looks for a good spot about 100 units in front of the player, tries others nearby, and starts the power-up at once if it finds none.

## Goals / Non-Goals

**Goals:** use the game's own drop, so model, glow, sound and lifetime are right.

**Non-Goals:** changing which GobbleGums exist, their rarity or their number of uses.

## Decisions

- **Put our function in the GobbleGum's entry and keep the game's.** Ours calls the shared drop function with "safe" on. If that function is missing, it calls the game's own one. Replacing the six files would be six copies of game code.
- **One function per GobbleGum**, because the entry is called without a name. Each is one line.
- **Leave the check "may I use it now?" alone.** The fallback covers bad places, so nobody loses a GobbleGum.

## Risks / Trade-offs

- [The safe drop may start the power-up at once too often, for example while jumping] → The log says each time whether a power-up was dropped. If it happens on open ground, use the plain drop that Reign Drops uses.
- [In co-op another player can take the power-up] → As in Black Ops 6. Power-ups work for the whole team anyway.
- [The entries may not exist yet when the mod starts] → Wait for them, with a limit, as the mod does for the ammo crate prices.
