# Spec Delta

## Purpose

Defines how players get and use the Smoke Grenade in the Cursed modes, and how zombies react to its smoke.

## ADDED Requirements

### Requirement: The Smoke Grenade is a tactical
In the Cursed modes a player SHALL be able to carry the Smoke Grenade in the tactical slot and throw it with the tactical button. The HUD SHALL show its icon and count.

#### Scenario: Throw one
- **WHEN** a player with two Smoke Grenades throws one
- **THEN** smoke appears where it lands, and the HUD shows one left

#### Scenario: Pick up another tactical
- **WHEN** a player with Smoke Grenades takes another tactical
- **THEN** the Smoke Grenades are dropped or kept by the same rules as any other tactical

### Requirement: Zombies lose a player in the smoke
Zombies SHALL ignore a player who stands in the smoke, for as long as the smoke lasts, unless an enemy is already right next to that player.

#### Scenario: Hidden in the smoke
- **WHEN** a player stands in the smoke and no zombie is right next to them
- **THEN** zombies stop chasing that player

#### Scenario: Zombie right next to the player
- **WHEN** a zombie is already right next to a player in the smoke
- **THEN** it can still attack

#### Scenario: Smoke ends
- **WHEN** the smoke is gone or the player leaves it
- **THEN** zombies chase that player again

### Requirement: Players can get it at the workbench
The workbench SHALL offer the Smoke Grenade as a tactical for Salvage, up to the number a player can carry.

#### Scenario: Buy one
- **WHEN** a player with enough Salvage picks the Smoke Grenade at the workbench
- **THEN** the Salvage is taken and the player has one more Smoke Grenade

#### Scenario: Already full
- **WHEN** a player who carries the most Smoke Grenades tries to buy another
- **THEN** nothing is taken and nothing is given

### Requirement: The Smoked Out medal
A player who gets five kills from inside one smoke SHALL get the game's "Smoked Out" medal.

#### Scenario: Five kills
- **WHEN** a player kills five zombies from inside one smoke
- **THEN** the "Smoked Out" medal appears

### Requirement: Nothing else changes
Other equipment, and all modes other than the Cursed ones, SHALL stay as they are.

#### Scenario: Standard mode
- **WHEN** a player opens the workbench in a standard match
- **THEN** there is no Smoke Grenade
