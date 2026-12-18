# Spec Delta

## Purpose

Defines the CVP SETTINGS box in the Zombies lobby, where the player chooses which parts of the Cursed experience also apply to standard and Survival matches.

## ADDED Requirements

### Requirement: A settings box above SELECT MATCH
The Zombies lobby SHALL show a box named CVP SETTINGS above SELECT MATCH with two switches, one for the armor and one for the HUD in standard matches, each with its state ON or OFF. The box SHALL NOT cover or move any other part of the lobby.

#### Scenario: Seeing the switches
- **WHEN** the player opens the PLAY tab of the Zombies lobby
- **THEN** both switches are shown above SELECT MATCH with their state, and the daily challenges and the buttons around them are where they were

#### Scenario: Other menus
- **WHEN** the player is in a Multiplayer or Warzone menu
- **THEN** the box is not shown

### Requirement: Mouse and gamepad
The player SHALL be able to change each switch with the mouse and with a gamepad, without changing the other one. Every other button of the lobby SHALL keep working as before.

#### Scenario: Mouse
- **WHEN** the player clicks the HUD switch while both are OFF
- **THEN** the HUD switch shows ON at once, and the armor switch still shows OFF

#### Scenario: Gamepad
- **WHEN** the player uses the gamepad to change the armor switch while it is ON
- **THEN** it shows OFF at once, and nothing else in the lobby reacts

### Requirement: OFF at first, then remembered
Each switch SHALL be OFF until the player turns it on for the first time. After that its state SHALL stay as the player left it, after a match and after the game was closed and started again.

#### Scenario: First use
- **WHEN** the player has never used the switches
- **THEN** both show OFF

#### Scenario: After a match
- **WHEN** the player turns a switch ON, plays a match and returns to the lobby
- **THEN** that switch shows ON

#### Scenario: After a restart
- **WHEN** the player turns both switches ON, closes the game and starts it again
- **THEN** both show ON, and the next standard match follows them
