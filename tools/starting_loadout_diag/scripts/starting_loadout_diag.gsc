// Starting Loadout - DIAGNOSTIC build.
// Changes NOTHING in-game. Every hook here calls the previous function and
// returns its result unchanged; it only records what it sees.
// Output: cod25/kronos/sld_diag/report_<mode>.json (keys l000, l001, ... in order).
//
// Questions this answers:
//  Q1. Does the game's "loadout built" callback (level.var_1f72e89d9af3c430,
//      the one Kronos's mp_bo6_loadout.gsc uses) fire in Zombies, and what do
//      the loadout fields hold (primary / secondary / tertiary / melee slot)?
//  Q2. Which weapons go through the game's "add base attachments" hook
//      (level.addbaseattachments) at spawn, in which order, and what does
//      Cursed turn them into?
//  Q3. Which weapons have a Zombie Build in self.favoriteweapons, and is it the
//      same array Kronos fills as self.var_9b26c9a8c154627?
//  Q4. Does the game's "build from my Zombie Build" call
//      (weaponmetadata::function_c68204eff69ed046) return a build for the
//      weapons picked in the pregame loadout?
//
// Naming: everything this tool adds starts with sld_ (Starting Loadout Diag).
// Names without it belong to the game, Kronos or Cursed Reimagined.

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\weaponmetadata;

#namespace sld_diag;

