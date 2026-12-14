// Armor Wall Buy - DIAGNOSTIC build (Cursed modes only).
// Unlike our other diagnostics this one CHANGES the match, to try out the v0.3
// idea: start with no armor vest, and buy level 1 (blue wall), then level 2
// (purple), then level 3 (orange) from the armor wall buy.
// Output: cod25/kronos/armor_diag/report_<mode>.json (keys l000, l001, ... in order).
//
// Questions this answers:
//  Q1. Does the game have a price for a level 1 vest? If we add one, does the
//      game's own purchase code sell level 1, then 2, then 3?
//  Q2. What does the wall look like while you own no vest?
//  Q3. Does "no vest" stay that way, or does the game hand armor out again
//      (round start, respawn)?
//  Q4. What happens to plates you carry without a vest?
//  Q5. Can the real wall be blue, then purple, then orange?
//  Q6. Which blue drawing is the one of a normal match, and can we show it
//      while you own no vest?
//  Q7. Which look is the real gold, when the wall sells the gold vest?
//  Q8. Can we hide the armor plates on the HUD while you own no vest?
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
    level.awd_test_essence = 65000;         // enough for all four vests (2500 + 4000 + 10000 + 45000)
    level.awd_test_plates = 2;              // to try using a plate without a vest
    level.awd_seconds_between_wall_checks = 5;
    level.awd_near_wall_distance = 1000;    // about 25 m
    level.awd_seconds_per_look = 7;
    level.awd_side_chalk_distance = 70;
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
    level thread awd_use_our_hint_on_all_walls();
    level thread awd_choose_wall_look();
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
        // PAUSED: self iprintlnbold( "[ARMOR TEST] bought vest level " + awd_to_text( params.armor_level ) + " for " + awd_to_text( params.cost ) );
    }
}

// ---------------------------------------------------------------------
// Q2: the look and the title of the wall
// ---------------------------------------------------------------------

// Looks, settled by 0.2: the wall has "universal" (blue, and it changes by
// itself after a purchase) plus "base", "green", "blue", "purple" and "orange",
// which are ALL drawn orange. There is no green (see Q5).
//
// Titles: the game has "Level II Armor Vest" and "Level III Armor Vest" but no
// "Level I". Here the wall gets the text of the vest pickup, "Armor Vest: Lv1.",
// and this tool's Lua file changes that into "Level I Armor Vest" on the screen.
// Only give the game text NAMES (&"..."): plain text as a title is one of
// the two suspects for the 0.4 crash (DEV ERROR 0x491B87DE).
function private awd_use_our_hint_on_all_walls()
{
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    for ( ;; )
    {
        // Again every few seconds: walls can appear later in the match.
        foreach ( armor_wall in awd_find_armor_walls() )
        {
            awd_use_our_hint( armor_wall );
        }
        wait level.awd_seconds_between_wall_checks;
    }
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

// The game's own text for a level 1 vest has the level 2 title. Wrap the
// wall's text function to show a matching one.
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
    if ( player.platecarrierlevel != 0 || awd_is_gold_only_relic_on() )
    {
        return hint;    // the game's own titles for level 2, 3 and gold
    }
    hint.title = &"shared_hintstrings/armor_vest_lv1_pickup";
    return hint;
}

// ---------------------------------------------------------------------
// Q5: chalk colours
// ---------------------------------------------------------------------

// The real wall picks its drawing from the vest number the HUD gets,
// "ui_armor_current_level". Settled by 1.0 (the user picked number 1):
//   0         another blue outline, not wanted
//   1         the tall blue outline of a normal match
//   2 and 3   purple
// So near a wall we send the vest level the wall sells:
//   no vest, selling level 1        number 1, blue
//   level 1 vest, selling level 2   number 2, purple
//   level 2 vest, selling level 3   no number for orange is known, so switch the
//                                   wall itself to its own "orange" look
//   gold for sale                   not settled, see "The gold look" below
// The number also feeds the armor on the HUD, so away from the walls the player
// gets the real one back.
// Rejected: a vest model with a green outline (0.5) and the older chalk vests
// (0.7, 1.0: another outline).

// self = player. Runs for the whole match.
function private awd_send_number_for_wall()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 2;    // after the vest is taken away
    for ( ;; )
    {
        wait 0.25;
        if ( !isdefined( self.platecarrierlevel ) )
        {
            continue;
        }
        self.awd_wanted_number = self awd_is_near_a_wall() ? self awd_number_near_wall() : self awd_real_number();
        if ( self getclientomnvar( "ui_armor_current_level" ) == self.awd_wanted_number )
        {
            continue;
        }
        awd_log_and_save( "COLOR vest level " + self.platecarrierlevel + ", sending HUD number " + self.awd_wanted_number );
        self setclientomnvar( "ui_armor_current_level", self.awd_wanted_number );
        awd_log_and_save( "COLOR sent" );
    }
}

