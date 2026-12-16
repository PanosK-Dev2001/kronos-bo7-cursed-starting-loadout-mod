# Tasks

## 1. See what the game does

- [x] 1.1 Register the shared function so that it only logs: weapon, attachments, Pack-a-Punch level, rarity, ammo mod, charm, quest and carousel marks, whether the player has a build, and returns everything unchanged. Verify in the log of one Cursed match: a weapon knocked out of the box, a dropped normal weapon and a dropped Pack-a-Punched one

## 2. Give the build

- [x] 2.1 Not needed: the game's build function is called directly (see design, "Seen in a match")
- [x] 2.2 Return the player's build in the shared function, with the exceptions from the spec; verify in-game with a weapon with a build and one without (2026-12-15: Otter, Vulture, Puma, Heron, Shepherd from the box got the build; the Orion from a wall, no build, left alone)
- [x] 2.3 Verify that a Pack-a-Punched weapon with an ammo mod keeps level, rarity, ammo mod and ammo after dropping it and picking it up (2026-12-15: a Pack-a-Punched Heron, level 3, dropped and picked up three times, left alone with its level and Pack-a-Punch camo; no ammo mod in that test)
- [x] 2.4 Update README, code guide, notes and devlog; verify that they name the new setting and the test results (2026-12-16)

## 3. Whole check

- [ ] 3.1 With Cursed Reimagined and its option "Zombie Builds = PaP": verify that a picked-up weapon still gets the full build (not testable now: Cursed Reimagined is not installed)
- [x] 3.2 In a standard Zombies match, knock a box weapon out and pick it up; verify that it gets the build (log) (2026-12-16: standard match, Timir, Shepherd and Kara from the box got the build and its camo)
- [ ] 3.3 Hornet: pick up a weapon with one of the four Easter egg charms; verify in the log that it was left alone
