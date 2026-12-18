// Cursed Vanilla Plus: your BO6 Zombie Builds keep their reticle in a match.
//
// The game cannot keep a Zombie Build for a BO6 weapon, so Kronos keeps it and hands it
// to the player in the match (custom_scripts/zm_bo6_builds.gsc), always with the
// reticle "none" and without a way to read one. Our menu file
// lua/cursed_vanilla_plus_bo6_build_camos_post.lua writes the reticle down beside the
// build, as "t10_sm_p52_lisbon@r=<reticle>" in Kronos's settings kronos_bo6_zmb to
// kronos_bo6_zmb39. This file reads it and puts it on the player's build. From then on
// the game itself uses it, as with a BO7 build: Mystery Box, wall-buys, pickups.
//
// A reticle the game refuses must never cost the weapon: after putting one on we build
// the weapon once, and take the reticle off again when that fails.
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\mp\weaponmetadata;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_bo6_build_reticles;

// Called once by init() in the main file, in every Zombies mode.
function start()
{
    // CONSTANTS (set once here and never changed)
    level.cvp_bo6_setting_name = "kronos_bo6_zmb";
    level.cvp_bo6_setting_count = 40;

    level.cvp_bo6_setting_texts = [];       // what we read last, to see a change
    level.cvp_bo6_reticle_weapons = [];     // "t10_sm_p52_lisbon_mp"
    level.cvp_bo6_reticle_names = [];       // its reticle, at the same place in the list
    level thread cvp_keep_reticles_on_builds();
}

// Kronos gives the builds about 3.5 seconds after the spawn, and again when they change.
function private cvp_keep_reticles_on_builds()
{
    for ( ;; )
    {
        wait 1;
        if ( cvp_have_settings_changed() )
        {
            cvp_read_reticles();
        }
        if ( level.cvp_bo6_reticle_weapons.size == 0 )
        {
            continue;
        }
        foreach ( player in level.players )
        {
            if ( isdefined( player ) && isarray( player.favoriteweapons ) )
            {
                player cvp_put_reticles_on_builds();
            }
        }
    }
}

function private cvp_setting_text( index )
{
    return getdvar( index == 0 ? level.cvp_bo6_setting_name : level.cvp_bo6_setting_name + index, "" );
}

function private cvp_have_settings_changed()
{
    for ( index = 0; index < level.cvp_bo6_setting_count; index++ )
    {
        if ( !isdefined( level.cvp_bo6_setting_texts[ index ] ) || level.cvp_bo6_setting_texts[ index ] != cvp_setting_text( index ) )
        {
            return 1;
        }
    }
    return 0;
}

function private cvp_read_reticles()
{
    level.cvp_bo6_reticle_weapons = [];
    level.cvp_bo6_reticle_names = [];
    for ( index = 0; index < level.cvp_bo6_setting_count; index++ )
    {
        level.cvp_bo6_setting_texts[ index ] = cvp_setting_text( index );
        foreach ( entry in strtok( level.cvp_bo6_setting_texts[ index ], ";" ) )
        {
            cvp_read_entry( strtok( entry, "=" ) );
        }
    }
    cvp_debug_log::add_line( "RETICLE builds with a reticle: " + level.cvp_bo6_reticle_weapons.size );
}

// name_and_value: such as [ "t10_sm_p52_lisbon@r", "<reticle>" ]
function private cvp_read_entry( name_and_value )
{
    if ( name_and_value.size != 2 )
    {
        return;
    }
    weapon_and_kind = strtok( name_and_value[ 0 ], "@" );
    if ( weapon_and_kind.size != 2 || weapon_and_kind[ 1 ] != "r" )
    {
        return;
    }
    place = level.cvp_bo6_reticle_weapons.size;
    level.cvp_bo6_reticle_weapons[ place ] = weapon_and_kind[ 0 ] + "_mp";
    level.cvp_bo6_reticle_names[ place ] = name_and_value[ 1 ];
}

function private cvp_put_reticles_on_builds()
{
    for ( place = 0; place < level.cvp_bo6_reticle_weapons.size; place++ )
    {
        self cvp_put_reticle_on_build( level.cvp_bo6_reticle_weapons[ place ], level.cvp_bo6_reticle_names[ place ] );
    }
}

// self.favoriteweapons[ "<weapon>_mp" ]: the player's Zombie Builds.
// weaponmetadata::function_c68204eff69ed046( name ) (hashed name): the game's "build
// this weapon from my Zombie Build" call.
function private cvp_put_reticle_on_build( weapon_mp_name, reticle )
{
    zombie_build = self.favoriteweapons[ weapon_mp_name ];
    if ( !isdefined( zombie_build ) )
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
    if ( !isdefined( built_weapon ) || !isweapon( built_weapon ) || isnullweapon( built_weapon ) )
    {
        zombie_build.reticle = "none";
        cvp_debug_log::add_line( "RETICLE " + weapon_mp_name + ": the game refused " + reticle );
        return;
    }
    cvp_debug_log::add_line( "RETICLE " + weapon_mp_name + ": " + reticle + ", on the built weapon=" + cvp_debug_log::to_text( built_weapon.reticle ) );
}
