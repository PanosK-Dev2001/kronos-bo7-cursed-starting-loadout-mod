# weapon-slot-numerals Specification

## Purpose

Defines how the Roman numeral boxes beside the ammo (one per weapon slot: I, II and, with Mule Kick, III) look, so that the box of the weapon in the player's hands is equally bright whatever its slot.

## Requirements

### Requirement: Every slot's box is equally bright
In every Zombies mode and with every HUD theme, the box of the selected weapon SHALL show in its rarity colour as brightly in slot I and II as in slot III.

#### Scenario: Weapon in slot I or II
- **WHEN** a player holds the weapon of slot I or II
- **THEN** its box lights up as brightly as box III does for the weapon in slot III, in that weapon's rarity colour

#### Scenario: Empty slot
- **WHEN** a slot holds no weapon
- **THEN** its box shows no colour piece

### Requirement: Zombies only, and can be switched off
The change SHALL apply only in Zombies modes, and only while the setting `level.cvp_bright_weapon_slot_numerals` is 1.

#### Scenario: Multiplayer
- **WHEN** a player plays a Multiplayer match after a Zombies match
- **THEN** the numeral boxes look as the game draws them

#### Scenario: Setting off
- **WHEN** the setting is 0
- **THEN** boxes I and II look as the game draws them
