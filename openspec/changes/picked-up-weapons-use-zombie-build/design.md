# Design

## Context

Read in the public copy of the game's scripts (`common_item_weapon.gsc`, `magicbox.gsc`, `wallbuy.gsc`, `weaponmetadata.gsc`); not yet seen in a match.

- Wall-buys and the Mystery Box already use the build, through `weaponmetadata::function_c68204eff69ed046( weapon )`. The box uses the build of the player who paid, so only weapons from the ground are missing.
- Every pickup runs `item_weapon::function_5be1bc100827adc7`. Near its start it asks the shared function `#"favorite_builds"` / `#"hash_b2236b923c23b575"` with the item and the weapon, and goes on with the item and weapon it gets back. A search of the scripts found nobody who registers that function: the game has the place for this feature, but leaves it empty.
- Pack-a-Punch level and ammo mod are put on the weapon after that point, from the item. Ammo is read from the item too.

## Goals / Non-Goals

**Goals:** the player never sees the random version first, and no weapon is taken and given twice.

**Non-Goals:** changing what the box shows, or weapons already in the player's hands.

## Decisions

- **Register the empty shared function.** It runs before the weapon is given, so the rest of the pickup works as usual. The alternative, swapping the weapon after `#"item_weapon_picked_up"`, would have to restore ammo, upgrades and the weapon slot by hand.
- **Always give back the item and a weapon.** The game uses both values without checking. On any doubt we return what we got.
- **Build the weapon with the function the box and the wall-buys use.** Cursed Reimagined's option "Zombie Builds = PaP" takes the attachments out of the builds until Pack-a-Punch, so a weapon without Pack-a-Punch then comes without them, as from the box. For a weapon that is Pack-a-Punched already, use our `cvp_build_with_zombie_build`, which puts them back; otherwise the player would lose them by dropping the weapon.
- **Skip Wonder Weapons and items marked `from_quest`.**

## Risks / Trade-offs

- [The weapon on the ground may carry its upgrade in the weapon itself, not only in the item] → The first step logs both for a Pack-a-Punched weapon. The build is only used if the upgrade survives.
- [The starting loadout or the box may use the same path] → Then the build is built twice with the same result; the log shows it.
- [Another mod registers the same function] → Keep the earlier function and call it first.

## Quests and other game scripts checked

Searched the public game scripts (2026-12-15) for everything that uses the same pickup: the shared function `#"favorite_builds"`, the callbacks `#"hash_9aafcac01b1facc6"` (right after our function, with the weapon we give back) and `#"item_weapon_picked_up"`, and the item fields.

- **Hornet, Easter egg "roll"** (`zm_sat_hornet_ee_roll.gsc`): picking up a weapon with one of four charms (`cos_sat_327_beckcat`, `cos_sat_328_puffer`, `cos_sat_330_puppet`, `cos_sat_329_ninjakite`) counts as a step; dropping the last one undoes it. It reads the charm from the weapon we give back. **Decision:** a weapon on the ground with one of these charms is left alone, and so is a pickup whose build has one of them (it must not count a charm the ground weapon didn't have).
- **The Cursed modes' own script** (`zombie_mode_modifiers.gsc`): marks quest weapons (`item.from_quest`) and carousel weapons (`item.var_b9ee5f4f2da11ed6`) when they are dropped, and keeps lists of them by weapon. A Pack-a-Punch modifier puts the item's rarity on the weapon after our function. **Decision:** quest and carousel items are left alone.
- **`#"favorite_builds"` / `#"hash_47ead78e8a40d1c0"`** (`common_item.gsc`) only picks the pickup sound; nobody registers it either.
- Nobody else registers `#"hash_b2236b923c23b575"`.

Step 1.1 logs the charm and both marks, so the match log shows they arrive as read.

## Seen in a match (2026-12-15, step 1.1)

- A weapon knocked out of the Mystery Box has `camo_none` and attachments that are not the build's (rarity 1 to 3), though the player has a build with a camo. The box does not use the build for these. Dropping a weapon and picking it up again keeps it as it was.
- The starting pistol and melee go through the same pickup, already built from the build.
- A Pack-a-Punched 1911 carries Pack-a-Punch parts in the weapon itself (`sat_zm_pi_alcor_pack`, `sat_rec_pi_alcor_pap`); the item holds only the level (3).
- A Ray Gun has no build (the game makes none for Wonder Weapons).

**Decisions after the log:**
- Pack-a-Punched weapons are left alone: they were the player's already, and a new build would lose their Pack-a-Punch parts. Their upgrades are kept that way.
- The weapon is built with the game's `weaponmetadata::function_c68204eff69ed046`, as the wall-buys do, which also follows Cursed Reimagined's "Zombie Builds = PaP". Our `cvp_build_with_zombie_build` is not needed.
- A weapon that is already the build is given back unchanged.
