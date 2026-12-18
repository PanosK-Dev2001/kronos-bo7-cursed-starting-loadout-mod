# Spec Delta

## Purpose

Defines the switch in the Zombies lobby that lets a player start standard and Survival matches without an armor vest, as the Cursed modes do, and what such a match is like.

## ADDED Requirements

### Requirement: A switch above SELECT MATCH
The Zombies lobby SHALL show a switch above SELECT MATCH that names the start without armor and shows whether it is ON or OFF. It SHALL NOT cover or move any other part of the lobby.

#### Scenario: Seeing the switch
- **WHEN** the player opens the PLAY tab of the Zombies lobby
- **THEN** the switch is shown above SELECT MATCH with its state, and the daily challenges and the buttons around it are where they were

#### Scenario: Other menus
- **WHEN** the player is in a Multiplayer or Warzone menu
- **THEN** the switch is not shown

### Requirement: Mouse and gamepad
The player SHALL be able to change the switch with the mouse and with a gamepad. Every other button of the lobby SHALL keep working as before.

#### Scenario: Mouse
- **WHEN** the player clicks the switch while it is OFF
- **THEN** it shows ON at once

#### Scenario: Gamepad
- **WHEN** the player uses the switch's gamepad control while it is ON
- **THEN** it shows OFF at once, and nothing else in the lobby reacts

### Requirement: OFF at first, then remembered
The switch SHALL be OFF until the player turns it on for the first time. After that its state SHALL stay as the player left it, after a match and after the game was closed and started again.

#### Scenario: First use
- **WHEN** the player has never used the switch
- **THEN** it shows OFF, and a standard match starts with the game's own level I vest

#### Scenario: After a match
- **WHEN** the player turns the switch ON, plays a match and returns to the lobby
- **THEN** the switch shows ON

#### Scenario: After a restart
- **WHEN** the player turns the switch ON, closes the game and starts it again
- **THEN** the switch shows ON, and the next standard match starts without a vest

### Requirement: Standard and Survival matches without a vest
With the switch ON, every player of a standard or Survival match SHALL start without an armor vest and without plates, and SHALL see no armor plates on the HUD until they own a vest. Plates SHALL still drop and be craftable.

#### Scenario: Standard match
- **WHEN** the switch is ON and a standard match starts
- **THEN** the player has no vest, and the HUD shows no armor plates

#### Scenario: Survival match
- **WHEN** the switch is ON and a Survival match starts
- **THEN** the player has no vest, and the HUD shows no armor plates

### Requirement: The armor wall sells one level at a time
With the switch ON, the armor wall buy SHALL sell level I for 2500, then level II for 5000, then level III for 10000 Essence, with the same titles and chalk colours (blue, purple, orange) as in the Cursed modes.

#### Scenario: The first vest
- **WHEN** a player without a vest looks at the armor wall
- **THEN** it offers the Level I Armor Vest for 2500, with blue chalk, and buying it shows the armor plates on the HUD

#### Scenario: The next levels
- **WHEN** the player buys level I and then level II
- **THEN** the wall asks 5000 with purple chalk, then 10000 with orange chalk

### Requirement: OFF changes nothing
With the switch OFF, standard and Survival matches SHALL have the game's own starting vest, armor prices, titles, chalk and HUD.

#### Scenario: Switch OFF
- **WHEN** the switch is OFF and a standard match starts
- **THEN** the player has a level I vest, and the armor wall sells level II for the game's own price

### Requirement: Only the armor, only these modes
The switch SHALL change only the armor. It SHALL NOT change anything in Directed, Rogue Run or other modes, and the Cursed modes SHALL start without a vest whether it is ON or OFF.

#### Scenario: Directed
- **WHEN** the switch is ON and the player starts a Directed match
- **THEN** the player has the game's own starting vest

#### Scenario: Cursed with the switch OFF
- **WHEN** the switch is OFF and the player starts a Cursed match
- **THEN** the player starts without a vest, as before

#### Scenario: Nothing else from Cursed
- **WHEN** the switch is ON and a standard match starts
- **THEN** the starting weapons, ammo crate prices and melee Essence are the game's own for that mode

### Requirement: The host decides
In co-op the host's switch SHALL count for every player of the match, and the players' own switches SHALL stay as they were.

#### Scenario: Host ON, other player OFF
- **WHEN** the host's switch is ON and another player's is OFF
- **THEN** both start without a vest

### Requirement: Saved matches stay playable
A loaded saved match SHALL give each player the vest level that was saved. When a player was saved without a vest, the armor wall SHALL sell them level I, whatever the switch says now.

#### Scenario: Saved with a vest
- **WHEN** a match saved with a level II vest is loaded with the switch ON
- **THEN** the player still has the level II vest

#### Scenario: Saved without a vest, switch now OFF
- **WHEN** a match saved without a vest is loaded with the switch OFF
- **THEN** the player has no vest, and the armor wall sells level I for 2500

### Requirement: Quests and boss fights still work
Quests, Easter eggs and boss fights SHALL work for a player without a vest, and a vest they give SHALL be kept.

#### Scenario: Boss fight without a vest
- **WHEN** a player without a vest is hit by the Scarab boss attack that takes armor
- **THEN** the fight goes on as normal
