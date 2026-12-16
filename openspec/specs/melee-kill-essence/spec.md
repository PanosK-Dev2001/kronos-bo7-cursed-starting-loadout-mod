# melee-kill-essence Specification

## Purpose

Defines how much Essence a player gets for melee kills in the Cursed modes, so that a critical melee kill is worth more than a normal one.

## Requirements

### Requirement: Critical melee kills give 150 Essence
In the Cursed modes, a melee kill on a normal zombie that the game counts as critical SHALL give 150 Essence before multipliers.

#### Scenario: Critical melee kill
- **WHEN** a player without extra bonuses kills a normal zombie with a critical melee hit
- **THEN** the player gets 150 Essence

#### Scenario: Double Points
- **WHEN** Double Points is active and a player gets a critical melee kill
- **THEN** the player gets 300 Essence

### Requirement: Other kills keep their amount
The mod SHALL NOT change the Essence of melee kills that are not critical, of kills without melee, or of special, elite and boss kills.

#### Scenario: Melee kill that is not critical
- **WHEN** a player without extra bonuses kills a normal zombie with a melee hit that is not critical
- **THEN** the player gets 130 Essence

#### Scenario: Critical melee kill on a special zombie
- **WHEN** a player kills a special zombie with a critical melee hit
- **THEN** the player gets the same Essence as without the mod

### Requirement: Zombies that give 10 Essence always give 10
A kill for which the game gives 10 Essence in the Cursed modes SHALL keep giving 10 Essence before multipliers, however the zombie is killed. The user's words: "just ensure that zombies that give 10 points per kill will always do even after the fix".

#### Scenario: Critical melee kill on a 10-point zombie
- **WHEN** a player kills a zombie that gives 10 Essence with a critical melee hit
- **THEN** the player gets 10 Essence, not 30 and not 150

#### Scenario: 10-point zombie during Double Points
- **WHEN** Double Points is active and a player kills such a zombie with a critical melee hit
- **THEN** the player gets 20 Essence

#### Scenario: 10-point zombie with the Melee Macchiato augment
- **WHEN** a player with that augment kills such a zombie with a critical melee hit
- **THEN** the player gets the same Essence as without the mod

### Requirement: The Melee Macchiato bonus is kept
The extra Essence of the Melee Macchiato augment SHALL be added in full to both normal and critical melee kills.

#### Scenario: Critical melee kill with the augment
- **WHEN** a player with that augment gets a critical melee kill on a normal zombie
- **THEN** the player gets 150 Essence plus the same bonus a melee kill gets without the mod

### Requirement: Only the Cursed modes change
Outside the Cursed modes the mod SHALL NOT change the Essence of any kill.

#### Scenario: Standard mode
- **WHEN** a player gets a melee kill in a standard match
- **THEN** the Essence is the same as without the mod
