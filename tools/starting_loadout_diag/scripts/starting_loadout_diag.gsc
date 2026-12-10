// Starting Loadout - DIAGNOSTIC build.
// Changes NOTHING in-game. Every hook here calls the previous function and
// returns its result unchanged; it only records what it sees.
// Output: cod25/kronos/sld_diag/report.json (keys l000, l001, ... in order).
//
// Questions this answers:
//  Q1. Does the loadout-built callback (level.var_1f72e89d9af3c430, the one
//      Kronos's mp_bo6_loadout.gsc uses) fire in Zombies, and what do the
//      loadout fields hold (primary / secondary / tertiary / melee slot)?
//  Q2. Which weapons go through level.addbaseattachments at spawn, in which
//      order, and what does Cursed turn them into?
//  Q3. Which weapons have a Zombie Build in self.favoriteweapons, and is it the
//      same array Kronos fills as self.var_9b26c9a8c154627?
//  Q4. Does weaponmetadata::function_c68204eff69ed046() return a build for the
//      weapons picked in the pregame loadout?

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
    level.sld_log = [];
    level.sld_dirty = 0;
    level.sld_abba_calls = 0;
    level.sld_gametype = game_utility::getgametype();
    sld_note( "INIT gametype=" + sld_str( level.sld_gametype ) + " cursed_mode=" + sld_cursed_mode() );

    level callback::add( #"player_spawned", &sld_on_spawned );
    level thread sld_hook_loadout();
    level thread sld_hook_abba();
    level thread sld_writer();
}

function private sld_cursed_mode()
{
    g = level.sld_gametype;
    return g == "zm_rb_r_mod" || g == "zm_rb_r_mod_survival" || g == "zm_rb_rh_mod";
}

// ---------------------------------------------------------------------
// Q1: loadout-built callback (pass-through wrapper)
// ---------------------------------------------------------------------
function private sld_hook_loadout()
{
    // Kronos sets this from an autoexec; wait so we wrap its function, not the reverse.
    waitframe();
    waitframe();
    level.sld_prev_loadout_cb = level.var_1f72e89d9af3c430;
    level.var_1f72e89d9af3c430 = &sld_loadout_built;
    sld_note( "HOOK loadout callback wrapped, previous_defined=" + isdefined( level.sld_prev_loadout_cb ) );
}

function private sld_loadout_built( ls )
{
    if ( isdefined( ls ) )
    {
        sld_note( "LOADOUT(before kronos) " + sld_who( self ) + sld_struct( ls ) );
    }
    else
    {
        sld_note( "LOADOUT called with undefined struct " + sld_who( self ) );
    }

    prev = level.sld_prev_loadout_cb;
    if ( isfunction( prev ) )
    {
        self [[ prev ]]( ls );
    }

    if ( isdefined( ls ) )
    {
        sld_note( "LOADOUT(after kronos) " + sld_who( self ) + sld_struct( ls ) );
        if ( isdefined( self ) && isplayer( self ) )
        {
            self.sld_pick_primary = ls.loadoutPrimary;
            self.sld_pick_secondary = ls.loadoutSecondary;
            self.sld_pick_tertiary = ls.loadoutTertiary;
            self.sld_pick_melee = ls.loadoutMeleeSlot;
        }
    }
}

function private sld_struct( ls )
{
    return " primary=" + sld_str( ls.loadoutPrimary )
        + " pVariant=" + sld_str( ls.loadoutPrimaryVariantID )
        + " pAtt=[" + sld_list( ls.loadoutPrimaryAttachments ) + "]"
        + " pObj=" + sld_wname( ls.var_94d0f8ea18599de3 )
        + " | secondary=" + sld_str( ls.loadoutSecondary )
        + " sVariant=" + sld_str( ls.loadoutSecondaryVariantID )
        + " sObj=" + sld_wname( ls.var_c817e40959fa971b )
        + " | tertiary=" + sld_str( ls.loadoutTertiary )
        + " tObj=" + sld_wname( ls.var_9dcef9a8722c3abb )
        + " | meleeSlot=" + sld_str( ls.loadoutMeleeSlot );
}

