// Cursed Starting Loadout: start without an armor vest.
// In the Cursed modes you spawn with no vest, and the armor wall buy first sells
// a level 1 vest, then level 2 and level 3 as usual (and gold, when the match
// has it). The game's own purchase code does the selling; we only add what it
// misses: a price, a title, the right chalk color and a HUD without armor.
//
// Started by the main file, cursed_starting_loadout.gsc. Steps aside when Cursed
// Reimagined is on: it has its own start without armor.
//
// How (all confirmed in-game with the armor_wallbuy_diag test build):
//  1. Vest:   taken away after each spawn, until the player buys one.
//  2. Prices: the game's price list has no level 1, so we add it, and level 2
//             gets our own price.
//  3. Title:  the wall gets the text of the level 1 vest pickup. The file
//             lua/cursed_starting_loadout_armor_title_post.lua turns that into
//             "Level I Armor Vest" on the screen.
//  4. Chalk:  blue, purple, orange, and gold when gold is for sale.
//  5. HUD:    the armor plates are hidden while the player owns no vest.
//
// "Vest level" is the game's player.platecarrierlevel: 0 none, 1, 2 or 3. Gold is
// level 3 plus a flag of its own.
//
// Keep local variables out of loops that wait, and never change one inside a
// foreach: they can come back undefined (see docs/DEVLOG.md). That is why some
// values live in level.csl_ / self.csl_ fields here.

#using scripts\common\callbacks;
#using scripts\common\utility;
#using scripts\mp\armor;
#using scripts\mp\interaction;
#using custom_scripts\cursed_starting_loadout_debug_log;

#namespace csl_armor;

// Called once by init() in the main file, in the Cursed modes only.
function start()
{
    // SETTINGS
    level.csl_level_1_vest_price = 2500;    // the game itself has no level 1 price
    level.csl_level_2_vest_price = 5000;    // the game's price is 4000; level 3 stays 10000

    // CONSTANTS (set once here and never changed)
    level.csl_near_wall_distance = 1000;                 // about 25 m
    level.csl_seconds_between_wall_checks = 5;
    level.csl_max_seconds_waiting_for_prices = 60;
    level.csl_max_looks_per_wall = 30;                   // stop changing a wall's look after this many times
    level.csl_max_frames_waiting_to_step_aside = 10;     // how long Cursed Reimagined gets to show up

    level thread csl_start_unless_cursed_reimagined_is_on();
}

function private csl_start_unless_cursed_reimagined_is_on()
{
    for ( frame = 0; frame < level.csl_max_frames_waiting_to_step_aside && !csl_is_cursed_reimagined_on(); frame++ )
    {
        waitframe();
    }
    if ( csl_is_cursed_reimagined_on() )
    {
        csl_debug_log::add_line( "ARMOR Cursed Reimagined is on, it has its own start without armor" );
        return;
    }
    csl_debug_log::add_line( "ARMOR start without a vest" );

    level callback::add( #"player_spawned", &csl_on_player_spawned );
    level callback::add( "wallbuy_armor_purchased", &csl_on_armor_purchased );
    level thread csl_set_vest_prices();
    level thread csl_add_level_1_title_to_all_walls();
    level thread csl_keep_wall_look_right();

    // Players who spawned while we waited.
    foreach ( player in level.players )
    {
        if ( isdefined( player ) )
        {
            player csl_on_player_spawned();
        }
    }
}

// level.cursed_revive: set by Cursed Reimagined when the match loads.
// level.cursed_1911_build_hooked: set a little later, also in older versions.
function private csl_is_cursed_reimagined_on()
{
    return isdefined( level.cursed_revive ) || istrue( level.cursed_1911_build_hooked );
}

// ---------------------------------------------------------------------
// 1. No vest until the player buys one
// ---------------------------------------------------------------------

// self = player. Runs at every spawn.
function private csl_on_player_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    if ( !istrue( self.csl_armor_threads_running ) )
    {
        self.csl_armor_threads_running = 1;
        self thread csl_send_vest_number_for_wall();
        self thread csl_hide_hud_armor_without_vest();
    }
    if ( csl_is_loading_saved_round() )
    {
        self.csl_has_earned_vest = 1;    // the player gets the saved vest back
        csl_debug_log::add_line( "ARMOR saved round load, vest left alone" );
        return;
    }
    self thread csl_take_unearned_vest();
}

// True while a saved game is being loaded.
function private csl_is_loading_saved_round()
{
    return utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) );
}