function private awd_number_near_wall()
{
    if ( self awd_can_buy_gold() )
    {
        return level.awd_gold_number;
    }
    if ( self.platecarrierlevel < 2 && !awd_is_gold_only_relic_on() )
    {
        return self.platecarrierlevel + 1;
    }
    return self awd_real_number();
}

// What the game itself would send. The gold-only relic sends 0 until you own
// gold, but leaves platecarrierlevel as it was.
function private awd_real_number()
{
    if ( awd_is_gold_only_relic_on() && !self awd_has_gold() )
    {
        return 0;
    }
    return self.platecarrierlevel;
}

// The wall's look is the same for all players, so it turns orange only when
// nobody needs level 1 or 2 anymore.
function private awd_choose_wall_look()
{
    level endon( #"game_ended" );
    level.awd_wall_look = "universal";    // what the game starts with
    level.awd_gold_number = 3;
    level utility::flag_wait( "begin_round_logic" );
    wait 2;
    for ( ;; )
    {
        if ( awd_everybody_is_ready_for_gold() )
        {
            awd_show_gold_looks();    // takes a while, stops when gold is bought
            continue;
        }
        awd_set_wall_look( awd_everybody_has_vest_level_2() ? "orange" : "universal" );
        wait 0.25;
    }
}

function private awd_set_wall_look( look )
{
    if ( level.awd_wall_look == look )
    {
        return;
    }
    awd_log_and_save( "COLOR wall look " + look );
    foreach ( armor_wall in awd_find_armor_walls() )
    {
        armor_wall setscriptablepartstate( "wallbuy", look );
    }
    level.awd_wall_look = look;
    awd_log_and_save( "COLOR wall look set" );
}

// 0.8 calculated the lowest vest level in a local variable inside the loop, and
// the orange step never ran: such variables can come back undefined (also seen
// in 0.1). So no local variable here, only "return" from inside the loop.
function private awd_everybody_has_vest_level_2()
{
    foreach ( player in level.players )
    {
        if ( isdefined( player ) && ( player.platecarrierlevel ?? 0 ) < 2 )
        {
            return false;
        }
    }
    return level.players.size > 0;
}

// ---------------------------------------------------------------------
// The gold look
// ---------------------------------------------------------------------

// Gold is for sale after level 3 when the relic tier is 1 or higher, and as the
// only vest while the gold-only relic is on.
// Until 1.1 our "orange" stayed on the wall and hid whatever the game draws for
// gold. We don't know yet which look is the real gold, so show all candidates
// in turn until gold is bought:
//   1  the normal look with number 3: what an unmodded match should show
//   2  the normal look with number 4, the highest number the game allows
//   3  the wall's own "orange" look: what the game sets for the gold-only relic
//   4  the game's separate gold vest, hung on both sides of the wall
function private awd_show_gold_looks()
{
    awd_show_gold( "GOLD 1 of 4: normal look, number 3", "universal", 3 );
    awd_show_gold( "GOLD 2 of 4: normal look, number 4", "universal", 4 );
    awd_show_gold( "GOLD 3 of 4: orange look", "orange", 3 );
    if ( awd_everybody_is_ready_for_gold() )
    {
        awd_hang_side_chalks();
        awd_show_gold( "GOLD 4 of 4: the two vests BESIDE the real wall", "orange", 3 );
        awd_remove_side_chalks();
    }
    level.awd_gold_number = 3;
}

// Shows one look for a few seconds, or until somebody buys gold.
function private awd_show_gold( label, look, hud_vest_number )
{
    if ( !awd_everybody_is_ready_for_gold() )
    {
        return;
    }
    awd_log_and_save( label );
    awd_set_wall_look( look );
    level.awd_gold_number = hud_vest_number;    // awd_send_number_for_wall() sends it
    foreach ( player in level.players )
    {
        if ( isdefined( player ) )
        {
            player iprintlnbold( "[ARMOR TEST] " + label );
        }
    }
    level.awd_look_ends_at = gettime() + level.awd_seconds_per_look * 1000;
    while ( gettime() < level.awd_look_ends_at && awd_everybody_is_ready_for_gold() )
    {
        wait 0.1;
    }
}

function private awd_everybody_is_ready_for_gold()
{
    foreach ( player in level.players )
    {
        if ( isdefined( player ) && !player awd_can_buy_gold() )
        {
            return false;
        }
    }
    return level.players.size > 0;
}

// self = player. level.zm_relic_tier: 0 without relics.
function private awd_can_buy_gold()
{
    if ( self awd_has_gold() )
    {
        return false;
    }
    if ( awd_is_gold_only_relic_on() )
    {
        return true;
    }
    return ( level.zm_relic_tier ?? 0 ) >= 1 && ( self.platecarrierlevel ?? 0 ) >= 3;
}

// player.var_a1faa64d8c07872e (hashed name): true while the player owns gold.
function private awd_has_gold()
{
    return istrue( self.var_a1faa64d8c07872e );
}

// level.zm_mode_modifiers.var_2dc492758425fa76 (hashed name): true while the
// relic that takes all armor except gold is on.
function private awd_is_gold_only_relic_on()
{
    return isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_2dc492758425fa76 );
}

