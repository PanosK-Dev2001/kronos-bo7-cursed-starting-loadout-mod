# Design

## Context

Read in the public copy of the game's scripts (`magicbox.gsc` and the quest files of the maps); not yet seen in a match.

- One switch decides it: `level.var_20cf5eda0c956d52`, set through `magicbox::function_2e49cd8681e36211( 1 or 0 )`. While it is 1, the box uses the general Wonder Weapon list instead of the map's, and leaves the map's weapon out of the spinning weapons.
- The quest files of all six maps in the copy (firefly, hornet, locust, mantis, ruby, scarab) set it to 1 when the match starts, at different moments, and to 0 when their quest is done. Directed mode sets it too. This confirms what the user saw.
- The box also keeps a limit for some weapons: how many may exist at once (`level.var_8d848b3dc37f33a9`). Four maps raise it by 3 or 4 when the quest is done. What it is before that is in data we could not read.

## Goals / Non-Goals

**Goals:** one solution for all maps, also for maps that come later.

**Non-Goals:** better odds, and giving Wonder Weapons of other maps.

## Decisions

- **Turn the switch off again, through the game's own function, whenever it is on.** A small loop looks once a second. Finding the right moment per map would need code for each one, and a map added later would not work.
- **Raise the limit only if the log shows that it blocks the weapon.** When a weapon is at its limit the box rolls again from the normal list, so a limit of 0 would hide it without any error.
- **Keep the quest's own steps untouched.** We set nothing that says "quest done".

## Risks / Trade-offs

- [A limit too low before the quest] → Logged first. If needed, raise it once by the amount the map itself uses, and take that into account when the quest adds its own.
- [A quest that expects nobody to hold the weapon yet] → Finish one quest with the weapon from the box in hand before calling this done. Read that map's last step first.
- [The chance is low, so testing takes long] → Test with much Essence (`tools/test_essence`) and log the list the box uses on every spin, so that the proof does not depend on luck.
