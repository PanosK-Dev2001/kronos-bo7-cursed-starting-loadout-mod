# Design

## Context

Read in the public copy of the game's scripts (the six GobbleGum files, `bgb`, `bgb_zm`, `powerups.gsc`); not yet seen in a match.

- Each of the six has a file of its own that registers it with `bgb::register` and one line that runs on use: `powerups::powerup_activate( "insta_kill" )`, or `double_points`, `full_ammo`, `free_perk`, `full_power`, `fire_sale`.
- The game keeps that function in `level.bgb[ name ].var_eeaed1eb223197cd` and calls it on the player at each use.
- The game still has the drop from Black Ops 6: shared function `#"bgb"` / `#"hash_6a2d092be9b7041e"` ( power-up, place, safe ). Reign Drops uses it. Without a place and with "safe" on, it looks for a good spot about 100 units in front of the player, tries others nearby, and starts the power-up at once if it finds none.

The screen part, read in the public dump of the HUD Lua (`ProjectHiNAtyu/CoDs_Lua_Dump_IW8Plus`, `Sourcecode/SAT_S6_Last`); not yet seen in a match:

- The slots on the match HUD are the list `ZMGobbleGumModalList` (`hash_38a9864dc70c0084.lua`): room for 3 items of the type `ZMGobbleGumModalHUDItem`, filled from a game data source of the player's GobbleGums. An empty slot is an item of that list with no GobbleGum.
- The frame is `GobbleGumStartEquipped` (type `0x5118C692E83630C8`). `GobbleGumPack` (695 wide) and `EditGobbleGumLoadoutButton` (688 wide) build it pinned to their **left edge**, while the row of five GobbleGums (a `UIDataSourceGrid`) is pinned to their **center**. In the files' own size the frame covers the first three. A screen that draws them wider moves the row but not the frame: the user's screenshot of the overview in a match.

## Goals / Non-Goals

**Goals:** use the game's own drop, so model, glow, sound and lifetime are right. Fix the two screen problems in every Zombies mode and with every HUD theme.

**Non-Goals:** changing which GobbleGums exist, their rarity or their number of uses. Moving the slots that still hold a GobbleGum.

## Decisions

- **Put our function in the GobbleGum's entry and keep the game's.** Ours calls the shared drop function with "safe" on. If that function is missing, it calls the game's own one. Replacing the six files would be six copies of game code.
- **One function per GobbleGum**, because the entry is called without a name. Each is one line.
- **Leave the check "may I use it now?" alone.** The fallback covers bad places, so nobody loses a GobbleGum.
- **Catch the widgets when the game builds them**, through `MenuBuilder.BuildRegisteredType`, as the self-revive icon file does. One Lua file for both screen fixes (they share the widget catch and the helpers), not gated by mode or HUD theme.
- **Hide an empty slot, don't move anything.** The user asked for the other slots to stay where they are.
- **Place the frame around the first and third GobbleGum as measured on the screen**, not with fixed numbers: that works whatever width a screen gives the pack.
- **Log first.** The first step only logs each slot's data and the frame's and GobbleGums' rectangles, to learn how to tell an empty slot.

## Risks / Trade-offs

- [The safe drop may start the power-up at once too often, for example while jumping] → The log says each time whether a power-up was dropped. If it happens on open ground, use the plain drop that Reign Drops uses.
- [In co-op another player can take the power-up] → As in Black Ops 6. Power-ups work for the whole team anyway.
- [The entries may not exist yet when the mod starts] → Wait for them, with a limit, as the mod does for the ammo crate prices.
- [We don't know yet how to tell an empty slot] → The first step logs each slot's data.
- [The overview may not be one of the two widgets above] → The log names every GobbleGum widget the game builds.

## Quests and other game scripts checked (2026-12-15)

Searched the public game scripts for everything that uses these six GobbleGums, their use function or the "GobbleGum used" event:

- **Z-Tron arcade game** (`ztron_gobblegums.gsc`): when its game resets it gives every GobbleGum its own use function. → We change a GobbleGum only while it still holds the game's own function; after Z-Tron changed it we leave it alone and log it.
- **Challenges** (`zombie_challenges.gsc`): count the "GobbleGum used" event and power-ups picked up with source "gobblegum". → Still sent: the game sends the event after our function, and the drop uses source "gobblegum".
- **Training course** (`training_course.gsc`): gives a pack with these GobbleGums. → Not a Cursed mode, not changed.
- **Z-Tron store** (`script_3f7d19e011d97209.gsc`): sells Kill Joy and Power Keg. → Only the item, the GobbleGum itself works as above.
