# gobblegum-hud Specification

## Purpose

Defines how the GobbleGum slots on the match HUD and the GobbleGum overview look, so that empty slots are not shown and the "START :: EQUIPPED" frame and its text mark the right GobbleGums.

## Requirements

### Requirement: Empty slots are hidden
In every Zombies mode and with every HUD theme, except in Directed matches and in standard, Survival and Rogue Run matches with the HUD switch OFF, the match HUD SHALL hide each GobbleGum slot that holds no GobbleGum. The slots that hold one SHALL stay where they are.

#### Scenario: Two of three used
- **WHEN** a player has three GobbleGums in the slots and uses two of them
- **THEN** only the slot with the last GobbleGum is shown, in the same place as before

#### Scenario: All used
- **WHEN** a player uses the GobbleGums in all slots
- **THEN** no GobbleGum slot is shown, and the "Open" prompt under the slots is hidden too, and D-pad left does not open the GobbleGum menu

#### Scenario: A GobbleGum is gained later
- **WHEN** a player gains a GobbleGum for an empty slot
- **THEN** that slot is shown again, and so is the "Open" prompt, and D-pad left opens the menu again

#### Scenario: HUD switch OFF in a standard match
- **WHEN** the HUD switch is OFF and a player plays a standard or Survival match
- **THEN** empty slots, the "Open" prompt and D-pad left are as the game has them

### Requirement: The frame covers the first three GobbleGums
In every Zombies mode and with every HUD theme, the "START :: EQUIPPED" frame SHALL surround exactly the first three GobbleGums of the pack.

#### Scenario: Overview in a match
- **WHEN** a player opens the overview during a match
- **THEN** the frame surrounds the first three of the five GobbleGums

#### Scenario: Pack screen in the menus
- **WHEN** a player looks at a GobbleGum pack in the menus
- **THEN** the frame surrounds the first three GobbleGums, as before

### Requirement: The text sits above the second GobbleGum
In every Zombies mode and with every HUD theme, the "START :: EQUIPPED" text SHALL be centred above the second GobbleGum of the pack, wholly above the frame.

#### Scenario: Overview in a match
- **WHEN** a player opens the overview during a match
- **THEN** the text is centred over the first three GobbleGums, and no letter reaches into the frame

#### Scenario: Pack screen in the menus
- **WHEN** a player looks at a GobbleGum pack in the menus
- **THEN** the text is centred over the first three GobbleGums, above the frame
