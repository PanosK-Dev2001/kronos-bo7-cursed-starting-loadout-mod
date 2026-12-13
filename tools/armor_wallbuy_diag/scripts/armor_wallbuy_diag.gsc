// Armor Wall Buy - DIAGNOSTIC build (Cursed modes only).
// Unlike our other diagnostics this one CHANGES the match, to try out the v0.3
// idea: start with no armor vest, and buy level 1 (green), then level 2 (blue),
// then level 3 (purple) from the armor wall buy.
// Output: cod25/kronos/armor_diag/report_<mode>.json (keys l000, l001, ... in order).
//
// Questions this answers:
//  Q1. Does the game have a price for a level 1 vest? If we add one, does the
//      game's own purchase code sell level 1, then 2, then 3?
//  Q2. What does the wall look like while you own no vest, and can it show green?
//  Q3. Does "no vest" stay that way, or does the game hand armor out again
//      (round start, respawn)?
//  Q4. What happens to plates you carry without a vest?
//
// "Vest level" is the game's player.platecarrierlevel: 0 none, 1 green,
// 2 blue, 3 purple.
//
// Naming: everything this tool adds starts with awd_ (Armor Wallbuy Diag).
// Names without it belong to the game.

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\armor;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\currency;
#using scripts\mp\interaction;
#using scripts\mp\wallbuy;

#namespace awd_diag;

