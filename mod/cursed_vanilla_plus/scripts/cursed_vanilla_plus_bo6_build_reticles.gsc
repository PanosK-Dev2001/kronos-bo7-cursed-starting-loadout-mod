// Cursed Vanilla Plus: your BO6 Zombie Builds keep their reticle in a match.
//
// Our menu file lua/cursed_vanilla_plus_bo6_build_camos_post.lua writes the reticle
// down beside the build, as "t10_sm_p52_lisbon@r=<reticle>" in Kronos's settings
// kronos_bo6_zmb to kronos_bo6_zmb39. This file puts it on your weapons, in two places:
//  1. The weapon you start with. The game builds it from your loadout, and checks the
//     reticle first: class.gsc, function_d6a06bf022cc9c90 makes it "none" when it does
//     not find the optic's reticle category (public copy). We build the weapon
//     once more with the reticle, in the game's "loadout built" callback.
//  2. Weapons from the Mystery Box, the walls and the ground. Those use your Zombie
//     Build, which Kronos hands to the player about 3.5 seconds after the spawn
//     (custom_scripts/zm_bo6_builds.gsc), always with the reticle "none".
//
// A reticle the game refuses must never cost the weapon: then the weapon or the build
// stays as it was.
//
// The loops keep their counters in level fields and use no foreach: the first version
// had a foreach in the loop that waits and never wrote a log line (2026-12-18).
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\weapon;
#using scripts\mp\weaponmetadata;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_bo6_build_reticles;

// Called once by init() in the main file, in every Zombies mode, before the main file
// wraps the "loadout built" callback itself: so the Cursed starting pistol has its
// reticle when the main file remembers it.
function start()
{
    if ( !istrue( level.cvp_bo6_build_reticles ) )
    {
        return;
    }
    // CONSTANTS (set once here and never changed)
    level.cvp_bo6_setting_name = "kronos_bo6_zmb";
    level.cvp_bo6_setting_count = 40;

    level.cvp_bo6_setting_texts = [];       // what we read last, to see a change
    level.cvp_bo6_reticles = [];            // reticle by weapon: [ "t10_sm_p52_lisbon_mp" ]
    level.cvp_bo6_reticle_weapons = [];     // the same weapons as a list
    cvp_debug_log::add_line( "RETICLE started" );
    level thread cvp_hook_loadout_built_callback();
    level thread cvp_keep_reticles_on_builds();
}

// ---------------------------------------------------------------------
// Reading the settings
// ---------------------------------------------------------------------

function private cvp_setting_text( index )
{
    if ( index == 0 )
    {
        return getdvar( level.cvp_bo6_setting_name, "" );
    }
    return getdvar( level.cvp_bo6_setting_name + index, "" );
}

// Reads them again when one of them changed.
function private cvp_read_reticles_if_changed()
{
    level.cvp_bo6_setting_index = 0;
    while ( level.cvp_bo6_setting_index < level.cvp_bo6_setting_count )
    {
        if ( !isdefined( level.cvp_bo6_setting_texts[ level.cvp_bo6_setting_index ] )
            || level.cvp_bo6_setting_texts[ level.cvp_bo6_setting_index ] != cvp_setting_text( level.cvp_bo6_setting_index ) )
        {
            cvp_read_reticles();
            return;
        }
        level.cvp_bo6_setting_index++;
    }
}

function private cvp_read_reticles()
{
    level.cvp_bo6_reticles = [];
    level.cvp_bo6_reticle_weapons = [];
    level.cvp_bo6_setting_index = 0;
    while ( level.cvp_bo6_setting_index < level.cvp_bo6_setting_count )
    {
        level.cvp_bo6_setting_texts[ level.cvp_bo6_setting_index ] = cvp_setting_text( level.cvp_bo6_setting_index );
        level.cvp_bo6_entries = strtok( level.cvp_bo6_setting_texts[ level.cvp_bo6_setting_index ], ";" );
        level.cvp_bo6_entry_index = 0;
        while ( level.cvp_bo6_entry_index < level.cvp_bo6_entries.size )
        {
            cvp_read_entry( level.cvp_bo6_entries[ level.cvp_bo6_entry_index ] );
            level.cvp_bo6_entry_index++;
        }
        level.cvp_bo6_setting_index++;
    }
    cvp_debug_log::add_line( "RETICLE builds with a reticle: " + level.cvp_bo6_reticle_weapons.size );
}

