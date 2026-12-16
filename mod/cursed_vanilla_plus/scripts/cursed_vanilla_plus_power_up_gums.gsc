// Cursed Vanilla Plus: GobbleGums that give a power-up drop it in front of you.
// In Black Ops 7 these GobbleGums start their power-up at once. In Black Ops 6 the
// power-up dropped in front of you, and you picked it up when you wanted.
//
// How (public copy of the game's scripts, bgb.gsc, bgb_zm.gsc and one file per
// GobbleGum):
//  - Each GobbleGum is an entry in level.bgb[ "<name>" ]. Its field
//    var_eeaed1eb223197cd (hashed name) is the function the game runs on the player
//    each time it is used: for Kill Joy, "start Insta-Kill".
//  - The game still has the drop of Black Ops 6, the shared function
//    "bgb" / hash_6a2d092be9b7041e (power-up, place, safe), which Reign Drops uses.
//    With no place and "safe" on, it tries a spot about 100 units in front of the
//    player, then spots nearby, and starts the power-up at once if none is safe.
//  - We put our own function in the GobbleGum's entry. It calls that drop. The
//    game's function is kept, and used if the drop is missing.
//
// Seen in a match (2026-12-15): Kill Joy dropped Insta-Kill about a second after
// use (the game looks for a safe spot first). Not every GobbleGum's entry exists
// when the match starts: Who's Keeping Score and Power Keg came later. So we look
// every second, the whole match, and change each one as soon as it is there.
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\callbacks;
#using scripts\common\utility;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_power_up_gums;

// Called once by init() in the main file, in the Cursed modes only.
function start()
{
    if ( !istrue( level.cvp_power_up_gums_drop_in_front ) )
    {
        return;
    }
    // CONSTANTS (set once here and never changed)
    level.cvp_seconds_between_gum_checks = 1;
    level.cvp_game_gum_use = [];    // the game's own use function of each GobbleGum we changed, by name
    level.cvp_gum_left_alone = [];    // GobbleGums something else changed after us, by name: 1 once logged

    level thread cvp_keep_power_up_gums_changed();
    // For the log: the game calls this after every GobbleGum it starts.
    level callback::add( "on_gobblegum_activated", &cvp_on_gum_used );
}

