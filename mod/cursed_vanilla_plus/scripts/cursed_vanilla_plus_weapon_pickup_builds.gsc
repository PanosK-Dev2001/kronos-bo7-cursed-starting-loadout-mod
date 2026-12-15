// Cursed Vanilla Plus: weapons picked up from the ground use your Zombie Build.
// A weapon on the ground keeps the attachments it was dropped with: a weapon
// knocked out of the Mystery Box, or left by another player, comes with random
// or someone else's attachments, even when you have a Zombie Build for it.
//
// How (public copy of the game's scripts, common_item_weapon.gsc):
//  - Every pickup of a weapon runs item_weapon::function_5be1bc100827adc7 on the
//    player. Before the weapon is given, it asks the shared function
//    "favorite_builds" / hash_b2236b923c23b575 ( item, weapon ) and goes on with
//    the item and weapon it gets back. Nobody in the game fills that slot.
//  - Pack-a-Punch level, ammo mod and ammo are put on the weapon after that,
//    from the item.
//
// Quests and other game scripts that look at picked-up weapons (checked
// 2026-12-15, see the design of the OpenSpec change):
//  - Hornet, Easter egg "roll" (zm_sat_hornet_ee_roll.gsc): picking up a weapon
//    with one of four charms counts. Those weapons must keep their charm.
//  - The Cursed modes' own script (zombie_mode_modifiers.gsc) marks quest
//    weapons (item.from_quest) and carousel weapons on the item, and keeps
//    lists of them by weapon.
//  - Ruby, relic challenge (zm_relic_ruby_ee_challenges.gsc): puts a random
//    Atlas, Orion or Timir on the ground (not marked as a quest weapon) and
//    remembers that exact weapon. Left alone by name, and by the rule below.
//  - Other quests (relic knife, Ruby Wonder Weapon, Hornet sword, Locust
//    crossbow, Z-Tron, Pack-a-Punch, Mule Kick): quest marks, special weapons
//    with no build, or they read the weapon we give back. Not affected.
//
// Seen in a match (2026-12-15): a weapon knocked out of the Mystery Box has
// no camo and not the build's attachments. Such a weapon now becomes the
// player's build. Left alone: weapons without a build (Wonder Weapons too),
// quest and carousel weapons, Pack-a-Punched weapons, Easter egg charms, and
// any weapon that was not dropped (a map script's weapon, a wall-buy).
// Every Zombies mode, always the full build, also when Cursed Reimagined's
// "Zombie Builds = PaP" is on (the user's decisions, 2026-12-15).
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\utility;
#using scripts\mp\weaponmetadata;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_weapon_pickup_builds;

