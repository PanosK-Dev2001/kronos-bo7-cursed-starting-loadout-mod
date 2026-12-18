# menu-game-tabs Specification

## Purpose

Defines the BO7 and BO6 tabs on the Zombies weapon lists and the operator select screen, so that BO6 weapons and operators from Kronos's Carry Forward are kept apart from the BO7 ones.

## Requirements

### Requirement: Two tabs, BO7 and BO6
When BO6 items are in the game, every weapon category list of the Zombies loadout and the operator select screen SHALL show exactly two tabs, BO7 and BO6, in that order. No other game's tab (MWIII, MWII, Vanguard) SHALL be shown (the user's decision, 2026-12-17).

#### Scenario: Weapon category with both games
- **WHEN** the player opens a weapon category list with Carry Forward on
- **THEN** a BO7 tab and a BO6 tab are shown on top of the list, and no other tab

#### Scenario: Operator screen with both games
- **WHEN** the player opens the operator select screen with BO6 operators in the game
- **THEN** a BO7 tab and a BO6 tab are shown on top of the operators, and no other tab

### Requirement: Each tab shows only its game
The BO7 tab SHALL show only BO7 weapons or operators, and the BO6 tab only BO6 ones. Together the two tabs SHALL show every weapon or operator the list showed before this change, each in one tab only, except the BO6 operators the user hid (see "Operator order inside the tabs").

#### Scenario: BO7 tab
- **WHEN** the BO7 tab is open on a weapon list
- **THEN** every weapon shown is a BO7 weapon, and every BO7 weapon of that category is shown

#### Scenario: BO6 tab
- **WHEN** the BO6 tab is open on the operator screen
- **THEN** every operator shown is a BO6 operator, and every BO6 operator is shown except the hidden ones

#### Scenario: Nothing lost
- **WHEN** the player counts the items of both tabs of one list
- **THEN** it is the number the list had without the tabs, less the hidden BO6 operators

### Requirement: The right stick switches tabs
Pushing the right stick left or right SHALL switch to the other tab. On the weapon list this takes the right stick over from the STATS / MASTERY switch of the details panel (the user's decision, 2026-12-17). Other buttons and the left stick SHALL work in the list as they do today.

#### Scenario: Switch to BO6
- **WHEN** the BO7 tab is open and the player pushes the right stick right
- **THEN** the BO6 tab opens and the list shows the BO6 items

#### Scenario: Switch back to BO7
- **WHEN** the BO6 tab is open and the player pushes the right stick left
- **THEN** the BO7 tab opens and the list shows the BO7 items

#### Scenario: Gamepad keeps working
- **WHEN** the player moves through a tab with the left stick or the D-pad and picks an item
- **THEN** the item is picked as it is today

#### Scenario: Right stick on the weapon list
- **WHEN** the weapon list shows both tabs and the player pushes the right stick left or right
- **THEN** the tab changes, and the details panel does not switch between STATS and MASTERY

### Requirement: STATS and MASTERY switch by themselves
Where the weapon list shows the tabs, the details panel SHALL switch between STATS and MASTERY by itself every 10 seconds, since the right stick no longer does (the user's decision, 2026-12-17). If the game already switches the panel by itself, its own switching SHALL be kept and nothing added. Where the weapon list shows no tabs, the right stick SHALL switch the panel as today and nothing switches by itself.

#### Scenario: Panel switches after 10 seconds
- **WHEN** a weapon list with tabs is open and the details panel has shown STATS for 10 seconds
- **THEN** it shows MASTERY, and 10 seconds later STATS again

#### Scenario: Leaving the list
- **WHEN** the player leaves the weapon list
- **THEN** nothing switches any more until a weapon list with tabs is open again

#### Scenario: No tabs, no automatic switch
- **WHEN** Carry Forward is off and the player opens a weapon list
- **THEN** the right stick switches STATS and MASTERY as today and the panel does not switch by itself

### Requirement: A list opens on the tab of the equipped item
Every weapon list and the operator screen SHALL open on the tab of the equipped weapon or operator, and on BO7 when nothing is equipped (the user's decision, 2026-12-18; before, always on BO7).

#### Scenario: BO6 weapon equipped
- **WHEN** the player's equipped weapon of a category is a BO6 weapon and the player opens that category
- **THEN** the list opens on the BO6 tab

#### Scenario: BO7 weapon equipped
- **WHEN** the player's equipped weapon is a BO7 weapon and the player opens the list
- **THEN** the list opens on the BO7 tab

#### Scenario: BO6 operator equipped
- **WHEN** the player's equipped operator is a BO6 one and the player opens the operator screen
- **THEN** the screen opens on the BO6 tab with that operator in focus

#### Scenario: Opened again
- **WHEN** the player leaves a list on the other tab without equipping anything and opens it again
- **THEN** it opens on the equipped item's tab

#### Scenario: Back from the Gunsmith
- **WHEN** the player edits a weapon from the BO6 tab in the Gunsmith and comes back
- **THEN** the weapon list is still on the BO6 tab (the user's decision, 2026-12-18)

### Requirement: No tabs without BO6 items
When a list has no BO6 items (Carry Forward or BO6 Operators off in Kronos), it SHALL show no tabs and SHALL look and work as it does without this change (the user's decision, 2026-12-17).

#### Scenario: Carry Forward off
- **WHEN** Carry Forward is off and the player opens a weapon category list
- **THEN** no tabs are shown and the list is the game's own

#### Scenario: BO6 Operators off
- **WHEN** BO6 Operators is off and the player opens the operator screen
- **THEN** no tabs are shown and the screen is as before

### Requirement: Operator order inside the tabs
The BO7 operator tab SHALL keep the user's operator order, the hidden operators and the shuffle tile, as without tabs. The BO6 operator tab SHALL list its operators in the user's BO6 order and hide the BO6 operators the user cut (the user's decision, 2026-12-17; both in `docs/OPERATOR_ORDER.md`). A BO6 operator not in that order SHALL come after them, by name.

#### Scenario: BO7 tab order
- **WHEN** the BO7 operator tab is open
- **THEN** the shuffle tile is first, then the operators in the order of `docs/OPERATOR_ORDER.md`, and the hidden operators are not shown

#### Scenario: BO6 tab order
- **WHEN** the BO6 operator tab is open
- **THEN** its operators are in the BO6 order of `docs/OPERATOR_ORDER.md`, and the hidden BO6 operators are not shown

### Requirement: Picking an item still works
Picking a weapon or an operator from either tab SHALL equip it as picking it from the list does without tabs, and the match SHALL start with it.

#### Scenario: BO6 weapon from the BO6 tab
- **WHEN** the player picks a BO6 weapon from the BO6 tab and starts a match
- **THEN** the player has that weapon with its build

#### Scenario: BO6 operator from the BO6 tab
- **WHEN** the player picks a BO6 operator from the BO6 tab and starts a match
- **THEN** the player plays as that operator

### Requirement: Every Zombies mode, no other game mode
The tabs SHALL be in every Zombies mode (the user's decision, 2026-12-17), and SHALL NOT change any menu of Multiplayer or Warzone.

#### Scenario: Standard Zombies
- **WHEN** the player opens a weapon list in a standard Zombies lobby with Carry Forward on
- **THEN** the BO7 and BO6 tabs are shown

#### Scenario: Multiplayer
- **WHEN** the player opens a weapon list or the operator screen in Multiplayer
- **THEN** nothing of this change is shown or changed