// ---------------------------------------------------------------------
// Q2: addbaseattachments (pass-through wrapper, installed AFTER Cursed's)
// ---------------------------------------------------------------------
function private sld_hook_abba()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 600 && !isdefined( level.addbaseattachments ); i++ )
    {
        waitframe();
    }
    if ( !isdefined( level.addbaseattachments ) )
    {
        sld_note( "HOOK addbaseattachments never defined" );
        return;
    }
    // In Cursed modes, let Cursed wrap first so ours is the outermost wrapper
    // (that is the position the real mod will need).
    if ( sld_cursed_mode() )
    {
        for ( i = 0; i < 200 && !istrue( level.cursed_1911_build_hooked ); i++ )
        {
            waitframe();
        }
    }
    level.sld_prev_abba = level.addbaseattachments;
    level.addbaseattachments = &sld_abba;
    sld_note( "HOOK addbaseattachments wrapped, cursed_hooked=" + istrue( level.cursed_1911_build_hooked ) );
}

function private sld_abba( weaponobj )
{
    flags = "";
    if ( isdefined( self ) && isplayer( self ) )
    {
        flags = " cursed1911pending=" + istrue( self.cursed_1911_build_pending ) + " cursedKnifePending=" + istrue( self.cursed_knife_build_pending );
    }

    result = weaponobj;
    prev = level.sld_prev_abba;
    if ( isfunction( prev ) )
    {
        result = self [[ prev ]]( weaponobj );
    }

    if ( level.sld_abba_calls < 150 )
    {
        level.sld_abba_calls += 1;
        sld_note( "ABBA in=" + sld_wname( weaponobj ) + " out=" + sld_wname( result ) + " " + sld_who( self ) + flags );
    }
    return result;
}

// ---------------------------------------------------------------------
// Q3 / Q4: per-player report after spawn
// ---------------------------------------------------------------------
function private sld_on_spawned( params )
{
    self thread sld_spawn_report();
}

function private sld_spawn_report()
{
    self endon( #"disconnect" );
    override = isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_a551bdc7e905a4fd );
    sld_note( "SPAWN " + sld_who( self ) + " starting_override_active=" + override + " cursed_builds_pap=" + istrue( level.builds_pap ) );
    self iprintlnbold( "[SLD diag] active, mode " + sld_str( level.sld_gametype ) );
    self sld_dump_favorites( "spawn" );

    wait 8;

    inv = "";
    foreach ( w in self getweaponslistprimaries() )
    {
        inv = inv + sld_wname( w ) + ",";
    }
    sld_note( "INVENTORY +8s " + sld_who( self ) + " primaries=" + inv + " current=" + sld_wname( self getcurrentweapon() ) );
    self sld_dump_favorites( "+8s" );

    self sld_fav_entry( "pick_primary", self.sld_pick_primary );
    self sld_fav_entry( "pick_tertiary", self.sld_pick_tertiary );
    self sld_fav_entry( "ref_1911", "sat_pi_alcor" );
    self sld_fav_entry( "ref_knife", "sat_me_knife" );

    self sld_try_build( "pick_primary", self.sld_pick_primary );
    self sld_try_build( "pick_secondary", self.sld_pick_secondary );
    self sld_try_build( "pick_tertiary", self.sld_pick_tertiary );
    self sld_try_build( "pick_melee", self.sld_pick_melee );
    self sld_try_build( "ref_1911", "sat_pi_alcor" );
    self sld_try_build( "ref_knife", "sat_me_knife" );

    self iprintlnbold( "[SLD diag] report written: kronos/sld_diag/report.json" );
}

function private sld_dump_favorites( tag )
{
    fav = self.favoriteweapons;
    if ( !isdefined( fav ) )
    {
        sld_note( "FAV(" + tag + ") favoriteweapons undefined" );
    }
    else if ( !isarray( fav ) )
    {
        sld_note( "FAV(" + tag + ") favoriteweapons is not an array" );
    }
    else
    {
        sld_note( "FAV(" + tag + ") " + sld_keys( fav ) );
    }

    kb = self.var_9b26c9a8c154627;
    if ( !isdefined( kb ) )
    {
        sld_note( "KRONOSFAV(" + tag + ") var_9b26c9a8c154627 undefined" );
    }
    else if ( isarray( kb ) )
    {
        sld_note( "KRONOSFAV(" + tag + ") " + sld_keys( kb ) );
    }
}

