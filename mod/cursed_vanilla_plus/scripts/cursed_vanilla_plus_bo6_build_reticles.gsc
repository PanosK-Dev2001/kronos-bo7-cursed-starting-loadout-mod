// Cursed Vanilla Plus: your BO6 Zombie Builds keep their reticle in a match.
//
// Our menu file lua/cursed_vanilla_plus_bo6_build_camos_post.lua writes the reticle
// down beside the build, as "t10_sm_p52_lisbon@r=<reticle>" in Kronos's settings
// kronos_bo6_zmb to kronos_bo6_zmb39. Here we do the same as Kronos does with the camo:
// write it into your Zombie Build and nothing more. Kronos hands the builds to the player
// about 3.5 seconds after the spawn (custom_scripts/zm_bo6_builds.gsc), with the
// reticle "none". The Mystery Box, the walls and weapons from the ground use the build.
//
// The weapon you start with: the game builds that one from your loadout, without the
// reticle. As soon as the builds are there we swap it for your build, the way
// the game swaps a held weapon itself (Hornet's Easter egg "roll", public copy). Not
// earlier: a version that changed it while the match was loading, and also built all the
// builds once as a test, made matches drop at the start (2026-12-18, docs/NOTES.md).
//
// The loops keep their counters in level fields and use no foreach: the first version
// had a foreach in the loop that waits and never wrote a log line (2026-12-18).
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\utility;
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
    level.cvp_bo6_checks_before_swap = 1;   // the starting weapon is swapped at this check after the builds are there (1 = at once)
    level.cvp_bo6_checks_at_most = 60;      // not in your hands by then: it stays as it is
    level.cvp_bo6_quick_checks_until = 10000;    // milliseconds of match time: until then 4 checks a second, so the swap comes quickly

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