// The game hands out the starting armor a few frames after the spawn, and may do
// it again before round 1. Until the round starts, take it away each time.
// "begin_round_logic": the game's flag for "round 1 has started".
function private csl_take_unearned_vest()
{
    self notify( #"csl_take_unearned_vest" );    // stop the one of an earlier spawn
    self endon( #"csl_take_unearned_vest" );
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    while ( !level utility::flag( "begin_round_logic" ) )
    {
        self csl_take_vest_if_unearned();
        wait 0.1;
    }
    wait 1;
    self csl_take_vest_if_unearned();
}

// Also after a respawn without a vest: the game then gives armor points and
// plates again, but no vest.
function private csl_take_vest_if_unearned()
{
    if ( !isdefined( self.platecarrierlevel ) )
    {
        return;    // no armor handed out yet
    }
    // Gold bought with the gold-only relic can leave the vest level at 0.
    if ( istrue( self.csl_has_earned_vest ) && ( self.platecarrierlevel > 0 || self csl_has_gold_vest() ) )
    {
        return;
    }
    if ( self.platecarrierlevel == 0 && ( self.armorhealth ?? 0 ) == 0 )
    {
        return;    // nothing to take
    }
    csl_debug_log::add_line( "ARMOR take vest of " + csl_debug_log::to_text( self.name ) + ", level=" + self.platecarrierlevel + " points=" + csl_debug_log::to_text( self.armorhealth ) );
    self.platecarrierlevel = 0;
    self.maxarmorhealth = 0;
    self setclientomnvar( "ui_armor_current_level", 0 );    // the vest number the HUD gets
    self armor::setarmorhealth( 0, 1, 1 );
    self armor::external_setarmorplates( 0 );               // the plates the player carries
}

// The game's "wallbuy_armor_purchased" callback. self = the player who bought.
function private csl_on_armor_purchased( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    self.csl_has_earned_vest = 1;
    csl_debug_log::add_line( "ARMOR " + csl_debug_log::to_text( self.name ) + " bought level " + csl_debug_log::to_text( params.armor_level ) + " for " + csl_debug_log::to_text( params.cost ) );
}

// ---------------------------------------------------------------------
// 2. The prices of level 1 and 2
// ---------------------------------------------------------------------

// level.var_139e91e252a2df0c (hashed name): the game's armor price list, one
// entry per vest level. The wall buy reads entry [ vest level + 1 ].costbase.
// Level 1 is missing there. The level 2 entry comes from the game's data, so we
// put a new entry in its place instead of writing into that data.
function private csl_set_vest_prices()
{
    level endon( #"game_ended" );
    for ( second = 0; second < level.csl_max_seconds_waiting_for_prices && !isdefined( level.var_139e91e252a2df0c ); second++ )
    {
        wait 1;
    }
    if ( !isdefined( level.var_139e91e252a2df0c ) )
    {
        csl_debug_log::add_line( "ARMOR price list never appeared, our prices are not set" );
        return;
    }
    csl_set_vest_price( 1, level.csl_level_1_vest_price );
    csl_set_vest_price( 2, level.csl_level_2_vest_price );
}

// costbase: the price to buy this level. costrefill: the price to repair it,
// kept as the game has it (level 1 has none, so it gets the same price).
function private csl_set_vest_price( vest_level, price )
{
    game_entry = level.var_139e91e252a2df0c[ vest_level ];
    our_entry = spawnstruct();
    our_entry.armorlevel = vest_level;
    our_entry.costbase = price;
    our_entry.costrefill = isdefined( game_entry ) ? game_entry.costrefill : price;
    level.var_139e91e252a2df0c[ vest_level ] = our_entry;
    csl_debug_log::add_line( "ARMOR level " + vest_level + " costs " + price + ", the game's price was " + csl_debug_log::to_text( isdefined( game_entry ) ? game_entry.costbase : undefined ) );
}

// ---------------------------------------------------------------------
// 3. The title of level 1
// ---------------------------------------------------------------------

// The game has the titles "Level II Armor Vest" and "Level III Armor Vest", but
// no "Level I": a player without a vest would read "Level II". So we wrap the
// text function of every armor wall.
function private csl_add_level_1_title_to_all_walls()
{
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    for ( ;; )
    {
        // Again every few seconds: walls can appear later in the match.
        foreach ( armor_wall in csl_find_armor_walls() )
        {
            csl_wrap_wall_text( armor_wall );
        }
        wait level.csl_seconds_between_wall_checks;
    }
}

// level.interacts: the game's list of everything you can interact with.
function private csl_find_armor_walls()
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

// interact_hint_callback: the wall's text function, the game's or another mod's.
function private csl_wrap_wall_text( armor_wall )
{
    if ( isdefined( armor_wall.csl_previous_wall_text ) || !isfunction( armor_wall.interact_hint_callback ) )
    {
        return;
    }
    armor_wall.csl_previous_wall_text = armor_wall.interact_hint_callback;
    armor_wall interaction::set_interact_hint_callback( &csl_wall_text );
    csl_debug_log::add_line( "ARMOR wall text wrapped" );
}

// Returns the struct with everything the purchase prompt shows.
function private csl_wall_text( armor_wall, player )
{
    wall_text = [[ armor_wall.csl_previous_wall_text ]]( armor_wall, player );
    if ( !isdefined( wall_text ) || !isdefined( wall_text.title ) || !isplayer( player ) || !isdefined( player.platecarrierlevel ) )
    {
        return wall_text;
    }
    if ( player.platecarrierlevel != 0 || csl_is_gold_only_relic_on() )
    {
        return wall_text;    // the game's own titles for level 2, 3 and gold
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
function private csl_send_vest_number_for_wall()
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
        self.csl_wanted_vest_number = self csl_is_near_a_wall() ? self csl_vest_number_near_wall() : self csl_real_vest_number();
        if ( self getclientomnvar( "ui_armor_current_level" ) != self.csl_wanted_vest_number )
        {
            self setclientomnvar( "ui_armor_current_level", self.csl_wanted_vest_number );
        }
    }
}

function private csl_vest_number_near_wall()
{
    if ( csl_is_gold_only_relic_on() )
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
function private csl_real_vest_number()
{
    if ( csl_is_gold_only_relic_on() && !self csl_has_gold_vest() )
    {
        return 0;
    }
    return self.platecarrierlevel;
}

function private csl_is_near_a_wall()
{
    foreach ( armor_wall in csl_find_armor_walls() )
    {
        if ( distance2d( self.origin, armor_wall.origin ) < level.csl_near_wall_distance )
        {
            return true;
        }
    }
    return false;
}

// "universal" is the wall's normal look, where the game picks the drawing.
function private csl_keep_wall_look_right()
{
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 2;
    for ( ;; )
    {
        csl_set_wall_look( csl_is_orange_needed() ? "orange" : "universal" );
        wait 0.25;
    }
}

// The wall's look is the same for all players, unlike the number. Orange only
// while the wall sells level 3, or after level 3 in a match without gold.
function private csl_is_orange_needed()
{
    if ( csl_is_gold_only_relic_on() || !csl_everybody_has_vest_level( 2 ) )
    {
        return false;
    }
    // level.zm_relic_tier: 0 without relics. From 1 on, the wall sells gold after level 3.
    return ( level.zm_relic_tier ?? 0 ) < 1 || !csl_everybody_has_vest_level( 3 );
}

// Reads what the wall shows now instead of remembering what we set: the
// gold-only relic sets "orange" by itself.
function private csl_set_wall_look( look )
{
    foreach ( armor_wall in csl_find_armor_walls() )
    {
        if ( armor_wall getscriptablepartstate( "wallbuy" ) == look )
        {
            continue;
        }
        // A stop, in case reading the look ever fails: never set it endlessly.
        armor_wall.csl_looks_set = ( armor_wall.csl_looks_set ?? 0 ) + 1;
        if ( armor_wall.csl_looks_set > level.csl_max_looks_per_wall )
        {
            continue;
        }
        csl_debug_log::add_line( "ARMOR wall look " + look );
        armor_wall setscriptablepartstate( "wallbuy", look );
    }
}

// No local variable here, only "return" from inside the loop (see the top).
function private csl_everybody_has_vest_level( vest_level )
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
function private csl_has_gold_vest()
{
    return istrue( self.var_a1faa64d8c07872e );
}

// level.zm_mode_modifiers.var_2dc492758425fa76 (hashed name): true while the
// relic that takes all armor except gold is on.
function private csl_is_gold_only_relic_on()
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
function private csl_hide_hud_armor_without_vest()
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
        if ( csl_is_gold_only_relic_on() )
        {
            self.csl_hud_armor_shown = undefined;    // the relic does it; decide again when it ends
            continue;
        }
        self.csl_wanted_hud_armor = self.platecarrierlevel > 0 ? 1 : 0;
        if ( isdefined( self.csl_hud_armor_shown ) && self.csl_hud_armor_shown == self.csl_wanted_hud_armor )
        {
            continue;
        }
        self.csl_hud_armor_shown = self.csl_wanted_hud_armor;
        self csl_show_hud_armor( self.csl_wanted_hud_armor );
    }
}

function private csl_show_hud_armor( is_shown )
{
    self setclientomnvar( "ui_show_armor_global", is_shown );
    toggle = spawnstruct();
    toggle.player = self;
    toggle.activate = is_shown;
    self callback::callback( "toggle_squad_armor", toggle );
    csl_debug_log::add_line( "ARMOR plates on the HUD of " + csl_debug_log::to_text( self.name ) + " shown=" + is_shown );
}
