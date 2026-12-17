# Operator order

The order of the operator select screen, the user's own choice (2026-12-17). The same day the three
COMPETITORs of row 4 moved up beside the fourth, and THE REPLACER (twice) and TERRY CREWS went down to
row 4; then the four COMPETITORs were put in this order. Not alphabetical, not the game's: keep it
when operators are added or the code changes.

In the code: `OPERATOR_ORDER` in `mod/cursed_vanilla_plus/lua/cursed_vanilla_plus_menu_operators_post.lua`,
by loot id. Names below are as the game shows them in English.

- Place 1 is the shuffle tile, so the first operator is place 2. The screen has 13 tiles in a row.
- The eight hidden operators (`HIDDEN_OPERATORS`) stay hidden.
- An operator that is not in this list (a new one) comes after the last one here, by name, the
  BlackCell ones last.
- THE WARDEN and T.E.D.D. (places 10 and 11) get the crew's own background, with its animated effect:
  `lua/cursed_vanilla_plus_menu_operator_backgrounds_post.lua`.

| Place | Operator | Loot id | Note |
|---|---|---|---|
| **Row 1** | | | |
| 1 | shuffle tile | | the game's own |
| 2 | DEMPSEY | 92067 | Zombies crew |
| 3 | NIKOLAI | 92068 | Zombies crew |
| 4 | TAKEO | 92240 | Zombies crew |
| 5 | RICHTOFEN | 92069 | Zombies crew |
| 6 | CARVER | 122294 | Zombies crew |
| 7 | WEAVER | 122018 | Zombies crew |
| 8 | GREY | 122292 | Zombies crew |
| 9 | MAYA | 122002 | Zombies crew |
| 10 | THE WARDEN | 149896 | crew background |
| 11 | T.E.D.D. | 98182 | crew background |
| 12 | MASON | 94508 | |
| 13 | HARPER | 91986 | |
| **Row 2** | | | |
| 14 | 50/50 | 95280 | |
| 15 | SAMUELS | 93423 | |
| 16 | KARMA | 96946 | |
| 17 | ANDERSON | 91966 | |
| 18 | HUNTER KILLER | 135693 | |
| 19 | JAVELIN | 130129 | |
| 20 | ROOK | 135574 | |
| 21 | SPECTRE | 143692 | |
| 22 | VERMAAK | 92016 | |
| 23 | WEI LIN | 98140 | |
| 24 | SCORN | 123508 | |
| 25 | KAGAN | 94415 | |
| 26 | ATWOOD | 124262 | |
| **Row 3** | | | |
| 27 | BLACKJACK | 149898 | |
| 28 | DORNE | 117220 | |
| 29 | FALKNER | 92061 | |
| 30 | GRIMM | 98769 | |
| 31 | JURADO | 98980 | |
| 32 | RAZOR | 98347 | |
| 33 | ZAVERI | 99163 | |
| 34 | REAPER EWR-3 | 97029 | |
| 35 | PHANTOM | 124934 | grey balaclava |
| 36 | COMPETITOR | 117515 | 21 skins |
| 37 | COMPETITOR | 117513 | 21 skins |
| 38 | COMPETITOR | 117514 | 29 skins |
| 39 | COMPETITOR | 117516 | 29 skins |
| **Row 4** | | | |
| 40 | THE REPLACER | 125089 | the man with a beard |
| 41 | THE REPLACER | 123107 | the woman |
| 42 | TERRY CREWS | 134466 | |
| 43 | DOOM SLAYER | 148781 | |
| 44 | ROBOCOP | 134403 | |
| 45 | LUCY | 122570 | |
| 46 | MAXIMUS | 122561 | |
| 47 | THE GHOUL | 122557 | |
| 48 | THURGOOD | 132198 | |
| 49 | CATALYST | 139833 | BlackCell |
| 50 | CIPHER | 144423 | BlackCell |
| 51 | REVENANT | 149897 | BlackCell |
| 52 | VALKYRIE | 130292 | BlackCell |
| **Row 5** | | | |
| 53 | NICK CAGE | 140503 | |

## How it was made

The user read the order aloud as places of the screen before the change (the old order: the crew,
THE WARDEN, T.E.D.D. and PHANTOM first, the rest by name). `LOG_OPERATOR_LIST = true` logged every
place with its name and loot id (`[cvp] operators: place N: NAME, loot id X, skins S` in
`cod25\poi_reg.log`), which turned the places into loot ids. To find the loot id of a new operator,
do the same.