function private awd_hang_side_chalks()
{
    awd_log_and_save( "GOLD hanging the side vests" );
    level.awd_side_chalks = [];
    foreach ( armor_wall in awd_find_armor_walls() )
    {
        awd_hang_side_chalk( armor_wall, 1 );
        awd_hang_side_chalk( armor_wall, -1 );
    }
    awd_log_and_save( "GOLD side vests=" + level.awd_side_chalks.size );
}

// side: 1 or -1, the two sides of the wall buy. You can't buy from these.
function private awd_hang_side_chalk( armor_wall, side )
{
    out_of_wall = anglestoright( armor_wall.angles );
    along_wall = ( out_of_wall[ 1 ], 0 - out_of_wall[ 0 ], 0 );    // the same direction, turned 90 degrees
    level.awd_new_chalk = spawnscriptable( "wallbuy_zm_sat_armor_legendary", armor_wall.origin + along_wall * ( side * level.awd_side_chalk_distance ), armor_wall.angles );
    if ( isdefined( level.awd_new_chalk ) )
    {
        level.awd_new_chalk setscriptablepartstate( "wallbuy", "base" );
        level.awd_side_chalks[ level.awd_side_chalks.size ] = level.awd_new_chalk;
    }
}

function private awd_remove_side_chalks()
{
    foreach ( side_chalk in level.awd_side_chalks )
    {
        side_chalk freescriptable();
    }
    level.awd_side_chalks = [];
}

// ---------------------------------------------------------------------
// The armor plates on the HUD
// ---------------------------------------------------------------------

// The game's gold-only relic hides the armor plates next to the player card in
// two steps, and we do the same while the player owns no vest:
//   "ui_show_armor_global"           the player's own switch, 0 or 1
//   the event "toggle_squad_armor"   the game's code then switches the plates on
//                                    this player's card, for the whole squad
// self = player. Runs for the whole match.
function private awd_hide_hud_armor_without_vest()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    for ( ;; )
    {
        wait 0.1;
        if ( !isdefined( self.platecarrierlevel ) )
        {
            continue;
        }
        if ( awd_is_gold_only_relic_on() )
        {
            self.awd_hud_armor_shown = undefined;    // the relic does it; decide again when it ends
            continue;
        }
        self.awd_wanted_hud_armor = self.platecarrierlevel > 0 ? 1 : 0;
        if ( isdefined( self.awd_hud_armor_shown ) && self.awd_hud_armor_shown == self.awd_wanted_hud_armor )
        {
            continue;
        }
        self.awd_hud_armor_shown = self.awd_wanted_hud_armor;
        self awd_show_hud_armor( self.awd_wanted_hud_armor );
    }
}

function private awd_show_hud_armor( is_shown )
{
    awd_log_and_save( "HUD armor plates shown=" + is_shown );
    self setclientomnvar( "ui_show_armor_global", is_shown );
    toggle = spawnstruct();
    toggle.player = self;
    toggle.activate = is_shown;
    self callback::callback( "toggle_squad_armor", toggle );
    awd_log_and_save( "HUD sent" );
}

function private awd_is_near_a_wall()
{
    foreach ( armor_wall in awd_find_armor_walls() )
    {
        if ( distance2d( self.origin, armor_wall.origin ) < level.awd_near_wall_distance )
        {
            return true;
        }
    }
    return false;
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
    self thread awd_send_number_for_wall();
    self thread awd_hide_hud_armor_without_vest();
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

    // PAUSED: self armor::external_setarmorplates( level.awd_test_plates );
    self currency::add_currency_amount( #"essence", level.awd_test_essence, #"armor_diag" );
    awd_log( "READY | " + self awd_describe_armor() );
    // PAUSED: self iprintlnbold( "[ARMOR TEST] no vest, " + level.awd_test_plates + " plates, +" + level.awd_test_essence + " Essence" );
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
        awd_save_log();
    }
}

// For steps that may crash the game: the line must be on disk before we go on.
function private awd_log_and_save( message )
{
    awd_log( message );
    awd_save_log();
}

// Writes only the lines that are not saved yet.
function private awd_save_log()
{
    if ( !level.awd_log_has_unsaved_lines )
    {
        return;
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
