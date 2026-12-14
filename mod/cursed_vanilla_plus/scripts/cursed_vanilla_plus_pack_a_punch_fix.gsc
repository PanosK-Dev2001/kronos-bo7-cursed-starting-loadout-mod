// Cursed Vanilla Plus: no second gun from the Pack-a-Punch machine.
// Fixes a bug of the game. In Mister Peeks Mayhem the machine takes your gun and
// you pick the upgraded one up again. Akimbo pistols can also be held as one
// pistol (select fire). Upgrade them like that, and you kept the old gun as well.
//
// Why: for the game, "one pistol out" is an alternate version of the weapon, like
// a grenade launcher under a rifle. The function that takes the gun away only
// accepts the normal version and does nothing for an alternate one. So right after
// that moment we look for the old gun in the player's weapons and take it.
//
// Don't ask "hasweapon( normal version )": the game says no while the player holds
// the alternate one (log, 2026-12-15). Look through the weapon list instead.
//
// Started by the main file, cursed_vanilla_plus.gsc.

#using scripts\common\callbacks;
#using scripts\mp\loot\common_item_weapon;
#using custom_scripts\cursed_vanilla_plus_debug_log;

#namespace cvp_pack_a_punch_fix;

// Called once by init() in the main file, in the Cursed modes only.
function start()
{
    // "on_pap_machine_purchase": the game's callback when a player pays for an
    // upgrade, just before the machine takes the gun.
    level callback::add( "on_pap_machine_purchase", &cvp_on_upgrade_bought );
}

// self = the player. params.weapon = the weapon in their hands.
function private cvp_on_upgrade_bought( params )
{
    if ( !isplayer( self ) || !isdefined( params ) || !isweapon( params.weapon ) || !cvp_machine_takes_the_gun() )
    {
        return;
    }
    if ( params.weapon == params.weapon getnoaltweapon() )
    {
        return;    // the normal version: the game does it right
    }
    cvp_debug_log::add_line( "PAP FIX " + cvp_debug_log::to_text( self.name ) + " upgrades an alternate version of " + cvp_debug_log::to_text( params.weapon.basename ) );
    self thread cvp_take_old_gun( params.weapon );
}

// level.gametypebundle: the game's rules of this mode. Hashed name:
//   var_2a42ba6a1a4e260d   the machine takes your gun and you pick it up again.
//                          Off: the game swaps the gun in your hands, no bug there
function private cvp_machine_takes_the_gun()
{
    return isdefined( level.gametypebundle ) && istrue( level.gametypebundle.var_2a42ba6a1a4e260d );
}

// held_gun: the alternate version the player held when they paid.
function private cvp_take_old_gun( held_gun )
{
    self endon( #"disconnect" );
    waitframe();    // the machine first reads the ammo and rarity of the gun
    self cvp_log_weapons( "before" );
    if ( !isdefined( self cvp_find_gun( held_gun ) ) )
    {
        cvp_debug_log::add_line( "PAP FIX the old gun was already gone" );
        return;
    }

    // First the way the machine does it, with the normal version, so the game also
    // forgets the gun's rarity. In a thread of its own: it stops with an error when
    // it can't find the gun.
    self thread cvp_ask_game_to_take( held_gun getnoaltweapon() );
    waitframe();
    self cvp_log_weapons( "after the game's way" );

    if ( isdefined( self cvp_find_gun( held_gun ) ) )
    {
        self takeweapon( self cvp_find_gun( held_gun ) );
        waitframe();
        self cvp_log_weapons( "after taking it ourselves" );
    }
}

// The same request the machine makes. Hashed name:
//   var_5156a93210ad2807   don't give bare fists for the missing gun
function private cvp_ask_game_to_take( gun )
{
    request = spawnstruct();
    request.weapon = gun;
    request.dontdrop = 1;
    request.var_5156a93210ad2807 = 1;
    self item_weapon::items_weapon_removeweapon( request );
}

// The gun as it is in the player's weapon list, in either version, or undefined.
// The upgraded gun can't be mistaken for it: the machine hands it out seconds later.
function private cvp_find_gun( gun )
{
    foreach ( weapon in self getweaponslistall() )
    {
        if ( weapon == gun || weapon getnoaltweapon() == gun getnoaltweapon() )
        {
            return weapon;
        }
    }
    // The game may build the two versions a little differently: then the gun in hand,
    // if that is an alternate one too (a second, normal 1911 is not the old gun).
    weapon_in_hand = self getcurrentweapon();
    if ( isweapon( weapon_in_hand ) && weapon_in_hand.basename == gun.basename && weapon_in_hand != weapon_in_hand getnoaltweapon() )
    {
        return weapon_in_hand;
    }
    return undefined;
}

// inventorytype: "primary" for a normal gun. isalternate: 1 for the alternate version.
function private cvp_log_weapons( moment )
{
    foreach ( weapon in self getweaponslistall() )
    {
        cvp_debug_log::add_line( "PAP FIX " + moment + ": " + cvp_debug_log::to_text( weapon.basename ) + " type=" + cvp_debug_log::to_text( weapon.inventorytype ) + " alternate=" + cvp_debug_log::to_text( weapon.isalternate ) );
    }
    cvp_debug_log::add_line( "PAP FIX " + moment + ": in hand " + cvp_debug_log::to_text( self getcurrentweapon().basename ) );
}
