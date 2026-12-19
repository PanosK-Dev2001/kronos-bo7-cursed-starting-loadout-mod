# hud-by-mode Specification

## Purpose

Defines in which Zombies modes the mod's HUD shows. The mod's HUD is three changes to the look: the area name instead of the compass, the self-revive icon on the character portrait, and the ammo count in the weapon circle. The HUD switch also chooses the score feed of standard, Survival and Rogue Run matches.

## Requirements

### Requirement: Always in the Cursed modes
In Cursed, Cursed Survival and Mister Peeks Mayhem the mod's HUD SHALL show whatever the HUD switch says.

#### Scenario: Cursed with the switch OFF
- **WHEN** the HUD switch is OFF and the player plays a Cursed, Cursed Survival or Mister Peeks Mayhem match
- **THEN** all three HUD changes show, as before

### Requirement: In standard, Survival and Rogue Run by choice
In standard, Survival and Rogue Run matches the mod's HUD SHALL show only while the HUD switch is ON. With the switch OFF the player SHALL see the game's own compass, self-revive icon, weapon picture and ammo count.

#### Scenario: Switch ON
- **WHEN** the HUD switch is ON and the player plays a standard or Survival match
- **THEN** all three HUD changes show, as in the Cursed modes

#### Scenario: Switch OFF
- **WHEN** the HUD switch is OFF and the player plays a standard or Survival match
- **THEN** none of the three shows, and empty GobbleGum slots stay on the screen

#### Scenario: Rogue Run
- **WHEN** the player plays a Rogue Run match
- **THEN** it has the mod's HUD with the HUD switch ON and the game's own with it OFF, and its own armor whatever the armor switch says

#### Scenario: One match after another
- **WHEN** the HUD switch is OFF and the player plays a Cursed match and then a standard match, without closing the game
- **THEN** the Cursed match shows the mod's HUD and the standard match the game's own

### Requirement: Score feed by choice
In standard, Survival and Rogue Run matches with the HUD switch OFF a kill SHALL show the game's own score feed in the middle of the screen ("+150 Critical Melee Kill"), and no points beside the player card. With the switch ON it SHALL look as in Cursed: the points beside the player card, no text in the middle. This does not depend on the HUD theme. In Directed matches the game's own score feed SHALL show whatever the switch says. In every other mode the score feed SHALL stay as it is without the mod.

#### Scenario: Switch OFF
- **WHEN** the HUD switch is OFF and the player kills a zombie in a standard match
- **THEN** the points and the name of the kill show in the middle of the screen, and no points show beside the player card

#### Scenario: Switch ON
- **WHEN** the HUD switch is ON and the player kills a zombie in a standard match
- **THEN** the points show beside the player card and nothing in the middle

#### Scenario: Cursed
- **WHEN** the player kills a zombie in a Cursed match
- **THEN** the score feed is the one Cursed always had

#### Scenario: Directed
- **WHEN** the player kills a zombie in a Directed match, with the HUD switch ON or OFF
- **THEN** the points and the name of the kill show in the middle of the screen, and no points show beside the player card

### Requirement: No other mode
In Directed and every other mode the mod's HUD SHALL NOT show, whatever the switch says.

#### Scenario: Directed
- **WHEN** the player plays a Directed match, with any of the switches ON or OFF
- **THEN** it has the same HUD, score feed and armor as a standard match with both switches OFF

### Requirement: Only with the Aetherium theme
The mod's HUD SHALL show only with the HUD theme Aetherium, in every mode.

#### Scenario: Another theme
- **WHEN** the HUD switch is ON, another HUD theme is equipped and the player plays a standard match
- **THEN** that theme's own HUD shows

### Requirement: Three fixes stay everywhere
The place of the START :: EQUIPPED frame and its text SHALL be right, and the Roman numeral boxes SHALL be equally bright, in every Zombies mode, whatever the HUD switch says. With the Aetherium theme the Pack-a-Punch tier (I, II, III) SHALL sit on the edge of the weapon circle opposite the ammo mod icon. These three are the only HUD changes of the mod that a standard, Survival or Rogue Run match has with the switch OFF.

#### Scenario: Pack-a-Punched weapon with the switch OFF
- **WHEN** the HUD switch is OFF, the theme is Aetherium and the player holds a Pack-a-Punched weapon with an ammo mod in a standard match
- **THEN** the tier is as far right of the circle's middle as the ammo mod icon is left of it, and does not touch the weapon picture

#### Scenario: Weapon in slot I with the switch OFF
- **WHEN** the HUD switch is OFF and the player holds the weapon of slot I or II in a standard match
- **THEN** its box lights up as brightly as box III does

#### Scenario: Switch OFF in a standard match
- **WHEN** the HUD switch is OFF and the player opens the GobbleGum overview in a standard match
- **THEN** the frame surrounds the first three GobbleGums, with its text centred above it

### Requirement: Separate from the armor switch
The HUD switch SHALL NOT change the armor, and the armor switch SHALL NOT change the mod's HUD. The hidden armor plates of a player without a vest belong to the armor.

#### Scenario: Armor ON, HUD OFF
- **WHEN** the armor switch is ON, the HUD switch is OFF and a standard match starts
- **THEN** the player has no vest and sees no armor plates, with the game's own compass, self-revive icon and weapon corner

### Requirement: The host's switch counts
In co-op the HUD switch of the host SHALL decide for the match, as the armor switch does: the text in the middle of the screen is turned on or off for the whole match.

#### Scenario: Host OFF, other player ON
- **WHEN** the host's HUD switch is OFF and another player's is ON in a standard match
- **THEN** the match has the game's own score feed
