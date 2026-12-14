// Test Essence: a test tool, not part of Cursed Vanilla Plus.
// In the Cursed modes every player gets a lot of Essence once, when round 1
// starts, to check prices without playing for it. It changes nothing else.
// Deploy with: .\deploy.ps1 -TestEssence
//
// Everything this tool adds starts with te_.

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\currency;

#namespace test_essence;

function private autoexec __init__system__()
{
    system::register( #"test_essence", undefined, &init, undefined );
}

function init()
{
    // SETTINGS
    level.te_essence = 900000;    // the game's own maximum is 999999

    if ( te_is_cursed_mode() )
    {
        level callback::add( #"player_spawned", &te_on_player_spawned );
    }
}

// Cursed, Cursed Survival and Mister Peeks Mayhem.
function private te_is_cursed_mode()
{
    mode = game_utility::getgametype();
    return mode == "zm_rb_r_mod" || mode == "zm_rb_r_mod_survival" || mode == "zm_rb_rh_mod";
}

// self = player. Runs at every spawn.
function private te_on_player_spawned( params )
{
    if ( !isplayer( self ) || istrue( self.te_got_essence ) )
    {
        return;
    }
    self.te_got_essence = 1;
    self thread te_give_essence();
}

// "begin_round_logic": the game's flag for "round 1 has started". Earlier, the
// game could still set the starting Essence over ours.
function private te_give_essence()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 1;
    self currency::add_currency_amount( #"essence", level.te_essence, #"test_essence" );
}
