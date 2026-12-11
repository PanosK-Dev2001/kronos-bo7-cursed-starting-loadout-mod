// Cursed Starting Loadout
// In Cursed, Cursed Survival and Mister Peeks Mayhem the game forces the 1911
// and the knife. This mod hands out the pistol and melee picked in the pregame
// Zombies loadout instead, with the player's full Zombie Build (all
// attachments, even when Cursed Reimagined's "Zombie Builds = PaP" option is on).
// Every other mode is left untouched.
//
// How (all confirmed in-game with the starting_loadout_diag test build):
//  1. At spawn the game calls its "loadout built" callback with the player's
//     loadout (starting weapon + melee). We remember the pistol / melee pick.
//  2. ~1 s after spawn the game builds the 1911 and the knife to hand them
//     out. Every weapon build goes through the game's "add base attachments"
//     hook. Ours sits on top of Cursed Reimagined's, sees those two requests
//     first and returns the picked weapon (with its Zombie Build) instead.
//  3. Nothing found / anything fails: the request continues down the chain
//     unchanged, so the worst case is the normal 1911 / knife.
// Debug log: cod25/kronos/cursed_starting_loadout/debug_<mode>.json
//
// Naming: everything this mod adds starts with csl_ (Cursed Starting Loadout)
// so it never clashes with the game or other mods. Names without csl_ belong
// to the game, Kronos or Cursed Reimagined and are explained where used.

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\weaponmetadata;

#namespace cursed_starting_loadout;

