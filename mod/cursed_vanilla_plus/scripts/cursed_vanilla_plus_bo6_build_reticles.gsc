// Cursed Vanilla Plus: your BO6 Zombie Builds keep their reticle in a match.
//
// Our menu file lua/cursed_vanilla_plus_bo6_build_camos_post.lua writes the reticle
// down beside the build, as "t10_sm_p52_lisbon@r=<reticle>" in Kronos's settings
// kronos_bo6_zmb to kronos_bo6_zmb39. Here we do the same as Kronos does with the camo:
// write it into your Zombie Build and nothing more. Kronos hands the builds to the player
// about 3.5 seconds after the spawn (custom_scripts/zm_bo6_builds.gsc), with the
// reticle "none". The Mystery Box, the walls and weapons from the ground use the build.
//
// Not the weapon you start with: the game builds that one from your loadout. An earlier
// version built it again with its reticle, and also built all the builds once as a
// test. With that version matches dropped at the start (2026-12-18, docs/NOTES.md).
//
// The loops keep their counters in level fields and use no foreach: the first version
// had a foreach in the loop that waits and never wrote a log line (2026-12-18).
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_bo6_build_reticles;

// Called once by init() in the main file, in every Zombies mode.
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
// Putting them on the Zombie Builds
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
            level.players[ level.cvp_bo6_player_index ] cvp_log_weapon_in_hand();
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

// Only writes the name into the build, as Kronos does with the camo.
function private cvp_put_reticle_on_build( weapon_mp_name )
{
    zombie_build = self.favoriteweapons[ weapon_mp_name ];
    reticle = level.cvp_bo6_reticles[ weapon_mp_name ];
    if ( !isdefined( zombie_build ) || !isdefined( reticle ) )
    {
        return;    // Kronos has not given it yet
    }
    if ( isdefined( zombie_build.reticle ) && isstring( zombie_build.reticle ) && zombie_build.reticle == reticle )
    {
        return;
    }
    zombie_build.reticle = reticle;
    cvp_debug_log::add_line( "RETICLE written in the build of " + weapon_mp_name + ": " + reticle );
}

// ---------------------------------------------------------------------
// For the log only
// ---------------------------------------------------------------------

// Which reticle is really on the weapon in your hands, when it has one in its build.
// function_4af0b444e167186d (hashed name): the game's "reticle of this weapon", such as
// "scope3"; "scope0" is the optic's normal one.
function private cvp_log_weapon_in_hand()
{
    held_weapon = self getcurrentweapon();
    if ( !isdefined( held_weapon ) || !isweapon( held_weapon ) || isnullweapon( held_weapon ) )
    {
        return;
    }
    if ( !isdefined( level.cvp_bo6_reticles[ held_weapon.basename ] ) )
    {
        return;
    }
    message = "RETICLE in hand: " + held_weapon.basename + " has " + cvp_debug_log::to_text( function_4af0b444e167186d( held_weapon ) );
    if ( isdefined( self.cvp_last_reticle_message ) && self.cvp_last_reticle_message == message )
    {
        return;
    }
    self.cvp_last_reticle_message = message;
    cvp_debug_log::add_line( message );
}
