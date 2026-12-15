// Cursed Vanilla Plus: 150 Essence for a critical melee kill.
// In the Cursed modes every melee kill gives 130 Essence, critical or not. In the
// standard modes a critical melee kill gives 150. We add the missing 20.
//
// How the game gives the Essence of a kill in Cursed (public copy of the game's
// scripts, zombie_mode_modifiers.gsc and points.gsc; confirmed by the log,
// 2026-12-15):
//  1. Its kill callback picks the amount: 60, 100 for a critical kill, then 130 for
//     any melee kill (this line comes last, so a critical melee kill is 130 too).
//     Mission and quest zombies always give 10, traps 10.
//  2. The amount goes through points::zm_modify_points: Double Points, then the
//     shared function "zombie" / hash_f2c6034e2393f380 (below: the "points change"
//     function) for a last change. Ours sits there and adds the 20.
//
// Our kill callback runs before the game's (log): it notes whether the kill was
// critical, and the points change function, which runs inside the game's callback
// in the same moment, reads that note.
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\callbacks;
#using scripts\common\utility;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_melee_essence;

// Called once by init() in the main file, in the Cursed modes only.
function start()
{
    // CONSTANTS (set once here and never changed)
    level.cvp_melee_means_of_death = "MOD_MELEE";    // the game's name for a melee kill
    level.cvp_cursed_melee_kill_essence = 130;    // what Cursed gives for every melee kill
    level.cvp_melee_macchiato = #"m_mod_closing_argument";    // the game's name of the Melee Macchiato augment
    level.cvp_seconds_between_points_change_checks = 1;
    level.cvp_max_points_change_rewraps = 5;    // a safety cap, see cvp_keep_our_points_change_installed()

    // "on_zombie_ai_killed": the game's callback when a zombie dies. self = the zombie.
    level callback::add( "on_zombie_ai_killed", &cvp_on_zombie_killed );
    level thread cvp_keep_our_points_change_installed();
}

// ---------------------------------------------------------------------
// The kill
// ---------------------------------------------------------------------

// self = the zombie that died. Fields of the game we read:
//   kia_params.eattacker        who killed it
//   kia_params.smeansofdeath    how ("MOD_MELEE" for a melee kill)
//   self.last_dmg_struct        the last hit: biscritical (1 = critical, a head hit), shitloc (the body part)
//   self.aicategory             the kind of enemy ("normal", "special", "elite", "boss", ...)
//   self.kiastring              the kind of kill the game records; some kinds always give 10
function private cvp_on_zombie_killed( kia_params )
{
    if ( !isdefined( kia_params ) || !isplayer( kia_params.eattacker ) || !( kia_params.smeansofdeath === level.cvp_melee_means_of_death ) )
    {
        return;
    }
    player = kia_params.eattacker;
    body_part = undefined;
    if ( isdefined( self.last_dmg_struct ) )
    {
        body_part = self.last_dmg_struct.shitloc;
    }

    // The note for the points change function (same moment, same player).
    level.cvp_melee_kill_time = gettime();
    level.cvp_melee_kill_player = player;
    level.cvp_melee_kill_is_critical = isdefined( self.last_dmg_struct ) && istrue( self.last_dmg_struct.biscritical );
    level.cvp_melee_kill_is_ten_point_kind = self cvp_is_ten_point_kind();
    level.cvp_melee_kill_is_special = self cvp_is_special_elite_or_boss();

    cvp_debug_log::add_line( "MELEE KILL " + cvp_debug_log::to_text( player.name )
        + " critical=" + level.cvp_melee_kill_is_critical
        + " category=" + cvp_text_if_text( self.aicategory )
        + " body_part=" + cvp_text_if_text( body_part )
        + " ten_point_kind=" + level.cvp_melee_kill_is_ten_point_kind
        + " macchiato=" + player cvp_has_melee_macchiato()
        + " multiplier=" + player cvp_points_multiplier()
        + " quest_double_melee=" + istrue( player.var_655852b1b8481deb ) );    // Ashes of the Damned quest reward: double Essence for melee kills (hashed name)
}