// Every second, the whole match: changes each of the six GobbleGums whose entry
// is there and doesn't hold our function yet.
function private cvp_keep_power_up_gums_changed()
{
    level endon( #"game_ended" );
    cvp_debug_log::add_line( "GUMS at the start: kill_joy=" + cvp_gum_exists( "kill_joy" )
        + " whos_keeping_score=" + cvp_gum_exists( "whos_keeping_score" )
        + " cache_back=" + cvp_gum_exists( "cache_back" )
        + " on_the_house=" + cvp_gum_exists( "on_the_house" )
        + " power_keg=" + cvp_gum_exists( "power_keg" )
        + " immolation_liquidation=" + cvp_gum_exists( "immolation_liquidation" ) );
    while ( true )
    {
        // "bgb" / hash_6a2d092be9b7041e (hashed name): the game's "drop this power-up" function.
        // Kept in a level field, never in a local variable (see docs/NOTES.md).
        if ( !isfunction( level.cvp_gum_drop_power_up ) )
        {
            level.cvp_gum_drop_power_up = utility::getsharedfunc( #"bgb", #"hash_6a2d092be9b7041e" );
        }
        // Without the drop, the GobbleGums stay as the game made them.
        if ( isfunction( level.cvp_gum_drop_power_up ) )
        {
            cvp_change_gum_if_there( "kill_joy", &cvp_use_kill_joy );
            cvp_change_gum_if_there( "whos_keeping_score", &cvp_use_whos_keeping_score );
            cvp_change_gum_if_there( "cache_back", &cvp_use_cache_back );
            cvp_change_gum_if_there( "on_the_house", &cvp_use_on_the_house );
            cvp_change_gum_if_there( "power_keg", &cvp_use_power_keg );
            cvp_change_gum_if_there( "immolation_liquidation", &cvp_use_immolation_liquidation );
        }
        wait level.cvp_seconds_between_gum_checks;
    }
}

// level.bgb[ name ].var_eeaed1eb223197cd (hashed name): what the GobbleGum does when used.
function private cvp_gum_exists( gum_name )
{
    return isdefined( level.bgb ) && isdefined( level.bgb[ gum_name ] ) && isfunction( level.bgb[ gum_name ].var_eeaed1eb223197cd );
}

// Keeps the game's use function of the GobbleGum and puts ours in its place, if
// the entry is there and still holds the game's own function.
// Something else may put its own function there later: the Z-Tron arcade game
// (ztron_gobblegums.gsc) changes every GobbleGum when its game resets. Then we
// leave it alone, so that game keeps working.
function private cvp_change_gum_if_there( gum_name, our_use )
{
    if ( !cvp_gum_exists( gum_name ) || level.bgb[ gum_name ].var_eeaed1eb223197cd == our_use )
    {
        return;
    }
    if ( isdefined( level.cvp_game_gum_use[ gum_name ] ) && level.bgb[ gum_name ].var_eeaed1eb223197cd != level.cvp_game_gum_use[ gum_name ] )
    {
        if ( !istrue( level.cvp_gum_left_alone[ gum_name ] ) )
        {
            level.cvp_gum_left_alone[ gum_name ] = 1;
            cvp_debug_log::add_line( "GUMS " + gum_name + " got another function from the game (Z-Tron?), left alone" );
        }
        return;
    }
    level.cvp_game_gum_use[ gum_name ] = level.bgb[ gum_name ].var_eeaed1eb223197cd;
    level.bgb[ gum_name ].var_eeaed1eb223197cd = our_use;
    cvp_debug_log::add_line( "GUMS " + gum_name + " now drops its power-up" );
}

// ---------------------------------------------------------------------
// The use functions: one per GobbleGum, because the game calls them without a name.
// self = the player. Power-up names are the game's own.
// ---------------------------------------------------------------------

function private cvp_use_kill_joy()
{
    self cvp_drop_power_up( "kill_joy", "insta_kill" );
}

function private cvp_use_whos_keeping_score()
{
    self cvp_drop_power_up( "whos_keeping_score", "double_points" );
}

function private cvp_use_cache_back()
{
    self cvp_drop_power_up( "cache_back", "full_ammo" );
}

function private cvp_use_on_the_house()
{
    self cvp_drop_power_up( "on_the_house", "free_perk" );
}

function private cvp_use_power_keg()
{
    self cvp_drop_power_up( "power_keg", "full_power" );
}

function private cvp_use_immolation_liquidation()
{
    self cvp_drop_power_up( "immolation_liquidation", "fire_sale" );
}

function private cvp_drop_power_up( gum_name, power_up )
{
    if ( isfunction( level.cvp_gum_drop_power_up ) )
    {
        // No place given, "safe" on: in front of the player, or at once if no spot is safe.
        self [[ level.cvp_gum_drop_power_up ]]( power_up, undefined, 1 );
        cvp_debug_log::add_line( "GUMS " + cvp_debug_log::to_text( self.name ) + " used " + gum_name + ": " + power_up + " dropped (or started, if no safe spot)" );
        return;
    }
    // Never lose a GobbleGum: the game's own use.
    if ( isfunction( level.cvp_game_gum_use[ gum_name ] ) )
    {
        self [[ level.cvp_game_gum_use[ gum_name ] ]]();
    }
}

// For the log: every GobbleGum the game starts. self = the player, params.name = the GobbleGum.
function private cvp_on_gum_used( params )
{
    shown_name = "(a hash, not text)";
    if ( isstring( params.name ) )
    {
        shown_name = params.name;
    }
    cvp_debug_log::add_line( "GUMS game started a GobbleGum: " + shown_name );
}
