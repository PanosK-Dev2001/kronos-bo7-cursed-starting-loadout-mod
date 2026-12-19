// Cursed Vanilla Plus (up to v0.3: Cursed Starting Loadout)
// In Cursed, Cursed Survival and Mister Peeks Mayhem the game forces the 1911
// and the knife. This mod hands out the pistol and melee picked in the pregame
// Zombies loadout instead, with the player's full Zombie Build (all
// attachments, even when Cursed Reimagined's "Zombie Builds = PaP" option is on).
// You also start without an armor vest (a file of its own, see init()).
// In every Zombies mode (see init()): weapons picked up from the ground use your
// Zombie Build, the map's Wonder Weapon is in the Mystery Box, GobbleGums drop
// their power-up in front of you, and the HUD changes. Multiplayer is untouched.
//
// How (all confirmed in-game with the starting_loadout_diag test build):
//  1. At spawn the game calls its "loadout built" callback with the player's
//     loadout (starting weapon + melee). We remember the pistol / melee pick.
//  2. ~1 s after spawn the game builds the 1911 and the knife to hand them
//     out. Every weapon build goes through the game's "add base attachments"
//     hook. Ours sits on top of Cursed Reimagined's, sees those two requests
//     first and returns the picked weapon (with its Zombie Build) instead.
//  3. Nothing found / anything fails: the request continues down the chain
//     unchanged, so the worst case is the normal 1911 / knife.
// Debug log: cod25/kronos/cursed_vanilla_plus/debug_<mode>.json, written
// by the second file, cursed_vanilla_plus_debug_log.gsc.
//
// Naming: everything this mod adds starts with cvp_ (Cursed Vanilla Plus)
// so it never clashes with the game or other mods. Names without cvp_ belong
// to the game, Kronos or Cursed Reimagined and are explained where used.

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\weaponmetadata;
#using custom_scripts\cursed_vanilla_plus_debug_log;    // our second file (Kronos names every mod script custom_scripts\<file>)
#using custom_scripts\cursed_vanilla_plus_armor;        // our third file: start without an armor vest
#using custom_scripts\cursed_vanilla_plus_ammo_prices;  // our fourth file: prices at the ammo crate
#using custom_scripts\cursed_vanilla_plus_pack_a_punch_fix;    // our fifth file: no second gun from the Pack-a-Punch machine
#using custom_scripts\cursed_vanilla_plus_melee_essence;    // our sixth file: 150 Essence for a critical melee kill
#using custom_scripts\cursed_vanilla_plus_power_up_gums;    // our seventh file: power-up GobbleGums drop it in front of you
#using custom_scripts\cursed_vanilla_plus_weapon_pickup_builds;    // our eighth file: weapons picked up from the ground use your Zombie Build
#using custom_scripts\cursed_vanilla_plus_box_wonder_weapons;    // our ninth file: the map's Wonder Weapon in the Mystery Box from the start
#using custom_scripts\cursed_vanilla_plus_bo6_build_reticles;    // our tenth file: the reticles of your BO6 Zombie Builds
#using custom_scripts\cursed_vanilla_plus_rogue_run_unlocks;    // our eleventh file: every permanent upgrade of Rogue Run

#namespace cursed_vanilla_plus;