// Called once by init() in the main file, in every Zombies mode.
function start()
{
    if ( !istrue( level.cvp_picked_up_weapons_use_zombie_build ) )
    {
        return;
    }
    // CONSTANTS (set once here and never changed)
    level.cvp_max_pickups_logged = 40;

    level.cvp_pickups_logged = 0;
    // Another mod may have filled the slot before us: we call its function first.
    level.cvp_earlier_pickup_function = utility::getsharedfunc( #"favorite_builds", #"hash_b2236b923c23b575" );
    utility::registersharedfunc( #"favorite_builds", #"hash_b2236b923c23b575", &cvp_on_weapon_pickup );
    cvp_debug_log::add_line( "PICKUP hook installed, slot was empty=" + !isfunction( level.cvp_earlier_pickup_function ) );
}

// The game's pickup asks this, on the player, before it gives the weapon.
// It must always give back the item and a weapon: the game uses both.
function private cvp_on_weapon_pickup( item, weapon )
{
    if ( isfunction( level.cvp_earlier_pickup_function ) )
    {
        earlier_answer = self [[ level.cvp_earlier_pickup_function ]]( item, weapon );
        if ( isarray( earlier_answer ) && earlier_answer.size >= 2 && isdefined( earlier_answer[ 1 ] ) )
        {
            item = earlier_answer[ 0 ];
            weapon = earlier_answer[ 1 ];
        }
    }
    if ( !isplayer( self ) || !isdefined( item ) || !isweapon( weapon ) )
    {
        return [ item, weapon ];
    }
    may_log = level.cvp_pickups_logged < level.cvp_max_pickups_logged;
    if ( may_log )
    {
        level.cvp_pickups_logged++;
        self cvp_log_pickup( item, weapon );
    }

    reason_to_leave_alone = self cvp_reason_to_leave_alone( item, weapon );
    if ( isdefined( reason_to_leave_alone ) )
    {
        if ( may_log )
        {
            cvp_debug_log::add_line( "PICKUP " + weapon.basename + " left alone: " + reason_to_leave_alone );
        }
        return [ item, weapon ];
    }

    // The full build: the main file's cvp_build_with_zombie_build, which puts back
    // the attachments Cursed Reimagined's "Zombie Builds = PaP" holds back. If it
    // is missing, the game's own call that the wall-buys use.
    if ( isfunction( level.cvp_build_with_zombie_build_function ) )
    {
        built_weapon = self [[ level.cvp_build_with_zombie_build_function ]]( weapon.basename );
    }
    else
    {
        built_weapon = self weaponmetadata::function_c68204eff69ed046( weapon.basename );
    }
    if ( !isweapon( built_weapon ) || isnullweapon( built_weapon ) || built_weapon.basename != weapon.basename )
    {
        if ( may_log )
        {
            cvp_debug_log::add_line( "PICKUP " + weapon.basename + " left alone: the build could not be made" );
        }
        return [ item, weapon ];
    }
    if ( built_weapon == weapon )
    {
        return [ item, weapon ];    // already your build (your starting weapons, a weapon you dropped)
    }
    if ( cvp_has_easter_egg_charm( built_weapon ) )
    {
        if ( may_log )
        {
            cvp_debug_log::add_line( "PICKUP " + weapon.basename + " left alone: your build has an Easter egg charm" );
        }
        return [ item, weapon ];
    }
    if ( may_log )
    {
        cvp_debug_log::add_line( "PICKUP " + weapon.basename + " -> your build: camo=" + cvp_value_text( getweaponcamoname( built_weapon ) )
            + " attachments=" + cvp_debug_log::list_to_text( built_weapon.attachments ) );
    }
    return [ item, built_weapon ];
}

// Why a weapon must stay as it lies on the ground, or undefined if it may get
// the player's build.
function private cvp_reason_to_leave_alone( item, weapon )
{
    if ( !isdefined( self.favoriteweapons ) || !isarray( self.favoriteweapons ) || !isdefined( self.favoriteweapons[ weapon.basename ] ) )
    {
        return "no build for it";    // also every Wonder Weapon: the game makes no builds for them
    }
    if ( istrue( item.from_quest ) )
    {
        return "quest weapon";
    }
    if ( isdefined( level.weapon_relic ) && item === level.weapon_relic )
    {
        return "Ruby relic weapon";
    }
    // item.var_6828becb300b1c44 (hashed name): what the game knows of a weapon that
    // was dropped (box knock-outs too). A weapon without it was put there fresh by
    // a script (a quest, a wall-buy), which may remember that exact weapon.
    if ( !isdefined( item.var_6828becb300b1c44 ) )
    {
        return "not a dropped weapon";
    }
    if ( isdefined( item.pap_owner ) )
    {
        return "from the Pack-a-Punch machine";
    }
    if ( istrue( item.var_b9ee5f4f2da11ed6 ) )
    {
        return "carousel weapon";
    }
    // A Pack-a-Punched weapon carries Pack-a-Punch parts of its own (the 1911's
    // explosive rounds): it was yours already, so it stays as it is.
    if ( isdefined( item.var_951c89546ec50477 ) && item.var_951c89546ec50477 > 0 )
    {
        return "Pack-a-Punched";
    }
    if ( cvp_has_easter_egg_charm( weapon ) )
    {
        return "Easter egg charm";
    }
    return undefined;
}

// The Hornet Easter egg "roll" counts weapons with one of these four charms
// (zm_sat_hornet_ee_roll.gsc).
function private cvp_has_easter_egg_charm( weapon )
{
    if ( !isdefined( weapon.charmscriptbundle ) )
    {
        return 0;
    }
    charm = weapon.charmscriptbundle.charmref;
    if ( !isstring( charm ) )
    {
        return 0;
    }
    return charm == "cos_sat_327_beckcat" || charm == "cos_sat_328_puffer" || charm == "cos_sat_330_puppet" || charm == "cos_sat_329_ninjakite";
}

// One line per pickup: what the weapon on the ground carries.
//   item.var_951c89546ec50477: its Pack-a-Punch level (hashed name)
//   item.var_6828becb300b1c44: what the game knows of a dropped weapon (hashed name)
//   item.var_b9ee5f4f2da11ed6: set by the Cursed script for a carousel weapon (hashed name)
function private cvp_log_pickup( item, weapon )
{
    has_build = isdefined( self.favoriteweapons ) && isarray( self.favoriteweapons ) && isdefined( self.favoriteweapons[ weapon.basename ] );
    // The camo the build asks for (weaponmetadata.gsc saves it as camoref).
    build_camo = undefined;
    if ( has_build )
    {
        build_camo = self.favoriteweapons[ weapon.basename ].camoref;
    }
    pap_in_weapon = undefined;
    if ( utility::issharedfuncdefined( #"pack_a_punch", #"get_pap_level" ) )
    {
        pap_in_weapon = utility::callsharedfunc( #"pack_a_punch", #"get_pap_level", weapon );
    }
    charm = undefined;
    if ( isdefined( weapon.charmscriptbundle ) )
    {
        charm = weapon.charmscriptbundle.charmref;
    }
    rarity = undefined;
    if ( isdefined( item.var_6828becb300b1c44 ) )
    {
        rarity = item.var_6828becb300b1c44.rarity;
    }
    cvp_debug_log::add_line( "PICKUP " + cvp_debug_log::to_text( weapon.basename )
        + " build=" + has_build
        + " camo=" + cvp_value_text( getweaponcamoname( weapon ) )
        + " build_camo=" + cvp_value_text( build_camo )
        + " attachments=" + cvp_debug_log::list_to_text( weapon.attachments )
        + " source=" + cvp_value_text( item.pickup_source )
        + " pap(item)=" + cvp_value_text( item.var_951c89546ec50477 )
        + " pap(weapon)=" + cvp_value_text( pap_in_weapon )
        + " rarity=" + cvp_value_text( rarity )
        + " ammo_mod=" + cvp_value_text( item.ammomod_name )
        + " charm=" + cvp_value_text( charm )
        + " quest=" + istrue( item.from_quest )
        + " carousel=" + istrue( item.var_b9ee5f4f2da11ed6 )
        + " dropped_info=" + isdefined( item.var_6828becb300b1c44 ) );
}

// A value for the log. Only text and numbers are written out: turning a hashed
// name into text can stop a GSC script.
function private cvp_value_text( value )
{
    if ( !isdefined( value ) )
    {
        return "-";
    }
    if ( isstring( value ) || isnumber( value ) )
    {
        return "" + value;
    }
    return "(set, not text)";
}
