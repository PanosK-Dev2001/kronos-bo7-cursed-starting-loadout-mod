// Test Mystery Box: a test tool, not part of Cursed Vanilla Plus.
// Deploy with: .\deploy.ps1 -TestBox
//
// Two tests, each with its switch below (1 = on, 0 = off). They don't get in each
// other's way, but turn on only the one you are testing:
// - Wonder Weapons: every spin of the Mystery Box asks for the map's own Wonder
//   Weapon, so a test does not wait for luck.
// - Ballistic Knife: counts the Ballistic Knives in 3000 rolls of each box weapon
//   list, without spinning the box. Writes kronos/test_box/rolls_<mode>.json.
// Everything this tool adds starts with tb_.
//
// WONDER WEAPONS. How (public copy of the game's scripts, magicbox.gsc): after the
// roll, the box takes a forced item when level.var_a28a6b70b096f4e5 (hashed name)
// holds an item name, and adds "itemspawnentry:" in front. The game's training
// course uses the same field. The forced item still goes through the box's own
// checks: when that Wonder Weapon is at its limit, or the player already holds it,
// the box rolls again from the normal weapons. So this shows whether the limit lets
// the map's own Wonder Weapon out. Each map's entry is "zm_sat_item_weapon_ww_<map>":
// the compiler gives the same hashes the map scripts use.
// In Survival (a gametype with "survival" in its name) our mod keeps the map's own
// Wonder Weapon out, and forcing it would go past that. So there every spin takes
// the Wonder Weapon roll instead: the box's chance table
// (level.s_magicbox_scaling.var_e706c54ff9d8cadc, hashed name) gets support 0,
// equipment 0 and Wonder Weapons 100. Then only Ray Guns should come out. Survival
// with Mister Peeks Mayhem is like the other modes for our mod, so there it forces
// the map's own one too. Mayhem in Survival is a rule:
// level.gametypebundle.var_2a42ba6a1a4e260d (hashed name), read every second.
//
// BALLISTIC KNIFE. Forcing the knife would prove nothing: the forced item above is
// built from its name after the roll, so it skips the weapon list. Instead: each
// spin the box rolls one item with common_item::items_selectfromlist( list, 1 ),
// which only picks from the list: it spawns nothing and counts nothing. This makes
// the same roll 3000 times for three lists and counts the knives:
// - the list the box uses now: level.var_54989577c4e434aa (hashed name)
// - the box's own list: magicbox::get_magicbox_bundle().weaponitemspawnlist
//   (Cursed: the standard one plus the knife; standard mode: none, it uses the next)
// - the standard list: level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist
// The knife is about 1 roll in 100 in the Cursed list, so about 30 in 3000.

#using scripts\common\system;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\loot\common_item;
#using scripts\mp\magicbox;

#namespace test_box;