// entry: such as "t10_sm_p52_lisbon@r=<reticle>"
function private cvp_read_entry( entry )
{
    if ( !issubstr( entry, "@r=" ) )
    {
        return;
    }
    name_and_reticle = strtok( entry, "=" );
    weapon_and_kind = strtok( name_and_reticle[ 0 ], "@" );
    if ( name_and_reticle.size != 2 || weapon_and_kind.size != 2 )
    {
        return;
    }
    weapon_mp_name = weapon_and_kind[ 0 ] + "_mp";
    level.cvp_bo6_reticles[ weapon_mp_name ] = name_and_reticle[ 1 ];
    level.cvp_bo6_reticle_weapons[ level.cvp_bo6_reticle_weapons.size ] = weapon_mp_name;
}

// ---------------------------------------------------------------------
// 1. The weapon you start with
// ---------------------------------------------------------------------

// level.var_1f72e89d9af3c430: the game's "loadout built" callback (see the main file).
// Kronos sets it from an autoexec, so we wait and wrap its function.
function private cvp_hook_loadout_built_callback()
{
    waitframe();
    waitframe();
    level.cvp_loadout_built_callback_before_reticles = level.var_1f72e89d9af3c430;
    level.var_1f72e89d9af3c430 = &cvp_on_loadout_built;
    cvp_debug_log::add_line( "RETICLE loadout callback wrapped" );
}

// self = the player. Loadout fields (the game's names):
//   loadoutprimaryobject     the starting weapon, already built
//   loadoutprimaryfullname   its complete name
//   loadoutprimaryreticle    its reticle, after the game's check
function private cvp_on_loadout_built( loadout_struct )
{
    if ( isfunction( level.cvp_loadout_built_callback_before_reticles ) )
    {
        self [[ level.cvp_loadout_built_callback_before_reticles ]]( loadout_struct );
    }
    if ( !isdefined( loadout_struct ) || !cvp_is_usable_weapon( loadout_struct.loadoutprimaryobject ) )
    {
        return;
    }
    cvp_read_reticles_if_changed();
    old_weapon = loadout_struct.loadoutprimaryobject;
    reticle = level.cvp_bo6_reticles[ old_weapon.basename ];
    if ( !isdefined( reticle ) )
    {
        return;
    }
    new_weapon = cvp_build_again_with_reticle( old_weapon, reticle, loadout_struct );
    cvp_debug_log::add_line( "RETICLE start " + old_weapon.basename + ": loadout says=" + cvp_debug_log::to_text( loadout_struct.loadoutprimaryreticle )
        + " before=" + cvp_reticle_text( old_weapon ) + " wanted=" + reticle + " after=" + cvp_reticle_text( new_weapon ) );
    if ( !cvp_is_usable_weapon( new_weapon ) || new_weapon.basename != old_weapon.basename || new_weapon.attachments.size < old_weapon.attachments.size )
    {
        cvp_debug_log::add_line( "RETICLE start: the new weapon is not right, the old one stays" );
        return;
    }
    loadout_struct.loadoutprimaryreticle = reticle;
    loadout_struct.loadoutprimaryobject = new_weapon;
    loadout_struct.loadoutprimaryfullname = getcompleteweaponname( new_weapon );
}

