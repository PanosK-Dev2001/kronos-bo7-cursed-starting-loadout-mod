# Tasks

## 1. See what the game does

- [ ] 1.1 Register the shared function so that it only logs: weapon, attachments, Pack-a-Punch level, rarity, ammo mod, charm, quest and carousel marks, whether the player has a build, and returns everything unchanged. Verify in the log of one Cursed match: a weapon knocked out of the box, a dropped normal weapon and a dropped Pack-a-Punched one

## 2. Give the build

- [ ] 2.1 Make the build function of `cursed_vanilla_plus.gsc` usable from another file; verify with the compile check and that the starting pistol and melee still come with their builds
- [ ] 2.2 Return the player's build in the shared function, with the exceptions from the spec; verify in-game with a weapon with a build and one without
- [ ] 2.3 Verify that a Pack-a-Punched weapon with an ammo mod keeps level, rarity, ammo mod and ammo after dropping it and picking it up
- [ ] 2.4 Update README, code guide, notes and devlog; verify that they name the new setting and the test results

## 3. Whole check

- [ ] 3.1 Play with Cursed Reimagined and its option "Zombie Builds = PaP"; verify that builds still wait for Pack-a-Punch
- [ ] 3.2 Pick up a Wonder Weapon, and a weapon in a standard match; verify that both are unchanged
- [ ] 3.3 Hornet: pick up a weapon with one of the four Easter egg charms; verify in the log that it was left alone
