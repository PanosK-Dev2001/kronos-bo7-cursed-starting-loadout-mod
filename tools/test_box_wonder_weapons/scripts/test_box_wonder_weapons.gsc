// Test Box Wonder Weapons: a test tool, not part of Cursed Vanilla Plus.
// In every Zombies mode every spin of the Mystery Box asks for the map's own
// Wonder Weapon, so a test does not wait for luck.
// Deploy with: .\deploy.ps1 -TestBox
//
// How (public copy of the game's scripts, magicbox.gsc): after the roll, the box
// takes a forced item when level.var_a28a6b70b096f4e5 (hashed name) holds an item
// name, and adds "itemspawnentry:" in front. The game's training course uses the
// same field. The forced item still goes through the box's own checks: when that
// Wonder Weapon is at its limit, or the player already holds it, the box rolls
// again from the normal weapons. So this tool shows whether the limit lets the
// map's own Wonder Weapon out. It does not test the switch our mod turns off
// (seen working on its own, Mantis, 2026-12-16).
//
// Each map's entry is "zm_sat_item_weapon_ww_<map>": the compiler gives the same
// hashes the map scripts use.
//
// In Survival (a gametype with "survival" in its name) it does something else: our
// mod keeps the map's own Wonder Weapon out there, and forcing it would go past
// that. So there every spin takes the Wonder Weapon roll instead: the box's chance
// table (level.s_magicbox_scaling.var_e706c54ff9d8cadc, hashed name) gets support 0,
// equipment 0 and Wonder Weapons 100. Then only Ray Guns should come out.
// Survival with Mister Peeks Mayhem is like the other modes for our mod (the map's own
// one can come out), so there the tool forces it too. Mayhem in Survival is a rule:
// level.gametypebundle.var_2a42ba6a1a4e260d (hashed name), read every second.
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
    if ( !tb_is_zombies_mode() )
    {
        return;
    }
    level thread tb_set_the_box();
}

// Every Zombies gametype has zm_ in its name (zm_rb is the standard mode).
function private tb_is_zombies_mode()
{
    mode = game_utility::getgametype();
    return isstring( mode ) && issubstr( mode, "zm_" );
}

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
function private tb_set_the_box()
{
    level endon( #"game_ended" );
    while ( true )
    {
        is_mayhem = isdefined( level.gametypebundle ) && istrue( level.gametypebundle.var_2a42ba6a1a4e260d );
        if ( issubstr( game_utility::getgametype(), "survival" ) && !is_mayhem )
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