// The saved Zombie Build struct itself (fields as documented in Cursed's
// zm_cursed_optional.gsc). builds_pap_att = attachments Cursed moved aside.
function private sld_fav_entry( tag, name )
{
    if ( !isdefined( name ) || !isstring( name ) || name == "" || name == "none" )
    {
        return;
    }
    key = name + "_mp";
    if ( !isdefined( self.favoriteweapons ) || !isdefined( self.favoriteweapons[ key ] ) )
    {
        sld_note( "FAVENTRY " + tag + " " + key + " missing" );
        return;
    }
    e = self.favoriteweapons[ key ];
    sld_note( "FAVENTRY " + tag + " " + key + " variant=" + sld_str( e.variantid ) + " att=[" + sld_list( e.attachments ) + "] cursedStashed=[" + sld_list( e.builds_pap_att ) + "]" );
}

// Calls the stock "apply my Zombie Build" lookup without giving anything.
function private sld_try_build( tag, name )
{
    if ( !isdefined( name ) || !isstring( name ) || name == "" || name == "none" )
    {
        sld_note( "BUILD " + tag + " skipped (name=" + sld_str( name ) + ")" );
        return;
    }
    self sld_try_build_one( tag, name );
    self sld_try_build_one( tag, name + "_mp" );
}

function private sld_try_build_one( tag, name )
{
    b = self weaponmetadata::function_c68204eff69ed046( name );
    if ( !isdefined( b ) )
    {
        sld_note( "BUILD " + tag + " " + name + " -> undefined (no Zombie Build)" );
    }
    else if ( !isweapon( b ) || isnullweapon( b ) )
    {
        sld_note( "BUILD " + tag + " " + name + " -> not a usable weapon" );
    }
    else
    {
        sld_note( "BUILD " + tag + " " + name + " -> " + sld_wname( b ) );
    }
}

// ---------------------------------------------------------------------
// Output
// ---------------------------------------------------------------------
function private sld_note( msg )
{
    if ( !isdefined( level.sld_log ) )
    {
        level.sld_log = [];
    }
    if ( level.sld_log.size >= 400 )
    {
        return;
    }
    level.sld_log[ level.sld_log.size ] = "t" + gettime() + " " + msg;
    level.sld_dirty = 1;
}

function private sld_writer()
{
    for ( ;; )
    {
        wait 1;
        if ( !level.sld_dirty )
        {
            continue;
        }
        level.sld_dirty = 0;
        nengine_store_set( "sld_diag", "count", level.sld_log.size );
        for ( i = 0; i < level.sld_log.size; i++ )
        {
            nengine_store_set( "sld_diag", "l" + sld_pad( i ), level.sld_log[ i ] );
        }
        // One file per mode, so a Cursed run and a standard run don't overwrite each other.
        nengine_store_save( "sld_diag", "report_" + level.sld_gametype );
    }
}

function private sld_pad( i )
{
    if ( i < 10 )
    {
        return "00" + i;
    }
    if ( i < 100 )
    {
        return "0" + i;
    }
    return "" + i;
}

// ---------------------------------------------------------------------
// Safe formatting
// ---------------------------------------------------------------------
function private sld_str( v )
{
    if ( !isdefined( v ) )
    {
        return "undefined";
    }
    if ( isarray( v ) )
    {
        return "[array " + v.size + "]";
    }
    if ( isweapon( v ) )
    {
        return sld_wname( v );
    }
    return "" + v;
}

function private sld_wname( w )
{
    if ( !isdefined( w ) )
    {
        return "undefined";
    }
    if ( !isweapon( w ) )
    {
        return "(not weapon)";
    }
    if ( isnullweapon( w ) )
    {
        return "none";
    }
    return "" + w.basename;
}

function private sld_list( arr )
{
    if ( !isdefined( arr ) )
    {
        return "undefined";
    }
    if ( !isarray( arr ) )
    {
        return sld_str( arr );
    }
    s = "";
    foreach ( v in arr )
    {
        s = s + sld_str( v ) + ",";
    }
    return s;
}

function private sld_keys( arr )
{
    keys = getarraykeys( arr );
    s = "count=" + keys.size + " keys=";
    foreach ( k in keys )
    {
        s = s + sld_str( k ) + ",";
    }
    return s;
}

function private sld_who( p )
{
    if ( !isdefined( p ) )
    {
        return "self=undefined";
    }
    if ( !isplayer( p ) )
    {
        return "self=nonplayer";
    }
    return "player=" + sld_str( p.name );
}
