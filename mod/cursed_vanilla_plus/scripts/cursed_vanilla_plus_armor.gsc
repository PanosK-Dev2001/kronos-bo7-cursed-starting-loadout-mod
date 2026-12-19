// Cursed Vanilla Plus: start without an armor vest.
// In the Cursed modes, and in standard and Survival matches with the option "Armor - CVP
// rework in Standard" (CVP OPTIONS in the lobby), you spawn with no vest, and the armor wall buy first sells
// a level 1 vest, then level 2 and level 3 as usual (and gold, when the match
// has it). The game's own purchase code does the selling; we only add what it
// misses: a price, a title, the right chalk color and a HUD without armor.
//
// Started by the main file, cursed_vanilla_plus.gsc. Steps aside when Cursed
// Reimagined is on: it has its own start without armor.
//
// How (all confirmed in-game with the armor_wallbuy_diag test build):
//  1. Vest:   the starting one is taken away. A vest you buy, get from a quest or had in
//             a saved match stays.
//  2. Prices: the game's price list has no level 1, so we add it, and level 2 and
//             3 get our own price. Gold keeps the game's price.
//  3. Title:  the wall gets the text of the level 1 vest pickup. The file
//             lua/cursed_vanilla_plus_armor_title_post.lua turns that into
//             "Level I Armor Vest" on the screen.
//  4. Chalk:  blue, purple, orange, and gold when gold is for sale.
//  5. HUD:    the armor plates are hidden while the player owns no vest.
//
// "Vest level" is the game's player.platecarrierlevel: 0 none, 1, 2 or 3. Gold is
// level 3 plus a flag of its own.
//
// Keep local variables out of loops that wait, and never change one inside a
// foreach: they can come back undefined (see docs/DEVLOG.md). That is why some
// values live in level.cvp_ / self.cvp_ fields here.

#using scripts\common\callbacks;
#using scripts\common\utility;
#using scripts\mp\armor;
#using scripts\mp\interaction;
#using custom_scripts\cursed_vanilla_plus_debug_log;
#using custom_scripts\cursed_vanilla_plus_mister_peeks_mayhem;

#namespace cvp_armor;

// Called once, by the main file or by start_if_saved_without_vest().
function start()
{
    // CONSTANTS (set once here and never changed)
    level.cvp_near_wall_distance = 1000;                 // about 25 m
    level.cvp_max_frames_waiting_for_wall_text = 600;    // how long to wait for the game's own text function
    level.cvp_max_seconds_waiting_for_prices = 60;
    level.cvp_max_looks_per_wall = 30;                   // stop changing a wall's look after this many times
    level.cvp_max_frames_waiting_to_step_aside = 10;     // how long Cursed Reimagined gets to show up

    level.cvp_is_start_without_vest_on = 0;    // 1 once we know Cursed Reimagined is off
    level.cvp_armor_walls = [];                // every armor wall of the map, see part 3

    // Right now, before the game makes the walls.
    // "on_variant_wallbuy_spawn": the game's callback for each new armor wall.
    level callback::add( "on_variant_wallbuy_spawn", &cvp_on_wall_created );
    level thread cvp_give_new_walls_our_text();

    level thread cvp_start_unless_cursed_reimagined_is_on();
}

// Called by the main file when the armor option is off: a match saved without a vest must
// stay playable. The game has no price for level 1, so its own wall shows "0" and sells
// nothing (the user, 2026-12-19). Every other match keeps the game's own armor.
//
// With the option off the game gives everybody level 1, so a player without a vest can
// only come from such a save. We look for that player, and don't ask the game whether it is
// loading a save: the first version did, and never started (2026-12-19, docs/NOTES.md).
function start_if_saved_without_vest()
{
    level.cvp_seconds_to_look_for_missing_vests = 120;    // also players who load slowly
    level.cvp_walls_made_before_start = [];
    level callback::add( "on_variant_wallbuy_spawn", &cvp_note_wall );
    level thread cvp_watch_for_saved_player_without_vest();
}

// self = the new wall. Only written down: start() may need it later.
function private cvp_note_wall( params )
{
    if ( cvp_is_armor_wall( self ) )
    {
        level.cvp_walls_made_before_start[ level.cvp_walls_made_before_start.size ] = self;
    }
}

