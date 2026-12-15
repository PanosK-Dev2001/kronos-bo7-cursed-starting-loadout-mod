// Cursed Vanilla Plus: GobbleGums that give a power-up drop it in front of you.
// In Black Ops 7 these GobbleGums start their power-up at once. In Black Ops 6 the
// power-up dropped in front of you, and you picked it up when you wanted.
//
// How (public copy of the game's scripts, bgb.gsc, bgb_zm.gsc and one file per
// GobbleGum; not yet seen in a match):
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
// STEP 1 (now): Kill Joy only. The log also says which of the six exist.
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
    level.cvp_max_seconds_waiting_for_gums = 60;
    level.cvp_game_gum_use = [];    // the game's own use function of each GobbleGum we change, by name

    level thread cvp_change_power_up_gums();
}

// Waits for the GobbleGum entries, logs which of the six exist, then changes them.
function private cvp_change_power_up_gums()
{
    level endon( #"game_ended" );
    for ( second = 0; second < level.cvp_max_seconds_waiting_for_gums && !cvp_gum_exists( "kill_joy" ); second++ )
    {
        wait 1;
    }
    // "bgb" / hash_6a2d092be9b7041e (hashed name): the game's "drop this power-up" function.
    // Kept in a level field, never in a local variable (see docs/NOTES.md).
    level.cvp_gum_drop_power_up = utility::getsharedfunc( #"bgb", #"hash_6a2d092be9b7041e" );
    cvp_debug_log::add_line( "GUMS drop function there=" + isfunction( level.cvp_gum_drop_power_up )
        + ", kill_joy=" + cvp_gum_exists( "kill_joy" )
        + " whos_keeping_score=" + cvp_gum_exists( "whos_keeping_score" )
        + " cache_back=" + cvp_gum_exists( "cache_back" )
        + " on_the_house=" + cvp_gum_exists( "on_the_house" )
        + " power_keg=" + cvp_gum_exists( "power_keg" )
        + " immolation_liquidation=" + cvp_gum_exists( "immolation_liquidation" )
        + " reign_drops=" + cvp_gum_exists( "reign_drops" ) );
    if ( !isfunction( level.cvp_gum_drop_power_up ) )
    {
        cvp_debug_log::add_line( "GUMS the drop function is missing, the GobbleGums stay as they are" );
        return;
    }
    cvp_change_gum( "kill_joy", &cvp_use_kill_joy );
    // DIAGNOSTIC: the game calls this after every GobbleGum it starts.
    level callback::add( "on_gobblegum_activated", &cvp_on_gum_used );
}

// level.bgb[ name ].var_eeaed1eb223197cd (hashed name): what the GobbleGum does when used.
function private cvp_gum_exists( gum_name )
{
    return isdefined( level.bgb ) && isdefined( level.bgb[ gum_name ] ) && isfunction( level.bgb[ gum_name ].var_eeaed1eb223197cd );
}

// Keeps the game's use function of the GobbleGum and puts ours in its place.
function private cvp_change_gum( gum_name, our_use )
{
    if ( !cvp_gum_exists( gum_name ) )
    {
        cvp_debug_log::add_line( "GUMS " + gum_name + " not found, not changed" );
        return;
    }
    level.cvp_game_gum_use[ gum_name ] = level.bgb[ gum_name ].var_eeaed1eb223197cd;
    level.bgb[ gum_name ].var_eeaed1eb223197cd = our_use;
    cvp_debug_log::add_line( "GUMS " + gum_name + " now drops its power-up" );
}

// ---------------------------------------------------------------------
// The use functions: one per GobbleGum, because the game calls them without a name.
// self = the player.
// ---------------------------------------------------------------------

function private cvp_use_kill_joy()
{
    cvp_debug_log::add_line( "GUMS our Kill Joy function runs" );
    self cvp_drop_power_up( "kill_joy", "insta_kill" );
}

// power_up: the game's name of the power-up ("insta_kill", "double_points", ...).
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

// DIAGNOSTIC (step 1): logs every GobbleGum the game starts, and whether the Kill Joy
// entry still holds our function. self = the player, params.name = the GobbleGum.
function private cvp_on_gum_used( params )
{
    name = params.name;
    shown_name = "(a hash, not text)";
    if ( isstring( name ) )
    {
        shown_name = name;
    }
    cvp_debug_log::add_line( "GUMS game started a GobbleGum: " + shown_name
        + ", kill_joy as text=" + ( name === "kill_joy" ) + " as hash=" + ( name === #"kill_joy" )
        + ", kill_joy entry still ours=" + ( level.bgb[ "kill_joy" ].var_eeaed1eb223197cd == &cvp_use_kill_joy ) );
}