// The kinds of kill the game always pays 10 for in Cursed (mission and quest
// zombies). kiastring is a hash, so it is compared, never written to the log.
function private cvp_is_ten_point_kind()
{
    if ( !isdefined( self.kiastring ) )
    {
        return 0;
    }
    kill_kind = self.kiastring;
    return kill_kind == #"zombie_kia_mission_kill"
        || kill_kind == #"zombie_kia_mission_kill_special"
        || kill_kind == #"zombie_kia_mission_kill_elite"
        || kill_kind == #"hash_2a7922a73e6eb69";    // a fourth mission kind, name unknown
}

// Special, elite and boss zombies have their own amounts (250 and up). The game's
// own list of these categories, from its "zombie damaged" callback.
function private cvp_is_special_elite_or_boss()
{
    category = self.aicategory;
    return isdefined( category ) && ( category === "special" || category === "elite" || category === "hvt" || category === "boss" );
}

// "zombie" / hash_3930894d8d2f0ee6 (hashed name): the game's "does this player have
// this augment" question, the same one its kill callback asks. self = the player.
// Only for the log: the bonus is already in the amount the game hands us.
function private cvp_has_melee_macchiato()
{
    if ( !utility::issharedfuncdefined( #"zombie", #"hash_3930894d8d2f0ee6" ) )
    {
        return 0;
    }
    return istrue( self utility::callsharedfunc( #"zombie", #"hash_3930894d8d2f0ee6", "specialty_m_mod", level.cvp_melee_macchiato ) );
}

// self.zombie_point_scalar: the player's points multiplier, 2 during Double Points.
// Undefined until the first Double Points (log), which the game counts as 1.
function private cvp_points_multiplier()
{
    if ( isdefined( self.zombie_point_scalar ) )
    {
        return self.zombie_point_scalar;
    }
    return 1;
}

// Text values go in the log as they are; anything else (a hash) is never
// joined to text, only marked.
function private cvp_text_if_text( value )
{
    if ( !isdefined( value ) )
    {
        return "undefined";
    }
    if ( isstring( value ) )
    {
        return value;
    }
    return "(not text)";
}

// ---------------------------------------------------------------------
// The points change function
// ---------------------------------------------------------------------

// "zombie" / hash_f2c6034e2393f380 (hashed name): the game's last "change the
// points" step, see the top of this file. Only one function fits there. The map
// Ashes of the Damned puts its own there during the match, for one quest, and does
// not keep the one before. So we check every second: whenever the function there
// is not ours, we keep it as the earlier one and put ours there again.
//
// Two traps found in the logs (2026-12-15); never store ours as the earlier one,
// or the map's function is lost (its double melee Essence quest reward was):
//  - The function read from the slot is kept in a level field, never in a local
//    variable: in our loop a local read as "not a function" while the slot held ours.
//  - Never name a variable function_...: the compiler takes it for a hashed name.
// An empty read is never acted on: nothing replaces ours with nothing.
function private cvp_keep_our_points_change_installed()
{
    level endon( #"game_ended" );
    level.cvp_points_change_rewraps = 0;
    level.cvp_points_change_empty_reads = 0;

    // At the start the place is empty on most maps.
    level.cvp_earlier_points_change = utility::getsharedfunc( #"zombie", #"hash_f2c6034e2393f380" );
    utility::registersharedfunc( #"zombie", #"hash_f2c6034e2393f380", &cvp_points_change );
    cvp_debug_log::add_line( "MELEE points change: ours installed, earlier one there=" + isfunction( level.cvp_earlier_points_change ) );

    for ( ;; )
    {
        wait level.cvp_seconds_between_points_change_checks;
        cvp_put_ours_back_if_replaced();
        if ( level.cvp_points_change_rewraps >= level.cvp_max_points_change_rewraps )
        {
            cvp_debug_log::add_line( "MELEE points change: replaced too often, we stop putting ours back" );
            return;
        }
    }
}

function private cvp_put_ours_back_if_replaced()
{
    level.cvp_points_change_in_slot = utility::getsharedfunc( #"zombie", #"hash_f2c6034e2393f380" );
    if ( !isfunction( level.cvp_points_change_in_slot ) )
    {
        // Read once more: if the slot really holds a function, this read sees it.
        level.cvp_points_change_in_slot = utility::getsharedfunc( #"zombie", #"hash_f2c6034e2393f380" );
        if ( isfunction( level.cvp_points_change_in_slot ) && level.cvp_points_change_empty_reads < 3 )
        {
            level.cvp_points_change_empty_reads++;
            cvp_debug_log::add_line( "MELEE points change: the first read was empty, the second was not" );
        }
    }
    if ( !isfunction( level.cvp_points_change_in_slot ) || level.cvp_points_change_in_slot == &cvp_points_change )
    {
        return;    // ours is still there (or the read failed twice): nothing to do
    }
    level.cvp_points_change_rewraps++;
    level.cvp_earlier_points_change = level.cvp_points_change_in_slot;
    utility::registersharedfunc( #"zombie", #"hash_f2c6034e2393f380", &cvp_points_change );
    cvp_debug_log::add_line( "MELEE points change: another function took the place, ours is back on top and calls it" );
}

// Same calling convention as the game's: self = the player, score_event_info =
// details of what the points are for (smeansofdeath "MOD_MELEE" for a melee kill),
// points = the amount after Double Points. Returns the amount to give.
function private cvp_points_change( score_event_info, points )
{
    // Another mod may put its function on top of ours and call ours from there,
    // while ours calls it as the earlier one: never go round more than once.
    if ( istrue( level.cvp_in_points_change ) )
    {
        return points;
    }
    points_in = points;
    added = 0;
    if ( self cvp_is_critical_melee_kill_to_raise( score_event_info, points ) )
    {
        // The game has already applied Double Points: our 20 gets it too.
        multiplier = self cvp_points_multiplier();
        added = ( level.cvp_critical_melee_kill_essence - level.cvp_cursed_melee_kill_essence ) * multiplier;
        points = points + added;
    }

    // Then the earlier function (Ashes of the Damned's quest), with our amount in.
    level.cvp_in_points_change = 1;
    if ( isfunction( level.cvp_earlier_points_change ) )
    {
        points = self [[ level.cvp_earlier_points_change ]]( score_event_info, points );
    }
    level.cvp_in_points_change = undefined;

    // The game also asks once more a moment after a melee kill, with 0 (log): not logged.
    if ( points_in > 0 && cvp_is_melee_event( score_event_info ) )
    {
        cvp_debug_log::add_line( "MELEE POINTS " + cvp_debug_log::to_text( self.name )
            + " in=" + cvp_debug_log::to_text( points_in )
            + " added=" + added
            + " out=" + cvp_debug_log::to_text( points ) );
    }
    return points;
}

function private cvp_is_melee_event( score_event_info )
{
    return isdefined( score_event_info ) && score_event_info.smeansofdeath === level.cvp_melee_means_of_death;
}

// Every check must pass, or the amount stays as the game gave it:
//  - a melee kill by this player, noted by our kill callback in this same moment;
//  - the game counts it as critical;
//  - not a 10-point kind, and not special, elite or boss;
//  - the amount is at least the melee amount (130, times Double Points). This also
//    keeps every other case the game lowers to 10 or 50, and kinds we don't know.
// self = the player.
function private cvp_is_critical_melee_kill_to_raise( score_event_info, points )
{
    if ( !isplayer( self ) || !cvp_is_melee_event( score_event_info ) || !isdefined( points ) )
    {
        return 0;
    }
    if ( !( isdefined( level.cvp_melee_kill_time ) && level.cvp_melee_kill_time == gettime() && level.cvp_melee_kill_player === self ) )
    {
        return 0;
    }
    if ( !level.cvp_melee_kill_is_critical || level.cvp_melee_kill_is_ten_point_kind || level.cvp_melee_kill_is_special )
    {
        return 0;
    }
    multiplier = self cvp_points_multiplier();
    return points >= level.cvp_cursed_melee_kill_essence * multiplier;
}
