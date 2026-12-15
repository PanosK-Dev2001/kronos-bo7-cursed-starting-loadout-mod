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
//
// STEP 1 (now): only logs what a pickup carries, and changes nothing.
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\utility;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_weapon_pickup_builds;

// Called once by init() in the main file, in the Cursed modes only.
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
    if ( isplayer( self ) && isdefined( item ) && isweapon( weapon ) && level.cvp_pickups_logged < level.cvp_max_pickups_logged )
    {
        level.cvp_pickups_logged++;
        self cvp_log_pickup( item, weapon );
    }
    return [ item, weapon ];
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
