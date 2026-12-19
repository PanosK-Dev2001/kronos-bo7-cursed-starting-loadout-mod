# rogue-run-upgrades Specification

## Purpose

Defines that Rogue Run starts with every permanent upgrade, which the player would otherwise earn by finishing its playlists.

## Requirements

### Requirement: Every permanent upgrade from the first match
In Rogue Run every player SHALL own all eight permanent upgrades from the start of the match: the uncommon and rare starting pistol, both extra portals, and Pack-a-Punch crystals, Aether Tools, armor upgrades and Wonder Weapons as possible rewards.

#### Scenario: Starting pistol
- **WHEN** a Rogue Run match starts
- **THEN** the player holds a pistol of rare rarity

#### Scenario: Portals
- **WHEN** the reward portals open after a round
- **THEN** both extra portals are there for the player

### Requirement: Nothing saved, nothing else changed
The mod SHALL NOT write to the player's saved progress, and SHALL NOT change the rewards, armor or relics of Rogue Run in any other way.

#### Scenario: Mod turned off
- **WHEN** the player plays Rogue Run with the mod off
- **THEN** the upgrades are locked or owned as they were before
