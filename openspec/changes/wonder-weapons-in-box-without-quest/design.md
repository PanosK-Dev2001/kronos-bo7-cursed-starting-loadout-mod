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

## Quests and other game scripts checked (2026-12-16)

Every script that calls the switch (`magicbox::function_2e49cd8681e36211`) or raises a limit (`magicbox::function_6c4ffb8218367c4b`):

| Script | Switch | Limit |
|---|---|---|
| Firefly Wonder Weapon quest | 1 at the start, 0 when done | +4 when done |
| Hornet (`zm_sat_hornet.gsc`) | 1 at the start, 0 at `completed_ww_step_6` | +4 |
| Mantis quest (hashed `script_5d7ec2b299be2712`) | 1 at the start, 0 when done | +3 |
| Locust Wonder Weapon quest | 1 at the start, 0 when done | +3 |
| Ruby Wonder Weapon quest | 1 at the start, 0 when done | none |
| Scarab Wonder Weapon quest | 1 at the start, 0 when done | none |
| Directed mode (`zm_guided.gsc`) | 1 | none |
| Locust survival (lighthouse) | 0 when the box is ready | +3 |
| Firefly start-room event | 0 | none |

Only `magicbox.gsc` reads the switch. To read before task 3.1: Scarab adds `player_item_drop`, `player_death` and `player_disconnect` callbacks when its quest is done, probably to follow its Wonder Weapon. Step 1.1 logs the switch and every limit (in use / limit) when they change.

## Seen in a match (2026-12-16, Mantis, step 1.1)

- `BOX map=zm_sat_mantis`; the switch was not set at 0 s and turned on at about 1 s.
- 9 limits: Mantis, Locust and Hornet Wonder Weapons 1 each, Firefly's has none (its quest's +4 then does nothing). The others are 1, 1, 1, 0, 0 and 2 (names hashed).
- **Decision:** the limit does not block, so we leave it alone (task 2.2 not needed). With it, the box gives one at a time before the quest; the quest raises it as usual.
- Scarab's callbacks after its quest put its Wonder Weapon back on the map when its holder drops it, dies or leaves. They start only after the quest and also cover a weapon from the box. Not affected.

## Every Zombies mode (the user's decision, 2026-12-16)

The file starts in the every-Zombies-mode part of `init()`, next to the picked-up weapons, so the standard mode gets the map's Wonder Weapon from the box before the quest too. Directed mode turns the switch on for the whole match; there it is turned off as well. The quest scripts are the same in every mode (see the table above). The test tool `tools/test_box` (then `tools/test_box_wonder_weapons`) also works in every Zombies mode.

## Main quests, upgrades and Easter eggs that need the Wonder Weapon (checked 2026-12-16)

The user asked: does any quest need the Wonder Weapon to come from its own quest? Read in every server script of the six maps, plus the hashed Mantis quest and Mantis upgrade (`charge_the_weapon`, `script_1eeb27472f818925`).

- **Checked by the weapon's name, so a box copy counts:** main quest steps (Firefly kills and shots with `sat_ww_firefly_zm`, Hornet with `sat_ww_hornet_zm`, Mantis with `sat_ww_mantis_zm`, Ruby with `sat_ww_ruby_zm`), Scarab's Pack-a-Punch step (`sat_ww_scarab_papd`), the Mantis Wonder Weapon upgrade (any `sat_ww_mantis_zm` without `sat_bar_ww_mantis`), the Scarab anvil Easter egg and Scarab's challenges.
- **Checked by the quest being done, not by the weapon:** these still need the Wonder Weapon quest, as without the mod: Firefly's Pluto upgrade (`is_ww_quest_complete`), Hornet main quest (`completed_ww_step_6`), Ruby main quest (`ruby_wwq_complete`), Locust (`ww_step_07`, `ww_step_08`), Scarab (`WW_STEP_6_COMPLETE`, one of four ways in).
- **The quest's own reward is recognised as that exact item,** so a box copy never finishes a quest by mistake: Mantis, Scarab, Firefly. Ruby finishes on any Ruby Wonder Weapon not from the box, but only once its reward is on the ground (its last step).
- **`from_ww_quest` and `quest_ww` markers:** set by Firefly, Ruby and Mantis, read by no other server script.
- **One catch, Firefly:** its reward cannot be picked up by a player who already holds a Firefly Wonder Weapon (`hasweapon`), and the quest waits for that pickup. With a box copy in hand, swap it away first, then take the reward. Not changed by the mod.
- **Harmless:** Hornet, Mantis, Locust and Firefly put a Wonder Weapon back on the map when its holder dies or leaves; a box copy is treated the same.

## Standard match and the test tool (2026-12-16, Scarab)

