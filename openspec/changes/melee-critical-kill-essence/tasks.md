# Tasks

## 1. See what the game does

- [x] 1.1 Log each melee kill: critical flag, enemy category, kind of kill (`kiastring`), Essence before and after, and whether our callback runs before the game's. Verify in the log of one Cursed match with critical and normal melee kills, and some on 10-point zombies, without any change in Essence

## 2. Give 150

- [x] 2.1 Add the script file and start it from `cursed_vanilla_plus.gsc`; verify with the compile check
- [x] 2.2 Add the 20 Essence in the shared points function, calling the earlier one first; verify in the log: 150 critical, 130 normal, 300 with Double Points
- [x] 2.3 Verify with the Melee Macchiato augment on: the bonus is the same as in 1.1, on top of 150
- [x] 2.4 Kill 10-point zombies with critical melee hits, with and without Double Points; verify in the log that they give 10 and 20, as in 1.1
- [ ] 2.5 Update README, code guide, notes and devlog; verify that they name the new setting and the test results

## 3. Whole check

- [x] 3.1 Play Cursed on Ashes of the Damned and a standard match; verify that the map's quest points and the standard amounts are as before
