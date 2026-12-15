# Tasks

## 1. Drop one power-up

- [x] 1.1 Add the script file, wait for the GobbleGum entries and log which of the six exist; verify with the compile check and in the log
- [x] 1.2 Change Kill Joy only; verify in a Cursed match that Insta-Kill drops in front of the player, starts on pickup, and one GobbleGum is used

## 2. The other five

- [x] 2.1 Change Who's Keeping Score, Cache Back, On the House, Power Keg and Immolation Liquidation; verify each one in-game
- [x] 2.2 Use one facing a wall and one while jumping; verify that the power-up can be reached or starts at once
- [x] 2.3 Update README, code guide, notes, devlog and `CLAUDE.md`; verify that they name the new setting, the screen fixes and the test results

## 3. GobbleGum HUD (every Zombies mode)

- [x] 3.1 Log the GobbleGum slots and the pack frame: which GobbleGum widgets are built, each slot's data, and the rectangles of the frame and the first three GobbleGums; verify in `poi_reg.log`
- [x] 3.2 Hide the empty slots; verify in a match after using GobbleGums that only the ones left are shown, in their places
- [x] 3.3 Line the frame up with the first three GobbleGums; verify in the overview in a match and in the pack menu
- [x] 3.4 Hide the "Open" prompt under the slots when every slot is empty (the user's request, 2026-12-15); verify in a match after using all GobbleGums
- [ ] 3.5 D-pad left does nothing while every slot is empty (the user's request: an empty menu acted strangely once a GobbleGum was picked up); verify in a match

## 4. Whole check

- [x] 4.1 Use Reign Drops in a Cursed match and Kill Joy in a standard match; verify that both work as before, and that both screen fixes work in the standard match