function private autoexec __init__system__()
{
    system::register( #"cursed_starting_loadout", undefined, &init, undefined );
}

function init()
{
    // SETTINGS
    level.csl_debug = 1;    // 1 = write cod25/kronos/cursed_starting_loadout/debug_<mode>.json

    // CONSTANTS (GSC has no const keyword: these are set once here and never changed)
    // Gametypes the mod runs in (internal mode names, confirmed in-game).
    level.csl_mode_cursed = "zm_rb_r_mod";
    level.csl_mode_cursed_survival = "zm_rb_r_mod_survival";
    level.csl_mode_mister_peeks_mayhem = "zm_rb_rh_mod";

    // The weapons the Cursed modes force at spawn.
    level.csl_weapon_1911 = "sat_pi_alcor";
    level.csl_weapon_knife = "sat_me_knife";

    // Weapon name prefixes: BO7 weapons start with sat_, BO6 weapons with t10_.
    level.csl_pistol_prefix_bo7 = "sat_pi_";
    level.csl_pistol_prefix_bo6 = "t10_pi_";
    level.csl_melee_prefix_bo7 = "sat_me_";
    level.csl_melee_prefix_bo6 = "t10_me_";
    level.csl_not_a_pistol = "raygun";    // the Ray Gun is a Wonder Weapon, not a pistol pick
    level.csl_not_a_melee = "fists";      // bare fists are not a melee pick

    // Timings.
    level.csl_swap_window_seconds = 5;                       // only the first 1911 / knife within 5 s of spawning is swapped
    level.csl_max_frames_waiting_for_game_hook = 600;        // how long to wait for the game's add base attachments hook to exist
    level.csl_max_frames_waiting_for_cursed_reimagined = 10; // short, so without Cursed Reimagined we're still in before the hand-out (~1 s)

    // Debug log.
    level.csl_debug_store = "cursed_starting_loadout";    // folder under cod25/kronos/
    level.csl_debug_max_lines = 200;

    level.csl_gametype = game_utility::getgametype();
    if ( !csl_is_cursed_mode() )
    {
        return;
    }
    level.csl_log_lines = [];
    level.csl_log_has_unsaved_lines = 0;
    csl_log( "INIT mode=" + level.csl_gametype );

    level callback::add( #"player_spawned", &csl_on_player_spawned );
    level callback::add( "on_add_pap_attachments", &csl_on_pack_a_punch );
    level thread csl_hook_loadout_built_callback();
    level thread csl_hook_add_base_attachments();
    if ( istrue( level.csl_debug ) )
    {
        level thread csl_save_log_every_second();
    }
}

function private csl_is_cursed_mode()
{
    mode = level.csl_gametype;
    return mode == level.csl_mode_cursed
        || mode == level.csl_mode_cursed_survival
        || mode == level.csl_mode_mister_peeks_mayhem;
}

function private csl_is_pistol( weapon_name )
{
    if ( !isstring( weapon_name ) || issubstr( weapon_name, level.csl_not_a_pistol ) )
    {
        return 0;
    }
    return issubstr( weapon_name, level.csl_pistol_prefix_bo7 ) || issubstr( weapon_name, level.csl_pistol_prefix_bo6 );
}

function private csl_is_melee( weapon_name )
{
    if ( !isstring( weapon_name ) || issubstr( weapon_name, level.csl_not_a_melee ) )
    {
        return 0;
    }
    return issubstr( weapon_name, level.csl_melee_prefix_bo7 ) || issubstr( weapon_name, level.csl_melee_prefix_bo6 );
}

// Built weapons and Zombie Build lookups use the weapon name with "_mp" added
// ("sat_pi_alcor" -> "sat_pi_alcor_mp"); the loadout gives names without it.
function private csl_mp_name( weapon_name )
{
    return weapon_name + "_mp";
}

// ---------------------------------------------------------------------
// 1. Remember the loadout picks
// ---------------------------------------------------------------------

// level.var_1f72e89d9af3c430: the game's "loadout built" callback (hashed name,
// the real one is unknown). Called at spawn with self = the player and the
// player's loadout as its argument. Kronos's BO6 loadout script already uses
// it, so we wrap it: keep the previous function and call it first.
function private csl_hook_loadout_built_callback()
{
    // Kronos sets the callback from an autoexec: wait so we wrap its function.
    waitframe();
    waitframe();
    level.csl_previous_loadout_built_callback = level.var_1f72e89d9af3c430;
    level.var_1f72e89d9af3c430 = &csl_on_loadout_built;
}

// Loadout fields used (the game's names):
//   loadoutPrimary         starting weapon name, e.g. "sat_pi_timir"
//   loadoutTertiary        melee weapon name, e.g. "sat_me_ballisticknife"
//   var_94d0f8ea18599de3   the starting weapon, already built (hashed name)
//   var_9dcef9a8722c3abb   the melee weapon, already built (hashed name)
function private csl_on_loadout_built( loadout_struct )
{
    previous_callback = level.csl_previous_loadout_built_callback;
    if ( isfunction( previous_callback ) )
    {
        self [[ previous_callback ]]( loadout_struct );
    }
    if ( !isdefined( loadout_struct ) || !isdefined( self ) || !isplayer( self ) )
    {
        return;
    }

    self.csl_pistol_name = undefined;
    self.csl_pistol_loadout_weapon = undefined;
    self.csl_melee_name = undefined;
    self.csl_melee_loadout_weapon = undefined;
    if ( csl_is_pistol( loadout_struct.loadoutPrimary ) )
    {
        self.csl_pistol_name = loadout_struct.loadoutPrimary;
        self.csl_pistol_loadout_weapon = loadout_struct.var_94d0f8ea18599de3;
    }
    else
    {
        // Starting weapon is not a pistol: keep the 1911, but with this
        // player's own 1911 Zombie Build (plain 1911 if there is none).
        self.csl_pistol_name = level.csl_weapon_1911;
    }
    if ( csl_is_melee( loadout_struct.loadoutTertiary ) )
    {
        self.csl_melee_name = loadout_struct.loadoutTertiary;
        self.csl_melee_loadout_weapon = loadout_struct.var_9dcef9a8722c3abb;
    }
    else
    {
        // No melee pick: keep the knife, with the knife Zombie Build.
        self.csl_melee_name = level.csl_weapon_knife;
    }
    csl_log( "LOADOUT " + csl_to_text( self.name ) + " primary=" + csl_to_text( loadout_struct.loadoutPrimary ) + " tertiary=" + csl_to_text( loadout_struct.loadoutTertiary ) + " -> pistol=" + csl_to_text( self.csl_pistol_name ) + " melee=" + csl_to_text( self.csl_melee_name ) );
}

// ---------------------------------------------------------------------
// 2. At spawn, arm a one-time swap (same conditions as Cursed's 1911 build)
// ---------------------------------------------------------------------
function private csl_on_player_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    self.csl_pistol_swap_pending = undefined;
    self.csl_melee_swap_pending = undefined;
    if ( !csl_mode_forces_starting_weapons() )
    {
        csl_log( "SPAWN " + csl_to_text( self.name ) + " no starting override, nothing to do" );
        return;
    }
    if ( csl_is_loading_saved_round() )
    {
        csl_log( "SPAWN " + csl_to_text( self.name ) + " saved round load, nothing to do" );
        return;
    }
    if ( isdefined( self.csl_pistol_name ) )
    {
        self.csl_pistol_swap_pending = 1;
    }
    if ( isdefined( self.csl_melee_name ) )
    {
        self.csl_melee_swap_pending = 1;
    }
    csl_log( "SPAWN " + csl_to_text( self.name ) + " armed pistol=" + istrue( self.csl_pistol_swap_pending ) + " melee=" + istrue( self.csl_melee_swap_pending ) );
    self thread csl_cancel_swap_after_window();
}

// level.zm_mode_modifiers.var_a551bdc7e905a4fd (hashed name): true when the
// mode replaces the loadout with forced starting weapons (the 1911 + knife).
function private csl_mode_forces_starting_weapons()
{
    return isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_a551bdc7e905a4fd );
}

