# Tasks

## 1. Is it possible?

- [ ] 1.1 Add a test tool that logs whether `equip_smoke` is in the Zombies equipment table, its weapon name and slot; verify with the compile check and one Cursed match
- [ ] 1.2 Let the tool give the player two Smoke Grenades; verify that they can be held and thrown, with the right model, smoke, sound, HUD icon and count
- [ ] 1.3 Stand in the smoke with zombies nearby; verify that they lose the player, and that the log shows `ignoreme` on and off
- [ ] 1.4 Write the result in the notes and choose the way in `design.md`; stop here if the weapon does not load

## 2. Into the mod

- [ ] 2.1 Add the script file for the Cursed modes; verify with the compile check, and in a standard match that nothing changed
- [ ] 2.2 Check maximum count, pickup of another tactical, Max Ammo and going down; verify each in-game
- [ ] 2.3 Get five kills from inside one smoke; verify the "Smoked Out" medal

## 3. Getting it

- [ ] 3.1 Read how the workbench menu gets its items, and log them in a match; verify that the list can be extended, or choose the drop
- [ ] 3.2 Add the Smoke Grenade there; verify price, icon, name, and that a full player pays nothing
- [ ] 3.3 Play with the HUD mods SOE, Giant and BO3; verify that each shows the grenade

## 4. Whole check

- [ ] 4.1 Play Cursed, Cursed Survival and Mister Peeks Mayhem, on at least two maps; verify that the grenade works in each
- [ ] 4.2 Update README, code guide, notes and devlog; verify that they name the new setting and the test results
