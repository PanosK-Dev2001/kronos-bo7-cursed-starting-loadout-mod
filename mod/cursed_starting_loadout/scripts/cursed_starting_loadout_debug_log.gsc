// Cursed Starting Loadout: DEBUG LOG
// Everything in this file only writes the debug log. Nothing here changes the
// game: with level.csl_debug = 0 (set in cursed_starting_loadout.gsc) the
// log stays off and none of this runs.
// Output: cod25/kronos/cursed_starting_loadout/debug_<mode>.json
//   keys l000, l001, ... in order; "count" = how many belong to the last run.
//
// The main file calls in here as csl_debug_log::<function>( ... ).

#using scripts\common\callbacks;

#namespace csl_debug_log;

// Called once by the main file's init(), only in the Cursed modes.
function start_if_enabled()
{
    // CONSTANTS
    level.csl_debug_store = "cursed_starting_loadout";    // folder under cod25/kronos/
    level.csl_debug_max_lines = 200;

    level.csl_log_lines = [];
    level.csl_log_has_unsaved_lines = 0;
    if ( !istrue( level.csl_debug ) )
    {
        return;
    }
    // "on_add_pap_attachments": the game's callback when a weapon is Pack-a-Punched.
    level callback::add( "on_add_pap_attachments", &on_pack_a_punch );
    level thread save_every_second();
}

// Adds one line ("t<milliseconds> <message>") to the debug log.
function add_line( message )
{
    if ( !istrue( level.csl_debug ) || !isdefined( level.csl_log_lines ) || level.csl_log_lines.size >= level.csl_debug_max_lines )
    {
        return;
    }
    level.csl_log_lines[ level.csl_log_lines.size ] = "t" + gettime() + " " + message;
    level.csl_log_has_unsaved_lines = 1;
}

// ---------------------------------------------------------------------
// Pack-a-Punch check (log only)
// ---------------------------------------------------------------------
function private on_pack_a_punch( params )
{
    if ( !isplayer( self ) || !isdefined( params ) || !isweapon( params.weapon ) )
    {
        return;
    }
    add_line( "PAP " + to_text( self.name ) + " weapon=" + to_text( params.weapon.basename ) + " level=" + to_text( params.usedlevel ) + " attachments(now)=[" + list_to_text( params.attachments ) + "]" );
    self thread log_pack_a_punch_after_callbacks( params );
}

// One frame later every Pack-a-Punch callback (Cursed's included) has run.
function private log_pack_a_punch_after_callbacks( params )
{
    waitframe();
    add_line( "PAP after callbacks attachments=[" + list_to_text( params.attachments ) + "]" );
}

// ---------------------------------------------------------------------
// Saving the log
// ---------------------------------------------------------------------

// nengine_store_set / nengine_store_save: Kronos's storage functions. They
// write cod25/kronos/<store>/<file>.json (the game itself writes no log files).
function private save_every_second()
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
            nengine_store_set( level.csl_debug_store, "l" + pad_to_three_digits( line_number ), level.csl_log_lines[ line_number ] );
        }
        // One file per mode (debug_zm_rb_r_mod.json, ...), so test runs in different modes don't overwrite each other.
        nengine_store_save( level.csl_debug_store, "debug_" + level.csl_gametype );
    }
}

// 7 -> "007", so the log keys sort in order.
function private pad_to_three_digits( number )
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
// Turning values into text
// ---------------------------------------------------------------------

// Any value -> text for the log ("undefined", "[array 3]", ...).
function to_text( value )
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
function list_to_text( list )
{
    if ( !isdefined( list ) )
    {
        return "undefined";
    }
    if ( !isarray( list ) )
    {
        return to_text( list );
    }
    text = "";
    foreach ( item in list )
    {
        if ( isdefined( item ) && !( item === "none" ) )
        {
            text = text + to_text( item ) + ",";
        }
    }
    return text;
}
