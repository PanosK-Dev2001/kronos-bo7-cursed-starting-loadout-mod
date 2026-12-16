# weapon-pickup-builds Specification

## Purpose

Defines which version of a weapon a player gets when picking it up from the ground in every Zombies mode, so that the player's own Zombie Build comes first.

## Requirements

### Requirement: The player's Zombie Build comes first
In every Zombies mode, when a player picks up a dropped weapon (a Mystery Box knock-out or a weapon a player dropped) for which that player has a Zombie Build, the player SHALL get the weapon with that build.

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
A Pack-a-Punched weapon SHALL stay as it is, so it keeps its Pack-a-Punch level, parts, camo, rarity, ammo mod and ammo. Changing a weapon to the Zombie Build SHALL keep the rarity and ammo of the weapon on the ground.

#### Scenario: Upgraded weapon
- **WHEN** a player drops a Pack-a-Punched weapon with an ammo mod and picks it up again
- **THEN** it has the same Pack-a-Punch level, rarity, ammo mod and ammo

### Requirement: Always the full build
A picked-up weapon SHALL get the full build, attachments included, also when Cursed Reimagined's option "Zombie Builds = PaP" is on.

#### Scenario: Weapon without Pack-a-Punch
- **WHEN** that option is on and a player picks up a dropped weapon that is not Pack-a-Punched
- **THEN** the weapon has the attachments and camo of the build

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

#### Scenario: Weapon a map script puts on the ground
- **WHEN** a player picks up a weapon a quest or challenge placed on the ground, such as the relic pistol on Ruby
- **THEN** the weapon is the same as without the mod, and the challenge counts it as without the mod

### Requirement: Every Zombies mode, no other mode
The change SHALL work in every Zombies mode and SHALL NOT change picked-up weapons outside Zombies.

#### Scenario: Standard mode
- **WHEN** a player in a standard Zombies match knocks a weapon out of the Mystery Box and picks it up, with a build for it
- **THEN** the player gets the weapon with that build

#### Scenario: Multiplayer
- **WHEN** a player picks up a weapon outside Zombies
- **THEN** the weapon is the same as without the mod
