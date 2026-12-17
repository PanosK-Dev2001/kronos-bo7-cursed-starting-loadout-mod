# power-up-gobblegums Specification

## Purpose

Defines what happens in every Zombies mode when a player uses a GobbleGum that gives a power-up, so that the player decides when to pick the power-up up.

## Requirements

### Requirement: The power-up drops in front of the player
In every Zombies mode (Cursed, standard and Survival; the user's decision, 2026-12-17, before: the Cursed modes only), using Kill Joy, Who's Keeping Score, Cache Back, On the House, Power Keg or Immolation Liquidation SHALL drop its power-up in front of the player, and SHALL NOT start its effect until a player picks it up.

#### Scenario: Kill Joy
- **WHEN** a player uses Kill Joy on open ground
- **THEN** an Insta-Kill power-up appears in front of the player, and Insta-Kill starts when it is picked up

#### Scenario: Nobody picks it up
- **WHEN** the dropped power-up is not picked up
- **THEN** it disappears after the same time as any other power-up

### Requirement: The GobbleGum is never wasted by the place
When there is no safe place in front of the player, the power-up SHALL appear at a safe place nearby or start at once.

#### Scenario: Facing a wall
- **WHEN** a player uses Kill Joy right in front of a wall
- **THEN** the player can reach the power-up, or Insta-Kill starts at once

### Requirement: Each use costs one GobbleGum
A use SHALL take one GobbleGum and give one power-up.

#### Scenario: One use
- **WHEN** a player uses one Cache Back
- **THEN** one Cache Back is gone and one Max Ammo appears

### Requirement: Other GobbleGums and modes stay the same
The mod SHALL NOT change other GobbleGums, or any GobbleGum outside Zombies.

#### Scenario: Standard mode
- **WHEN** a player uses Kill Joy in a standard or a Survival match
- **THEN** Insta-Kill drops in front of the player, as in the Cursed modes

#### Scenario: Other GobbleGums
- **WHEN** a player uses Reign Drops or any GobbleGum not named above
- **THEN** it works as the game made it
