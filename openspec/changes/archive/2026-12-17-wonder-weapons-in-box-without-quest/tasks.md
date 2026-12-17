# Tasks

## 1. See what the game does

- [x] 1.1 Log the switch every time it changes, and the limits with their current numbers. Verify in the log of one Cursed match that the switch is on before the quest, and note the limit of the map's Wonder Weapon (2026-12-16, Mantis: switch on 1 s in; limits Mantis, Locust, Hornet 1, Firefly none)

## 2. Open the box

- [x] 2.1 Add the script file that turns the switch off in the Cursed modes; verify with the compile check and in the log that it stays off (2026-12-16, Mantis: turned off at 1 s, stayed off the whole match)
- [x] 2.2 Not needed: the limit is 1 before the quest (log), so it does not block the weapon
- [x] 2.3 Use the box with the test Essence until the map's Wonder Weapon comes out before the quest; verify on two maps (2026-12-16: Mantis in Cursed without the test tool; Rex Infernus (Scarab) in Cursed and Ashes of the Damned (Firefly) in standard with the test tool)
- [x] 2.4 Update README, code guide, notes and devlog; verify that they name the new setting and the test results (2026-12-16)

## 3. Whole check

- [x] 3.1 Finish one Wonder Weapon quest while holding the weapon from the box; verify that it ends and gives its reward (2026-12-17, Cursed, Mantis, with the test tool: the first spin gave the Mantis Wonder Weapon at 27 s, the user kept it through the quest, the quest finished and gave its reward at 8.7 min, and the Mantis limit went from 1 to 4)
- [x] 3.2 Play Survival and a standard match; verify in the log that the switch is set as it should be and the box works (standard done 2026-12-16: Rex Infernus and Ashes of the Damned, switch off, the map's weapon came out; standard Survival on Astra Malorum and Cursed Survival on Paradox Junction: Ray Guns only; Cursed Survival with Mister Peeks Mayhem: the user got the map's weapon, and without Mayhem could not; the log of the Mayhem match was written over by the next match, same file)

## 4. The Cursed box gives the standard weapons

- [x] 4.1 Find why the Ballistic Knife comes out of the Cursed box only (public game data) and check the quests
- [x] 4.2 Put the standard weapon list into the box's field in the Cursed modes, with a setting and a log line
- [x] 4.3 Add a test (now the Ballistic Knife switch of `tools/test_box`, `-TestBox`) that rolls the box's lists 3000 times and counts the knives: forcing the knife would skip the list (the forced result is built from its name after the roll)
- [x] 4.4 Play Cursed with the test tool: the log shows the list replaced, and the list the box uses gives no Ballistic Knife (the Cursed one about 30) (2026-12-17, Cursed, Paradox Junction: list replaced at 0 s; 3000 rolls each: the list the box uses 0 knives, the Cursed own list 26, the standard list 0)
- [x] 4.5 Merge the two box test tools into one, `tools/test_box`, with a switch each: Wonder Weapons and Ballistic Knife (the user's request)
