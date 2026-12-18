# Spec Delta

## MODIFIED Requirements

### Requirement: Every slot's box is equally bright
In every Zombies mode and with every HUD theme, except in standard and Survival matches with the HUD switch OFF, the box of the selected weapon SHALL show in its rarity colour as brightly in slot I and II as in slot III.

#### Scenario: Weapon in slot I or II
- **WHEN** a player holds the weapon of slot I or II
- **THEN** its box lights up as brightly as box III does for the weapon in slot III, in that weapon's rarity colour

#### Scenario: Empty slot
- **WHEN** a slot holds no weapon
- **THEN** its box shows no colour piece

#### Scenario: HUD switch OFF in a standard match
- **WHEN** the HUD switch is OFF and a player plays a standard or Survival match
- **THEN** the boxes look as the game draws them
