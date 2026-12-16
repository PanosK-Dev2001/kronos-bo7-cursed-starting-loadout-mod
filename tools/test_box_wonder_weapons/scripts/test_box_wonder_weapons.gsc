// Test Box Wonder Weapons: a test tool, not part of Cursed Vanilla Plus.
// In the Cursed modes every spin of the Mystery Box takes the Wonder Weapon
// branch, so a test does not wait for luck. Which Wonder Weapon list that branch
// uses is still decided by the game's switch (and so by our mod): with it on,
// the general list (Ray Gun ...); with it off, the map's own list.
// Deploy with: .\deploy.ps1 -TestBox
//
// How (public copy of the game's scripts, magicbox.gsc): each spin rolls 0 to 100
// against level.s_magicbox_scaling.var_e706c54ff9d8cadc (hashed name), one entry
// per range of rounds with supportchance, equipmentchance and ultrachance (the
// Wonder Weapons). Support 0, equipment 0 and Wonder Weapons 100 means every
// roll lands on the Wonder Weapons.
//
// Everything this tool adds starts with tb_.

#using scripts\common\system;
#using scripts\mp\common\utility\game_utility;

#namespace test_box_wonder_weapons;

function private autoexec __init__system__()
{
    system::register( #"test_box_wonder_weapons", undefined, &init, undefined );
}

function init()
{
    // SETTINGS
    level.tb_wonder_weapon_chance = 100;

    if ( tb_is_cursed_mode() )
    {
        level thread tb_keep_wonder_weapon_chance();
    }
}

// Cursed, Cursed Survival and Mister Peeks Mayhem.
function private tb_is_cursed_mode()
{
    mode = game_utility::getgametype();
    return mode == "zm_rb_r_mod" || mode == "zm_rb_r_mod_survival" || mode == "zm_rb_rh_mod";
}

// Every second, the whole match: the box's chance table may be read late.
function private tb_keep_wonder_weapon_chance()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( isdefined( level.s_magicbox_scaling ) && isarray( level.s_magicbox_scaling.var_e706c54ff9d8cadc ) )
        {
            foreach ( chances in level.s_magicbox_scaling.var_e706c54ff9d8cadc )
            {
                chances.supportchance = 0;
                chances.equipmentchance = 0;
                chances.ultrachance = level.tb_wonder_weapon_chance;
            }
        }
        wait 1;
    }
}