// The same weapon with everything on it, as the game does it in
// weaponmetadata::set_current_weapon_level, plus the reticle and the charm.
function private cvp_build_again_with_reticle( old_weapon, reticle, loadout_struct )
{
    stickers = [ old_weapon.stickerslot0, old_weapon.stickerslot1, old_weapon.stickerslot2, old_weapon.stickerslot3, old_weapon.var_73762c7cb8b2063 ];
    // var_277379f78fc833f4 (hashed name): the attachments the blueprint leaves out
    return weapon::buildweapon( old_weapon.basename, old_weapon.attachments, getweaponcamoname( old_weapon ), reticle, getweaponvariantindex( old_weapon ), old_weapon.attachmentvarindices, loadout_struct.loadoutprimarycosmeticattachment, stickers, undefined, undefined, undefined, loadout_struct.var_277379f78fc833f4 );
}

// ---------------------------------------------------------------------
// 2. The Zombie Builds
// ---------------------------------------------------------------------

// Every second, the whole match: Kronos gives the builds late, and again when they change.
function private cvp_keep_reticles_on_builds()
{
    level endon( #"game_ended" );
    while ( true )
    {
        cvp_read_reticles_if_changed();
        cvp_put_reticles_on_all_players();
        wait 1;
    }
}

function private cvp_put_reticles_on_all_players()
{
    if ( !isdefined( level.players ) )
    {
        return;
    }
    level.cvp_bo6_player_index = 0;
    while ( level.cvp_bo6_player_index < level.players.size )
    {
        if ( isdefined( level.players[ level.cvp_bo6_player_index ] ) )
        {
            level.players[ level.cvp_bo6_player_index ] cvp_put_reticles_on_builds();
        }
        level.cvp_bo6_player_index++;
    }
}

// self.favoriteweapons[ "<weapon>_mp" ]: the player's Zombie Builds.
function private cvp_put_reticles_on_builds()
{
    if ( !isdefined( self.favoriteweapons ) )
    {
        return;
    }
    level.cvp_bo6_weapon_index = 0;
    while ( level.cvp_bo6_weapon_index < level.cvp_bo6_reticle_weapons.size )
    {
        self cvp_put_reticle_on_build( level.cvp_bo6_reticle_weapons[ level.cvp_bo6_weapon_index ] );
        level.cvp_bo6_weapon_index++;
    }
}

// weaponmetadata::function_c68204eff69ed046( name ) (hashed name): the game's "build
// this weapon from my Zombie Build" call.
function private cvp_put_reticle_on_build( weapon_mp_name )
{
    zombie_build = self.favoriteweapons[ weapon_mp_name ];
    reticle = level.cvp_bo6_reticles[ weapon_mp_name ];
    if ( !isdefined( zombie_build ) || !isdefined( reticle ) )
    {
        return;    // Kronos has not given it yet
    }
    if ( isdefined( zombie_build.cvp_reticle_tried ) && zombie_build.cvp_reticle_tried == reticle )
    {
        return;
    }
    zombie_build.cvp_reticle_tried = reticle;
    zombie_build.reticle = reticle;
    built_weapon = self weaponmetadata::function_c68204eff69ed046( weapon_mp_name );
    if ( !cvp_is_usable_weapon( built_weapon ) )
    {
        zombie_build.reticle = "none";
        cvp_debug_log::add_line( "RETICLE build " + weapon_mp_name + ": the game refused " + reticle );
        return;
    }
    cvp_debug_log::add_line( "RETICLE build " + weapon_mp_name + ": wanted=" + reticle + " after=" + cvp_reticle_text( built_weapon ) );
}

// ---------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------

function private cvp_is_usable_weapon( candidate_weapon )
{
    return isdefined( candidate_weapon ) && isweapon( candidate_weapon ) && !isnullweapon( candidate_weapon );
}

// function_4af0b444e167186d (hashed name): the game's "which reticle is on this weapon".
function private cvp_reticle_text( built_weapon )
{
    if ( !cvp_is_usable_weapon( built_weapon ) )
    {
        return "no weapon";
    }
    return cvp_debug_log::to_text( function_4af0b444e167186d( built_weapon ) );
}
