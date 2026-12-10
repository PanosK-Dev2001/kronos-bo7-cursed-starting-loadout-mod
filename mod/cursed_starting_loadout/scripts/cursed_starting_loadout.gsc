// Cursed Starting Loadout
// In Cursed (zm_rb_r_mod), Cursed Survival (zm_rb_r_mod_survival) and
// Mister Peeks Mayhem (zm_rb_rh_mod) the game forces the 1911 and the knife.
// This mod hands out the pistol and melee picked in the pregame Zombies
// loadout instead, with the player's full Zombie Build (all attachments, even
// when Cursed Reimagined's "Zombie Builds = PaP" option is on).
// Every other mode is left untouched.
//
// How (all confirmed with the starting_loadout_diag test build):
//  - The loadout-built callback level.var_1f72e89d9af3c430 runs at spawn in
//    these modes too, with loadoutPrimary (starting weapon) and
//    loadoutTertiary (melee). We remember a pistol / melee pick from it.
//  - ~1 s after spawn the stock override builds "sat_pi_alcor_mp" and
//    "sat_me_knife_mp" through level.addbaseattachments, then gives them.
//    Our wrapper is installed after Cursed Reimagined's, so it sees those two
//    requests first and returns the picked weapon's Zombie Build instead.
//  - Nothing found / anything fails: the request continues down the chain
//    unchanged (Cursed's 1911 / knife, or stock).
// Debug log: cod25/kronos/cursed_starting_loadout/debug_<mode>.json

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
    level.csl_debug = 1;          // 1 = write cod25/kronos/cursed_starting_loadout/debug_<mode>.json
    level.csl_gametype = game_utility::getgametype();
    if ( !csl_supported_mode() )
    {
        return;
    }
    level.csl_log = [];
    level.csl_dirty = 0;
    csl_note( "INIT mode=" + level.csl_gametype );

    level callback::add( #"player_spawned", &csl_on_spawned );
    level callback::add( "on_add_pap_attachments", &csl_on_pap );
    level thread csl_hook_loadout();
    level thread csl_hook_abba();
    if ( istrue( level.csl_debug ) )
    {
        level thread csl_writer();
    }
}

function private csl_supported_mode()
{
    g = level.csl_gametype;
    return g == "zm_rb_r_mod" || g == "zm_rb_r_mod_survival" || g == "zm_rb_rh_mod";
}

function private csl_is_pistol( name )
{
    return isstring( name ) && ( issubstr( name, "sat_pi_" ) || issubstr( name, "t10_pi_" ) ) && !issubstr( name, "raygun" );
}

function private csl_is_melee( name )
{
    return isstring( name ) && ( issubstr( name, "sat_me_" ) || issubstr( name, "t10_me_" ) ) && !issubstr( name, "fists" );
}

// ---------------------------------------------------------------------
// 1. Remember the loadout picks
// ---------------------------------------------------------------------
function private csl_hook_loadout()
{
    // Kronos sets this callback from an autoexec: wrap it, never replace it.
    waitframe();
    waitframe();
    level.csl_prev_loadout_cb = level.var_1f72e89d9af3c430;
    level.var_1f72e89d9af3c430 = &csl_loadout_built;
}

function private csl_loadout_built( ls )
{
    prev = level.csl_prev_loadout_cb;
    if ( isfunction( prev ) )
    {
        self [[ prev ]]( ls );
    }
    if ( !isdefined( ls ) || !isdefined( self ) || !isplayer( self ) )
    {
        return;
    }

    self.csl_pistol = undefined;
    self.csl_pistol_obj = undefined;
    self.csl_melee = undefined;
    self.csl_melee_obj = undefined;
    if ( csl_is_pistol( ls.loadoutPrimary ) )
    {
        self.csl_pistol = ls.loadoutPrimary;
        self.csl_pistol_obj = ls.var_94d0f8ea18599de3;
    }
    else
    {
        // Starting weapon is not a pistol: keep the 1911, but with this
        // player's own 1911 Zombie Build (plain 1911 if there is none).
        self.csl_pistol = "sat_pi_alcor";
    }
    if ( csl_is_melee( ls.loadoutTertiary ) )
    {
        self.csl_melee = ls.loadoutTertiary;
        self.csl_melee_obj = ls.var_9dcef9a8722c3abb;
    }
    else
    {
        // No melee pick: keep the knife, with the knife Zombie Build.
        self.csl_melee = "sat_me_knife";
    }
    csl_note( "LOADOUT " + csl_str( self.name ) + " primary=" + csl_str( ls.loadoutPrimary ) + " tertiary=" + csl_str( ls.loadoutTertiary ) + " -> pistol=" + csl_str( self.csl_pistol ) + " melee=" + csl_str( self.csl_melee ) );
}