function private autoexec __init__system__()
{
    system::register( #"test_box", undefined, &init, undefined );
}

function init()
{
    // SWITCHES: 1 = on, 0 = off
    level.tb_test_wonder_weapons = 1;     // every box spin asks for the map's own Wonder Weapon
    level.tb_test_ballistic_knife = 0;    // count Ballistic Knives in 3000 rolls of each box list

    // CONSTANTS
    level.tb_rolls_per_list = 3000;
    level.tb_rolls_between_waits = 100;    // a short wait now and then, so the game does not stall
    level.tb_seconds_after_box_is_set = 5;    // our mod puts the standard list in within 1 s
    level.tb_log_store = "test_box";    // kronos/test_box/

    mode = game_utility::getgametype();
    if ( !isstring( mode ) || !issubstr( mode, "zm_" ) )
    {
        return;
    }
    if ( level.tb_test_wonder_weapons )
    {
        level thread tb_set_the_box( mode );
    }
    if ( level.tb_test_ballistic_knife )
    {
        level.tb_lines = [];
        level thread tb_count_knives( mode );
    }
}

// ---------------------------------------------------------------------
// Wonder Weapons
// ---------------------------------------------------------------------

// The box's entry for this map's own Wonder Weapon, or undefined.
function private tb_map_wonder_weapon_entry()
{
    switch ( level.mapname )
    {
        case "zm_sat_firefly":
            return "zm_sat_item_weapon_ww_firefly";
        case "zm_sat_hornet":
            return "zm_sat_item_weapon_ww_hornet";
        case "zm_sat_locust":
            return "zm_sat_item_weapon_ww_locust";
        case "zm_sat_mantis":
            return "zm_sat_item_weapon_ww_mantis";
        case "zm_sat_ruby":
            return "zm_sat_item_weapon_ww_ruby";
        case "zm_sat_scarab":
            return "zm_sat_item_weapon_ww_scarab";
    }
    return undefined;
}

// Every second, the whole match: the box's rules may be read late.
function private tb_set_the_box( mode )
{
    level endon( #"game_ended" );
    while ( true )
    {
        is_mayhem = isdefined( level.gametypebundle ) && istrue( level.gametypebundle.var_2a42ba6a1a4e260d );
        if ( issubstr( mode, "survival" ) && !is_mayhem )
        {
            tb_every_spin_a_wonder_weapon_roll();
        }
        else
        {
            entry = tb_map_wonder_weapon_entry();
            if ( isdefined( entry ) )
            {
                level.var_a28a6b70b096f4e5 = entry;
            }
        }
        wait 1;
    }
}

// Survival: every spin takes the Wonder Weapon roll.
function private tb_every_spin_a_wonder_weapon_roll()
{
    if ( isdefined( level.s_magicbox_scaling ) && isarray( level.s_magicbox_scaling.var_e706c54ff9d8cadc ) )
    {
        foreach ( chances in level.s_magicbox_scaling.var_e706c54ff9d8cadc )
        {
            chances.supportchance = 0;
            chances.equipmentchance = 0;
            chances.ultrachance = 100;
        }
    }
}

// ---------------------------------------------------------------------
// Ballistic Knife
// ---------------------------------------------------------------------

function private tb_count_knives( mode )
{
    level endon( #"game_ended" );
    while ( !isdefined( level.var_54989577c4e434aa ) )
    {
        wait 1;
    }
    wait level.tb_seconds_after_box_is_set;

    standard_list = undefined;
    if ( isdefined( level.weaponmetadata ) && isdefined( level.weaponmetadata[ "magicbox_settings" ] ) )
    {
        standard_list = level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist;
    }
    box_bundle = magicbox::get_magicbox_bundle();
    own_list = undefined;
    if ( isdefined( box_bundle ) )
    {
        own_list = box_bundle.weaponitemspawnlist;
    }

    tb_add_line( "mode=" + mode + " map=" + level.mapname + " rolls per list=" + level.tb_rolls_per_list );
    tb_add_line( "the box's own list: " + tb_list_state( own_list ) + ", the same as standard=" + tb_same( own_list, standard_list ) );
    tb_add_line( "the list the box uses now, the same as standard=" + tb_same( level.var_54989577c4e434aa, standard_list ) );
    tb_save( mode );
    tb_add_line( "knives from the list the box uses now: " + tb_count_in_rolls( level.var_54989577c4e434aa ) );
    tb_save( mode );
    if ( isdefined( own_list ) )
    {
        tb_add_line( "knives from the box's own list: " + tb_count_in_rolls( own_list ) );
        tb_save( mode );
    }
    if ( isdefined( standard_list ) )
    {
        tb_add_line( "knives from the standard list: " + tb_count_in_rolls( standard_list ) );
    }
    tb_add_line( "done" );
    tb_save( mode );
}

// "<knives> (rolls with no item: <n>)"
function private tb_count_in_rolls( list )
{
    if ( !isdefined( list ) )
    {
        return "no list";
    }
    knife_entry = %"itemspawnentry:zm_sat_item_weapon_me_ballisticknife";
    knives = 0;
    empty_rolls = 0;
    for ( roll = 1; roll <= level.tb_rolls_per_list; roll++ )
    {
        rolled = common_item::items_selectfromlist( list, 1 );
        if ( !isarray( rolled ) || rolled.size == 0 || !isdefined( rolled[ 0 ] ) )
        {
            empty_rolls++;
        }
        else if ( rolled[ 0 ] == knife_entry )
        {
            knives++;
        }
        if ( roll % level.tb_rolls_between_waits == 0 )
        {
            wait 0.05;
        }
    }
    return knives + " (rolls with no item: " + empty_rolls + ")";
}

function private tb_list_state( list )
{
    if ( isdefined( list ) )
    {
        return "set";
    }
    return "none (the box uses the standard one)";
}

function private tb_same( list, standard_list )
{
    if ( !isdefined( list ) || !isdefined( standard_list ) )
    {
        return "-";
    }
    return "" + ( list == standard_list );
}

function private tb_add_line( text )
{
    level.tb_lines[ level.tb_lines.size ] = "t" + gettime() + " " + text;
}

// nengine_store_set / nengine_store_save: Kronos's storage functions; they write
// cod25/kronos/<store>/<file>.json (keys l000, l001, ...).
function private tb_save( mode )
{
    nengine_store_set( level.tb_log_store, "count", level.tb_lines.size );
    for ( line_number = 0; line_number < level.tb_lines.size; line_number++ )
    {
        key = "l00" + line_number;
        if ( line_number >= 10 )
        {
            key = "l0" + line_number;
        }
        nengine_store_set( level.tb_log_store, key, level.tb_lines[ line_number ] );
    }
    nengine_store_save( level.tb_log_store, "rolls_" + mode );
}
