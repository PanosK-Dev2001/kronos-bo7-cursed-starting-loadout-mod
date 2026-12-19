# lobby-settings Specification

## Purpose

Defines the CVP OPTIONS button in the Zombies lobby and the page it opens, where the player chooses which parts of the Cursed experience also apply to standard and Survival matches.

## Requirements

### Requirement: A button above SELECT MATCH
The Zombies lobby SHALL show one button named CVP OPTIONS above SELECT MATCH. The button SHALL NOT cover or move any other part of the lobby.

#### Scenario: Seeing the button
- **WHEN** the player opens the PLAY tab of the Zombies lobby
- **THEN** CVP OPTIONS is shown above SELECT MATCH, and the daily challenges and the buttons around them are where they were

#### Scenario: Other menus
- **WHEN** the player is in a Multiplayer or Warzone menu
- **THEN** the button is not shown

### Requirement: A page of its own with the options
The button SHALL open a page named CVP OPTIONS in the style of the game's settings, with one row for each option: its name, On or Off, and a description while it is selected. The page SHALL hold only the mod's options, at first the armor and the HUD in standard matches. Changing one option SHALL NOT change another.

#### Scenario: Opening the page
- **WHEN** the player presses CVP OPTIONS
- **THEN** a page opens with the rows for the armor and the HUD, each with its state, and no other settings

#### Scenario: Changing one option
- **WHEN** the player turns the HUD option on while both are Off
- **THEN** its row shows On at once, and the armor row still shows Off

#### Scenario: The game's own settings
- **WHEN** the player closes the page and opens the game's settings
- **THEN** all of the game's pages are there as before, and the CVP OPTIONS page is not among them, nor in the settings drawer

### Requirement: Mouse and controller
The player SHALL be able to reach and press the button, change every option and go back to the lobby with the mouse and with a controller. Every other button of the lobby SHALL keep working as before.

#### Scenario: Controller to the button
- **WHEN** the player presses up on SELECT MATCH with a controller
- **THEN** CVP OPTIONS is selected without opening the page, down goes back to SELECT MATCH, and the select button (A) opens the page

#### Scenario: Controller on the page
- **WHEN** the player changes an option with a controller and presses back
- **THEN** the option is changed and the player is in the Zombies lobby again, without the settings drawer

### Requirement: Off at first, then remembered
Each option SHALL be Off until the player turns it on for the first time. After that its state SHALL stay as the player left it, after a match and after the game was closed and started again.

#### Scenario: First use
- **WHEN** the player has never changed an option
- **THEN** both show Off

#### Scenario: After a match
- **WHEN** the player turns an option on, plays a match and opens the page again
- **THEN** that option shows On

#### Scenario: After a restart
- **WHEN** the player turns both options on, closes the game and starts it again
- **THEN** both show On, and the next standard match follows them
