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
