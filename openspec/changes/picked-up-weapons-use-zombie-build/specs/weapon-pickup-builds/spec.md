# Spec Delta

## Purpose

Defines which version of a weapon a player gets when picking it up from the ground in the Cursed modes, so that the player's own Zombie Build comes first.

## ADDED Requirements

### Requirement: The player's Zombie Build comes first
In the Cursed modes, when a player picks up a weapon for which that player has a Zombie Build, the player SHALL get the weapon with that build.

#### Scenario: Weapon knocked out of the Mystery Box
- **WHEN** a weapon with random attachments lies on the ground and a player with a Zombie Build for it picks it up
- **THEN** the player holds that weapon with the attachments and camo of the build

#### Scenario: Weapon of another player
- **WHEN** a player picks up a weapon that another player dropped, and both have a Zombie Build for it
- **THEN** the player gets their own build, not the other player's

### Requirement: Without a build nothing changes
When the player has no Zombie Build for the weapon, the player SHALL get the weapon as it lies on the ground.

#### Scenario: No build
- **WHEN** a player without a Zombie Build for a weapon picks it up
- **THEN** the weapon keeps its attachments

### Requirement: Upgrades of the weapon are kept
Changing to the Zombie Build SHALL keep the Pack-a-Punch level, rarity, ammo mod and ammo of the weapon on the ground.

#### Scenario: Upgraded weapon
- **WHEN** a player drops a Pack-a-Punched weapon with an ammo mod and picks it up again
- **THEN** it has the same Pack-a-Punch level, rarity, ammo mod and ammo

### Requirement: Cursed Reimagined's build option is respected
With Cursed Reimagined's option "Zombie Builds = PaP" on, a picked-up weapon SHALL get the attachments of the build only if it is Pack-a-Punched.

#### Scenario: Weapon without Pack-a-Punch
- **WHEN** that option is on and a player picks up a weapon that is not Pack-a-Punched
- **THEN** the weapon is the same as one from the Mystery Box with that option

### Requirement: Special weapons are left alone
The mod SHALL NOT change Wonder Weapons or quest weapons when they are picked up.

#### Scenario: Wonder Weapon
- **WHEN** a player picks up a Wonder Weapon from the ground
- **THEN** the weapon is the same as without the mod

#### Scenario: Weapon with an Easter egg charm
- **WHEN** a player on Hornet picks up a weapon with one of the four charms of the "roll" Easter egg, or has one of those charms on the build
- **THEN** the weapon is the same as without the mod, and the Easter egg counts it as without the mod

#### Scenario: Cursed quest or carousel weapon
- **WHEN** a player picks up a weapon the Cursed script marked as a quest or carousel weapon
- **THEN** the weapon is the same as without the mod

### Requirement: Only the Cursed modes change
Outside the Cursed modes the mod SHALL NOT change picked-up weapons.

#### Scenario: Standard mode
- **WHEN** a player picks up a weapon in a standard match
- **THEN** the weapon is the same as without the mod