// ---------------------------------------------------------------------
// 2. Arm a one-shot swap at spawn (same conditions as Cursed's 1911 build)
// ---------------------------------------------------------------------
function private csl_on_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    self.csl_pistol_pending = undefined;
    self.csl_melee_pending = undefined;
    if ( !isdefined( level.zm_mode_modifiers ) || !istrue( level.zm_mode_modifiers.var_a551bdc7e905a4fd ) )
    {
        csl_note( "SPAWN " + csl_str( self.name ) + " no starting override, nothing to do" );
        return;
    }
    if ( utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) ) )
    {
        csl_note( "SPAWN " + csl_str( self.name ) + " saved round load, nothing to do" );
        return;
    }
    if ( isdefined( self.csl_pistol ) )
    {
        self.csl_pistol_pending = 1;
    }
    if ( isdefined( self.csl_melee ) )
    {
        self.csl_melee_pending = 1;
    }
    csl_note( "SPAWN " + csl_str( self.name ) + " armed pistol=" + istrue( self.csl_pistol_pending ) + " melee=" + istrue( self.csl_melee_pending ) );
    self thread csl_expire();
}

// If the stock hand-out never comes, disarm so no later 1911 / knife is touched.
function private csl_expire()
{
    self notify( #"csl_expire" );
    self endon( #"csl_expire" );
    self endon( #"disconnect" );
    wait 5;
    if ( istrue( self.csl_pistol_pending ) || istrue( self.csl_melee_pending ) )
    {
        csl_note( "EXPIRE " + csl_str( self.name ) + " hand-out not seen (pistol=" + istrue( self.csl_pistol_pending ) + " melee=" + istrue( self.csl_melee_pending ) + ")" );
    }
    self.csl_pistol_pending = undefined;
    self.csl_melee_pending = undefined;
}

// ---------------------------------------------------------------------
// 3. Swap the 1911 / knife in level.addbaseattachments
// ---------------------------------------------------------------------
function private csl_hook_abba()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 600 && !isdefined( level.addbaseattachments ); i++ )
    {
        waitframe();
    }
    if ( !isdefined( level.addbaseattachments ) )
    {
        csl_note( "HOOK addbaseattachments never defined, mod inactive" );
        return;
    }
    // Cursed Reimagined wraps it within a couple of frames; go on top of it.
    // Short wait: without Cursed Reimagined we must still be in before the
    // starting hand-out (~1 s after the first spawn).
    for ( i = 0; i < 10 && !istrue( level.cursed_1911_build_hooked ); i++ )
    {
        waitframe();
    }
    level.csl_prev_abba = level.addbaseattachments;
    level.addbaseattachments = &csl_abba;
    csl_note( "HOOK installed, on top of Cursed Reimagined=" + istrue( level.cursed_1911_build_hooked ) );
}

// Same calling convention as zm_add_base_attachments: self = caller's self.
function private csl_abba( weaponobj )
{
    if ( isdefined( self ) && isplayer( self ) && isweapon( weaponobj ) )
    {
        if ( istrue( self.csl_pistol_pending ) && weaponobj.basename == "sat_pi_alcor_mp" )
        {
            // Disarm FIRST: building the replacement re-enters this hook.
            self.csl_pistol_pending = undefined;
            w = self csl_swap( "pistol", self.csl_pistol, self.csl_pistol_obj );
            if ( isdefined( w ) )
            {
                return w;
            }
        }
        else if ( istrue( self.csl_melee_pending ) && weaponobj.basename == "sat_me_knife_mp" )
        {
            self.csl_melee_pending = undefined;
            w = self csl_swap( "melee", self.csl_melee, self.csl_melee_obj );
            if ( isdefined( w ) )
            {
                return w;
            }
        }
    }

    prev = level.csl_prev_abba;
    if ( isfunction( prev ) )
    {
        return self [[ prev ]]( weaponobj );
    }
    return weaponobj;
}

// Returns the weapon to hand out, or undefined to let the 1911 / knife through.
function private csl_swap( tag, name, loadout_obj )
{
    key = name + "_mp";

    // Cursed's own one-shot flags: off while we build, so a nested call for the
    // same weapon (e.g. the 1911 picked as the pistol) takes the plain path.
    // Put back only if we fail, so Cursed can still do its own 1911 / knife.
    cursed_1911_was = self.cursed_1911_build_pending;
    cursed_knife_was = self.cursed_knife_build_pending;
    if ( tag == "pistol" )
    {
        self.cursed_1911_build_pending = undefined;
    }
    else
    {
        self.cursed_knife_build_pending = undefined;
    }

    w = self csl_build( key );
    how = "zombie build";
    if ( !csl_usable( w ) )
    {
        w = undefined;
        if ( csl_usable( loadout_obj ) && loadout_obj.basename == key )
        {
            w = loadout_obj;
            how = "loadout weapon";
        }
    }

    if ( !isdefined( w ) )
    {
        self.cursed_1911_build_pending = cursed_1911_was;
        self.cursed_knife_build_pending = cursed_knife_was;
        csl_note( "SWAP " + tag + " " + key + " failed, keeping the default" );
        return undefined;
    }
    csl_note( "SWAP " + tag + " -> " + csl_str( w.basename ) + " (" + how + ")" );
    return w;
}

// The stock "apply my Zombie Build" call. If Cursed Reimagined moved the
// build's attachments aside (Builds = PaP), put them back only for this one
// build call; the saved struct is restored right after (no wait in between),
// so the Box / wall-buys / PaP keep Cursed's behaviour.
function private csl_build( key )
{
    e = undefined;
    if ( isdefined( self.favoriteweapons ) && isarray( self.favoriteweapons ) )
    {
        e = self.favoriteweapons[ key ];
    }
    restored = 0;
    saved_att = undefined;
    saved_ids = undefined;
    if ( isdefined( e ) && isarray( e.builds_pap_att ) )
    {
        saved_att = e.attachments;
        saved_ids = e.attachmentvariantids;
        e.attachments = e.builds_pap_att;
        if ( isarray( e.builds_pap_ids ) )
        {
            e.attachmentvariantids = e.builds_pap_ids;
        }
        restored = 1;
    }

    w = self weaponmetadata::function_c68204eff69ed046( key );

    if ( restored )
    {
        e.attachments = saved_att;
        e.attachmentvariantids = saved_ids;
    }
    return w;
}

function private csl_usable( w )
{
    return isdefined( w ) && isweapon( w ) && !isnullweapon( w );
}

// ---------------------------------------------------------------------
// Pack-a-Punch check (log only, changes nothing)
// ---------------------------------------------------------------------
function private csl_on_pap( params )
{
    if ( !istrue( level.csl_debug ) || !isplayer( self ) || !isdefined( params ) || !isweapon( params.weapon ) )
    {
        return;
    }
    csl_note( "PAP " + csl_str( self.name ) + " weapon=" + csl_str( params.weapon.basename ) + " level=" + csl_str( params.usedlevel ) + " attachments(now)=[" + csl_list( params.attachments ) + "]" );
    self thread csl_on_pap_after( params );
}

// One frame later every PaP callback (Cursed's included) has run.
function private csl_on_pap_after( params )
{
    waitframe();
    csl_note( "PAP after callbacks attachments=[" + csl_list( params.attachments ) + "]" );
}

// ---------------------------------------------------------------------
// Debug log
// ---------------------------------------------------------------------
function private csl_note( msg )
{
    if ( !istrue( level.csl_debug ) || !isdefined( level.csl_log ) || level.csl_log.size >= 200 )
    {
        return;
    }
    level.csl_log[ level.csl_log.size ] = "t" + gettime() + " " + msg;
    level.csl_dirty = 1;
}

function private csl_writer()
{
    for ( ;; )
    {
        wait 1;
        if ( !level.csl_dirty )
        {
            continue;
        }
        level.csl_dirty = 0;
        nengine_store_set( "cursed_starting_loadout", "count", level.csl_log.size );
        for ( i = 0; i < level.csl_log.size; i++ )
        {
            nengine_store_set( "cursed_starting_loadout", "l" + csl_pad( i ), level.csl_log[ i ] );
        }
        // One file per mode (debug_zm_rb_r_mod.json, ...), so test runs in different modes don't overwrite each other.
        nengine_store_save( "cursed_starting_loadout", "debug_" + level.csl_gametype );
    }
}

function private csl_pad( i )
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

function private csl_str( v )
{
    if ( !isdefined( v ) )
    {
        return "undefined";
    }
    if ( isarray( v ) )
    {
        return "[array " + v.size + "]";
    }
    return "" + v;
}

function private csl_list( arr )
{
    if ( !isdefined( arr ) )
    {
        return "undefined";
    }
    if ( !isarray( arr ) )
    {
        return csl_str( arr );
    }
    s = "";
    foreach ( v in arr )
    {
        if ( isdefined( v ) && !( v === "none" ) )
        {
            s = s + csl_str( v ) + ",";
        }
    }
    return s;
}
