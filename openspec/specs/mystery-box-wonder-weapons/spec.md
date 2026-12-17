# mystery-box-wonder-weapons Specification

## Purpose

Defines which Wonder Weapons the Mystery Box can give in the Cursed modes, so that a map's own Wonder Weapon does not depend on its quest, in every Zombies mode.

## Requirements

### Requirement: The map's Wonder Weapon is in the box from the start
In every Zombies mode except Survival, on every map with its own Wonder Weapon, the Mystery Box SHALL be able to give that weapon without the Wonder Weapon quest being completed.

#### Scenario: Quest not done
- **WHEN** nobody has completed the Wonder Weapon quest and the box picks a Wonder Weapon
- **THEN** the map's own Wonder Weapon is one of the possible results

#### Scenario: Quest done
- **WHEN** the Wonder Weapon quest is completed
- **THEN** the box can still give the map's own Wonder Weapon

### Requirement: Survival gives only the Ray Guns
In the Survival modes (standard and Cursed Survival), except with Mister Peeks Mayhem on, the Mystery Box SHALL NOT give the map's own Wonder Weapon; its Wonder Weapons SHALL be the Ray Gun and the Ray Gun Mark II only (the user's decision, 2026-12-16).

#### Scenario: Survival match
- **WHEN** the box picks a Wonder Weapon in a Survival match
- **THEN** it is a Ray Gun or a Ray Gun Mark II, and the map's own Wonder Weapon is not in the spin

#### Scenario: A map script adds it in Survival
- **WHEN** a Survival map script lets the box give the map's own Wonder Weapon (the Locust lighthouse does)
- **THEN** the box still gives only the Ray Guns

#### Scenario: Survival with Mister Peeks Mayhem
- **WHEN** the box picks a Wonder Weapon in a Cursed Survival match with Mister Peeks Mayhem on
- **THEN** the map's own Wonder Weapon is one of the possible results, as in the other modes

### Requirement: The chance stays the same
The mod SHALL NOT change how often the Mystery Box gives a Wonder Weapon.

#### Scenario: Chance per round
- **WHEN** a player uses the box in a round
- **THEN** the chance for any Wonder Weapon is the one the game has for that round

### Requirement: The quest stays playable
Getting the Wonder Weapon from the box SHALL NOT stop the players from finishing the Wonder Weapon quest and getting its reward.

#### Scenario: Weapon from the box first
- **WHEN** a player has the map's Wonder Weapon from the box and then completes the quest
- **THEN** the quest finishes and gives its reward as usual

### Requirement: Every Zombies mode, no other mode
The change SHALL work in every Zombies mode (the user's decision, 2026-12-16), and SHALL NOT change anything outside Zombies.

#### Scenario: Standard mode
- **WHEN** the quest is not done in a standard match
- **THEN** the box can give the map's own Wonder Weapon

#### Scenario: Multiplayer
- **WHEN** a match is not a Zombies match
- **THEN** the mod changes nothing about any box

### Requirement: The Cursed box gives the standard weapons
In the Cursed modes the Mystery Box SHALL give the same normal weapons as in the standard mode: the Ballistic Knife, which only the Cursed box's list has, SHALL NOT come out of it.

#### Scenario: Cursed box
- **WHEN** a player uses the Mystery Box in a Cursed match
- **THEN** the normal weapons come from the standard box list, and the Ballistic Knife is not one of them

#### Scenario: Standard box
- **WHEN** a player uses the Mystery Box in the standard mode
- **THEN** nothing changes: the box already uses the standard list