// True while a saved game is being loaded (the player gets their saved
// weapons back, so there is nothing to swap).
function private csl_is_loading_saved_round()
{
    return utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) );
}

// If the game's 1911 / knife hand-out never comes, cancel the swap, so a
// later 1911 / knife (Mystery Box, wall-buy) is never touched.
function private csl_cancel_swap_after_window()
{
    self notify( #"csl_cancel_swap_after_window" );    // stop the timer of an earlier spawn
    self endon( #"csl_cancel_swap_after_window" );
    self endon( #"disconnect" );
    wait level.csl_swap_window_seconds;
    if ( istrue( self.csl_pistol_swap_pending ) || istrue( self.csl_melee_swap_pending ) )
    {
        csl_log( "EXPIRE " + csl_to_text( self.name ) + " hand-out not seen (pistol=" + istrue( self.csl_pistol_swap_pending ) + " melee=" + istrue( self.csl_melee_swap_pending ) + ")" );
    }
    self.csl_pistol_swap_pending = undefined;
    self.csl_melee_swap_pending = undefined;
}

// ---------------------------------------------------------------------
// 3. Swap the 1911 / knife when the game builds them
// ---------------------------------------------------------------------

// level.addbaseattachments: the game's "add base attachments" hook. Called
// every time a weapon is built (self = whoever it is for), it returns the
// weapon to use. Cursed Reimagined wraps it to give the 1911 / knife their
// Zombie Builds; we wrap it on top of that so we see those requests first.
function private csl_hook_add_base_attachments()
{
    level endon( #"game_ended" );
    for ( frame = 0; frame < level.csl_max_frames_waiting_for_game_hook && !isdefined( level.addbaseattachments ); frame++ )
    {
        waitframe();
    }
    if ( !isdefined( level.addbaseattachments ) )
    {
        csl_log( "HOOK addbaseattachments never defined, mod inactive" );
        return;
    }
    // level.cursed_1911_build_hooked: set by Cursed Reimagined once its own
    // wrapper is in. It wraps within a couple of frames; then we go on top.
    for ( frame = 0; frame < level.csl_max_frames_waiting_for_cursed_reimagined && !istrue( level.cursed_1911_build_hooked ); frame++ )
    {
        waitframe();
    }
    level.csl_previous_add_base_attachments = level.addbaseattachments;
    level.addbaseattachments = &csl_on_add_base_attachments;
    csl_log( "HOOK installed, on top of Cursed Reimagined=" + istrue( level.cursed_1911_build_hooked ) );
}

// Our add base attachments hook. Same calling convention as the game's:
// self = the caller's self, returns the weapon to use.
function private csl_on_add_base_attachments( requested_weapon )
{
    if ( isdefined( self ) && isplayer( self ) && isweapon( requested_weapon ) )
    {
        if ( istrue( self.csl_pistol_swap_pending ) && requested_weapon.basename == csl_mp_name( level.csl_weapon_1911 ) )
        {
            // Cancel FIRST: building the replacement calls this hook again.
            self.csl_pistol_swap_pending = undefined;
            swapped_weapon = self csl_swap_weapon( "pistol", self.csl_pistol_name, self.csl_pistol_loadout_weapon );
            if ( isdefined( swapped_weapon ) )
            {
                return swapped_weapon;
            }
        }
        else if ( istrue( self.csl_melee_swap_pending ) && requested_weapon.basename == csl_mp_name( level.csl_weapon_knife ) )
        {
            self.csl_melee_swap_pending = undefined;
            swapped_weapon = self csl_swap_weapon( "melee", self.csl_melee_name, self.csl_melee_loadout_weapon );
            if ( isdefined( swapped_weapon ) )
            {
                return swapped_weapon;
            }
        }
    }

    // Not ours (or the swap failed): pass the request down the chain unchanged.
    previous_hook = level.csl_previous_add_base_attachments;
    if ( isfunction( previous_hook ) )
    {
        return self [[ previous_hook ]]( requested_weapon );
    }
    return requested_weapon;
}

// Returns the weapon to hand out instead of the 1911 / knife, or undefined to
// let the 1911 / knife through. slot is "pistol" or "melee".
function private csl_swap_weapon( slot, weapon_name, loadout_weapon )
{
    weapon_mp_name = csl_mp_name( weapon_name );

    // Cursed Reimagined's one-time "give the 1911 / knife its Zombie Build"
    // flags. Turned off while we build, so a nested call for the same weapon
    // (e.g. the 1911 picked as the pistol) takes the plain path. Put back only
    // if we fail, so Cursed Reimagined can still do its own 1911 / knife.
    cursed_1911_build_pending_before = self.cursed_1911_build_pending;
    cursed_knife_build_pending_before = self.cursed_knife_build_pending;
    if ( slot == "pistol" )
    {
        self.cursed_1911_build_pending = undefined;
    }
    else
    {
        self.cursed_knife_build_pending = undefined;
    }

    // First choice: the player's Zombie Build. Second: the weapon the loadout
    // already built (BO6 builds arrive too late, and some weapons have no build).
    swapped_weapon = self csl_build_with_zombie_build( weapon_mp_name );
    source = "zombie build";
    if ( !csl_is_usable_weapon( swapped_weapon ) )
    {
        swapped_weapon = undefined;
        if ( csl_is_usable_weapon( loadout_weapon ) && loadout_weapon.basename == weapon_mp_name )
        {
            swapped_weapon = loadout_weapon;
            source = "loadout weapon";
        }
    }

    if ( !isdefined( swapped_weapon ) )
    {
        self.cursed_1911_build_pending = cursed_1911_build_pending_before;
        self.cursed_knife_build_pending = cursed_knife_build_pending_before;
        csl_log( "SWAP " + slot + " " + weapon_mp_name + " failed, keeping the default" );
        return undefined;
    }
    csl_log( "SWAP " + slot + " -> " + csl_to_text( swapped_weapon.basename ) + " (" + source + ")" );
    return swapped_weapon;
}

// Builds the weapon from the player's saved Zombie Build.
//   self.favoriteweapons[ "<weapon>_mp" ]: the player's saved Zombie Builds.
//   weaponmetadata::function_c68204eff69ed046( name ) (hashed name): the
//     game's "build this weapon from my Zombie Build" call; undefined if none.
// Cursed Reimagined's "Zombie Builds = PaP" option moves a build's attachments
// into builds_pap_att / builds_pap_ids until Pack-a-Punch. We put them back
// for this one build call only and restore them right after (no wait in
// between), so the Mystery Box, wall-buys and PaP keep Cursed's behaviour.
function private csl_build_with_zombie_build( weapon_mp_name )
{
    zombie_build = undefined;
    if ( isdefined( self.favoriteweapons ) && isarray( self.favoriteweapons ) )
    {
        zombie_build = self.favoriteweapons[ weapon_mp_name ];
    }
    attachments_put_back = 0;
    attachments_before = undefined;
    variant_ids_before = undefined;
    if ( isdefined( zombie_build ) && isarray( zombie_build.builds_pap_att ) )
    {
        attachments_before = zombie_build.attachments;
        variant_ids_before = zombie_build.attachmentvariantids;
        zombie_build.attachments = zombie_build.builds_pap_att;
        if ( isarray( zombie_build.builds_pap_ids ) )
        {
            zombie_build.attachmentvariantids = zombie_build.builds_pap_ids;
        }
        attachments_put_back = 1;
    }

    built_weapon = self weaponmetadata::function_c68204eff69ed046( weapon_mp_name );

    if ( attachments_put_back )
    {
        zombie_build.attachments = attachments_before;
        zombie_build.attachmentvariantids = variant_ids_before;
    }
    return built_weapon;
}

// Defined, really a weapon, and not the game's "no weapon" placeholder.
function private csl_is_usable_weapon( candidate_weapon )
{
    return isdefined( candidate_weapon ) && isweapon( candidate_weapon ) && !isnullweapon( candidate_weapon );
}

// =====================================================================
// =====================================================================
//  DEBUG LOG
//  Everything below only writes the debug log. Nothing here changes the
//  game: with level.csl_debug = 0 none of it runs.
// =====================================================================
// =====================================================================

// ---------------------------------------------------------------------
// Pack-a-Punch check (log only)
// ---------------------------------------------------------------------

// "on_add_pap_attachments": the game's callback when a weapon is Pack-a-Punched.
function private csl_on_pack_a_punch( params )
{
    if ( !istrue( level.csl_debug ) || !isplayer( self ) || !isdefined( params ) || !isweapon( params.weapon ) )
    {
        return;
    }
    csl_log( "PAP " + csl_to_text( self.name ) + " weapon=" + csl_to_text( params.weapon.basename ) + " level=" + csl_to_text( params.usedlevel ) + " attachments(now)=[" + csl_list_to_text( params.attachments ) + "]" );
    self thread csl_log_pack_a_punch_after_callbacks( params );
}

// One frame later every Pack-a-Punch callback (Cursed's included) has run.
function private csl_log_pack_a_punch_after_callbacks( params )
{
    waitframe();
    csl_log( "PAP after callbacks attachments=[" + csl_list_to_text( params.attachments ) + "]" );
}

// ---------------------------------------------------------------------
// Writing the log
// ---------------------------------------------------------------------

// Adds one line ("t<milliseconds> <message>") to the debug log.
function private csl_log( message )
{
    if ( !istrue( level.csl_debug ) || !isdefined( level.csl_log_lines ) || level.csl_log_lines.size >= level.csl_debug_max_lines )
    {
        return;
    }
    level.csl_log_lines[ level.csl_log_lines.size ] = "t" + gettime() + " " + message;
    level.csl_log_has_unsaved_lines = 1;
}

// nengine_store_set / nengine_store_save: Kronos's storage functions. They
// write cod25/kronos/<store>/<file>.json (the game itself writes no log files).
function private csl_save_log_every_second()
{
    for ( ;; )
    {
        wait 1;
        if ( !level.csl_log_has_unsaved_lines )
        {
            continue;
        }
        level.csl_log_has_unsaved_lines = 0;
        nengine_store_set( level.csl_debug_store, "count", level.csl_log_lines.size );
        for ( line_number = 0; line_number < level.csl_log_lines.size; line_number++ )
        {
            nengine_store_set( level.csl_debug_store, "l" + csl_pad_to_three_digits( line_number ), level.csl_log_lines[ line_number ] );
        }
        // One file per mode (debug_zm_rb_r_mod.json, ...), so test runs in different modes don't overwrite each other.
        nengine_store_save( level.csl_debug_store, "debug_" + level.csl_gametype );
    }
}

// 7 -> "007", so the log keys sort in order.
function private csl_pad_to_three_digits( number )
{
    if ( number < 10 )
    {
        return "00" + number;
    }
    if ( number < 100 )
    {
        return "0" + number;
    }
    return "" + number;
}

// Any value -> text for the log ("undefined", "[array 3]", ...).
function private csl_to_text( value )
{
    if ( !isdefined( value ) )
    {
        return "undefined";
    }
    if ( isarray( value ) )
    {
        return "[array " + value.size + "]";
    }
    return "" + value;
}

// An attachment list -> "a,b,c," for the log, skipping empty "none" slots.
function private csl_list_to_text( list )
{
    if ( !isdefined( list ) )
    {
        return "undefined";
    }
    if ( !isarray( list ) )
    {
        return csl_to_text( list );
    }
    text = "";
    foreach ( item in list )
    {
        if ( isdefined( item ) && !( item === "none" ) )
        {
            text = text + csl_to_text( item ) + ",";
        }
    }
    return text;
}