- Standard mode: the switch turned off at 1 s; the box gave Ray Guns and Ray Gun Mark IIs; the user saw Scarab's Wonder Weapon in the spin but never got it.
- How the box picks inside the Wonder Weapon roll: one item from the map's list (Ray Gun, Ray Gun Mark II, the map's own) by weight. When it is at its limit, or the player already holds it, the box rolls again from the **normal weapons** (`level.var_54989577c4e434aa`): the many legendary weapons with the first test tool.
- The box entries are named `zm_sat_item_weapon_ww_<map>`: compiled, they give the hashes the map scripts use (Mantis `hash_415cacfc80d21aab`, Firefly `hash_e5db3b642aea010`, Locust `hash_4e5e12b8328b46fd`, Scarab `hash_4844829b9d56a021`). The log now names all six.
- Two limits were `0/0` on Scarab. If Scarab's and Ruby's are 0, the box can never give them (their quests raise no limit). To be proven with the new log.
- The test tool now forces the map's own Wonder Weapon through the box's own field `level.var_a28a6b70b096f4e5` (the training course uses it too). The limit still applies, so the tool shows whether it lets the weapon out.

## Every map's limit (2026-12-16, new log)

- The box has the same 9 limits on every map: Mantis, Locust and Hornet 1, **Ruby 2**, three others 1, two others 0 (not a map Wonder Weapon). **Scarab and Firefly have none**, so nothing stops them.
- So no map's own Wonder Weapon is blocked by a limit before its quest; no limit change is needed (task 2.2 stays not needed).
- Proven in-game: Mantis (Cursed, no test tool), Scarab (Rex Infernus, Cursed) and Firefly (Ashes of the Damned, standard) with the test tool: `sat_ww_scarab_zm` and `sat_ww_firefly_zm` came out of the box before their quests.

## Survival: only the Ray Guns (the user's decision, 2026-12-16)

- In Survival the Wonder Weapon quests don't run (Kronos turns them on only outside Survival), so without the mod the switch is never on there and the map's own Wonder Weapon can already come out; the Locust lighthouse even raises its limit by 3 and turns the switch off at `magicbox_ready`.
- The user wants Survival to keep it out: the box's Wonder Weapons there are the Ray Gun and the Ray Gun Mark II only.
- **How:** in a gametype with `survival` in its name (`zm_rb_survival`, `zm_rb_r_mod_survival`), the same watch turns the switch **on** whenever it is off, every second, with the game's own function (it only sets the field). Setting `level.cvp_box_survival_only_ray_guns`.
- **Checked:** no Survival quest needs the map's Wonder Weapon from the box: the only Survival script that touches the box is the Locust lighthouse (limit and switch). Firefly's start-room event turns the switch off; if it runs in Survival, we turn it back on.
- The test tool can't force the map's weapon there (it would go past the switch), so in Survival it makes every spin a Wonder Weapon roll instead: only Ray Guns should come out.

## Survival with Mister Peeks Mayhem (the user's decision, 2026-12-16)

- Tested first: standard Survival on Astra Malorum and Cursed Survival on Paradox Junction: `Ray Guns only` from 0 s, and the box gave a Ray Gun and a Ray Gun Mark II.
- The user wants Mister Peeks Mayhem in Survival to give the map's own Wonder Weapon, like the other modes.
- In Survival, Mayhem keeps the gametype `zm_rb_r_mod_survival`; only the rules change. `cvp_mister_peeks_mayhem::is_on()` reads the rule (`level.gametypebundle.var_2a42ba6a1a4e260d`), as the armor and ammo prices do. The watch asks every second, so a rule read late still counts: Ray Guns only = Survival and not Mayhem, logged when it changes.
- The test tool reads the same rule: in Mayhem Survival it forces the map's own Wonder Weapon, as in the other modes.

## When the quests turn the switch on (checked 2026-12-16, the user asked)

- Only `magicbox.gsc` writes the switch, through `function_2e49cd8681e36211`. Every call that sets it to 1 runs once while the map loads: Firefly, Mantis, Ruby and Scarab quests in `init()`, Locust in `post_main()`, Hornet in its map's `main()` thread (which then waits for `completed_ww_step_6` and sets 0), Directed mode in `main()`. None runs when a player starts or advances a quest; the quests only set 0, when done.
- Our watch runs every second for the whole match, so a later 1 would be turned back off within a second too. Every match log so far shows one `hidden=1` at about 1 s and one `shown again (time 1)`, never a second one.

## The Cursed box gives the standard weapons (the user's decision, 2026-12-16)

- Public game data: the Cursed rules name their own box, `magicbox_sat_zm_r_mod`. Its weapon list is the standard one with the misc sub-list swapped for `zm_sat_items_magicbox_weapon_misc_list_r_mod`: the same 8 entries plus the Ballistic Knife.
- `magicbox::setup_magicbox_weapons` puts the list into `level.var_54989577c4e434aa` while the map loads; every spin reads it from there. The standard list is `level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist`.
- We put the standard list in, checked every second in the Cursed modes, with its own setting. The standard list is a part of the Cursed one, so the spin's pictures are all there already.
- Quests checked: the game's scripts use the Ballistic Knife only for damage (`zombie_damage.gsc`, a Kowakujo enemy). None needs it from the box.
- Test: forcing the knife (`level.var_a28a6b70b096f4e5`) proves nothing, the box builds a forced item from its name after the roll and skips the list. The test tool rolls the lists with the box's own roll, `common_item::items_selectfromlist( list, 1 )`, which only picks from the list, 3000 times each.