function private autoexec __init__system__()
{
    system::register( #"awd_diag", undefined, &init, undefined );
}

function init()
{
    // CONSTANTS (GSC has no const keyword: these are set once here and never changed)
    level.awd_mode_cursed = "zm_rb_r_mod";
    level.awd_mode_cursed_survival = "zm_rb_r_mod_survival";
    level.awd_mode_mister_peeks_mayhem = "zm_rb_rh_mod";
    level.awd_level_1_price = 2500;
    level.awd_test_essence = 20000;         // enough for all three vests (2500 + 4000 + 10000)
    level.awd_test_plates = 2;              // to try using a plate without a vest
    level.awd_seconds_per_wall_look = 5;
    level.awd_seconds_per_title = 3;
    level.awd_older_wall_distance = 70;
    level.awd_possible_looks = [ "universal", "base", "green", "blue", "purple", "orange", "white", "gold", "red", "uncommon", "rare", "epic", "legendary", "ultra" ];
    level.awd_near_wall_distance = 400;
    level.awd_max_seconds_waiting_for_prices = 60;
    level.awd_max_log_lines = 600;
    level.awd_report_store = "armor_diag";  // folder under cod25/kronos/

    level.awd_log_lines = [];
    level.awd_log_has_unsaved_lines = 0;
    level.awd_saved_line_count = 0;
    level.awd_gametype = game_utility::getgametype();
    awd_log( "INIT gametype=" + awd_to_text( level.awd_gametype ) + " cursed_mode=" + awd_is_cursed_mode() );
    level thread awd_save_log_every_second();

    if ( !awd_is_cursed_mode() )
    {
        return;
    }
    level callback::add( #"player_spawned", &awd_on_player_spawned );
    level callback::add( "wallbuy_armor_purchased", &awd_on_armor_purchased );
    level thread awd_add_level_1_price();
    level thread awd_try_wall_looks();
}

function private awd_is_cursed_mode()
{
    mode = level.awd_gametype;
    return mode == level.awd_mode_cursed
        || mode == level.awd_mode_cursed_survival
        || mode == level.awd_mode_mister_peeks_mayhem;
}

// ---------------------------------------------------------------------
// Q1: prices
// ---------------------------------------------------------------------

// level.var_139e91e252a2df0c (hashed name): the game's armor price list, one
// entry per vest level. The wall buy reads entry [ vest level + 1 ].costbase.
function private awd_add_level_1_price()
{
    level endon( #"game_ended" );
    for ( second = 0; second < level.awd_max_seconds_waiting_for_prices && !isdefined( level.var_139e91e252a2df0c ); second++ )
    {
        wait 1;
    }
    if ( !isdefined( level.var_139e91e252a2df0c ) )
    {
        awd_log( "PRICES never appeared" );
        return;
    }
    // wallbuy::function_3401a0a7b55ffbdb (hashed name): true when one armor wall
    // sells every level in turn, false when each level has its own wall.
    awd_log( "PRICES one_wall_sells_all=" + awd_to_text( wallbuy::function_3401a0a7b55ffbdb() ) );
    for ( vest_level = 1; vest_level <= 3; vest_level++ )
    {
        awd_log( "PRICES level " + vest_level + ": " + awd_describe_price( level.var_139e91e252a2df0c[ vest_level ] ) );
    }
    // level.var_1e9e024bcfca2274 (hashed name): the mode's armor values. The
    // three fields are the armor points of a level 1, 2 and 3 vest.
    armor_values = level.var_1e9e024bcfca2274;
    if ( isdefined( armor_values ) )
    {
        awd_log( "ARMOR POINTS level1=" + awd_to_text( armor_values.var_3839236eb9dabdc4 )
            + " level2=" + awd_to_text( armor_values.var_ba2fc513d06dd9d5 )
            + " level3=" + awd_to_text( armor_values.var_c02aad60bddb8f16 )
            + " starting_plates=" + awd_to_text( armor_values.var_794dfc5af7dde3a0 ) );
    }

    if ( !isdefined( level.var_139e91e252a2df0c[ 1 ] ) )
    {
        level_1_price = spawnstruct();
        level_1_price.armorlevel = 1;
        level_1_price.costbase = level.awd_level_1_price;
        level_1_price.costrefill = level.awd_level_1_price;
        level.var_139e91e252a2df0c[ 1 ] = level_1_price;
        awd_log( "PRICES added level 1: " + awd_describe_price( level.var_139e91e252a2df0c[ 1 ] ) );
    }
}

function private awd_describe_price( price_entry )
{
    if ( !isdefined( price_entry ) )
    {
        return "no entry";
    }
    return "buy=" + awd_to_text( price_entry.costbase ) + " refill=" + awd_to_text( price_entry.costrefill );
}

// self = the player who bought.
function private awd_on_armor_purchased( params )
{
    awd_log( "PURCHASE level=" + awd_to_text( params.armor_level ) + " cost=" + awd_to_text( params.cost ) + " | " + self awd_describe_armor() );
    if ( isplayer( self ) )
    {
        self.awd_has_bought_a_vest = 1;
        self iprintlnbold( "[ARMOR TEST] bought vest level " + awd_to_text( params.armor_level ) + " for " + awd_to_text( params.cost ) );
    }
}

// ---------------------------------------------------------------------
// Q2: the look of the wall
// ---------------------------------------------------------------------

// The wall object has a part called "wallbuy" whose state is its look. 0.1
// showed: "universal" is blue, and "green" is drawn ORANGE. So while somebody
// owns no vest, show every look the object has, one after the other.
//
// Values from method calls are kept in level.awd_... fields: in 0.1, local
// variables set from a method call inside a loop came out undefined.
function private awd_try_wall_looks()
{
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    level.awd_look_number = 0;
    level.awd_walls_found_before = -1;
    for ( ;; )
    {
        level.awd_armor_walls = awd_find_armor_walls();
        if ( level.awd_armor_walls.size != level.awd_walls_found_before )
        {
            level.awd_walls_found_before = level.awd_armor_walls.size;
            awd_log( "WALLS armor walls found=" + level.awd_armor_walls.size );
        }
        if ( level.awd_armor_walls.size > 0 && !isdefined( level.awd_looks_to_try ) )
        {
            level.awd_looks_to_try = awd_looks_of( level.awd_armor_walls[ 0 ], "armor wall" );
            awd_spawn_older_walls_next_to( level.awd_armor_walls );
        }

        level.awd_wanted_look = "universal";
        level.awd_look_message = "[ARMOR TEST] normal look: universal";
        if ( isdefined( level.awd_looks_to_try ) && level.awd_looks_to_try.size > 0 && awd_somebody_has_no_vest() )
        {
            level.awd_wanted_look = level.awd_looks_to_try[ level.awd_look_number ];
            level.awd_look_message = "[ARMOR TEST] look " + ( level.awd_look_number + 1 ) + " of " + level.awd_looks_to_try.size + ": " + level.awd_wanted_look;
            level.awd_look_number = ( level.awd_look_number + 1 ) % level.awd_looks_to_try.size;
        }

        foreach ( armor_wall in level.awd_armor_walls )
        {
            awd_use_our_hint( armor_wall );
            if ( isdefined( armor_wall.awd_look ) && armor_wall.awd_look == level.awd_wanted_look )
            {
                continue;
            }
            armor_wall.awd_look = level.awd_wanted_look;
            armor_wall setscriptablepartstate( "wallbuy", level.awd_wanted_look );
            awd_tell_players_near( armor_wall, level.awd_look_message );
        }
        wait level.awd_seconds_per_wall_look;
    }
}

// Which of the looks we can think of does this object really have?
function private awd_looks_of( wall_object, label )
{
    existing_looks = [];
    existing_text = "";
    missing_text = "";
    foreach ( look in level.awd_possible_looks )
    {
        if ( wall_object getscriptableparthasstate( "wallbuy", look ) )
        {
            existing_looks[ existing_looks.size ] = look;
            existing_text = existing_text + look + ",";
        }
        else
        {
            missing_text = missing_text + look + ",";
        }
    }
    awd_log( "LOOKS of " + label + ": has=" + existing_text + " missing=" + missing_text );
    return existing_looks;
}

// The one-level-per-wall objects the game used before (only their looks: you
// can't buy from these copies). Maybe their "green" is really green.
function private awd_spawn_older_walls_next_to( armor_walls )
{
    foreach ( armor_wall in armor_walls )
    {
        awd_spawn_one_older_wall( armor_wall, "wallbuy_zm_t10_armor_rare", 1 );
        awd_spawn_one_older_wall( armor_wall, "wallbuy_zm_t10_armor_epic", -1 );
    }
}

// side: 1 = to the right of the wall buy, -1 = to the left.
function private awd_spawn_one_older_wall( armor_wall, object_name, side )
{
    level.awd_new_object = spawnscriptable( object_name, armor_wall.origin + anglestoright( armor_wall.angles ) * ( side * level.awd_older_wall_distance ), armor_wall.angles );
    if ( !isdefined( level.awd_new_object ) || !( level.awd_new_object getscriptablehaspart( "wallbuy" ) ) )
    {
        awd_log( "OLDER WALL " + object_name + " could not be shown" );
        return;
    }
    level.awd_new_object_looks = awd_looks_of( level.awd_new_object, object_name );
    level.awd_new_object setscriptablepartstate( "wallbuy", "green" );
}

// level.interacts: the game's list of everything you can interact with.
function private awd_find_armor_walls()
{
    armor_walls = [];
    if ( isdefined( level.interacts ) )
    {
        foreach ( interactable in level.interacts )
        {
            if ( isdefined( interactable ) && isdefined( interactable.variant_type ) && ( interactable.variant_type == "armor" || interactable.variant_type == #"armor" ) )
            {
                armor_walls[ armor_walls.size ] = interactable;
            }
        }
    }
    return armor_walls;
}

function private awd_somebody_has_no_vest()
{
    foreach ( player in level.players )
    {
        if ( isdefined( player ) && isdefined( player.platecarrierlevel ) && player.platecarrierlevel == 0 )
        {
            return true;
        }
    }
    return false;
}

function private awd_tell_players_near( armor_wall, message )
{
    foreach ( player in level.players )
    {
        if ( isdefined( player ) && distance2d( player.origin, armor_wall.origin ) < level.awd_near_wall_distance )
        {
            player iprintlnbold( message );
        }
    }
}

// The game's own text for a level 1 vest has the level 2 title. Wrap the
// wall's text function to try out matching titles.
function private awd_use_our_hint( armor_wall )
{
    if ( istrue( armor_wall.awd_hint_is_ours ) )
    {
        return;
    }
    // Shared function "hash_eb2053cea864e5ab" (hashed name): the game's text function.
    level.awd_previous_hint = utility::getsharedfunc( #"wallbuy_armor", #"hash_eb2053cea864e5ab" );
    if ( !isdefined( level.awd_previous_hint ) )
    {
        awd_log( "HINT the game's text function was not found" );
        armor_wall.awd_hint_is_ours = 1;    // don't ask (and log) again
        return;
    }
    armor_wall interaction::set_interact_hint_callback( &awd_armor_wall_hint );
    armor_wall.awd_hint_is_ours = 1;
    awd_log( "HINT wrapped, wall type=" + awd_to_text( armor_wall.scriptablename ) );
}

function private awd_armor_wall_hint( armor_wall, player )
{
    hint = [[ level.awd_previous_hint ]]( armor_wall, player );
    if ( !isdefined( hint ) || !isdefined( hint.title ) || !isplayer( player ) || !isdefined( player.platecarrierlevel ) )
    {
        return hint;
    }
    // Switch between the two families of titles every few seconds:
    // "LEVEL II ARMOR VEST" (the game's) and "ARMOR VEST: LV1." (the pickup's).
    show_pickup_title = int( gettime() / ( level.awd_seconds_per_title * 1000 ) ) % 2 == 1;
    switch ( player.platecarrierlevel )
    {
        case 0:
            // ..._level_i is a guess; if it does not exist the game shows its raw name.
            hint.title = &"shared_hintstrings/wallbuy_armor_hint_level_i";
            if ( show_pickup_title )
            {
                hint.title = &"shared_hintstrings/armor_vest_lv1_pickup";
            }
            break;
        case 1:
            if ( show_pickup_title )
            {
                hint.title = &"shared_hintstrings/armor_vest_lv2_pickup";
            }
            break;
        case 2:
            if ( show_pickup_title )
            {
                hint.title = &"shared_hintstrings/armor_vest_lv3_pickup";
            }
            break;
    }
    return hint;
}

// ---------------------------------------------------------------------
// Q3 / Q4: starting without a vest
// ---------------------------------------------------------------------
function private awd_on_player_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    awd_log( "SPAWN | " + self awd_describe_armor() );
    if ( istrue( self.awd_is_set_up ) )
    {
        return;    // a respawn: only watch what the game gives back
    }
    self.awd_is_set_up = 1;
    self thread awd_log_armor_changes();

    // A loaded save keeps its saved armor.
    if ( utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) ) )
    {
        awd_log( "SPAWN loading a saved round: vest left alone" );
        return;
    }
    self thread awd_start_without_vest();
}

// The game hands out the starting armor a few frames after the spawn, and may
// do it again before round 1. Until the round starts, take it away each time.
function private awd_start_without_vest()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    while ( !level utility::flag( "begin_round_logic" ) )
    {
        self awd_take_vest_if_any( "before round 1" );
        wait 0.1;
    }
    wait 1;
    self awd_take_vest_if_any( "1 s into round 1" );

    self armor::external_setarmorplates( level.awd_test_plates );
    self currency::add_currency_amount( #"essence", level.awd_test_essence, #"armor_diag" );
    awd_log( "READY | " + self awd_describe_armor() );
    self iprintlnbold( "[ARMOR TEST] no vest, " + level.awd_test_plates + " plates, +" + level.awd_test_essence + " Essence" );
}

function private awd_take_vest_if_any( moment )
{
    if ( istrue( self.awd_has_bought_a_vest ) || !isdefined( self.platecarrierlevel ) )
    {
        return;
    }
    if ( self.platecarrierlevel == 0 && ( self.armorhealth ?? 0 ) == 0 )
    {
        return;
    }
    awd_log( "TAKE VEST " + moment + " | " + self awd_describe_armor() );
    self.platecarrierlevel = 0;
    self.maxarmorhealth = 0;
    self setclientomnvar( "ui_armor_current_level", 0 );    // the vest shown on the HUD
    self armor::setarmorhealth( 0, 1, 1 );
    self armor::external_setarmorplates( 0 );
}

// One line per change, so using a plate, taking damage and Max Armor all show up.
function private awd_log_armor_changes()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    self.awd_armor_text_before = "";
    for ( ;; )
    {
        self.awd_armor_text = self awd_describe_armor();
        if ( self.awd_armor_text != self.awd_armor_text_before )
        {
            self.awd_armor_text_before = self.awd_armor_text;
            awd_log( "ARMOR " + self.awd_armor_text );
        }
        wait 0.25;
    }
}

// armor::function_22290101992e4874 (hashed name): how many plates the player carries.
function private awd_describe_armor()
{
    if ( !isplayer( self ) )
    {
        return "not a player";
    }
    return "player=" + awd_to_text( self.name )
        + " vest_level=" + awd_to_text( self.platecarrierlevel )
        + " armor=" + awd_to_text( self.armorhealth ) + "/" + awd_to_text( self.maxarmorhealth )
        + " plates=" + awd_to_text( self armor::function_22290101992e4874() );
}

// ---------------------------------------------------------------------
// Output
// ---------------------------------------------------------------------

// Adds one line ("t<milliseconds> <message>") to the report.
function private awd_log( message )
{
    if ( level.awd_log_lines.size >= level.awd_max_log_lines )
    {
        return;
    }
    level.awd_log_lines[ level.awd_log_lines.size ] = "t" + gettime() + " " + message;
    level.awd_log_has_unsaved_lines = 1;
}

// nengine_store_set / nengine_store_save: Kronos's storage functions. They
// write cod25/kronos/<store>/<file>.json.
function private awd_save_log_every_second()
{
    for ( ;; )
    {
        wait 1;
        if ( !level.awd_log_has_unsaved_lines )
        {
            continue;
        }
        level.awd_log_has_unsaved_lines = 0;
        nengine_store_set( level.awd_report_store, "count", level.awd_log_lines.size );
        for ( line_number = level.awd_saved_line_count; line_number < level.awd_log_lines.size; line_number++ )
        {
            nengine_store_set( level.awd_report_store, "l" + awd_pad_to_three_digits( line_number ), level.awd_log_lines[ line_number ] );
        }
        level.awd_saved_line_count = level.awd_log_lines.size;
        nengine_store_save( level.awd_report_store, "report_" + level.awd_gametype );
    }
}

// 7 -> "007", so the report keys sort in order.
function private awd_pad_to_three_digits( number )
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

// Any value -> text for the report.
function private awd_to_text( value )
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