function private cvp_watch_for_saved_player_without_vest()
{
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 3;    // the game gives the armor a few frames after the spawn
    cvp_log_vests_of_players();
    level.cvp_seconds_looked_for_missing_vests = 0;
    while ( level.cvp_seconds_looked_for_missing_vests < level.cvp_seconds_to_look_for_missing_vests )
    {
        if ( cvp_is_anyone_without_vest() )
        {
            cvp_debug_log::add_line( "ARMOR the option is off, but this match was saved without a vest" );
            level.cvp_is_saved_match_rescue = 1;
            start();
            cvp_remember_noted_walls();
            return;
        }
        level.cvp_seconds_looked_for_missing_vests++;
        wait 1;
    }
}

function private cvp_remember_noted_walls()
{
    foreach ( armor_wall in level.cvp_walls_made_before_start )
    {
        if ( isdefined( armor_wall ) )
        {
            cvp_remember_wall( armor_wall, "noted at the start" );
        }
    }
}

function private cvp_log_vests_of_players()
{
    foreach ( player in level.players )
    {
        if ( isdefined( player ) )
        {
            cvp_debug_log::add_line( "ARMOR option off, vest of " + cvp_debug_log::to_text( player.name ) + ": level=" + cvp_debug_log::to_text( player.platecarrierlevel ) + " is text=" + isstring( player.platecarrierlevel ) + " loading a save=" + cvp_is_loading_saved_round() );
        }
    }
}

// No local variable here, only "return" from inside the loop (see the top).
function private cvp_is_anyone_without_vest()
{
    if ( cvp_is_gold_only_relic_on() )
    {
        return false;
    }
    foreach ( player in level.players )
    {
        if ( isdefined( player ) && isalive( player ) && player cvp_has_no_vest() )
        {
            return true;
        }
    }
    return false;
}

// self = player. int(): what comes back from a save may be text instead of a number.
function private cvp_has_no_vest()
{
    return isdefined( self.platecarrierlevel ) && int( self.platecarrierlevel ) == 0 && !self cvp_has_gold_vest();
}

function private cvp_start_unless_cursed_reimagined_is_on()
{
    for ( frame = 0; frame < level.cvp_max_frames_waiting_to_step_aside && !cvp_is_cursed_reimagined_on(); frame++ )
    {
        waitframe();
    }
    if ( cvp_is_cursed_reimagined_on() )
    {
        cvp_debug_log::add_line( "ARMOR Cursed Reimagined is on, it has its own start without armor" );
        return;
    }
    level.cvp_is_start_without_vest_on = 1;
    cvp_debug_log::add_line( "ARMOR start without a vest" );

    level callback::add( #"player_spawned", &cvp_on_player_spawned );
    level callback::add( "wallbuy_armor_purchased", &cvp_on_armor_purchased );
    level thread cvp_set_vest_prices();
    level thread cvp_keep_wall_look_right();

    // Players who spawned while we waited.
    foreach ( player in level.players )
    {
        if ( isdefined( player ) )
        {
            player cvp_on_player_spawned();
        }
    }
}

// level.cursed_revive: set by Cursed Reimagined when the match loads.
// level.cursed_1911_build_hooked: set a little later, also in older versions.
function private cvp_is_cursed_reimagined_on()
{
    return isdefined( level.cursed_revive ) || istrue( level.cursed_1911_build_hooked );
}

// ---------------------------------------------------------------------
// 1. No vest until the player buys one
// ---------------------------------------------------------------------

// self = player. Runs at every spawn.
function private cvp_on_player_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    if ( !istrue( self.cvp_armor_threads_running ) )
    {
        self.cvp_armor_threads_running = 1;
        self thread cvp_send_vest_number_for_wall();
        self thread cvp_hide_hud_armor_without_vest();
    }
    if ( cvp_is_loading_saved_round() || istrue( level.cvp_is_saved_match_rescue ) )
    {
        self.cvp_is_starting_vest_gone = 1;    // the game gives the saved vest back, not a starting one
        self thread cvp_check_saved_vest();
        return;
    }
    self thread cvp_take_unearned_vest();
}

// True while a saved game is being loaded.
function private cvp_is_loading_saved_round()
{
    return utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) );
}

