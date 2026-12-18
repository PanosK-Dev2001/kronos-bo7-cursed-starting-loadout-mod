# Operator order

The order of the operator select screen, the user's own choice. With Kronos's BO6 Operators setting
on, the screen has two tabs, BO7 and BO6 (`lua/cursed_vanilla_plus_menu_operator_tabs_post.lua`), each
in its own order below. Not alphabetical, not the game's: keep them when operators are added or the
code changes.

## BO7 order (the BO7 tab)

The order of the BO7 operators, the user's own choice (2026-12-17). The same day the three
COMPETITORs of row 4 moved up beside the fourth, and THE REPLACER (twice) and TERRY CREWS went down to
row 4; then the four COMPETITORs were put in this order. Later that day ROOK went from row 2 to the
8th tile of row 3, and DORNE before BLACKJACK, which moved DORNE up to the end of row 2.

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
| 20 | SPECTRE | 143692 | |
| 21 | VERMAAK | 92016 | |
| 22 | WEI LIN | 98140 | |
| 23 | SCORN | 123508 | |
| 24 | KAGAN | 94415 | |
| 25 | ATWOOD | 124262 | |
| 26 | DORNE | 117220 | |
| **Row 3** | | | |
| 27 | BLACKJACK | 149898 | |
| 28 | FALKNER | 92061 | |
| 29 | GRIMM | 98769 | |
| 30 | JURADO | 98980 | |
| 31 | RAZOR | 98347 | |
| 32 | ZAVERI | 99163 | |
| 33 | REAPER EWR-3 | 97029 | |
| 34 | ROOK | 135574 | |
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

## BO6 order (the BO6 tab)

The order of the BO6 tab, the user's own choice (2026-12-17). It only shows with Kronos's BO6
Operators setting on.

In the code: `BO6_OPERATOR_ORDER` in `mod/cursed_vanilla_plus/lua/cursed_vanilla_plus_menu_operators_post.lua`,
by name as the game shows it in English: a BO6 operator has no loot id.

- Place 1 is the shuffle tile, so the first operator is place 2. The screen has 13 tiles in a row.
- The user cut four BO6 operators, hidden like the BO7 ones (`HIDDEN_BO6_OPERATORS`): CHOPPER,
  COMPETITOR, JACK and JILL.
- A BO6 operator that is not in this list (a new one) comes after the last one here, by name.
- KLAUS and BRUTUS (places 6 and 7) get the crew's own background: `BACKGROUND_BO6_OPERATORS` in
  `lua/cursed_vanilla_plus_menu_operator_backgrounds_post.lua`.
- The names are the English ones: with the game in another language they do not match, and the BO6
  tab is then in name order, with nothing hidden and no crew background.

| Place | Operator | Note |
|---|---|---|
| **Row 1** | | |
| 1 | shuffle tile | the game's own |
| 2 | CARVER | |
| 3 | WEAVER | |
| 4 | GREY | |
| 5 | MAYA | |
| 6 | KLAUS | crew background |
| 7 | BRUTUS | crew background |
| 8 | JOHN BLACK OPS | |
| 9 | THE REPLACER | |
| 10 | WOODS | |
| 11 | REZNOV | |
| 12 | ADLER | |
| 13 | PARK | |
| **Row 2** | | |
| 14 | ALVAREZ | |
| 15 | BAILEY | |
| 16 | BAYAN | |
| 17 | CAINE | |
| 18 | HUDSON | |
| 19 | MARSHALL | |
| 20 | NAZIR | |
| 21 | NIRAN | |
| 22 | PAYNE | |
| 23 | ROSSI | |
| 24 | SEV | |
| 25 | SIMS | |
| 26 | STITCH | |
| **Row 3** | | |
| 27 | STONE | |
| 28 | TORO | |
| 29 | WESTPOINT | |
| 30 | DOMINO | |
| 31 | MIL-SIM USEF | |
| 32 | MACE | |
| 33 | GOLIATH | |
| 34 | NOCTURNE | |
| 35 | VORTEX | |
| 36 | R0-Z3 | |
| 37 | OMEN | |
| 38 | SOLACE | |
| 39 | T-800 | |
| **Row 4** | | |
| 40 | EVE MACARRO | |
| 41 | LEONARDO | |
| 42 | DONATELLO | |
| 43 | MICHELANGELO | |
| 44 | RAPHAEL | |
| 45 | SPLINTER | |
| 46 | FRONT MAN | |
| 47 | LION MASK VIP | |
| 48 | PANTHER MASK VIP | |
| 49 | MASKED MANAGER | |
| 50 | MASKED SOLDIER | |
| 51 | MASKED WORKER | |
| 52 | YOUNG-HEE | |
| **Row 5** | | |
| 53 | JAY | |
| 54 | SETH ROGEN | |
| 55 | SILENT BOB | |
| 56 | BEAVIS | |
| 57 | BUTT-HEAD | |
| 58 | COACH BUZZCUT | |
| 59 | TODD | |
| 60 | STAN SMITH | |
| 61 | ROGER | |
| 62 | DREAD | |
| 63 | DEK | |
| 64 | PREDATOR | |
| 65 | FERAL PREDATOR | |
| **Row 6** | | |
| 66 | JASON | |
| 67 | THE FISHERMAN | |
| 68 | ALL DOLLED UP | |
| 69 | MY TIFFANY | |

## How it was made

BO7: The user read the order aloud as places of the screen before the change (the old order: the crew,
THE WARDEN, T.E.D.D. and PHANTOM first, the rest by name). `LOG_OPERATOR_LIST = true` logged every
place with its name and loot id (`[cvp] operators: place N: NAME, loot id X, skins S` in
`cod25\poi_reg.log`), which turned the places into loot ids. To find the loot id of a new operator,
do the same.

BO6: The user read the order aloud as places of the BO6 tab when it was in name order (A to Z, with
the four cut ones still in it). The operators file logged that name order (`[cvp] operators: sorted:
72, ...` in `cod25\poi_reg.log`, before the BO6 order existed), which turned the places into names; an offline test checks the
result place by place against the numbers the user read out.
The game puts an invisible byte (0x1F) before every name, so names are compared by their letters and
digits only ("MIL-SIM USEF" is MILSIMUSEF); the first build compared whole names and matched none.