function private autoexec __init__system__()
{
    system::register( #"cursed_vanilla_plus", undefined, &init, undefined );
}

function init()
{
    // SETTINGS
    level.cvp_debug = 1;    // 1 = write cod25/kronos/cursed_vanilla_plus/debug_<mode>.json
    level.cvp_self_revive_icon_on_portrait = 1;    // 1 = the self-revive icon sits on the character portrait, 0 = next to the armor plates
    level.cvp_show_only_area_name = 1;    // 1 = hide the compass and show the name of an area when you enter it, 0 = the normal compass
    level.cvp_bright_weapon_slot_numerals = 1;    // 1 = the Roman numeral boxes I and II beside the ammo get the bright colour piece box III has, 0 = as the game draws them
    level.cvp_critical_melee_kill_essence = 150;    // Essence for a critical melee kill (before Double Points); Cursed gives 130 like any melee kill
    level.cvp_power_up_gums_drop_in_front = 1;    // 1 = GobbleGums like Kill Joy drop their power-up in front of you (as in BO6), 0 = it starts at once
    level.cvp_picked_up_weapons_use_zombie_build = 1;    // 1 = a weapon you pick up from the ground comes with your Zombie Build
    level.cvp_bo6_build_reticles = 1;    // 1 = BO6 weapons from the box, walls and ground get the reticle of your Zombie Build, 0 = the optic's normal one
    level.cvp_bo6_starting_weapon_reticle = 1;    // 1 = also the BO6 weapon you start with, some seconds into the match (needs the line above), 0 = only after you drop it and pick it up
    level.cvp_box_map_wonder_weapons = 1;    // 1 = the Mystery Box can give the map's own Wonder Weapon before its quest is done
    level.cvp_box_survival_only_ray_guns = 1;    // 1 = in Survival the box keeps the map's own Wonder Weapon out: Ray Gun and Ray Gun Mark II only (not with Mister Peeks Mayhem)
    level.cvp_box_same_weapons_as_standard = 1;    // 1 = in Cursed the box gives the same weapons as in the standard mode (Cursed adds the Ballistic Knife)
    level.cvp_rogue_run_all_upgrades = 1;    // 1 = in Rogue Run you own all eight permanent upgrades from the first match

    // CONSTANTS (GSC has no const keyword: these are set once here and never changed)
    // Gametypes the mod runs in (internal mode names, confirmed in-game).
    level.cvp_mode_cursed = "zm_rb_r_mod";
    level.cvp_mode_cursed_survival = "zm_rb_r_mod_survival";
    level.cvp_mode_mister_peeks_mayhem = "zm_rb_rh_mod";
    level.cvp_mode_standard = "zm_rb";    // this one and the next: only with an option of the CVP OPTIONS page
    level.cvp_mode_survival = "zm_rb_survival";
    level.cvp_mode_directed = "zm_guided";    // always the game's own HUD, whatever the options say
    level.cvp_mode_rogue_run = "zm_rb_echo";    // the HUD option counts here too, the armor option never
    level.cvp_zombies_mode_marker = "zm_";    // every Zombies gametype has it (zm_rb is the standard mode); Multiplayer ones do not

    // The weapons the Cursed modes force at spawn.
    level.cvp_weapon_1911 = "sat_pi_alcor";
    level.cvp_weapon_knife = "sat_me_knife";

    // Weapon name prefixes: BO7 weapons start with sat_, BO6 weapons with t10_.
    level.cvp_pistol_prefix_bo7 = "sat_pi_";
    level.cvp_pistol_prefix_bo6 = "t10_pi_";
    level.cvp_melee_prefix_bo7 = "sat_me_";
    level.cvp_melee_prefix_bo6 = "t10_me_";
    level.cvp_not_a_pistol = "raygun";    // the Ray Gun is a Wonder Weapon, not a pistol pick
    level.cvp_not_a_melee = "fists";      // bare fists are not a melee pick

    // Timings.
    level.cvp_swap_window_seconds = 5;                       // only the first 1911 / knife within 5 s of spawning is swapped
    level.cvp_max_frames_waiting_for_game_hook = 600;        // how long to wait for the game's add base attachments hook to exist
    level.cvp_max_frames_waiting_for_cursed_reimagined = 10; // short, so without Cursed Reimagined we're still in before the hand-out (~1 s)

    level.cvp_gametype = game_utility::getgametype();
    // The screen parts read these values (dvars: values scripts and screen share).
    // Off first, so no other mode keeps the 1 of an earlier match.
    setdvar( "cvp_self_revive_icon_on_portrait", "0" );
    setdvar( "cvp_show_only_area_name", "0" );
    setdvar( "cvp_bright_weapon_slot_numerals", "0" );
    setdvar( "cvp_our_hud", "0" );
    setdvar( "cvp_game_hud", "0" );
    if ( !cvp_is_zombies_mode() )
    {
        return;
    }
    // The debug log lives in its own file: cursed_vanilla_plus_debug_log.gsc.
    cvp_debug_log::start_if_enabled();
    cvp_debug_log::add_line( "INIT mode=" + level.cvp_gametype );
    // What the player chose on the lobby's CVP OPTIONS page.
    cvp_debug_log::add_line( "CVP OPTIONS: armor=" + cvp_option( "cvpnoarmor" ) + " hud=" + cvp_option( "cvphud" ) );

    // In every Zombies mode (the user's decision, 2026-12-15): weapons picked up
    // from the ground use your full Zombie Build:
    // cursed_vanilla_plus_weapon_pickup_builds.gsc. It builds them with ours.
    level.cvp_build_with_zombie_build_function = &cvp_build_with_zombie_build;
    cvp_weapon_pickup_builds::start();

    // Your BO6 Zombie Builds keep their reticle (the user, 2026-12-18):
    // cursed_vanilla_plus_bo6_build_reticles.gsc.
    cvp_bo6_build_reticles::start();

    // Also in every Zombies mode (the user's decision, 2026-12-16): the map's own
    // Wonder Weapon in the Mystery Box from the start:
    // cursed_vanilla_plus_box_wonder_weapons.gsc.
    cvp_box_wonder_weapons::start();

    // Also in every Zombies mode (the user's decision, 2026-12-17): GobbleGums that
    // give a power-up drop it in front of you: cursed_vanilla_plus_power_up_gums.gsc.
    cvp_power_up_gums::start();

    // And the HUD changes: the area name without the compass, the self-revive icon on
    // the portrait, and the ammo in the weapon circle. Not in every mode, see
    // cvp_shows_our_hud(), and only with the Aetherium theme (the screen parts check that).
    setdvar( "cvp_our_hud", cvp_shows_our_hud() ? "1" : "0" );
    // Directed, and standard, Survival and Rogue Run with the HUD option off: the game's own HUD. This also turns
    // off the hidden empty GobbleGum slots. Only two fixes stay: the place of the
    // START :: EQUIPPED frame and the bright numeral boxes (the user's decision, 2026-12-18).
    if ( cvp_shows_game_hud() )
    {
        setdvar( "cvp_game_hud", "1" );
        level thread cvp_bring_back_game_score_feed();
    }
    setdvar( "cvp_self_revive_icon_on_portrait", level.cvp_self_revive_icon_on_portrait ? "1" : "0" );
    setdvar( "cvp_show_only_area_name", level.cvp_show_only_area_name ? "1" : "0" );
    // With every HUD theme (2026-12-17): the Roman numeral boxes beside the ammo
    // all as bright: lua/cursed_vanilla_plus_weapon_slot_numerals_post.lua.
    setdvar( "cvp_bright_weapon_slot_numerals", level.cvp_bright_weapon_slot_numerals ? "1" : "0" );

    // Rogue Run: every permanent upgrade (the user, 2026-12-19):
    // cursed_vanilla_plus_rogue_run_unlocks.gsc.
    if ( level.cvp_gametype == level.cvp_mode_rogue_run )
    {
        cvp_rogue_run_unlocks::start();
    }

    if ( !cvp_is_cursed_mode() )
    {
        cvp_start_armor_in_standard_modes();
        return;
    }
    level callback::add( #"player_spawned", &cvp_on_player_spawned );
    level thread cvp_hook_loadout_built_callback();
    level thread cvp_hook_add_base_attachments();

    // Start without an armor vest: cursed_vanilla_plus_armor.gsc.
    cvp_armor::start();

    // Our own prices at the ammo crate: cursed_vanilla_plus_ammo_prices.gsc.
    cvp_ammo_prices::start();

    // No second gun from the Pack-a-Punch machine: cursed_vanilla_plus_pack_a_punch_fix.gsc.
    cvp_pack_a_punch_fix::start();

    // 150 Essence for a critical melee kill:
    // cursed_vanilla_plus_melee_essence.gsc.
    cvp_melee_essence::start();

    // The Mystery Box gives the same weapons as in the standard mode:
    // cursed_vanilla_plus_box_wonder_weapons.gsc.
    cvp_box_wonder_weapons::use_standard_weapon_list();


}

function private cvp_is_zombies_mode()
{
    return isstring( level.cvp_gametype ) && issubstr( level.cvp_gametype, level.cvp_zombies_mode_marker );
}

function private cvp_is_standard_or_survival()
{
    return level.cvp_gametype == level.cvp_mode_standard || level.cvp_gametype == level.cvp_mode_survival;
}

// The modes where the HUD option decides: standard, Survival and Rogue Run (the user, 2026-12-19).
function private cvp_hud_option_decides()
{
    return cvp_is_standard_or_survival() || level.cvp_gametype == level.cvp_mode_rogue_run;
}

// Always in the Cursed modes, in standard, Survival and Rogue Run with the HUD option, nowhere else.
function private cvp_shows_our_hud()
{
    if ( cvp_is_cursed_mode() )
    {
        return 1;
    }
    return cvp_hud_option_decides() && cvp_option( "cvphud" ) == "1";
}

// Directed always, whatever the options say (the user, 2026-12-19); standard,
// Survival and Rogue Run with the HUD option off.
function private cvp_shows_game_hud()
{
    if ( level.cvp_gametype == level.cvp_mode_directed )
    {
        return 1;
    }
    return cvp_hud_option_decides() && !cvp_shows_our_hud();
}

// Kills in the middle of the screen again ("+150 Critical Melee Kill").
// level.var_f5062c36d13e920c (hashed name): 1 turns that text off. The game sets it in
// Cursed only; Kronos (cursedpointshud.gscc) sets it in the other modes too, once, in a
// later step of the match load than ours. So we wait until it has. The other half, the numbers Kronos
// draws beside the player card: lua/cursed_vanilla_plus_score_feed_post.lua.
function private cvp_bring_back_game_score_feed()
{
    level.cvp_frames_waited_for_score_feed = 0;
    while ( !istrue( level.var_f5062c36d13e920c ) )
    {
        if ( level.cvp_frames_waited_for_score_feed >= level.cvp_max_frames_waiting_for_game_hook )
        {
            cvp_debug_log::add_line( "SCORE FEED nobody turned the game's own off" );
            return;
        }
        level.cvp_frames_waited_for_score_feed++;
        waitframe();
    }
    level.var_f5062c36d13e920c = 0;
    cvp_debug_log::add_line( "SCORE FEED the game's own is back, frames waited=" + level.cvp_frames_waited_for_score_feed );
}

// Standard and Survival start without a vest when the player turned the armor option on.
// With the option off, only a saved match whose player has no vest gets the armor part:
// the game's own wall has no price for level 1.
function private cvp_start_armor_in_standard_modes()
{
    if ( !cvp_is_standard_or_survival() )
    {
        return;
    }
    if ( cvp_option( "cvpnoarmor" ) == "1" )
    {
        cvp_armor::start();
        return;
    }
    cvp_armor::start_if_saved_without_vest();
}

// An option of the lobby's CVP OPTIONS page: "1", "0", or "none" when it was never used.
// The menu keeps it as an entry "name=value" in the settings of Kronos's BO6 builds:
// lua/cursed_vanilla_plus_menu_cvp_options_post.lua.
function private cvp_option( name )
{
    for ( index = 0; index < 40; index++ )
    {
        setting_name = index == 0 ? "kronos_bo6_zmb" : "kronos_bo6_zmb" + index;
        foreach ( entry in strtok( getdvar( setting_name, "" ), ";" ) )
        {
            parts = strtok( entry, "=" );
            if ( parts.size == 2 && parts[0] == name )
            {
                return parts[1];
            }
        }
    }
    return "none";
}

function private cvp_is_cursed_mode()
{
    mode = level.cvp_gametype;
    return mode == level.cvp_mode_cursed
        || mode == level.cvp_mode_cursed_survival
        || mode == level.cvp_mode_mister_peeks_mayhem;
}

function private cvp_is_pistol( weapon_name )
{
    if ( !isstring( weapon_name ) || issubstr( weapon_name, level.cvp_not_a_pistol ) )
    {
        return 0;
    }
    return issubstr( weapon_name, level.cvp_pistol_prefix_bo7 ) || issubstr( weapon_name, level.cvp_pistol_prefix_bo6 );
}

function private cvp_is_melee( weapon_name )
{
    if ( !isstring( weapon_name ) || issubstr( weapon_name, level.cvp_not_a_melee ) )
    {
        return 0;
    }
    return issubstr( weapon_name, level.cvp_melee_prefix_bo7 ) || issubstr( weapon_name, level.cvp_melee_prefix_bo6 );
}

// Built weapons and Zombie Build lookups use the weapon name with "_mp" added
// ("sat_pi_alcor" -> "sat_pi_alcor_mp"); the loadout gives names without it.
function private cvp_mp_name( weapon_name )
{
    return weapon_name + "_mp";
}

// ---------------------------------------------------------------------
// 1. Remember the loadout picks
// ---------------------------------------------------------------------

// level.var_1f72e89d9af3c430: the game's "loadout built" callback (hashed name,
// the real one is unknown). Called at spawn with self = the player and the
// player's loadout as its argument. Kronos's BO6 loadout script already uses
// it, so we wrap it: keep the previous function and call it first.
function private cvp_hook_loadout_built_callback()
{
    // Kronos sets the callback from an autoexec: wait so we wrap its function.
    waitframe();
    waitframe();
    level.cvp_previous_loadout_built_callback = level.var_1f72e89d9af3c430;
    level.var_1f72e89d9af3c430 = &cvp_on_loadout_built;
}

// Loadout fields used (the game's names):
//   loadoutPrimary         starting weapon name, e.g. "sat_pi_timir"
//   loadoutTertiary        melee weapon name, e.g. "sat_me_ballisticknife"
//   var_94d0f8ea18599de3   the starting weapon, already built (hashed name)
//   var_9dcef9a8722c3abb   the melee weapon, already built (hashed name)
function private cvp_on_loadout_built( loadout_struct )
{
    previous_callback = level.cvp_previous_loadout_built_callback;
    if ( isfunction( previous_callback ) )
    {
        self [[ previous_callback ]]( loadout_struct );
    }
    if ( !isdefined( loadout_struct ) || !isdefined( self ) || !isplayer( self ) )
    {
        return;
    }

    self.cvp_pistol_name = undefined;
    self.cvp_pistol_loadout_weapon = undefined;
    self.cvp_melee_name = undefined;
    self.cvp_melee_loadout_weapon = undefined;
    if ( cvp_is_pistol( loadout_struct.loadoutPrimary ) )
    {
        self.cvp_pistol_name = loadout_struct.loadoutPrimary;
        self.cvp_pistol_loadout_weapon = loadout_struct.var_94d0f8ea18599de3;
    }
    else
    {
        // Starting weapon is not a pistol: keep the 1911, but with this
        // player's own 1911 Zombie Build (plain 1911 if there is none).
        self.cvp_pistol_name = level.cvp_weapon_1911;
    }
    if ( cvp_is_melee( loadout_struct.loadoutTertiary ) )
    {
        self.cvp_melee_name = loadout_struct.loadoutTertiary;
        self.cvp_melee_loadout_weapon = loadout_struct.var_9dcef9a8722c3abb;
    }
    else
    {
        // No melee pick: keep the knife, with the knife Zombie Build.
        self.cvp_melee_name = level.cvp_weapon_knife;
    }
    cvp_debug_log::add_line( "LOADOUT " + cvp_debug_log::to_text( self.name ) + " primary=" + cvp_debug_log::to_text( loadout_struct.loadoutPrimary ) + " tertiary=" + cvp_debug_log::to_text( loadout_struct.loadoutTertiary ) + " -> pistol=" + cvp_debug_log::to_text( self.cvp_pistol_name ) + " melee=" + cvp_debug_log::to_text( self.cvp_melee_name ) );
}

// ---------------------------------------------------------------------
// 2. At spawn, arm a one-time swap (same conditions as Cursed's 1911 build)
// ---------------------------------------------------------------------
function private cvp_on_player_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    self.cvp_pistol_swap_pending = undefined;
    self.cvp_melee_swap_pending = undefined;
    if ( !cvp_mode_forces_starting_weapons() )
    {
        cvp_debug_log::add_line( "SPAWN " + cvp_debug_log::to_text( self.name ) + " no starting override, nothing to do" );
        return;
    }
    if ( cvp_is_loading_saved_round() )
    {
        cvp_debug_log::add_line( "SPAWN " + cvp_debug_log::to_text( self.name ) + " saved round load, nothing to do" );
        return;
    }
    if ( isdefined( self.cvp_pistol_name ) )
    {
        self.cvp_pistol_swap_pending = 1;
    }
    if ( isdefined( self.cvp_melee_name ) )
    {
        self.cvp_melee_swap_pending = 1;
    }
    cvp_debug_log::add_line( "SPAWN " + cvp_debug_log::to_text( self.name ) + " armed pistol=" + istrue( self.cvp_pistol_swap_pending ) + " melee=" + istrue( self.cvp_melee_swap_pending ) );
    self thread cvp_cancel_swap_after_window();
}

// level.zm_mode_modifiers.var_a551bdc7e905a4fd (hashed name): true when the
// mode replaces the loadout with forced starting weapons (the 1911 + knife).
function private cvp_mode_forces_starting_weapons()
{
    return isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_a551bdc7e905a4fd );
}