// Saved without a vest: the game gives back vest level 0, but leaves room for armor
// points, and a plate would then be divided over 0 levels. The saved plates stay.
function private cvp_check_saved_vest()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 1;
    cvp_debug_log::add_line( "ARMOR saved match, vest of " + cvp_debug_log::to_text( self.name ) + ": level=" + cvp_debug_log::to_text( self.platecarrierlevel ) + " points=" + cvp_debug_log::to_text( self.armorhealth ) + " of " + cvp_debug_log::to_text( self.maxarmorhealth ) );
    if ( self cvp_has_no_vest() )
    {
        self.platecarrierlevel = 0;    // a plain number, whatever the save gave
        self cvp_remove_armor_points();
    }
}

// The game hands out the starting armor a few frames after the spawn, and may do
// it again before round 1. Until the round starts, take it away each time.
// "begin_round_logic": the game's flag for "round 1 has started".
function private cvp_take_unearned_vest()
{
    self notify( #"cvp_take_unearned_vest" );    // stop the one of an earlier spawn
    self endon( #"cvp_take_unearned_vest" );
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    while ( !level utility::flag( "begin_round_logic" ) )
    {
        self cvp_take_vest_if_unearned();
        wait 0.1;
    }
    wait 1;
    self cvp_take_vest_if_unearned();
    self.cvp_is_starting_vest_gone = 1;
}

// Also after a respawn without a vest: the game then gives armor points and
// plates again, but no vest. A vest found after the starting one is gone was bought,
// or came from a quest, a pickup or a GobbleGum: the player keeps it.
function private cvp_take_vest_if_unearned()
{
    if ( !isdefined( self.platecarrierlevel ) )
    {
        return;    // no armor handed out yet
    }
    // Gold bought with the gold-only relic can leave the vest level at 0.
    if ( ( istrue( self.cvp_has_earned_vest ) || istrue( self.cvp_is_starting_vest_gone ) ) && ( self.platecarrierlevel > 0 || self cvp_has_gold_vest() ) )
    {
        return;
    }
    if ( self.platecarrierlevel == 0 && ( self.armorhealth ?? 0 ) == 0 )
    {
        return;    // nothing to take
    }
    cvp_debug_log::add_line( "ARMOR take vest of " + cvp_debug_log::to_text( self.name ) + ", level=" + self.platecarrierlevel + " points=" + cvp_debug_log::to_text( self.armorhealth ) );
    self.platecarrierlevel = 0;
    self setclientomnvar( "ui_armor_current_level", 0 );    // the vest number the HUD gets
    self cvp_remove_armor_points();
    self armor::external_setarmorplates( 0 );               // the plates the player carries
}

// With room for 0 points the game sees the armor as full, so no plate can be used.
function private cvp_remove_armor_points()
{
    self.maxarmorhealth = 0;
    self armor::setarmorhealth( 0, 1, 1 );
}

// The game's "wallbuy_armor_purchased" callback. self = the player who bought.
function private cvp_on_armor_purchased( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    self.cvp_has_earned_vest = 1;
    cvp_debug_log::add_line( "ARMOR " + cvp_debug_log::to_text( self.name ) + " bought level " + cvp_debug_log::to_text( params.armor_level ) + " for " + cvp_debug_log::to_text( params.cost ) + ", standing at " + cvp_position_to_text( self.origin ) );
}

// ---------------------------------------------------------------------
// 2. The prices of level 1, 2 and 3
// ---------------------------------------------------------------------

function private cvp_choose_vest_prices()
{
    // SETTINGS (Essence). The game itself has no level 1 price, 4000 for level 2
    // and 10000 for level 3, in every Cursed mode.
    if ( cvp_mister_peeks_mayhem::is_on() )
    {
        level.cvp_level_1_vest_price = 2000;
        level.cvp_level_2_vest_price = 4000;
        level.cvp_level_3_vest_price = 8000;
    }
    else
    {
        level.cvp_level_1_vest_price = 2500;
        level.cvp_level_2_vest_price = 5000;
        level.cvp_level_3_vest_price = 10000;
    }
}

// level.var_139e91e252a2df0c (hashed name): the game's armor price list, one
// entry per vest level. The wall buy reads entry [ vest level + 1 ].costbase.
// Level 1 is missing there. The other entries come from the game's data, so we
// put new entries in their place instead of writing into that data. Gold is not in
// this list.
function private cvp_set_vest_prices()
{
    level endon( #"game_ended" );
    for ( second = 0; second < level.cvp_max_seconds_waiting_for_prices && !isdefined( level.var_139e91e252a2df0c ); second++ )
    {
        wait 1;
    }
    if ( !isdefined( level.var_139e91e252a2df0c ) )
    {
        cvp_debug_log::add_line( "ARMOR price list never appeared, our prices are not set" );
        return;
    }
    cvp_choose_vest_prices();
    cvp_set_vest_price( 1, level.cvp_level_1_vest_price );
    cvp_set_vest_price( 2, level.cvp_level_2_vest_price );
    cvp_set_vest_price( 3, level.cvp_level_3_vest_price );
}

// costbase: the price to buy this level. costrefill: the price to repair it, as the
// game has it, but never more than buying it (level 1 has none: the same price).
function private cvp_set_vest_price( vest_level, price )
{
    game_entry = level.var_139e91e252a2df0c[ vest_level ];
    our_entry = spawnstruct();
    our_entry.armorlevel = vest_level;
    our_entry.costbase = price;
    our_entry.costrefill = price;
    if ( isdefined( game_entry ) && isdefined( game_entry.costrefill ) && game_entry.costrefill < price )
    {
        our_entry.costrefill = game_entry.costrefill;
    }
    level.var_139e91e252a2df0c[ vest_level ] = our_entry;
    cvp_debug_log::add_line( "ARMOR level " + vest_level + " costs " + price + ", repair " + our_entry.costrefill + ", the game's price was " + cvp_debug_log::to_text( isdefined( game_entry ) ? game_entry.costbase : undefined ) );
}

// ---------------------------------------------------------------------
// 3. The walls, and the title of level 1
// ---------------------------------------------------------------------

// The game has the titles "Level II Armor Vest" and "Level III Armor Vest", but
// no "Level I": a player without a vest would read "Level II". So every armor
// wall gets our text function, which asks the game's and changes the title.
//
// A new wall takes its text function from one place, the game's shared function
// "wallbuy_armor" / "hash_eb2053cea864e5ab" (hashed name). We put ours there
// before any wall exists, so no wall can miss it.
function private cvp_give_new_walls_our_text()
{
    level endon( #"game_ended" );
    for ( frame = 0; frame < level.cvp_max_frames_waiting_for_wall_text && !isfunction( utility::getsharedfunc( #"wallbuy_armor", #"hash_eb2053cea864e5ab" ) ); frame++ )
    {
        waitframe();
    }
    if ( !isfunction( utility::getsharedfunc( #"wallbuy_armor", #"hash_eb2053cea864e5ab" ) ) )
    {
        cvp_debug_log::add_line( "ARMOR the game's wall text never appeared" );
        return;
    }
    // Only once: two mods that keep replacing each other would end up calling each other.
    level.cvp_game_wall_text = utility::getsharedfunc( #"wallbuy_armor", #"hash_eb2053cea864e5ab" );
    utility::registersharedfunc( #"wallbuy_armor", #"hash_eb2053cea864e5ab", &cvp_wall_text );
    cvp_debug_log::add_line( "ARMOR new walls get our text, walls so far: " + level.cvp_armor_walls.size );
}

// self = the new wall.
function private cvp_on_wall_created( params )
{
    if ( cvp_is_armor_wall( self ) )
    {
        cvp_remember_wall( self, "created" );
    }
}

function private cvp_is_armor_wall( interactable )
{
    return isdefined( interactable ) && isdefined( interactable.variant_type ) && ( interactable.variant_type == "armor" || interactable.variant_type == #"armor" );
}

// A second way to find the walls: level.interacts, the game's list of everything
// you can interact with. On its own it missed a wall (see docs/DEVLOG.md).
function private cvp_remember_walls_in_game_list()
{
    if ( !isdefined( level.interacts ) )
    {
        return;
    }
    foreach ( interactable in level.interacts )
    {
        if ( cvp_is_armor_wall( interactable ) )
        {
            cvp_remember_wall( interactable, "game list" );
        }
    }
}

// found_by: for the log only.
function private cvp_remember_wall( armor_wall, found_by )
{
    if ( istrue( armor_wall.cvp_is_remembered ) )
    {
        return;
    }
    armor_wall.cvp_is_remembered = 1;
    level.cvp_armor_walls[ level.cvp_armor_walls.size ] = armor_wall;

    // interact_hint_callback: the wall's text function. Normally ours already; a
    // wall that is older than ours, or that another mod changed, still needs it.
    armor_wall.cvp_had_our_text = isfunction( armor_wall.interact_hint_callback ) && armor_wall.interact_hint_callback == &cvp_wall_text;
    if ( !armor_wall.cvp_had_our_text && isfunction( armor_wall.interact_hint_callback ) )
    {
        armor_wall.cvp_previous_wall_text = armor_wall.interact_hint_callback;
        armor_wall interaction::set_interact_hint_callback( &cvp_wall_text );
    }
    cvp_debug_log::add_line( "ARMOR wall " + level.cvp_armor_walls.size + " at " + cvp_position_to_text( armor_wall.origin ) + ", found by: " + found_by + ", had our text=" + armor_wall.cvp_had_our_text );
}

function private cvp_position_to_text( position )
{
    return int( position[ 0 ] ) + " " + int( position[ 1 ] );
}

// Returns the struct with everything the purchase prompt shows.
function private cvp_wall_text( armor_wall, player )
{
    if ( isfunction( armor_wall.cvp_previous_wall_text ) )
    {
        wall_text = [[ armor_wall.cvp_previous_wall_text ]]( armor_wall, player );
    }
    else
    {
        wall_text = [[ level.cvp_game_wall_text ]]( armor_wall, player );
    }
    if ( !level.cvp_is_start_without_vest_on )
    {
        return wall_text;
    }
    cvp_remember_wall( armor_wall, "its text" );
    if ( !isdefined( wall_text ) || !isdefined( wall_text.title ) || !isplayer( player ) || !isdefined( player.platecarrierlevel ) )
    {
        return wall_text;
    }
    if ( player.platecarrierlevel != 0 || cvp_is_gold_only_relic_on() )
    {
        return wall_text;    // the game's own titles for level 2, 3 and gold
    }
    if ( !istrue( armor_wall.cvp_showed_level_1 ) )
    {
        armor_wall.cvp_showed_level_1 = 1;
        cvp_debug_log::add_line( "ARMOR the wall at " + cvp_position_to_text( armor_wall.origin ) + " shows the level 1 title" );
    }
    // Only give the game text NAMES (&"..."). Plain text here is one of the
    // suspects for a crash we had (DEV ERROR 0x491B87DE).
    wall_text.title = &"shared_hintstrings/armor_vest_lv1_pickup";    // "Armor Vest: Lv1."
    return wall_text;
}

// ---------------------------------------------------------------------
// 4. The chalk color
// ---------------------------------------------------------------------

// The wall picks its drawing from the vest number the HUD gets,
// "ui_armor_current_level":
//   0         a blue outline the normal game never shows
//   1         blue, as in a normal match
//   2 and 3   purple; 3 is gold when the match sells gold
// So near a wall we send the vest level the wall sells:
//   no vest, selling level 1         number 1, blue
//   level 1 vest, selling level 2    number 2, purple
//   level 2 vest, selling level 3    no number is orange, so the wall itself gets
//                                    its own "orange" look
//   gold for sale, or owned          number 3 with the normal look, gold
// The number also feeds the armor on the HUD, so away from the walls the player
// gets the real one back.

// self = player. Runs for the whole match.
function private cvp_send_vest_number_for_wall()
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
        self.cvp_wanted_vest_number = self cvp_is_near_a_wall() ? self cvp_vest_number_near_wall() : self cvp_real_vest_number();
        if ( self getclientomnvar( "ui_armor_current_level" ) != self.cvp_wanted_vest_number )
        {
            self setclientomnvar( "ui_armor_current_level", self.cvp_wanted_vest_number );
        }
    }
}

function private cvp_vest_number_near_wall()
{
    if ( cvp_is_gold_only_relic_on() )
    {
        return 3;
    }
    if ( self.platecarrierlevel < 2 )
    {
        return self.platecarrierlevel + 1;
    }
    return self.platecarrierlevel;
}

// What the game itself would send. The gold-only relic sends 0 until you own
// gold, but leaves platecarrierlevel as it was.
function private cvp_real_vest_number()
{
    if ( cvp_is_gold_only_relic_on() && !self cvp_has_gold_vest() )
    {
        return 0;
    }
    return self.platecarrierlevel;
}

function private cvp_is_near_a_wall()
{
    foreach ( armor_wall in level.cvp_armor_walls )
    {
        if ( isdefined( armor_wall ) && distance2d( self.origin, armor_wall.origin ) < level.cvp_near_wall_distance )
        {
            return true;
        }
    }
    return false;
}

// "universal" is the wall's normal look, where the game picks the drawing.
function private cvp_keep_wall_look_right()
{
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 2;
    for ( ;; )
    {
        cvp_remember_walls_in_game_list();
        cvp_set_wall_look( cvp_is_orange_needed() ? "orange" : "universal" );
        wait 0.25;
    }
}

// The wall's look is the same for all players, unlike the number. Orange only
// while the wall sells level 3, or after level 3 in a match without gold.
function private cvp_is_orange_needed()
{
    if ( cvp_is_gold_only_relic_on() || !cvp_everybody_has_vest_level( 2 ) )
    {
        return false;
    }
    // level.zm_relic_tier: 0 without relics. From 1 on, the wall sells gold after level 3.
    return ( level.zm_relic_tier ?? 0 ) < 1 || !cvp_everybody_has_vest_level( 3 );
}

// Reads what the wall shows now instead of remembering what we set: the
// gold-only relic sets "orange" by itself.
function private cvp_set_wall_look( look )
{
    foreach ( armor_wall in level.cvp_armor_walls )
    {
        if ( !isdefined( armor_wall ) || armor_wall getscriptablepartstate( "wallbuy" ) == look )
        {
            continue;
        }
        // A stop, in case reading the look ever fails: never set it endlessly.
        armor_wall.cvp_looks_set = ( armor_wall.cvp_looks_set ?? 0 ) + 1;
        if ( armor_wall.cvp_looks_set > level.cvp_max_looks_per_wall )
        {
            continue;
        }
        cvp_debug_log::add_line( "ARMOR wall look " + look + " at " + cvp_position_to_text( armor_wall.origin ) );
        armor_wall setscriptablepartstate( "wallbuy", look );
    }
}

// No local variable here, only "return" from inside the loop (see the top).
function private cvp_everybody_has_vest_level( vest_level )
{
    foreach ( player in level.players )
    {
        if ( isdefined( player ) && ( player.platecarrierlevel ?? 0 ) < vest_level )
        {
            return false;
        }
    }
    return level.players.size > 0;
}

// player.var_a1faa64d8c07872e (hashed name): true while the player owns gold.
function private cvp_has_gold_vest()
{
    return istrue( self.var_a1faa64d8c07872e );
}

// level.zm_mode_modifiers.var_2dc492758425fa76 (hashed name): true while the
// relic that takes all armor except gold is on.
function private cvp_is_gold_only_relic_on()
{
    return isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_2dc492758425fa76 );
}

// ---------------------------------------------------------------------
// 5. The armor plates on the HUD
// ---------------------------------------------------------------------

// The game's gold-only relic hides the armor plates next to the player card in
// two steps, and we do the same while the player owns no vest:
//   "ui_show_armor_global"           the player's own switch, 0 or 1
//   the event "toggle_squad_armor"   the game's code then switches the plates on
//                                    this player's card, for the whole squad
// This only changes the HUD: zombies still drop plates and you can craft them.
// self = player. Runs for the whole match.
function private cvp_hide_hud_armor_without_vest()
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
        if ( cvp_is_gold_only_relic_on() )
        {
            self.cvp_hud_armor_shown = undefined;    // the relic does it; decide again when it ends
            continue;
        }
        self.cvp_wanted_hud_armor = self.platecarrierlevel > 0 ? 1 : 0;
        if ( isdefined( self.cvp_hud_armor_shown ) && self.cvp_hud_armor_shown == self.cvp_wanted_hud_armor )
        {
            continue;
        }
        self.cvp_hud_armor_shown = self.cvp_wanted_hud_armor;
        self cvp_show_hud_armor( self.cvp_wanted_hud_armor );
    }
}

function private cvp_show_hud_armor( is_shown )
{
    self setclientomnvar( "ui_show_armor_global", is_shown );
    toggle = spawnstruct();
    toggle.player = self;
    toggle.activate = is_shown;
    self callback::callback( "toggle_squad_armor", toggle );
    cvp_debug_log::add_line( "ARMOR plates on the HUD of " + cvp_debug_log::to_text( self.name ) + " shown=" + is_shown );
}