// The whole match, four times a second at the start and then every second: Kronos gives
// the builds about 4 seconds in, and again when they change.
function private cvp_keep_reticles_on_builds()
{
    level endon( #"game_ended" );
    while ( true )
    {
        cvp_read_reticles_if_changed();
        cvp_put_reticles_on_all_players();
        if ( gettime() < level.cvp_bo6_quick_checks_until )
        {
            wait 0.25;
        }
        else
        {
            wait 1;
        }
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
            // In a thread of its own: an error there can't stop this loop.
            level.players[ level.cvp_bo6_player_index ] thread cvp_check_starting_weapon();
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
// The weapon you start with
// ---------------------------------------------------------------------

// At every check, self = the player. What the game's functions on the player give back is
// kept in self. fields: in a local variable it has come back undefined before (DEVLOG.md).
function private cvp_check_starting_weapon()
{
    if ( !istrue( level.cvp_bo6_starting_weapon_reticle ) || istrue( self.cvp_starting_weapon_done ) || !isalive( self ) || istrue( self.inlaststand ) )
    {
        return;
    }
    self.cvp_held_weapon = self getcurrentweapon();
    if ( !cvp_is_usable_weapon( self.cvp_held_weapon ) )
    {
        return;
    }
    // zm_bo6_zb_ver: Kronos sets it on the player when it has handed over the builds.
    if ( !isdefined( self.zm_bo6_zb_ver ) )
    {
        // Not there yet, so this is still a weapon you started with.
        self.cvp_starting_weapon = self.cvp_held_weapon;
        self.cvp_starting_weapon_checks = 0;
        return;
    }
    if ( !isdefined( self.cvp_starting_weapon ) || !isdefined( level.cvp_bo6_reticles[ self.cvp_starting_weapon.basename ] ) )
    {
        self.cvp_starting_weapon_done = 1;    // nothing to do for this one
        return;
    }
    self.cvp_starting_weapon_checks++;
    if ( self.cvp_starting_weapon_checks > level.cvp_bo6_checks_at_most )
    {
        self.cvp_starting_weapon_done = 1;
        cvp_debug_log::add_line( "RETICLE start: the weapon was not in hand in time, it stays as it is" );
        return;
    }
    if ( self.cvp_starting_weapon_checks < level.cvp_bo6_checks_before_swap || self.cvp_held_weapon != self.cvp_starting_weapon )
    {
        return;
    }
    self.cvp_starting_weapon_done = 1;
    self cvp_swap_starting_weapon();
}

function private cvp_swap_starting_weapon()
{
    if ( !isfunction( level.cvp_build_with_zombie_build_function ) )
    {
        return;
    }
    self.cvp_starting_weapon_new = self [[ level.cvp_build_with_zombie_build_function ]]( self.cvp_starting_weapon.basename );
    reason = self cvp_reason_not_to_swap( self.cvp_starting_weapon, self.cvp_starting_weapon_new );
    if ( isdefined( reason ) )
    {
        cvp_debug_log::add_line( "RETICLE start " + self.cvp_starting_weapon.basename + " left alone: " + reason );
        return;
    }
    cvp_debug_log::add_line( "RETICLE start " + self.cvp_starting_weapon.basename + ": swapping" );

    // What the weapon had: ammo, and its rarity (the game keeps that by weapon).
    self.cvp_clip_ammo = self getweaponammoclip( self.cvp_starting_weapon );
    self.cvp_stock_ammo = self getweaponammostock( self.cvp_starting_weapon );
    self.cvp_starting_rarity = undefined;
    if ( utility::issharedfuncdefined( #"zombie", #"GetPlayerWeaponRarity" ) )
    {
        self.cvp_starting_rarity = self utility::callsharedfunc( #"zombie", #"GetPlayerWeaponRarity", self.cvp_starting_weapon );
    }

    self takeweapon( self.cvp_starting_weapon );
    self giveweapon( self.cvp_starting_weapon_new );
    self switchtoweaponimmediate( self.cvp_starting_weapon_new );
    self setweaponammoclip( self.cvp_starting_weapon_new, self.cvp_clip_ammo );
    self setweaponammostock( self.cvp_starting_weapon_new, self.cvp_stock_ammo );
    // #"hash_e546039029657cd5" (hashed name): the game's "give this weapon a rarity"
    if ( isdefined( self.cvp_starting_rarity ) && self.cvp_starting_rarity > 0 && utility::issharedfuncdefined( #"zombie", #"hash_e546039029657cd5" ) )
    {
        self utility::callsharedfunc( #"zombie", #"hash_e546039029657cd5", self.cvp_starting_weapon_new, self.cvp_starting_rarity );
    }
    // primaryweaponobj: the game's note of your first weapon (statistics)
    if ( isdefined( self.primaryweaponobj ) && self.primaryweaponobj == self.cvp_starting_weapon )
    {
        self.primaryweaponobj = self.cvp_starting_weapon_new;
    }
    cvp_debug_log::add_line( "RETICLE start " + self.cvp_starting_weapon_new.basename + ": swapped, ammo " + cvp_debug_log::to_text( self.cvp_clip_ammo )
        + " / " + cvp_debug_log::to_text( self.cvp_stock_ammo ) + ", rarity " + cvp_debug_log::to_text( self.cvp_starting_rarity ) );
}

// Only the reticle may change. Undefined = swap.
function private cvp_reason_not_to_swap( old_weapon, new_weapon )
{
    if ( !cvp_is_usable_weapon( new_weapon ) || new_weapon.basename != old_weapon.basename )
    {
        return "the build could not be made";
    }
    if ( new_weapon == old_weapon )
    {
        return "already your build";
    }
    if ( istrue( old_weapon.isdualwield ) || old_weapon != old_weapon getnoaltweapon() )
    {
        return "akimbo or an alternate version";
    }
    if ( new_weapon.attachments.size < old_weapon.attachments.size )
    {
        return "the build has fewer attachments";
    }
    // Kronos keeps no charm and no stickers in a BO6 build.
    if ( isdefined( old_weapon.charmscriptbundle ) )
    {
        return "it would lose its charm";
    }
    if ( !( old_weapon.stickerslot0 === new_weapon.stickerslot0 && old_weapon.stickerslot1 === new_weapon.stickerslot1
        && old_weapon.stickerslot2 === new_weapon.stickerslot2 && old_weapon.stickerslot3 === new_weapon.stickerslot3 ) )
    {
        return "it would lose its stickers";
    }
    // get_pap_level: the weapon's Pack-a-Punch level (a saved match)
    if ( utility::issharedfuncdefined( #"pack_a_punch", #"get_pap_level" ) )
    {
        pap_level = self utility::callsharedfunc( #"pack_a_punch", #"get_pap_level", old_weapon );
        if ( isdefined( pap_level ) && pap_level > 0 )
        {
            return "Pack-a-Punched";
        }
    }
    return undefined;
}

function private cvp_is_usable_weapon( candidate_weapon )
{
    return isdefined( candidate_weapon ) && isweapon( candidate_weapon ) && !isnullweapon( candidate_weapon );
}