function private autoexec __init__system__()
{
    system::register( #"sld_diag", undefined, &init, undefined );
}

function init()
{
    // CONSTANTS (GSC has no const keyword: these are set once here and never changed)
    level.sld_mode_cursed = "zm_rb_r_mod";
    level.sld_mode_cursed_survival = "zm_rb_r_mod_survival";
    level.sld_mode_mister_peeks_mayhem = "zm_rb_rh_mod";
    level.sld_weapon_1911 = "sat_pi_alcor";
    level.sld_weapon_knife = "sat_me_knife";
    level.sld_max_frames_waiting_for_game_hook = 600;
    level.sld_max_frames_waiting_for_cursed_reimagined = 200;    // generous: this tool only observes
    level.sld_seconds_before_report = 8;
    level.sld_max_logged_hook_calls = 150;
    level.sld_max_log_lines = 400;
    level.sld_report_store = "sld_diag";    // folder under cod25/kronos/

    level.sld_log_lines = [];
    level.sld_log_has_unsaved_lines = 0;
    level.sld_hook_calls_logged = 0;
    level.sld_gametype = game_utility::getgametype();
    sld_log( "INIT gametype=" + sld_to_text( level.sld_gametype ) + " cursed_mode=" + sld_is_cursed_mode() );

    level callback::add( #"player_spawned", &sld_on_player_spawned );
    level thread sld_hook_loadout_built_callback();
    level thread sld_hook_add_base_attachments();
    level thread sld_save_log_every_second();
}

function private sld_is_cursed_mode()
{
    mode = level.sld_gametype;
    return mode == level.sld_mode_cursed
        || mode == level.sld_mode_cursed_survival
        || mode == level.sld_mode_mister_peeks_mayhem;
}

// ---------------------------------------------------------------------
// Q1: the game's "loadout built" callback (pass-through wrapper)
// ---------------------------------------------------------------------

// level.var_1f72e89d9af3c430 (hashed name): called at spawn with self = the
// player and the player's loadout as its argument.
function private sld_hook_loadout_built_callback()
{
    // Kronos sets this from an autoexec; wait so we wrap its function, not the reverse.
    waitframe();
    waitframe();
    level.sld_previous_loadout_built_callback = level.var_1f72e89d9af3c430;
    level.var_1f72e89d9af3c430 = &sld_on_loadout_built;
    sld_log( "HOOK loadout callback wrapped, previous_defined=" + isdefined( level.sld_previous_loadout_built_callback ) );
}

function private sld_on_loadout_built( loadout_struct )
{
    if ( isdefined( loadout_struct ) )
    {
        sld_log( "LOADOUT(before kronos) " + sld_describe_owner( self ) + sld_describe_loadout( loadout_struct ) );
    }
    else
    {
        sld_log( "LOADOUT called with undefined struct " + sld_describe_owner( self ) );
    }

    previous_callback = level.sld_previous_loadout_built_callback;
    if ( isfunction( previous_callback ) )
    {
        self [[ previous_callback ]]( loadout_struct );
    }

    if ( isdefined( loadout_struct ) )
    {
        sld_log( "LOADOUT(after kronos) " + sld_describe_owner( self ) + sld_describe_loadout( loadout_struct ) );
        if ( isdefined( self ) && isplayer( self ) )
        {
            self.sld_picked_primary = loadout_struct.loadoutPrimary;
            self.sld_picked_secondary = loadout_struct.loadoutSecondary;
            self.sld_picked_tertiary = loadout_struct.loadoutTertiary;
            self.sld_picked_melee_slot = loadout_struct.loadoutMeleeSlot;
        }
    }
}

// The loadout fields we know. The var_ ones are hashed names for the weapons
// the loadout already built: var_94d0... primary, var_c817... secondary,
// var_9dce... tertiary (melee).
function private sld_describe_loadout( loadout_struct )
{
    return " primary=" + sld_to_text( loadout_struct.loadoutPrimary )
        + " pVariant=" + sld_to_text( loadout_struct.loadoutPrimaryVariantID )
        + " pAtt=[" + sld_list_to_text( loadout_struct.loadoutPrimaryAttachments ) + "]"
        + " pObj=" + sld_weapon_name( loadout_struct.var_94d0f8ea18599de3 )
        + " | secondary=" + sld_to_text( loadout_struct.loadoutSecondary )
        + " sVariant=" + sld_to_text( loadout_struct.loadoutSecondaryVariantID )
        + " sObj=" + sld_weapon_name( loadout_struct.var_c817e40959fa971b )
        + " | tertiary=" + sld_to_text( loadout_struct.loadoutTertiary )
        + " tObj=" + sld_weapon_name( loadout_struct.var_9dcef9a8722c3abb )
        + " | meleeSlot=" + sld_to_text( loadout_struct.loadoutMeleeSlot );
}

// ---------------------------------------------------------------------
// Q2: the game's "add base attachments" hook (pass-through wrapper,
// installed AFTER Cursed Reimagined's)
// ---------------------------------------------------------------------

// level.addbaseattachments: called every time a weapon is built (self =
// whoever it is for), returns the weapon to use.
function private sld_hook_add_base_attachments()
{
    level endon( #"game_ended" );
    for ( frame = 0; frame < level.sld_max_frames_waiting_for_game_hook && !isdefined( level.addbaseattachments ); frame++ )
    {
        waitframe();
    }
    if ( !isdefined( level.addbaseattachments ) )
    {
        sld_log( "HOOK addbaseattachments never defined" );
        return;
    }
    // In Cursed modes, let Cursed Reimagined wrap first (it sets
    // level.cursed_1911_build_hooked) so ours is the outermost wrapper
    // (that is the position the real mod will need).
    if ( sld_is_cursed_mode() )
    {
        for ( frame = 0; frame < level.sld_max_frames_waiting_for_cursed_reimagined && !istrue( level.cursed_1911_build_hooked ); frame++ )
        {
            waitframe();
        }
    }
    level.sld_previous_add_base_attachments = level.addbaseattachments;
    level.addbaseattachments = &sld_on_add_base_attachments;
    sld_log( "HOOK addbaseattachments wrapped, cursed_hooked=" + istrue( level.cursed_1911_build_hooked ) );
}

function private sld_on_add_base_attachments( requested_weapon )
{
    // Cursed Reimagined's one-time "give the 1911 / knife its Zombie Build" flags.
    cursed_flags = "";
    if ( isdefined( self ) && isplayer( self ) )
    {
        cursed_flags = " cursed1911pending=" + istrue( self.cursed_1911_build_pending ) + " cursedKnifePending=" + istrue( self.cursed_knife_build_pending );
    }

    returned_weapon = requested_weapon;
    previous_hook = level.sld_previous_add_base_attachments;
    if ( isfunction( previous_hook ) )
    {
        returned_weapon = self [[ previous_hook ]]( requested_weapon );
    }

    if ( level.sld_hook_calls_logged < level.sld_max_logged_hook_calls )
    {
        level.sld_hook_calls_logged += 1;
        sld_log( "ABBA in=" + sld_weapon_name( requested_weapon ) + " out=" + sld_weapon_name( returned_weapon ) + " " + sld_describe_owner( self ) + cursed_flags );
    }
    return returned_weapon;
}

// ---------------------------------------------------------------------
// Q3 / Q4: per-player report after spawn
// ---------------------------------------------------------------------
function private sld_on_player_spawned( params )
{
    self thread sld_write_spawn_report();
}

function private sld_write_spawn_report()
{
    self endon( #"disconnect" );
    // level.zm_mode_modifiers.var_a551bdc7e905a4fd (hashed name): true when the
    // mode forces the starting weapons. level.builds_pap: Cursed Reimagined's
    // "Zombie Builds = PaP" option.
    starting_override_active = isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_a551bdc7e905a4fd );
    sld_log( "SPAWN " + sld_describe_owner( self ) + " starting_override_active=" + starting_override_active + " cursed_builds_pap=" + istrue( level.builds_pap ) );
    self iprintlnbold( "[SLD diag] active, mode " + sld_to_text( level.sld_gametype ) );
    self sld_log_zombie_build_list( "spawn" );

    wait level.sld_seconds_before_report;

    primaries_text = "";
    foreach ( primary_weapon in self getweaponslistprimaries() )
    {
        primaries_text = primaries_text + sld_weapon_name( primary_weapon ) + ",";
    }
    sld_log( "INVENTORY +8s " + sld_describe_owner( self ) + " primaries=" + primaries_text + " current=" + sld_weapon_name( self getcurrentweapon() ) );
    self sld_log_zombie_build_list( "+8s" );

    self sld_log_zombie_build( "pick_primary", self.sld_picked_primary );
    self sld_log_zombie_build( "pick_tertiary", self.sld_picked_tertiary );
    self sld_log_zombie_build( "ref_1911", level.sld_weapon_1911 );
    self sld_log_zombie_build( "ref_knife", level.sld_weapon_knife );

    self sld_try_build( "pick_primary", self.sld_picked_primary );
    self sld_try_build( "pick_secondary", self.sld_picked_secondary );
    self sld_try_build( "pick_tertiary", self.sld_picked_tertiary );
    self sld_try_build( "pick_melee", self.sld_picked_melee_slot );
    self sld_try_build( "ref_1911", level.sld_weapon_1911 );
    self sld_try_build( "ref_knife", level.sld_weapon_knife );

    self iprintlnbold( "[SLD diag] report written: kronos/sld_diag/report_" + sld_to_text( level.sld_gametype ) + ".json" );
}

// Logs which weapons have a saved Zombie Build: self.favoriteweapons (the
// game's array) and self.var_9b26c9a8c154627 (hashed name, the array Kronos's
// zm_bo6_builds.gsc fills).
function private sld_log_zombie_build_list( label )
{
    zombie_builds = self.favoriteweapons;
    if ( !isdefined( zombie_builds ) )
    {
        sld_log( "FAV(" + label + ") favoriteweapons undefined" );
    }
    else if ( !isarray( zombie_builds ) )
    {
        sld_log( "FAV(" + label + ") favoriteweapons is not an array" );
    }
    else
    {
        sld_log( "FAV(" + label + ") " + sld_describe_keys( zombie_builds ) );
    }

    kronos_zombie_builds = self.var_9b26c9a8c154627;
    if ( !isdefined( kronos_zombie_builds ) )
    {
        sld_log( "KRONOSFAV(" + label + ") var_9b26c9a8c154627 undefined" );
    }
    else if ( isarray( kronos_zombie_builds ) )
    {
        sld_log( "KRONOSFAV(" + label + ") " + sld_describe_keys( kronos_zombie_builds ) );
    }
}

// The saved Zombie Build entry itself (fields as documented in Cursed's
// zm_cursed_optional.gsc). builds_pap_att = attachments Cursed moved aside.
function private sld_log_zombie_build( label, weapon_name )
{
    if ( !sld_is_real_weapon_name( weapon_name ) )
    {
        return;
    }
    weapon_mp_name = weapon_name + "_mp";
    if ( !isdefined( self.favoriteweapons ) || !isdefined( self.favoriteweapons[ weapon_mp_name ] ) )
    {
        sld_log( "FAVENTRY " + label + " " + weapon_mp_name + " missing" );
        return;
    }
    zombie_build = self.favoriteweapons[ weapon_mp_name ];
    sld_log( "FAVENTRY " + label + " " + weapon_mp_name + " variant=" + sld_to_text( zombie_build.variantid ) + " att=[" + sld_list_to_text( zombie_build.attachments ) + "] cursedStashed=[" + sld_list_to_text( zombie_build.builds_pap_att ) + "]" );
}

// Calls the game's "build from my Zombie Build" lookup without giving
// anything, with and without the _mp suffix.
function private sld_try_build( label, weapon_name )
{
    if ( !sld_is_real_weapon_name( weapon_name ) )
    {
        sld_log( "BUILD " + label + " skipped (name=" + sld_to_text( weapon_name ) + ")" );
        return;
    }
    self sld_try_build_one_name( label, weapon_name );
    self sld_try_build_one_name( label, weapon_name + "_mp" );
}

// weaponmetadata::function_c68204eff69ed046 (hashed name): builds the weapon
// from the player's Zombie Build, undefined if there is none.
function private sld_try_build_one_name( label, weapon_name )
{
    built_weapon = self weaponmetadata::function_c68204eff69ed046( weapon_name );
    if ( !isdefined( built_weapon ) )
    {
        sld_log( "BUILD " + label + " " + weapon_name + " -> undefined (no Zombie Build)" );
    }
    else if ( !isweapon( built_weapon ) || isnullweapon( built_weapon ) )
    {
        sld_log( "BUILD " + label + " " + weapon_name + " -> not a usable weapon" );
    }
    else
    {
        sld_log( "BUILD " + label + " " + weapon_name + " -> " + sld_weapon_name( built_weapon ) );
    }
}

// Empty loadout slots hold "" or "none".
function private sld_is_real_weapon_name( weapon_name )
{
    return isdefined( weapon_name ) && isstring( weapon_name ) && weapon_name != "" && weapon_name != "none";
}

// ---------------------------------------------------------------------
// Output
// ---------------------------------------------------------------------

// Adds one line ("t<milliseconds> <message>") to the report.
function private sld_log( message )
{
    if ( !isdefined( level.sld_log_lines ) )
    {
        level.sld_log_lines = [];
    }
    if ( level.sld_log_lines.size >= level.sld_max_log_lines )
    {
        return;
    }
    level.sld_log_lines[ level.sld_log_lines.size ] = "t" + gettime() + " " + message;
    level.sld_log_has_unsaved_lines = 1;
}

// nengine_store_set / nengine_store_save: Kronos's storage functions. They
// write cod25/kronos/<store>/<file>.json.
function private sld_save_log_every_second()
{
    for ( ;; )
    {
        wait 1;
        if ( !level.sld_log_has_unsaved_lines )
        {
            continue;
        }
        level.sld_log_has_unsaved_lines = 0;
        nengine_store_set( level.sld_report_store, "count", level.sld_log_lines.size );
        for ( line_number = 0; line_number < level.sld_log_lines.size; line_number++ )
        {
            nengine_store_set( level.sld_report_store, "l" + sld_pad_to_three_digits( line_number ), level.sld_log_lines[ line_number ] );
        }
        // One file per mode, so a Cursed run and a standard run don't overwrite each other.
        nengine_store_save( level.sld_report_store, "report_" + level.sld_gametype );
    }
}

// 7 -> "007", so the report keys sort in order.
function private sld_pad_to_three_digits( number )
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

// ---------------------------------------------------------------------
// Safe formatting
// ---------------------------------------------------------------------

// Any value -> text for the report.
function private sld_to_text( value )
{
    if ( !isdefined( value ) )
    {
        return "undefined";
    }
    if ( isarray( value ) )
    {
        return "[array " + value.size + "]";
    }
    if ( isweapon( value ) )
    {
        return sld_weapon_name( value );
    }
    return "" + value;
}

// A weapon -> its name ("none" for the game's "no weapon" placeholder).
function private sld_weapon_name( candidate_weapon )
{
    if ( !isdefined( candidate_weapon ) )
    {
        return "undefined";
    }
    if ( !isweapon( candidate_weapon ) )
    {
        return "(not weapon)";
    }
    if ( isnullweapon( candidate_weapon ) )
    {
        return "none";
    }
    return "" + candidate_weapon.basename;
}

// A list -> "a,b,c," (empty slots included, unlike the mod's version).
function private sld_list_to_text( list )
{
    if ( !isdefined( list ) )
    {
        return "undefined";
    }
    if ( !isarray( list ) )
    {
        return sld_to_text( list );
    }
    text = "";
    foreach ( item in list )
    {
        text = text + sld_to_text( item ) + ",";
    }
    return text;
}

// An array -> "count=<n> keys=a,b,c,".
function private sld_describe_keys( array_to_describe )
{
    keys = getarraykeys( array_to_describe );
    text = "count=" + keys.size + " keys=";
    foreach ( key in keys )
    {
        text = text + sld_to_text( key ) + ",";
    }
    return text;
}

// Who a hook call is for: "player=<name>", "self=nonplayer" or "self=undefined".
function private sld_describe_owner( entity )
{
    if ( !isdefined( entity ) )
    {
        return "self=undefined";
    }
    if ( !isplayer( entity ) )
    {
        return "self=nonplayer";
    }
    return "player=" + sld_to_text( entity.name );
}