// True while a saved game is being loaded (the player gets their saved
// weapons back, so there is nothing to swap).
function private cvp_is_loading_saved_round()
{
    return utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) );
}

// If the game's 1911 / knife hand-out never comes, cancel the swap, so a
// later 1911 / knife (Mystery Box, wall-buy) is never touched.
function private cvp_cancel_swap_after_window()
{
    self notify( #"cvp_cancel_swap_after_window" );    // stop the timer of an earlier spawn
    self endon( #"cvp_cancel_swap_after_window" );
    self endon( #"disconnect" );
    wait level.cvp_swap_window_seconds;
    if ( istrue( self.cvp_pistol_swap_pending ) || istrue( self.cvp_melee_swap_pending ) )
    {
        cvp_debug_log::add_line( "EXPIRE " + cvp_debug_log::to_text( self.name ) + " hand-out not seen (pistol=" + istrue( self.cvp_pistol_swap_pending ) + " melee=" + istrue( self.cvp_melee_swap_pending ) + ")" );
    }
    self.cvp_pistol_swap_pending = undefined;
    self.cvp_melee_swap_pending = undefined;
}

// ---------------------------------------------------------------------
// 3. Swap the 1911 / knife when the game builds them
// ---------------------------------------------------------------------

// level.addbaseattachments: the game's "add base attachments" hook. Called
// every time a weapon is built (self = whoever it is for), it returns the
// weapon to use. Cursed Reimagined wraps it to give the 1911 / knife their
// Zombie Builds; we wrap it on top of that so we see those requests first.
function private cvp_hook_add_base_attachments()
{
    level endon( #"game_ended" );
    for ( frame = 0; frame < level.cvp_max_frames_waiting_for_game_hook && !isdefined( level.addbaseattachments ); frame++ )
    {
        waitframe();
    }
    if ( !isdefined( level.addbaseattachments ) )
    {
        cvp_debug_log::add_line( "HOOK addbaseattachments never defined, mod inactive" );
        return;
    }
    // level.cursed_1911_build_hooked: set by Cursed Reimagined once its own
    // wrapper is in. It wraps within a couple of frames; then we go on top.
    for ( frame = 0; frame < level.cvp_max_frames_waiting_for_cursed_reimagined && !istrue( level.cursed_1911_build_hooked ); frame++ )
    {
        waitframe();
    }
    level.cvp_previous_add_base_attachments = level.addbaseattachments;
    level.addbaseattachments = &cvp_on_add_base_attachments;
    cvp_debug_log::add_line( "HOOK installed, on top of Cursed Reimagined=" + istrue( level.cursed_1911_build_hooked ) );
}

// Our add base attachments hook. Same calling convention as the game's:
// self = the caller's self, returns the weapon to use.
function private cvp_on_add_base_attachments( requested_weapon )
{
    if ( isdefined( self ) && isplayer( self ) && isweapon( requested_weapon ) )
    {
        if ( istrue( self.cvp_pistol_swap_pending ) && requested_weapon.basename == cvp_mp_name( level.cvp_weapon_1911 ) )
        {
            // Cancel FIRST: building the replacement calls this hook again.
            self.cvp_pistol_swap_pending = undefined;
            swapped_weapon = self cvp_swap_weapon( "pistol", self.cvp_pistol_name, self.cvp_pistol_loadout_weapon );
            if ( isdefined( swapped_weapon ) )
            {
                return swapped_weapon;
            }
        }
        else if ( istrue( self.cvp_melee_swap_pending ) && requested_weapon.basename == cvp_mp_name( level.cvp_weapon_knife ) )
        {
            self.cvp_melee_swap_pending = undefined;
            swapped_weapon = self cvp_swap_weapon( "melee", self.cvp_melee_name, self.cvp_melee_loadout_weapon );
            if ( isdefined( swapped_weapon ) )
            {
                return swapped_weapon;
            }
        }
    }

    // Not ours (or the swap failed): pass the request down the chain unchanged.
    previous_hook = level.cvp_previous_add_base_attachments;
    if ( isfunction( previous_hook ) )
    {
        return self [[ previous_hook ]]( requested_weapon );
    }
    return requested_weapon;
}

// Returns the weapon to hand out instead of the 1911 / knife, or undefined to
// let the 1911 / knife through. slot is "pistol" or "melee".
function private cvp_swap_weapon( slot, weapon_name, loadout_weapon )
{
    weapon_mp_name = cvp_mp_name( weapon_name );

    // Cursed Reimagined's one-time "give the 1911 / knife its Zombie Build"
    // flags. Turned off while we build, so a nested call for the same weapon
    // (e.g. the 1911 picked as the pistol) takes the plain path. Put back only
    // if we fail, so Cursed Reimagined can still do its own 1911 / knife.
    cursed_1911_build_pending_before = self.cursed_1911_build_pending;
    cursed_knife_build_pending_before = self.cursed_knife_build_pending;
    if ( slot == "pistol" )
    {
        self.cursed_1911_build_pending = undefined;
    }
    else
    {
        self.cursed_knife_build_pending = undefined;
    }

    // First choice: the player's Zombie Build. Second: the weapon the loadout
    // already built (BO6 builds arrive too late, and some weapons have no build).
    swapped_weapon = self cvp_build_with_zombie_build( weapon_mp_name );
    source = "zombie build";
    if ( !cvp_is_usable_weapon( swapped_weapon ) )
    {
        swapped_weapon = undefined;
        if ( cvp_is_usable_weapon( loadout_weapon ) && loadout_weapon.basename == weapon_mp_name )
        {
            swapped_weapon = loadout_weapon;
            source = "loadout weapon";
        }
    }

    if ( !isdefined( swapped_weapon ) )
    {
        self.cursed_1911_build_pending = cursed_1911_build_pending_before;
        self.cursed_knife_build_pending = cursed_knife_build_pending_before;
        cvp_debug_log::add_line( "SWAP " + slot + " " + weapon_mp_name + " failed, keeping the default" );
        return undefined;
    }
    cvp_debug_log::add_line( "SWAP " + slot + " -> " + cvp_debug_log::to_text( swapped_weapon.basename ) + " (" + source + ")" );
    return swapped_weapon;
}

// Builds the weapon from the player's saved Zombie Build.
//   self.favoriteweapons[ "<weapon>_mp" ]: the player's saved Zombie Builds.
//   weaponmetadata::function_c68204eff69ed046( name ) (hashed name): the
//     game's "build this weapon from my Zombie Build" call; undefined if none.
// Cursed Reimagined's "Zombie Builds = PaP" option moves a build's attachments
// into builds_pap_att / builds_pap_ids until Pack-a-Punch. We put them back
// for this one build call only and restore them right after (no wait in
// between), so the Mystery Box, wall-buys and PaP keep Cursed's behaviour.
function private cvp_build_with_zombie_build( weapon_mp_name )
{
    zombie_build = undefined;
    if ( isdefined( self.favoriteweapons ) && isarray( self.favoriteweapons ) )
    {
        zombie_build = self.favoriteweapons[ weapon_mp_name ];
    }
    attachments_put_back = 0;
    attachments_before = undefined;
    variant_ids_before = undefined;
    if ( isdefined( zombie_build ) && isarray( zombie_build.builds_pap_att ) )
    {
        attachments_before = zombie_build.attachments;
        variant_ids_before = zombie_build.attachmentvariantids;
        zombie_build.attachments = zombie_build.builds_pap_att;
        if ( isarray( zombie_build.builds_pap_ids ) )
        {
            zombie_build.attachmentvariantids = zombie_build.builds_pap_ids;
        }
        attachments_put_back = 1;
    }

    built_weapon = self weaponmetadata::function_c68204eff69ed046( weapon_mp_name );

    if ( attachments_put_back )
    {
        zombie_build.attachments = attachments_before;
        zombie_build.attachmentvariantids = variant_ids_before;
    }
    return built_weapon;
}

// Defined, really a weapon, and not the game's "no weapon" placeholder.
function private cvp_is_usable_weapon( candidate_weapon )
{
    return isdefined( candidate_weapon ) && isweapon( candidate_weapon ) && !isnullweapon( candidate_weapon );
}
