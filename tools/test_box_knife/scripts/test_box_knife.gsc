// Test Box Knife: a test tool, not part of Cursed Vanilla Plus.
// Checks that the Mystery Box can't give the Ballistic Knife, without spinning it
// a hundred times. Deploy with: .\deploy.ps1 -TestKnife
//
// Why not force the knife: the box's forced result (level.var_a28a6b70b096f4e5,
// hashed name) is applied after the roll and builds the item from its name, so it
// skips the weapon list and would give the knife either way.
//
// How (public copy of the game's scripts, magicbox.gsc and common_item.gsc): each
// spin the box rolls one item with common_item::items_selectfromlist( list, 1 ),
// which only picks from the list: it spawns nothing and counts nothing. This tool
// makes the same roll 3000 times for three lists and counts the Ballistic Knives:
// - the list the box uses now: level.var_54989577c4e434aa (hashed name)
// - the box's own list: magicbox::get_magicbox_bundle().weaponitemspawnlist
//   (Cursed: the standard one plus the knife; standard mode: none, it uses the next)
// - the standard list: level.weaponmetadata[ "magicbox_settings" ].weaponitemspawnlist
// The knife is about 1 roll in 100 in the Cursed list, so about 30 in 3000.
// The result goes to kronos/test_box_knife/rolls_<mode>.json (keys l000, l001, ...).
//
// Everything this tool adds starts with tk_.

#using scripts\common\system;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\loot\common_item;
#using scripts\mp\magicbox;

#namespace test_box_knife;

function private autoexec __init__system__()
{
    system::register( #"test_box_knife", undefined, &init, undefined );
}

function init()
{
    mode = game_utility::getgametype();
    if ( !isstring( mode ) || !issubstr( mode, "zm_" ) )
    {
        return;
    }
    level.tk_rolls_per_list = 3000;
    level.tk_rolls_between_waits = 100;    // a short wait now and then, so the game does not stall
    level.tk_seconds_after_box_is_set = 5;    // our mod puts the standard list in within 1 s
    level.tk_lines = [];
    level thread tk_count_knives( mode );
}

function private tk_count_knives( mode )
{
    level endon( #"game_ended" );
    while ( !isdefined( level.var_54989577c4e434aa ) )
    {
        wait 1;
    }
    wait level.tk_seconds_after_box_is_set;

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

    tk_add_line( "mode=" + mode + " map=" + level.mapname + " rolls per list=" + level.tk_rolls_per_list );
    tk_add_line( "the box's own list: " + tk_list_state( own_list ) + ", the same as standard=" + tk_same( own_list, standard_list ) );
    tk_add_line( "the list the box uses now, the same as standard=" + tk_same( level.var_54989577c4e434aa, standard_list ) );
    tk_save( mode );
    tk_add_line( "knives from the list the box uses now: " + tk_count_in_rolls( level.var_54989577c4e434aa ) );
    tk_save( mode );
    if ( isdefined( own_list ) )
    {
        tk_add_line( "knives from the box's own list: " + tk_count_in_rolls( own_list ) );
        tk_save( mode );
    }
    if ( isdefined( standard_list ) )
    {
        tk_add_line( "knives from the standard list: " + tk_count_in_rolls( standard_list ) );
    }
    tk_add_line( "done" );
    tk_save( mode );
}

// "<knives> (rolls with no item: <n>)"
function private tk_count_in_rolls( list )
{
    if ( !isdefined( list ) )
    {
        return "no list";
    }
    knife_entry = %"itemspawnentry:zm_sat_item_weapon_me_ballisticknife";
    knives = 0;
    empty_rolls = 0;
    for ( roll = 1; roll <= level.tk_rolls_per_list; roll++ )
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
        if ( roll % level.tk_rolls_between_waits == 0 )
        {
            wait 0.05;
        }
    }
    return knives + " (rolls with no item: " + empty_rolls + ")";
}

function private tk_list_state( list )
{
    if ( isdefined( list ) )
    {
        return "set";
    }
    return "none (the box uses the standard one)";
}

function private tk_same( list, standard_list )
{
    if ( !isdefined( list ) || !isdefined( standard_list ) )
    {
        return "-";
    }
    return "" + ( list == standard_list );
}

function private tk_add_line( text )
{
    level.tk_lines[ level.tk_lines.size ] = "t" + gettime() + " " + text;
}

// nengine_store_set / nengine_store_save: Kronos's storage functions; they write
// cod25/kronos/<store>/<file>.json.
function private tk_save( mode )
{
    nengine_store_set( "test_box_knife", "count", level.tk_lines.size );
    for ( line_number = 0; line_number < level.tk_lines.size; line_number++ )
    {
        key = "l00" + line_number;
        if ( line_number >= 10 )
        {
            key = "l0" + line_number;
        }
        nengine_store_set( "test_box_knife", key, level.tk_lines[ line_number ] );
    }
    nengine_store_save( "test_box_knife", "rolls_" + mode );
}
