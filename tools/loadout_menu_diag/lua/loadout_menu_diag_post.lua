-- Loadout Menu Diagnostic (a Kronos "ui" mod, written in Lua), version 0.5
--
-- Why it exists:
--   Before a Cursed match you can open "Edit Loadout", but the weapon, melee
--   and equipment slots are locked. We want to know WHICH game function
--   decides that, so we can later unlock just the pistol and melee slots.
--
-- What it does:
--   Nothing in the game changes. It only writes lines to the Kronos client
--   log, cod25\poi_reg.log (rewritten at every game start). Every line we
--   write starts with "[lmd]" (Loadout Menu Diagnostic) so it is easy to find.
--
--   MENU OPEN     every menu the game opens: its name and the menus under it.
--   SURVEY        once, when the first loadout menu opens: which game
--                 modules exist and the readable names inside them.
--   TRACE START   a loadout menu (ZMLoadoutOverview / ZMLoadoutConfirmation)
--                 is about to be built. Until TRACE_WINDOW_MS later (or the
--                 next loadout menu) we log calls into the traced modules:
--     CALL          module.function(arguments) -> results
--                   Each DIFFERENT arguments/results pair is logged once per
--                   window, so two runs can be compared line by line.
--   TRACE END     the window closed, with how many times each function ran.
--
-- History:
--   0.1  listed every widget in each menu. The slot texts exist whether a
--        slot is locked or not, so widget lists are now off (LOG_WIDGET_TREES).
--   0.2  traced LOADOUT, CONDITIONS, ... but logged only the first 6 calls of
--        each function, which depended on what the player clicked first.
--   0.3  logs each different call once; also traces Restrictions, LockState
--        and the loadout data modules the 0.2 survey found; fixes the summary.
--        Comparing a Cursed run with a Standard run found 5 functions whose
--        answer matches the lock (see FLIPS below).
--   0.4  FLIP TEST. This version DOES change the menu: while the pre-match
--        loadout menus are open it makes the 5 candidate functions give
--        the answer they give in Standard. If the padlocks disappear, one of
--        them is the lock. Logged as:
--     FLIP          a candidate's answer was changed (first few per function).
--        The flips switch on when ZMLoadoutConfirmation or ZMLoadoutOverview
--        is built, and off again when ZMMatchSelection, ZMMainMenu or
--        mainmenu is built, so the rest of the game is left alone.
--        Test only: do not start a match with this version on.
--        Result: the pistol and melee slots unlocked and the match started
--        with the picked weapons. Only flips #2, #4 and #5 ever fired.
--        But the gamepad stopped working in the loadout menus.
--   0.5  Narrowing down: flip #2 only, and the call tracer switched off
--        (TRACE_CALLS), since its 3,900 wrappers are a suspect for the
--        gamepad problem.
--        Result: flip #2 alone is the lock. Pistol and melee unlock, the
--        gamepad works. But tactical and lethal unlock too, which we don't want.
--   0.6  SLOT PROBE. Flip #2 stays on. Three game functions get a logging
--        wrapper: the lock (#2) and the two per-slot checks (#4, #5). While
--        the loadout menus are open, each different call is logged with:
--          - what is inside the table it was given (to learn how the game
--            names a slot: pistol, melee, tactical, lethal...),
--          - which game file and line called it (Lua "traceback").
--        Logged as:
--     SLOT CALL     label(arguments) -> result | table: ... | from: ...
--        Goal: find a way to tell weapon slots from equipment slots, so the
--        lock can be lifted for pistol and melee only.
--        Result: #4 and #5 are button handlers (that is what killed the
--        gamepad in 0.4). The lock is only asked by CONDITIONS #x08a484,
--        with the controller alone.
--   0.7  The probe moves one step up, to the functions that ASK the lock:
--        #x08a484, #x08914e (found by searching every global table) and the
--        Gunsmith check. Data values are now read (value:GetValue), widget
--        data too (widget:GetDataSource), and the traceback shows only
--        game code (more of it).
--        Result: #x08914e builds the whole overview (not one slot); the
--        lock is asked from different game code lines for different slots.
--   0.8  SELECTIVE LOCK. The probes are off. Each time the lock is asked,
--        we find the game code line that asked; for the lines in
--        KEEP_LOCK_SITES the lock stays on, everywhere else it is lifted.
--        Logged as:
--     LOCK ASKED    file:line #n -> KEPT/lifted | from: who called it
--                   (first few per line)
--     LOCK SITE     per line, back on Ready Up or when the menus close:
--                   asked / kept / lifted
--        Result: no line was ever found (debug.getinfo by stack level does
--        not work here), so everything stayed unlocked.
--   0.8b The asking line is read from debug.traceback instead, which
--        worked in 0.6 and 0.7. Errors are logged (SITE ERROR).
--        Result: the lookup works, and 10310 / 10335 kept the lock, but
--        nothing changed on screen: those lines do not draw the padlocks.
--   0.9  The lock now stays on by calling FILE (KEEP_LOCK_PLACES):
--        each kind of slot card has its own game code file. Logged as:
--     LOCK CHAIN    KEPT/lifted file:line < file:line < ...  (each
--                   different call chain once per game start)
--     LOCK SITE     as in 0.8
--        Result: WORKS. Tactical and lethal are greyed out and can't be
--        opened, pistol and melee are open. Only the padlock icon on the
--        two equipment cards is missing.
--   0.10 PADLOCK TEST: same rule as 0.9, plus one extra try per Edit
--        Loadout visit (PADLOCK_TRIES), to find who draws the icon.
--     PADLOCK TRY   number and name, each time Edit Loadout opens
--        Result: the padlocks (all four) only came back in normal Cursed.
--        The tries moved on after every slot opened, which was confusing.
--   0.11 PADLOCK COPY: stop guessing who draws the icon. Record how visible
--        every part of the tactical and lethal cards is in our view and in
--        normal Cursed, then set the parts that differ to the Cursed look.
--     VIEW          1, 2 or 3, each time Edit Loadout opens
--     CARD DIFF     a card part that looks different in normal Cursed
--     CARD COPY     view 3 changed this many parts
--     ANIMATION     an animation played while Edit Loadout is open
--        Result: no padlock. All 49 parts of each card have the same alpha
--        in both views, so the icon is not a hidden part being shown.
--   0.12 Padlock test off (PADLOCK_COPY = false): every visit uses the
--        proven 0.9 rule. The icon is parked, see docs/NOTES.md.
--   0.13 PADLOCK TEST, last try. Compares the whole screen (not just the two
--        cards), logs every animation on the cards in order with its caller,
--        and logs which images are loaded. Then tries two fixes: replaying
--        the Cursed animations (view 3) and drawing our own padlock (view 4).
--     VIEW           1 to 4, each time Edit Loadout opens
--     SCREEN DIFF    a part of the screen that is different in normal Cursed
--     ANIMATION      an animation; CARD = on the tactical or lethal card
--     IMAGE          an image that was loaded
--     REPLAY / DRAWN PADLOCK   what views 3 and 4 did
--        Result: the real padlock is a part of every card that is switched
--        off (IsVisible false, same alpha, which is why 0.11 missed it).
--        The drawn padlock worked too, but is not needed now.
--   0.14 PADLOCK ICON: the 0.9 rule, plus switching the game's own padlock
--        on for tactical and lethal. All test views are gone.
--     PADLOCK       the icon was switched on (and whether it stayed on)
--        Result: WORKS in Edit Loadout; stays on after opening slots.
--   0.15 Same, on the Confirm Loadout (Ready Up) screen as well.
--        Result: WORKS on both screens.
--   0.16 PISTOLS ONLY: the weapon picker asks the game which weapon classes
--        and weapons are restricted; while it is open in Cursed we answer
--        "restricted" for everything except pistols and melee.
--     PICKER OPEN    the picker is being built, with the data it was given
--     PICKER ASKED   a class or weapon the picker asked about, our answer,
--                    and the game code that asked
--     PICKER TEXT    a text visible in the picker (tabs, weapon names)
--        Result: only PISTOLS is left as a class; melee is unaffected. But
--        with a non-pistol equipped the list shows only that weapon.
--   0.17 START ON PISTOLS: inside the primary picker, answer "what is
--        equipped?" with the 1911 when the equipped weapon is not a pistol.
--     PICKER EQUIPPED      the question, the real weapon, and our answer
--     PICKER CLASS LOOKUP  the picker still looked up a non-pistol's class
--        Result: no change. The list's class is looked up earlier, with
--        WEAPON.#x05bc2faa8af806c59( equipped weapon ) -> class.
--   0.18 Same, and answer that class lookup with "weapon_pistol".
--        Result: no change. The answer was given, the list ignored it.
--   0.19 SELECT THE PISTOLS TAB: those two answers are gone again. When the
--        equipped primary is not a pistol, select the PISTOLS tab like a
--        click would.
--     PICKER TAB ROW / TAB   the rows of tabs the picker makes, and each tab
--     PICKER TAB FOCUS       the game (or we) selected that tab
--     PICKER TAB TRY         what we did
--     PICKER TAB RESULT      which try listed the pistols, if any
--        Result: nothing was selected. This picker does not use SetTabs.
--   0.20 SWITCH TO THE PISTOLS TAB: find the rows of tabs on the screen
--        itself, keep the equipped weapon's class as a second tab (with one
--        tab there is nothing to switch from), then switch to PISTOLS.
--     PICKER EQUIPPED        the equipped weapon and the class kept as a tab
--        Result: the second tab works: clicking PISTOLS lists the pistols.
--        The automatic switch found no row of tabs (not a TabManager).
--   0.21 Find the PISTOLS tab by its text and press it with the events a
--        click sends, one kind at a time.
--     PICKER TAB PATH        the parts of the tab and what it sits in
--     PICKER TAB EVENT       an event the tab received (ours, or a real click)
--        Result: works. "gain_focus" on the tab switched to the pistols.
--   0.22 NO SECOND TAB: the mod used the second tab, but it stays on the
--        screen. Two tests take turns, one per opening of the primary picker:
--        B (1st, 3rd...) two tabs, switch, then try to remove the other one;
--        A (2nd, 4th...) only PISTOLS, try to make the game list them.
--     PICKER ROW             the row of tabs, every time it changes
--     PICKER TWO TABS / REMOVE TAB   test B
--     PICKER LONE TAB        test A
--     PICKER FUNCTIONS       functions the tab, the row and its parent have
--        Result: test A works at the first try (gain_focus), so no second tab
--        is needed. Test B: SetAlpha(0) hides the tab, but also BUILDS later.
--
-- Memory addresses ("userdata: 0x01fb...") change every run, so they are
-- written as plain "userdata" to keep runs comparable.
--
-- Words used below:
--   menu     a full screen or popup (main menu, lobby, loadout editor...).
--   widget   one piece of a menu: a button, a text, an image, a list...
--   module   a Lua table of game functions, such as LOADOUT or CONDITIONS.
--   LUI      the game's own UI system (globals LUI, MenuBuilder, Engine).
--   hash     many game names are stored as numbers made from the text
--            ("ZMMainMenu" becomes a big number). xhash(text) makes that
--            number so we can compare. Most module function names are
--            hashes, so the log shows them as "xhash: #x...".
--   wrap     put our function in place of a game function; ours calls the
--            original with the same arguments and returns exactly what it
--            returned, logging on the side. The game behaves the same.
--
-- Written from scratch. Vega Menu and Kronos's own Lua were read only to
-- learn which game functions and modules exist; no code was copied.

do
  ---------------------------------------------------------------------------
  -- Settings
  ---------------------------------------------------------------------------
  local LOG_PREFIX = "[lmd] "
  local VERSION = "0.22"
  local TRACE_CALLS = false              -- survey + call tracer (0.2-0.4); off in 0.5
  local MAX_LINES_TOTAL = 40000          -- stop logging after this many lines
  local MAX_HOOK_TRIES = 120             -- try to hook for about 2 minutes
  local HOOK_RETRY_MS = 1000

  -- Tracing
  local TRACE_WINDOW_MS = 25000          -- how long to trace after a loadout menu opens
  local MAX_DISTINCT_CALLS_PER_FUNCTION = 25  -- different calls logged per window
  local MAX_EXAMINED_CALLS_PER_FUNCTION = 400 -- after this, a function is only counted
  local MAX_ARGUMENTS_SHOWN = 6

  -- Menus that start a trace window.
  local TRACED_MENU_NAMES = { "ZMLoadoutOverview", "ZMLoadoutConfirmation" }

  -- Game modules whose functions we wrap (only the ones that exist).
  -- PlaylistUtils and Playlist are left out on purpose: Kronos wraps
  -- functions there itself (map filtering), and we don't want to get in
  -- the way of that.
  local TRACED_MODULE_NAMES = {
    "LOADOUT", "CONDITIONS", "GUNSMITH", "WeaponBuildUtils", "WEAPON",
    "GameModesUtils", "ZM", "GameType",
    -- found by the 0.2 survey:
    "Restrictions", "LockState", "LoadoutData", "_LoadoutWeaponData",
    "_LoadoutEquipmentData", "EQUIPMENT", "UNLOCK", "Unlocks",
    "UnlockDataTable", "WeaponBuildData", "Gunsmith",
  }

  -- For these modules, also wrap functions one table deeper
  -- (for example Restrictions.<something>.<function>).
  local TRACED_DEEP_MODULE_NAMES = { "Restrictions", "LockState", "LoadoutData", "UNLOCK" }

  -- Plain global functions to wrap as well.
  local TRACED_GLOBAL_FUNCTIONS = { "LockTable", "LockStaticWidgetModule", "InitLoadoutDataSources" }

  -- Globals whose names contain one of these words are listed in the survey.
  local SURVEY_GLOBAL_WORDS = {
    "LOADOUT", "WEAPON", "GUNSMITH", "LOCK", "RESTRICT", "CURSED", "CLASS",
    "ZM", "CONDITION", "EQUIP", "MELEE", "SLOT",
  }

  -- Readable names that might be behind a hashed function name. If xhash of
  -- one of these equals a traced key, the log shows the name instead.
  local CANDIDATE_FUNCTION_NAMES = {
    "IsLocked", "IsItemLocked", "IsWeaponLocked", "IsSlotLocked",
    "IsLoadoutLocked", "IsLoadoutSlotLocked", "IsWeaponSlotLocked",
    "IsRestricted", "IsWeaponRestricted", "IsItemRestricted",
    "IsSlotRestricted", "IsLoadoutRestricted", "IsDisabled",
    "IsSlotDisabled", "IsItemDisabled", "IsWeaponDisabled",
    "IsEditable", "IsSlotEditable", "IsLoadoutEditable", "CanEdit",
    "CanEditLoadout", "CanEditSlot", "CanEditWeapon", "IsCursed",
    "IsCursedMode", "IsCursedActive", "IsBlackOpsClassic",
    "IsClassicMode", "IsDefaultWeapon", "IsDefaultKnife",
    "IsDefaultLoadout", "UseDefaultLoadout", "GetLockedText",
    "GetLockReason", "GetRestriction", "IsWeaponLockedInMode",
    "IsLoadoutLockedInMode",
  }

  local LOG_WIDGET_TREES = false         -- round 1 output, off now

  -- FLIP TEST (0.4). The 5 functions whose answer differed between a Cursed
  -- and a Standard run (0.3). "hash" is the function's name as the log
  -- prints it; "answer" is what Standard returned, which we force here.
  local FLIPS = {
    { module = "CONDITIONS", hash = "xhash: #x08a484c7776ba5ac5", answer = false,
      note = "whole mode, asked with the controller only: true in Cursed" },
    { module = "CONDITIONS", hash = "xhash: #x0fa74a555af5ae806", answer = false,
      note = "whole mode, asked with the controller only: true in Cursed" },
    { module = "GUNSMITH", hash = "xhash: #x015fbbb545075837e", answer = true,
      note = "asked per weapon card: false in Cursed (can edit / open Gunsmith?)" },
    -- #4 and #5 turned out (0.6) to be BUTTON HANDLERS, (widget, button press)
    -- -> "handled?". Forcing them false is what killed the gamepad in 0.4.
    { module = "CONDITIONS", hash = "xhash: #x0eed23599bb8b5035", answer = false,
      note = "button handler (widget, button press); never flip it" },
    { module = "CONDITIONS", hash = "xhash: #x0a39864d748316ee1", answer = false,
      note = "button handler (widget, button press); never flip it" },
  }
  -- Which of the FLIPS this build uses (by position in the list above).
  -- 0.4: all five (it unlocked; only #2, #4, #5 fired). 0.5: #2 alone.
  local ACTIVE_FLIPS = { 2 }
  local MAX_LOGGED_FLIPS_PER_FUNCTION = 10

  -- SELECTIVE LOCK (0.8, 0.9). The lock (#2) is never told which slot it
  -- is for, but each kind of slot card has its own game code file. Each time
  -- the lock is asked we read the call chain (who called whom) from Lua's
  -- debug.traceback. If one of the places below is anywhere in the chain,
  -- the lock stays ON (the normal Cursed answer); otherwise it is lifted.
  -- A place is a game "file" or "file:line"; file names are hashes.
  -- PROVEN (0.9): the equipment card file greys out and closes tactical and
  -- lethal, while pistol and melee stay open.
  local KEEP_LOCK_PLACES = { "#x43864af90e0c92084" }

  -- PADLOCK ICON (0.14). With the rule above the tactical and lethal cards
  -- are locked, but their padlock icon stays switched off. 0.13 compared the
  -- whole screen with normal Cursed: on these two cards the only difference
  -- is this one part, so we switch it on ourselves.
  local EQUIPMENT_CARDS = {
    { name = "tactical", id = "xhash: #x055b8e2d341f05380" },
    { name = "lethal", id = "xhash: #x0ad48027e9fe8a6e9" },
  }
  local PADLOCK_ICON_ID = "xhash: #x01ffecc209dece68f"
  local PADLOCK_CHECK_MS = 250           -- how often we check that it is still on
  local MAX_PADLOCK_LINES = 60           -- PADLOCK lines per game start
  local MAX_SEARCH_DEPTH = 14            -- how deep to look for a widget

  -- PISTOLS ONLY (0.16). The weapon picker asks the game two questions while
  -- it fills its list: "is this weapon class restricted?" and "is this
  -- weapon restricted?". While the picker is open in Cursed we answer "yes"
  -- for everything except pistols and melee. Melee stays allowed because
  -- the melee slot uses the same picker.
  local WEAPON_PICKER_HASH = "#x044300646996dd154"
  local CLASS_CHECK_HASH = "xhash: #x0d90a19e867ee86ba"    -- Restrictions: ( class name ) -> restricted?
  local WEAPON_CHECK_HASH = "xhash: #x01a8455c98823a980"   -- Restrictions.IsWeaponRestricted( weapon name )
  local ALLOWED_WEAPON_CLASSES = { weapon_pistol = true, weapon_melee = true, weapon_melee2 = true }
  -- The second part of a weapon name is its kind: sat_PI_alcor, t10_ME_p15_knife.
  local ALLOWED_WEAPON_KINDS = { pi = true, me = true }
  -- Which slot the picker is for (menu data "weaponSlot").
  local PRIMARY_SLOT = 0                                   -- melee is 2
  -- SWITCH TO THE PISTOLS TAB (0.19, 0.20). With a non-pistol equipped the
  -- picker lists only the equipped weapon, under a PISTOLS tab that counts
  -- as selected already, so it cannot be clicked. So we keep the equipped
  -- weapon's own class as a second tab (it holds only that weapon), and then
  -- switch to the PISTOLS tab, which makes the game fill the list. The saved
  -- loadout is not changed.
  local EQUIPPED_WEAPON_HASH = "xhash: #x05332ce251602c7a1" -- LOADOUT: ( controller, slot ) -> weapon name
  local WEAPON_CLASS_HASH = "xhash: #x05bc2faa8af806c59"   -- WEAPON: ( weapon name ) -> class name
  local PISTOLS_TAB_TEXT = "PISTOLS"                       -- English game text; fine for a diagnostic
  local LISTED_PISTOL_TEXT = "1911"                        -- visible once the pistols are listed
  local CLASS_TAB_ID = "#x0cb1a77bc71036960_"              -- a tab's id, followed by 1, 2, 3...
  local TAB_SELECTED_EVENT = "#x0b286975db5a765b3"         -- event all tabs get: tab "index" is now selected
  local MAX_CLASS_TABS = 6                                 -- how many tabs to look for
  local FIRST_TRY_MS = 700                                 -- let the picker finish opening first
  local TAB_TRY_MS = 500                                   -- pause after each try, before checking it
  local ROW_CHECK_MS = 250                                 -- how often to look at the row of tabs
  local MAX_ROW_CHECKS = 1200                              -- 5 minutes
  local WIDGET_FUNCTION_WORDS = { "tab", "grid", "child", "refresh", "focus", "select", "visible", "column", "datasource" }
  local ROW_FUNCTION_NAMES = { "IsVisible", "SetVisible", "GetAlpha", "SetAlpha", "GetAnchorsAndPosition",
    "RefreshContent", "SetNumChildren", "SetNumColumns", "GetBuiltChildren", "SetGridDataSource", "SetFocusedPosition" }
  local PICKER_TEXT_TIMES_MS = { 1500, 5000 } -- when to log the texts on screen
  local MAX_PICKER_LINES = 2000                            -- PICKER lines per game start
  local MAX_CHAIN_LINES = 600            -- LOCK CHAIN lines per game start

  -- SLOT PROBE (0.6, 0.7). Game functions that get a logging wrapper.
  -- module = the global table holding the function, or nil to search every
  -- global table for it (the log says where it was found).
  -- 0.6 probed #2, #4, #5; #4 and #5 turned out to be button handlers.
  -- 0.7 probes the functions that ASK the lock, looking for one that knows
  -- which slot it is asking about.
  local PROBE_CALLS = false              -- 0.6-0.7 probes; off in 0.8
  local PROBES = {
    { name = "P1", module = "CONDITIONS", hash = "xhash: #x08a484c7776ba5ac5",
      note = "the only function that asks the lock (#2)" },
    { name = "P2", module = nil, hash = "xhash: #x08914e42cf6d0c6ef",
      note = "asks the lock and the Gunsmith check; maybe once per slot" },
    { name = "P3", module = "GUNSMITH", hash = "xhash: #x015fbbb545075837e",
      note = "Gunsmith check (item, controller); asks the lock" },
  }
  local MAX_PROBE_LINES = 600            -- SLOT CALL lines per game start
  local MAX_PROBE_LINES_PER_FUNCTION = 200
  local MAX_TABLE_ENTRIES_SHOWN = 16     -- entries listed from a table argument
  local TRACEBACK_FRAMES = 8             -- game caller lines kept from the traceback
  -- Field names tried on table and userdata arguments (also as hashes),
  -- in case the game hides them from a plain listing.
  local PROBE_FIELD_NAMES = {
    "id", "name", "slot", "slotName", "slotIndex", "loadoutSlot", "type",
    "itemType", "category", "weapon", "weaponName", "ref", "lootID",
    "equipment", "isWeapon", "isEquipment", "index",
  }

  -- Menus that switch the flips on, and menus that switch them off again.
  local FLIP_ON_MENU_NAMES = { "ZMLoadoutConfirmation", "ZMLoadoutOverview" }
  local FLIP_OFF_MENU_NAMES = { "ZMMatchSelection", "ZMMainMenu", "mainmenu" }

  -- Menu names we can recognise even when the game gives us only a hash.
  local KNOWN_MENU_NAMES = {
    "mainmenu", "ZMMainMenu", "ZMPublicLobby", "privatematchlobby",
    "ZMMatchSelection", "ZMLoadoutOverview", "ZMLoadoutConfirmation",
    "ZMLoadoutSelect", "ZMLoadoutMenu", "ZMEditLoadout", "ZMClassSelect",
    "ZMWeaponSelect", "ZMWeaponSelection", "ZMMeleeSelect", "ZMGunsmith",
    "LoadoutOverview", "LoadoutEditor", "EditLoadout", "Loadout",
    "WeaponSelect", "WeaponSelection", "WeaponCategory", "WeaponCategories",
    "ChooseWeapon", "Gunsmith", "GunsmithMenu", "WeaponBuild",
    "ZMAugmentLandingMenu", "ZMAugmentListMenu", "AugmentSelectMenu",
    "SystemOverlay_Compact", "PopupMessage",
  }

  -- Game settings (dvars) logged when a trace starts, to tell modes apart.
  local LOGGED_DVARS = { "s1_engine_gt", "ui_gametype", "g_gametype", "ui_mapname" }

  ---------------------------------------------------------------------------
  -- Start-up: if this file runs a second time (UI reload), switch off the
  -- old copy first so we never log twice.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "LoadoutMenuDiag")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local diag = {
    enabled = true, lines_written = 0, menus_seen = 0, hook_tries = 0,
    trace_window = 0,         -- number of the current trace window (0 = none yet)
    tracing = false,          -- true while a trace window is open
    wrapped = {},             -- every function we wrapped (to undo and to count)
    surveyed = false,
    flips_installed = false,  -- FLIP TEST: wrappers put in place (once)
    flips_on = false,         -- FLIP TEST: true while the loadout menus are open
    probe_lines = 0,          -- SLOT PROBE: SLOT CALL lines written so far
    probe_seen = {},          -- SLOT PROBE: call texts already logged
    site_stats = {},          -- SELECTIVE LOCK: "file:line" -> { asked, kept, lifted }
    chain_seen = {},          -- SELECTIVE LOCK: call chains already logged
    chain_lines = 0,          -- SELECTIVE LOCK: LOCK CHAIN lines written so far
    lock_seen_on = false,     -- PADLOCK ICON: the game said "locked" since the last loadout screen was built
    padlock_lines = 0,        -- PADLOCK lines written so far
    picker_open = false,      -- PISTOLS ONLY: true while the weapon picker is open in Cursed
    picker_wrapped = false,   -- PISTOLS ONLY: the picker functions are wrapped (once)
    picker_slot = nil,        -- PISTOLS ONLY: slot the picker is for (0 = primary, 2 = melee)
    picker_equipped = nil,    -- PISTOLS ONLY: the equipped primary, only when it is not a pistol
    picker_extra_class = nil, -- PISTOLS ONLY: its class, kept as a second tab
    picker_lines = 0,         -- PICKER lines written so far
    picker_seen = {},         -- PICKER ASKED texts already logged for this opening
    picker_tests = 0,         -- TABS: primary picker openings with a non-pistol equipped
    tab_selected_name = nil,  -- TABS: name of the game's "tab selected" event, caught in test B
    lone_tab_works = false,   -- TABS: test A listed the pistols
    functions_logged = {},    -- TABS: widgets whose functions are logged already
  }
  rawset(_G, "LoadoutMenuDiag", diag)

  ---------------------------------------------------------------------------
  -- Safe helpers. Game objects can throw an error when you read a field
  -- they do not have, so every read goes through pcall (Lua's try/catch).
  ---------------------------------------------------------------------------
  local function read_field(object, key) return object[key] end

  -- Turn a text into the game's hash, or nil if not possible.
  local function to_hash(text)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local ok, value = pcall(xhash, text)
    if ok then return value end
    return nil
  end

  -- object[key], or object[hash of key], or nil. Never throws.
  local function safe_get(object, key)
    if object == nil then return nil end
    local ok, value = pcall(read_field, object, key)
    if ok and value ~= nil then return value end
    if type(key) == "string" then
      local hashed_key = to_hash(key)
      if hashed_key ~= nil then
        ok, value = pcall(read_field, object, hashed_key)
        if ok then return value end
      end
    end
    return nil
  end

  -- object:method(...), or nil when the method is missing or fails.
  local function safe_call(object, method_name, ...)
    local method = safe_get(object, method_name)
    if type(method) ~= "function" then return nil end
    local ok, result = pcall(method, object, ...)
    if ok then return result end
    return nil
  end

  -- true when a game name (text or hash) is the given text.
  local function is_name(game_name, text)
    if game_name == text then return true end
    if tostring(game_name) == text then return true end
    local hashed = to_hash(text)
    return hashed ~= nil and game_name == hashed
  end

  local function readable_menu_name(game_name)
    if type(game_name) == "string" then return game_name end
    for _, known in ipairs(KNOWN_MENU_NAMES) do
      if is_name(game_name, known) then return known end
    end
    return "unknown:" .. tostring(game_name)
  end

  -- Keep every value a function returned, even trailing nils.
  local function pack(...) return { count = select("#", ...), ... } end

  ---------------------------------------------------------------------------
  -- Logging
  ---------------------------------------------------------------------------
  local function log_line(text)
    if not diag.enabled or diag.lines_written >= MAX_LINES_TOTAL then return end
    diag.lines_written = diag.lines_written + 1
    local line = LOG_PREFIX .. text
    local kronos_log = safe_get(rawget(_G, "KRONOS"), "log")
    if type(kronos_log) == "function" then
      pcall(kronos_log, line)
    else
      pcall(print, line)
    end
    if diag.lines_written == MAX_LINES_TOTAL then
      pcall(print, LOG_PREFIX .. "line limit reached, logging stops here")
    end
  end

  -- A short, one-line text for any Lua value.
  local function short_text(value)
    local kind = type(value)
    if kind == "string" then
      local text = value:gsub("[\r\n]+", " ")
      if #text > 60 then text = text:sub(1, 57) .. "..." end
      return "\"" .. text .. "\""
    end
    if kind == "table" then return "table" end
    if kind == "function" then return "function" end
    local ok, text = pcall(tostring, value)
    if not ok then return "?" end
    text = text:gsub("[\r\n]+", " ")
    text = text:gsub("^userdata: 0x%x+$", "userdata")   -- memory address changes every run
    if #text > 60 then text = text:sub(1, 57) .. "..." end
    return text
  end

  -- "a, b, c" for a list of values, cut after MAX_ARGUMENTS_SHOWN.
  local function list_text(values, count)
    local parts = {}
    for i = 1, math.min(count, MAX_ARGUMENTS_SHOWN) do parts[#parts + 1] = short_text(values[i]) end
    if count > MAX_ARGUMENTS_SHOWN then parts[#parts + 1] = "..." end
    return table.concat(parts, ", ")
  end

  -- Log a long list of names over several lines of about 200 characters.
  local function log_name_list(title, names)
    table.sort(names)
    local line = ""
    for _, name in ipairs(names) do
      if #line + #name > 200 then log_line(title .. line); line = "" end
      line = line .. (line == "" and "" or ", ") .. name
    end
    if line ~= "" then log_line(title .. line) end
  end

  local function contains_any_word(text, words)
    local upper = string.upper(text)
    for _, word in ipairs(words) do
      if upper:find(string.upper(word), 1, true) then return true end
    end
    return false
  end

  ---------------------------------------------------------------------------
  -- Timers and game state
  ---------------------------------------------------------------------------
  -- Run a function after a delay, using a widget's Wait timer.
  local function run_later(widget, delay_ms, action)
    local timer = safe_call(widget, "Wait", delay_ms)
    if timer == nil then return false end
    return pcall(function()
      timer.onComplete = function() pcall(action) end
    end)
  end

  local function lui_root()
    local root = nil
    pcall(function() root = rawget(_G, "LUI").GetRoot() end)
    return root
  end

  local function read_dvar(name)
    local value = nil
    pcall(function()
      local hash_dvar = rawget(_G, "xhashdvar") or safe_get(rawget(_G, "CLUA"), "PushXHashDvar")
      local key = type(hash_dvar) == "function" and hash_dvar(name) or name
      value = rawget(_G, "Dvar").GetDvarString(key)
    end)
    return value == nil and "?" or tostring(value)
  end

  local function menu_stack_text()
    local names = {}
    pcall(function()
      local root = safe_call(rawget(_G, "Engine"), "GetLuiRoot") or lui_root()
      local stack = safe_get(safe_get(root, "flowManager"), "menuInfoStack")
      if type(stack) ~= "table" then return end
      for i = 1, #stack do names[#names + 1] = readable_menu_name(safe_get(stack[i], "name")) end
    end)
    if #names == 0 then return "(unknown)" end
    return table.concat(names, " > ")
  end

  ---------------------------------------------------------------------------
  -- Survey: what game modules and names exist (logged once)
  ---------------------------------------------------------------------------
  local function survey()
    if diag.surveyed then return end
    diag.surveyed = true

    -- Globals with an interesting name, and what kind of value they are.
    local globals = {}
    pcall(function()
      for name, value in pairs(_G) do
        if type(name) == "string" and contains_any_word(name, SURVEY_GLOBAL_WORDS) then
          globals[#globals + 1] = name .. ":" .. type(value)
        end
      end
    end)
    log_name_list("SURVEY globals: ", globals)

    -- For each traced module: how many functions, and the readable names.
    for _, module_name in ipairs(TRACED_MODULE_NAMES) do
      local module = rawget(_G, module_name)
      if type(module) ~= "table" then
        log_line("SURVEY " .. module_name .. ": not found")
      else
        local functions, hashed, readable = 0, 0, {}
        pcall(function()
          for key, value in pairs(module) do
            if type(value) == "function" then functions = functions + 1 end
            if type(key) == "string" then
              readable[#readable + 1] = key .. ":" .. type(value)
            else
              hashed = hashed + 1
            end
          end
        end)
        log_line("SURVEY " .. module_name .. ": functions=" .. functions .. " hashed_names=" .. hashed
          .. " readable_names=" .. #readable)
        log_name_list("SURVEY " .. module_name .. " names: ", readable)
      end
    end

    -- VISIBILITY_CONDITIONS: named show/hide rules used by menus.
    local conditions = rawget(_G, "VISIBILITY_CONDITIONS")
    if type(conditions) == "table" then
      local names = {}
      pcall(function()
        for key in pairs(conditions) do names[#names + 1] = tostring(key) end
      end)
      log_line("SURVEY VISIBILITY_CONDITIONS: entries=" .. #names)
      log_name_list("SURVEY VISIBILITY_CONDITIONS names: ", names)
    else
      log_line("SURVEY VISIBILITY_CONDITIONS: not found")
    end
  end

  ---------------------------------------------------------------------------
  -- Tracing: wrap every function in the traced modules
  ---------------------------------------------------------------------------

  -- hash text -> readable candidate name, filled on first use.
  local candidate_by_hash_text = nil
  local function key_text(key)
    if type(key) == "string" then return key end
    if candidate_by_hash_text == nil then
      candidate_by_hash_text = {}
      for _, name in ipairs(CANDIDATE_FUNCTION_NAMES) do
        local hashed = to_hash(name)
        if hashed ~= nil then candidate_by_hash_text[tostring(hashed)] = name end
      end
    end
    local text = tostring(key)
    local known = candidate_by_hash_text[text]
    if known then return known .. " (" .. text .. ")" end
    return text
  end

  -- Build the wrapper for one game function. While no trace window is open
  -- it only calls the original. While one is open it also counts the call
  -- and logs each DIFFERENT "arguments -> results" once per window.
  local function make_wrapper(label, original)
    local record = { label = label, original = original, window = 0, calls = 0, distinct = 0, seen = {} }
    record.wrapper = function(...)
      if not diag.tracing then return original(...) end
      if record.window ~= diag.trace_window then
        record.window, record.calls, record.distinct, record.seen = diag.trace_window, 0, 0, {}
      end
      record.calls = record.calls + 1
      local results = pack(original(...))
      if record.distinct < MAX_DISTINCT_CALLS_PER_FUNCTION and record.calls <= MAX_EXAMINED_CALLS_PER_FUNCTION then
        local arguments = pack(...)
        pcall(function()
          local call_text = "(" .. list_text(arguments, arguments.count) .. ") -> " .. list_text(results, results.count)
          if not record.seen[call_text] then
            record.seen[call_text] = true
            record.distinct = record.distinct + 1
            log_line("CALL " .. label .. call_text)
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    return record
  end

  local function list_contains(list, wanted)
    for _, item in ipairs(list) do if item == wanted then return true end end
    return false
  end

  -- Wrap one function stored at owner[key]; label is what the log shows.
  local function wrap_one(owner, key, label)
    local ok, original = pcall(read_field, owner, key)
    if not ok or type(original) ~= "function" then return false end
    local record = make_wrapper(label, original)
    if not pcall(function() owner[key] = record.wrapper end) then return false end
    record.owner, record.key = owner, key
    diag.wrapped[#diag.wrapped + 1] = record
    return true
  end

  -- Wrap every function stored directly in a table. Returns how many.
  local function wrap_table(owner, label)
    local keys = {}
    pcall(function()
      for key, value in pairs(owner) do
        if type(value) == "function" then keys[#keys + 1] = key end
      end
    end)
    local count = 0
    for _, key in ipairs(keys) do
      if wrap_one(owner, key, label .. "." .. key_text(key)) then count = count + 1 end
    end
    return count
  end

  local function wrap_modules()
    local wrapped_count = 0

    -- Modules: wrap each function stored directly in the table, and for
    -- the "deep" ones also the functions inside their direct sub-tables.
    for _, module_name in ipairs(TRACED_MODULE_NAMES) do
      local module = rawget(_G, module_name)
      if type(module) == "table" then
        wrapped_count = wrapped_count + wrap_table(module, module_name)
        if list_contains(TRACED_DEEP_MODULE_NAMES, module_name) then
          local sub_tables = {}
          pcall(function()
            for key, value in pairs(module) do
              if type(value) == "table" and value ~= module then sub_tables[#sub_tables + 1] = { key = key, value = value } end
            end
          end)
          for _, sub in ipairs(sub_tables) do
            wrapped_count = wrapped_count + wrap_table(sub.value, module_name .. "." .. key_text(sub.key))
          end
        end
      end
    end

    -- Plain global functions.
    for _, name in ipairs(TRACED_GLOBAL_FUNCTIONS) do
      if wrap_one(_G, name, name) then wrapped_count = wrapped_count + 1 end
    end

    -- VISIBILITY_CONDITIONS: each entry keeps its rule in entry.conditionFunc.
    local conditions = rawget(_G, "VISIBILITY_CONDITIONS")
    if type(conditions) == "table" then
      local entries = {}
      pcall(function()
        for key, entry in pairs(conditions) do entries[#entries + 1] = { key = key, entry = entry } end
      end)
      for _, item in ipairs(entries) do
        local original = safe_get(item.entry, "conditionFunc")
        if type(original) == "function" then
          local record = make_wrapper("VIS." .. key_text(item.key), original)
          if pcall(function() item.entry.conditionFunc = record.wrapper end) then
            record.owner, record.key = item.entry, "conditionFunc"
            diag.wrapped[#diag.wrapped + 1] = record
            wrapped_count = wrapped_count + 1
          end
        end
      end
    end

    log_line("wrapped " .. wrapped_count .. " game functions for tracing")
  end

  -- Undo every wrap that is still ours, newest first (a flip wraps a
  -- tracer wrapper, so it must come off before the tracer).
  local function unwrap_modules()
    for i = #diag.wrapped, 1, -1 do
      local record = diag.wrapped[i]
      pcall(function()
        if record.owner[record.key] == record.wrapper then record.owner[record.key] = record.original end
      end)
    end
    diag.wrapped = {}
  end

  ---------------------------------------------------------------------------
  -- FLIP TEST (0.4): force the Standard answer for the candidate functions
  ---------------------------------------------------------------------------

  -- Find the key a module stores a function under, by the text the log
  -- shows for it ("xhash: #x..."). Returns nil when not found.
  local function find_key_by_text(module, wanted_text)
    local found = nil
    pcall(function()
      for key in pairs(module) do
        if tostring(key) == wanted_text then found = key; return end
      end
    end)
    return found
  end

  -- install_flips() is further down, after the SELECTIVE LOCK helpers it uses.

  ---------------------------------------------------------------------------
  -- SLOT PROBE (0.6, 0.7): log what the probed functions are given, and
  -- which game code called them
  ---------------------------------------------------------------------------

  -- Game values that hold data (a "data source", such as a slot's name) are
  -- read with value:GetValue(controller). Returns nil when it is not one.
  local function data_source_value(value)
    local kind = type(value)
    if kind ~= "userdata" and kind ~= "table" then return nil end
    local reader = safe_get(value, "GetValue")
    if type(reader) ~= "function" then return nil end
    local ok, result = pcall(reader, value, 0)
    if ok then return result end
    return nil
  end

  -- short_text, plus the data source's value when it has one:
  -- "userdata(=\"lethal\")".
  local function value_text(value)
    local text = short_text(value)
    local inner = data_source_value(value)
    if inner ~= nil then text = text .. "(=" .. short_text(inner) .. ")" end
    return text
  end

  -- "key=value, key=value" for the first entries of a table (one level).
  local function table_contents_text(value)
    local parts, total = {}, 0
    pcall(function()
      for key, entry in pairs(value) do
        total = total + 1
        if total <= MAX_TABLE_ENTRIES_SHOWN then
          parts[#parts + 1] = short_text(key) .. "=" .. value_text(entry)
        end
      end
    end)
    if total > MAX_TABLE_ENTRIES_SHOWN then parts[#parts + 1] = "... (" .. total .. " entries)" end
    if total == 0 then return "{}" end
    return "{" .. table.concat(parts, ", ") .. "}"
  end

  -- Fields from PROBE_FIELD_NAMES that the value answers (tables and userdata).
  local function named_fields_text(value)
    local parts = {}
    for _, field in ipairs(PROBE_FIELD_NAMES) do
      local found = safe_get(value, field)
      if found ~= nil then parts[#parts + 1] = field .. "=" .. value_text(found) end
    end
    return table.concat(parts, ", ")
  end

  -- Describe one value in detail: for a table its entries, for tables and
  -- userdata the PROBE_FIELD_NAMES it answers, and for a widget its own
  -- data (widget:GetDataSource()), where a slot keeps what it shows.
  local function object_detail_text(value)
    local kind = type(value)
    local text = value_text(value)
    if kind ~= "table" and kind ~= "userdata" then return text end
    if kind == "table" then text = text .. " " .. table_contents_text(value) end
    local named = named_fields_text(value)
    if named ~= "" then text = text .. " named: " .. named end
    local data_source = safe_call(value, "GetDataSource")
    if data_source ~= nil then
      local data_named = named_fields_text(data_source)
      text = text .. " data: " .. (data_named ~= "" and data_named or short_text(data_source))
    end
    return text
  end

  -- Describe every table or userdata argument; plain values are already
  -- in the argument list.
  local function arguments_detail_text(arguments)
    local parts = {}
    for i = 1, math.min(arguments.count, MAX_ARGUMENTS_SHOWN) do
      local value = arguments[i]
      local kind = type(value)
      if kind == "table" or kind == "userdata" then
        parts[#parts + 1] = "arg" .. i .. " " .. object_detail_text(value)
      end
    end
    return table.concat(parts, " | ")
  end

  -- The game code that called us: a few lines of Lua's traceback, joined.
  -- Our own frames (this file, and the pcall around our logging) are
  -- left out, so only game code is shown.
  local function caller_text()
    local debug_library = rawget(_G, "debug")
    local traceback = debug_library and debug_library.traceback
    if type(traceback) ~= "function" then return "(no traceback)" end
    local ok, text = pcall(traceback, "", 1)
    if not ok or type(text) ~= "string" then return "(traceback failed)" end
    local frames = {}
    for line in text:gmatch("[^\r\n]+") do
      line = line:gsub("^%s+", ""):gsub("%s+$", "")
      local ours = line:find("loadout_menu_diag_post", 1, true) ~= nil
        or line == "[C]: in function 'pcall'"
      if line ~= "" and line ~= "stack traceback:" and not ours and #frames < TRACEBACK_FRAMES then
        frames[#frames + 1] = line
      end
    end
    if #frames == 0 then return "(empty traceback)" end
    return table.concat(frames, " < ")
  end

  -- Find the table holding a function: the named global module, or (when
  -- module_name is nil) every global table, then _G itself.
  -- Returns owner table, key, and a readable place name.
  local function find_function(module_name, wanted_text)
    if module_name ~= nil then
      local module = rawget(_G, module_name)
      local key = type(module) == "table" and find_key_by_text(module, wanted_text) or nil
      if key ~= nil then return module, key, module_name end
      return nil
    end
    local found_owner, found_key, found_place = nil, nil, nil
    pcall(function()
      for global_name, value in pairs(_G) do
        if type(value) == "table" and value ~= _G then
          local key = find_key_by_text(value, wanted_text)
          if key ~= nil then
            found_owner, found_key, found_place = value, key, tostring(global_name)
            return
          end
        end
      end
    end)
    if found_owner ~= nil then return found_owner, found_key, found_place end
    local key = find_key_by_text(_G, wanted_text)
    if key ~= nil then return _G, key, "_G" end
    return nil
  end

  local function install_probes()
    diag.probe_lines = 0
    diag.probe_seen = {}
    for _, probe in ipairs(PROBES) do
      local owner, key, place = find_function(probe.module, probe.hash)
      local current = key ~= nil and owner[key] or nil
      local label = probe.name .. " " .. tostring(place or probe.module or "?") .. "." .. probe.hash
      if type(current) ~= "function" then
        log_line("PROBE NOT FOUND " .. probe.name .. " " .. probe.hash .. " (" .. probe.note .. ")")
      else
        local lines_for_this = 0
        local record = { owner = owner, key = key, original = current }
        record.wrapper = function(...)
          if not diag.flips_on or diag.probe_lines >= MAX_PROBE_LINES
            or lines_for_this >= MAX_PROBE_LINES_PER_FUNCTION then
            return current(...)
          end
          local results = pack(current(...))
          local arguments = pack(...)
          pcall(function()
            local text = label .. "(" .. list_text(arguments, arguments.count) .. ") -> "
              .. list_text(results, results.count)
            local detail = arguments_detail_text(arguments)
            if detail ~= "" then text = text .. " | " .. detail end
            text = text .. " | from: " .. caller_text()
            if not diag.probe_seen[text] then
              diag.probe_seen[text] = true
              diag.probe_lines = diag.probe_lines + 1
              lines_for_this = lines_for_this + 1
              log_line("SLOT CALL " .. diag.probe_lines .. " " .. text)
            end
          end)
          return unpack(results, 1, results.count)
        end
        if pcall(function() owner[key] = record.wrapper end) then
          diag.wrapped[#diag.wrapped + 1] = record
          log_line("PROBE INSTALLED " .. label .. " (" .. probe.note .. ")")
        else
          log_line("PROBE COULD NOT INSTALL " .. label)
        end
      end
    end
  end

  ---------------------------------------------------------------------------
  -- SELECTIVE LOCK (0.8, 0.9): which game code is asking the lock?
  ---------------------------------------------------------------------------

  -- Log a traceback problem once, so it can never fail silently again.
  local function log_chain_error(text)
    if diag.chain_error_logged then return end
    diag.chain_error_logged = true
    log_line("CHAIN ERROR " .. text)
  end

  -- Who asked the lock, from Lua's traceback text. Returns nil on failure,
  -- or a table:
  --   site   "file:line" of the game code that asked
  --   chain  every game "file:line" from there upwards, joined with " < "
  --          ("..." where Lua itself cut the middle out of a long chain)
  -- Skipped at the start: our own lines, [C] lines, and the first game
  -- line, which is CONDITIONS #x08a484 (it asks the lock for everyone).
  local function lock_asker()
    local debug_library = rawget(_G, "debug")
    local traceback = debug_library and debug_library.traceback
    if type(traceback) ~= "function" then
      log_chain_error("debug.traceback is missing")
      return nil
    end
    local ok, text = pcall(traceback, "", 1)
    if not ok or type(text) ~= "string" then
      log_chain_error("traceback failed: " .. tostring(text))
      return nil
    end
    local places = {}
    local passed_first_game_line = false
    for raw_line in text:gmatch("[^\r\n]+") do
      local line = raw_line:gsub("^%s+", "")
      local file, line_number = line:match("^(#x%x+):(%d+):")
      if file ~= nil then
        if passed_first_game_line then
          places[#places + 1] = file .. ":" .. line_number
        else
          passed_first_game_line = true
        end
      elseif line:sub(1, 3) == "..." and #places > 0 then
        places[#places + 1] = "..."
      end
    end
    if #places == 0 then
      log_chain_error("no game code found in: " .. text:gsub("[\r\n]+", " < "):sub(1, 600))
      return nil
    end
    return { site = places[1], chain = table.concat(places, " < ") }
  end

  -- true when the chain goes through a place: a "file" or a "file:line".
  -- (The space after the line number keeps 862 from matching 8625.)
  local function chain_has_place(chain, place)
    local padded_chain = chain .. " "
    return padded_chain:find(place .. ":", 1, true) ~= nil
      or padded_chain:find(place .. " ", 1, true) ~= nil
  end

  -- true when the lock must stay on for this call chain.
  local function chain_keeps_lock(chain)
    for _, place in ipairs(KEEP_LOCK_PLACES) do
      if chain_has_place(chain, place) then return true end
    end
    return false
  end

  -- Decide one lock question: true = leave the lock on. Counts the answer
  -- per asking line and logs each different call chain once.
  local function should_keep_lock()
    local asker = lock_asker()
    if asker == nil then return false end
    local keep = chain_keeps_lock(asker.chain)

    local stats = diag.site_stats[asker.site]
    if stats == nil then
      stats = { asked = 0, kept = 0, lifted = 0 }
      diag.site_stats[asker.site] = stats
    end
    stats.asked = stats.asked + 1
    if keep then stats.kept = stats.kept + 1 else stats.lifted = stats.lifted + 1 end

    local seen_key = (keep and "KEPT " or "lifted ") .. asker.chain
    if not diag.chain_seen[seen_key] and diag.chain_lines < MAX_CHAIN_LINES then
      diag.chain_seen[seen_key] = true
      diag.chain_lines = diag.chain_lines + 1
      log_line("LOCK CHAIN " .. diag.chain_lines .. " " .. seen_key)
    end
    return keep
  end

  -- One line per asking site at the end of a menu visit.
  local function log_site_summary()
    local lines = {}
    for site, stats in pairs(diag.site_stats) do
      lines[#lines + 1] = site .. " asked=" .. stats.asked .. " kept=" .. stats.kept .. " lifted=" .. stats.lifted
    end
    table.sort(lines)
    for _, line in ipairs(lines) do log_line("LOCK SITE " .. line) end
    diag.site_stats = {}
  end

  -- FLIP TEST (0.4) with the SELECTIVE LOCK (0.9): force the Standard
  -- answer, except when should_keep_lock() says the lock stays on.
  local function install_flips()
    for _, position in ipairs(ACTIVE_FLIPS) do
      local flip = FLIPS[position]
      local label = "#" .. position .. " " .. flip.module .. "." .. flip.hash
      local module = rawget(_G, flip.module)
      local key = type(module) == "table" and find_key_by_text(module, flip.hash) or nil
      local current = key ~= nil and module[key] or nil
      -- Only the lock (#2) is selective.
      local selective = position == 2 and #KEEP_LOCK_PLACES > 0
      if type(current) ~= "function" then
        log_line("FLIP NOT FOUND " .. label)
      else
        local flips_logged = 0
        local record = { owner = module, key = key, original = current }
        record.wrapper = function(...)
          if not diag.flips_on then return current(...) end
          local results = pack(current(...))
          -- Only true/false answers are changed; anything else passes through.
          if type(results[1]) == "boolean" and results[1] ~= flip.answer then
            local keep = false
            if selective then
              diag.lock_seen_on = true
              local ok, answer = pcall(should_keep_lock)
              if ok then keep = answer else log_chain_error(tostring(answer)) end
            end
            if not keep then
              if not selective and flips_logged < MAX_LOGGED_FLIPS_PER_FUNCTION then
                flips_logged = flips_logged + 1
                local arguments = pack(...)
                pcall(log_line, "FLIP " .. label .. "(" .. list_text(arguments, arguments.count) .. ") "
                  .. tostring(results[1]) .. " -> " .. tostring(flip.answer))
              end
              results[1] = flip.answer
            end
          end
          return unpack(results, 1, results.count)
        end
        if pcall(function() module[key] = record.wrapper end) then
          diag.wrapped[#diag.wrapped + 1] = record
          log_line("FLIP INSTALLED " .. label .. " forces " .. tostring(flip.answer) .. " (" .. flip.note .. ")"
            .. (selective and (", except when called from " .. table.concat(KEEP_LOCK_PLACES, ", ")) or ""))
        else
          log_line("FLIP COULD NOT INSTALL " .. label)
        end
      end
    end
  end

  local function name_in_list(game_name, names)
    for _, name in ipairs(names) do
      if is_name(game_name, name) then return true end
    end
    return false
  end

  -- Switch the flips on or off depending on which menu is being built.
  local function update_flips_for_menu(game_name)
    if name_in_list(game_name, FLIP_ON_MENU_NAMES) then
      if not diag.flips_installed then
        diag.flips_installed = true
        install_flips()
        if PROBE_CALLS then install_probes() end   -- on top of the flips
      end
      -- Each time the loadout menus open, log each different call again.
      -- Back on the Ready Up screen: summarise the Edit Loadout visit.
      if diag.flips_on and is_name(game_name, "ZMLoadoutConfirmation") then log_site_summary() end
      if not diag.flips_on then
        diag.probe_seen = {}
        diag.site_stats = {}
        log_line("FLIPS ON (" .. readable_menu_name(game_name) .. ")")
      end
      diag.flips_on = true
      diag.lock_seen_on = false
    elseif diag.flips_on and name_in_list(game_name, FLIP_OFF_MENU_NAMES) then
      diag.flips_on = false
      log_line("FLIPS OFF (" .. readable_menu_name(game_name) .. ")")
      log_site_summary()
    end
  end

  local function end_trace_window(window)
    if window ~= diag.trace_window or not diag.tracing then return end
    diag.tracing = false
    local counts = {}
    for _, record in ipairs(diag.wrapped) do
      if record.window == window and record.calls > 0 then
        counts[#counts + 1] = record.label .. "=" .. record.calls
      end
    end
    log_line("TRACE END #" .. window .. " functions_called=" .. #counts)
    log_name_list("TRACE COUNTS #" .. window .. ": ", counts)
  end

  -- Our own invisible widget, used only as a timer. In 0.2 the timers ran
  -- on the shared root widget, and each new Wait() there cancelled the
  -- previous one, so the summaries never printed. A widget of our own is
  -- only waited on by us; waiting again on it replaces the old window's
  -- timer, which is fine because a new window closes the old one anyway.
  local function timer_widget()
    if diag.timer_widget ~= nil then return diag.timer_widget end
    pcall(function()
      local widget = LUI.UIElement.new()
      lui_root():addElement(widget)
      diag.timer_widget = widget
    end)
    return diag.timer_widget
  end

  local function start_trace_window(menu_name)
    survey()
    if #diag.wrapped == 0 then wrap_modules() end
    if diag.tracing then end_trace_window(diag.trace_window) end   -- close the previous window first
    diag.trace_window = diag.trace_window + 1
    local window = diag.trace_window
    local dvars = {}
    for _, name in ipairs(LOGGED_DVARS) do dvars[#dvars + 1] = name .. "=" .. read_dvar(name) end
    log_line("TRACE START #" .. window .. " menu=" .. menu_name .. " " .. table.concat(dvars, " "))
    diag.tracing = true
    if not run_later(timer_widget(), TRACE_WINDOW_MS, function() end_trace_window(window) end) then
      log_line("no timer: trace window #" .. window .. " stays open until the next one")
    end
  end

  ---------------------------------------------------------------------------
  -- Round 1 widget list (off by default, kept for later use)
  ---------------------------------------------------------------------------
  local function log_tree(menu, menu_name)
    local lines_in_tree = 0
    local function visit(widget, depth)
      if lines_in_tree >= 600 or depth > 12 then return end
      lines_in_tree = lines_in_tree + 1
      local text = safe_call(widget, "getText")
      log_line(string.rep("  ", depth) .. "id=" .. short_text(safe_get(widget, "id"))
        .. (text and text ~= "" and (" text=" .. short_text(text)) or ""))
      local child = safe_call(widget, "getFirstChild")
      local seen = 0
      while child ~= nil and seen < 80 do
        visit(child, depth + 1)
        seen = seen + 1
        child = safe_call(child, "getNextSibling")
      end
    end
    log_line("TREE BEGIN " .. menu_name)
    visit(menu, 1)
    log_line("TREE END " .. menu_name .. " widgets=" .. lines_in_tree)
  end

  ---------------------------------------------------------------------------
  -- PADLOCK ICON (0.14)
  ---------------------------------------------------------------------------

  -- Find a widget by its id text, searching down from a menu or a card.
  local function find_widget(start, id_text)
    local visited = 0
    local function search(widget, depth)
      visited = visited + 1
      if visited > 3000 or depth > MAX_SEARCH_DEPTH then return nil end
      if tostring(safe_get(widget, "id")) == id_text then return widget end
      local child = safe_call(widget, "getFirstChild")
      while child ~= nil do
        local found = search(child, depth + 1)
        if found ~= nil then return found end
        child = safe_call(child, "getNextSibling")
      end
      return nil
    end
    return search(start, 0)
  end

  -- A timer widget of our own inside a menu; it disappears with the menu.
  local function new_menu_timer(menu)
    local timer = nil
    pcall(function()
      timer = LUI.UIElement.new()
      menu:addElement(timer)
    end)
    return timer
  end

  local function log_padlock(text)
    if diag.padlock_lines >= MAX_PADLOCK_LINES then return end
    diag.padlock_lines = diag.padlock_lines + 1
    log_line("PADLOCK " .. text)
  end

  -- Switch the padlock icon on for both equipment cards, and keep it on
  -- while the screen is open (0.14 never saw the game switch it off again,
  -- but checking is cheap).
  local function show_padlock_icons(menu, menu_name)
    local timer = new_menu_timer(menu)
    if timer == nil then log_padlock("error: could not create a timer"); return end

    -- menus_seen goes up with every menu that opens, so once it changes
    -- this menu is closed or covered and must not be touched any more.
    local my_menu_number = diag.menus_seen
    local padlock_icons = {}             -- card name -> icon widget, once found
    local checks = 0

    local function check_padlocks()
      if not diag.enabled or diag.menus_seen ~= my_menu_number then return end
      checks = checks + 1
      for _, card_info in ipairs(EQUIPMENT_CARDS) do
        local name = card_info.name
        if padlock_icons[name] == nil and checks <= 20 then
          local card = find_widget(menu, card_info.id)
          padlock_icons[name] = card ~= nil and find_widget(card, PADLOCK_ICON_ID) or nil
          if padlock_icons[name] == nil and checks == 20 then log_padlock(menu_name .. " " .. name .. ": icon not found") end
        end
        local icon = padlock_icons[name]
        if icon ~= nil and safe_call(icon, "IsVisible") ~= true then
          safe_call(icon, "SetVisible", true)
          log_padlock(menu_name .. " " .. name .. ": switched on at check " .. checks
            .. ", visible now=" .. tostring(safe_call(icon, "IsVisible")))
        end
      end
      run_later(timer, PADLOCK_CHECK_MS, check_padlocks)
    end
    check_padlocks()
  end

  ---------------------------------------------------------------------------
  -- PISTOLS ONLY (0.16)
  ---------------------------------------------------------------------------

  local function log_picker(text)
    if diag.picker_lines >= MAX_PICKER_LINES then return end
    diag.picker_lines = diag.picker_lines + 1
    log_line("PICKER " .. text)
  end

  local function is_weapon_picker(game_name)
    return tostring(game_name):find(WEAPON_PICKER_HASH, 1, true) ~= nil
  end

  local function is_class_allowed(class_name)
    return ALLOWED_WEAPON_CLASSES[class_name] == true
  end

  -- Names we don't recognise (empty, other shapes) are left to the game.
  local function is_weapon_allowed(weapon_name)
    local kind = weapon_name:match("^%w+_(%a+)_")
    return kind == nil or ALLOWED_WEAPON_KINDS[kind] == true
  end

  -- Wrap one game function that the picker calls. While the picker is open,
  -- "change" gets the list of results first (and may edit it), then the
  -- arguments of the call. Everything else passes through untouched.
  local function wrap_picker_function(module_name, hash, label, change)
    local module = rawget(_G, module_name)
    local key = type(module) == "table" and find_key_by_text(module, hash) or nil
    local original = key ~= nil and module[key] or nil
    if type(original) ~= "function" then log_line("PICKER " .. label .. " not found"); return end

    local record = { owner = module, key = key, original = original }
    record.wrapper = function(...)
      local results = pack(original(...))
      if diag.picker_open then
        local ok, problem = pcall(change, results, ...)
        if not ok then log_picker("ERROR " .. label .. ": " .. tostring(problem)) end
      end
      return unpack(results, 1, results.count)
    end
    if pcall(function() module[key] = record.wrapper end) then
      diag.wrapped[#diag.wrapped + 1] = record
      log_line("PICKER " .. label .. " wrapped")
    else
      log_line("PICKER " .. label .. " could not be wrapped")
    end
  end

  -- Log a text once per picker opening.
  local function log_picker_once(text, with_caller)
    if diag.picker_seen[text] then return end
    diag.picker_seen[text] = true
    log_picker(text .. (with_caller and (" from " .. caller_text():sub(1, 400)) or ""))
  end

  -- The game's own "restricted" always stands; we only turn a "not
  -- restricted" into "restricted".
  local function restrict_class(results, class_name)
    if results[1] ~= false or type(class_name) ~= "string" or class_name == "" then return end
    local allowed = is_class_allowed(class_name) or class_name == diag.picker_extra_class
    if not allowed then results[1] = true end
    log_picker_once("ASKED class " .. class_name .. (allowed and " allowed" or " RESTRICTED"))
  end

  local function restrict_weapon(results, weapon_name)
    if results[1] ~= false or type(weapon_name) ~= "string" then return end
    if not is_weapon_allowed(weapon_name) then results[1] = true end
  end

  -- Call a game function by module name and hash; nil when that fails.
  local function call_game_function(module_name, hash, ...)
    local module = rawget(_G, module_name)
    local key = type(module) == "table" and find_key_by_text(module, hash) or nil
    if key == nil then return nil end
    local ok, answer = pcall(module[key], ...)
    if ok then return answer end
    return nil
  end

  -- When the equipped primary is not a pistol, remember its class, so
  -- restrict_class leaves that one tab open.
  local function note_equipped_weapon(menu_data)
    diag.picker_equipped = nil
    diag.picker_extra_class = nil
    if diag.picker_slot ~= PRIMARY_SLOT then return end
    local controller = safe_get(menu_data, "controllerIndex") or 0
    local weapon_name = call_game_function("LOADOUT", EQUIPPED_WEAPON_HASH, controller, PRIMARY_SLOT)
    if type(weapon_name) == "string" and not is_weapon_allowed(weapon_name) then
      diag.picker_equipped = weapon_name
      -- Opening 1, 3, 5...: test B, two tabs. Opening 2, 4, 6...: test A,
      -- PISTOLS only. Once A works, always A.
      diag.picker_tests = diag.picker_tests + 1
      if diag.picker_tests % 2 == 1 and not diag.lone_tab_works then
        diag.picker_extra_class = call_game_function("WEAPON", WEAPON_CLASS_HASH, weapon_name)
      end
    end
    log_picker("EQUIPPED " .. short_text(weapon_name) .. ", extra tab for class " .. tostring(diag.picker_extra_class))
  end

  -- The text a widget shows. The game puts invisible marker characters
  -- (codes 30 and 31) around its texts; without removing them no text
  -- ever equals "PISTOLS".
  local function shown_text(widget)
    local text = safe_call(widget, "getText")
    if type(text) ~= "string" then return nil end
    return (text:gsub("%c", ""))
  end

  -- Is this text visible somewhere under a widget?
  local function has_visible_text(start, wanted_text)
    local visited = 0
    local function search(widget, depth)
      visited = visited + 1
      if visited > 4000 or depth > 24 then return false end
      if safe_call(widget, "IsVisible") == false or safe_call(widget, "GetAlpha") == 0 then return false end
      if shown_text(widget) == wanted_text then return true end
      local child = safe_call(widget, "getFirstChild")
      while child ~= nil do
        if search(child, depth + 1) then return true end
        child = safe_call(child, "getNextSibling")
      end
      return false
    end
    return search(start, 0)
  end

  -- The picker's tab number 1, 2, 3... (nil when it is not there).
  local function find_class_tab(menu, number)
    return find_widget(menu, CLASS_TAB_ID .. number)
  end

  -- All tabs in the row, left to right: { number = , widget = }.
  local function list_class_tabs(menu)
    local tabs = {}
    local first_tab = find_class_tab(menu, 1)
    local child = safe_call(safe_call(first_tab, "getParent"), "getFirstChild")
    while child ~= nil and #tabs < MAX_CLASS_TABS do
      local number = tostring(safe_get(child, "id")):match("^" .. CLASS_TAB_ID .. "(%d+)$")
      if number ~= nil then tabs[#tabs + 1] = { number = tonumber(number), widget = child } end
      child = safe_call(child, "getNextSibling")
    end
    return tabs
  end

  -- The first text in a widget, hidden or not.
  local function first_text(widget)
    local text = shown_text(widget)
    if text ~= nil and text:find("%S") then return text end
    local child = safe_call(widget, "getFirstChild")
    while child ~= nil do
      local found = first_text(child)
      if found ~= nil then return found end
      child = safe_call(child, "getNextSibling")
    end
    return nil
  end

  -- One line about every tab: text, visible, alpha, place. "?" = the widget
  -- has no such function.
  local function tab_row_text(menu)
    local parts = {}
    for _, entry in ipairs(list_class_tabs(menu)) do
      local number, tab = entry.number, entry.widget
      local place = safe_call(tab, "GetAnchorsAndPosition")
      local visible, alpha = safe_call(tab, "IsVisible"), safe_call(tab, "GetAlpha")
      parts[#parts + 1] = number .. "=" .. tostring(first_text(tab))
        .. " visible:" .. (visible == nil and "?" or tostring(visible))
        .. " alpha:" .. (alpha == nil and "?" or tostring(alpha))
        .. " left:" .. tostring(safe_get(place, "left")) .. " right:" .. tostring(safe_get(place, "right"))
    end
    return #parts == 0 and "no tabs" or table.concat(parts, " | ")
  end

  -- Log the row of tabs every time it changes, while the picker is open:
  -- shows when the game refills it for BUILDS and STORE and back.
  local function watch_tab_row(menu)
    local timer = new_menu_timer(menu)
    local my_menu_number = diag.menus_seen
    local last_text, checks = nil, 0
    local function check()
      if not diag.enabled or diag.menus_seen ~= my_menu_number then return end
      checks = checks + 1
      local text = tab_row_text(menu)
      if text ~= last_text then
        last_text = text
        log_picker("ROW " .. (checks * ROW_CHECK_MS) .. "ms " .. text)
      end
      if checks < MAX_ROW_CHECKS then run_later(timer, ROW_CHECK_MS, check) end
    end
    if timer ~= nil then run_later(timer, ROW_CHECK_MS, check) end
  end

  -- The functions a widget offers, once per game start. Only readable names
  -- that have to do with tabs, lists and focus.
  local function log_widget_functions(label, widget)
    if diag.functions_logged[label] then return end
    diag.functions_logged[label] = true
    local names, seen = {}, {}
    local function collect(source, depth)
      if type(source) ~= "table" or depth > 6 or seen[source] then return end
      seen[source] = true
      pcall(function()
        for key, value in pairs(source) do
          if type(key) == "string" and type(value) == "function"
            and contains_any_word(key:lower(), WIDGET_FUNCTION_WORDS) then names[#names + 1] = key end
        end
      end)
      collect(rawget(source, "__index"), depth + 1)
      collect(getmetatable(source), depth + 1)
    end
    local ok, meta = pcall(getmetatable, widget)
    if ok then collect(meta, 0) end
    log_picker("FUNCTIONS " .. label .. ": metatable is a " .. type(meta) .. ", " .. #names .. " names")
    log_name_list("PICKER FUNCTIONS " .. label .. ": ", names)
    local known = {}
    for _, name in ipairs(ROW_FUNCTION_NAMES) do
      if type(safe_get(widget, name)) == "function" then known[#known + 1] = name end
    end
    log_picker("FUNCTIONS " .. label .. " has: " .. table.concat(known, ", "))
  end

  -- Log, once each, the events a tab receives, and keep the name of the
  -- event that says "tab <index> is now selected": the name is a hash we
  -- cannot write ourselves. Every event is passed on.
  local function watch_events(part, label)
    local original = safe_get(part, "processEvent")
    if type(original) ~= "function" then log_picker("TAB " .. label .. " takes no events"); return end
    local seen = {}
    pcall(function()
      part.processEvent = function(widget, event, ...)
        local event_name = safe_get(event, "name")
        local name = tostring(event_name)
        if name:find(TAB_SELECTED_EVENT, 1, true) then diag.tab_selected_name = event_name end
        local key = name .. tostring(safe_get(event, "index"))
        if diag.enabled and not seen[key] then
          seen[key] = true
          log_picker("TAB EVENT " .. label .. " " .. object_detail_text(event))
        end
        return original(widget, event, ...)
      end
    end)
  end

  local function focus_event(name)
    return { name = name, controller = 0, focusType = safe_get(rawget(_G, "FocusType"), "Gamepad") }
  end

  local function tab_selected_event(number)
    return { name = diag.tab_selected_name, index = number, isMenuFlow = false,
      focusType = safe_get(rawget(_G, "FocusType"), "Gamepad") }
  end

  -- Do the tries one after the other; after each one wait, then ask "is it
  -- done?". Stops at the first one that worked.
  local function run_tries(menu, title, tries, is_done, when_finished)
    local timer = new_menu_timer(menu)
    if timer == nil then log_picker(title .. " error: could not create a timer"); return end
    local my_menu_number = diag.menus_seen
    local number = 0
    local function next_try()
      if not diag.enabled or diag.menus_seen ~= my_menu_number then return end
      if number > 0 and is_done() then
        log_picker(title .. " RESULT works: " .. tries[number].label)
        when_finished(tries[number].label)
        return
      end
      number = number + 1
      local try = tries[number]
      if try == nil then
        log_picker(title .. " RESULT nothing worked (" .. #tries .. " tries)")
        when_finished(nil)
        return
      end
      local ok, problem = pcall(try.action)
      log_picker(title .. " TRY " .. number .. " " .. try.label .. (ok and "" or " FAILED: " .. tostring(problem)))
      run_later(timer, TAB_TRY_MS, next_try)
    end
    run_later(timer, FIRST_TRY_MS, next_try)
  end

  -- Test A, only the PISTOLS tab: is there an event that makes the game list
  -- the pistols although the tab counts as selected already?
  local function test_lone_tab(menu)
    local function tab() return find_class_tab(menu, 1) end
    local function row() return tab():getParent() end
    local tries = {
      { label = "gain_focus", action = function() tab():processEvent(focus_event("gain_focus")) end },
      { label = "lose_focus, gain_focus", action = function()
        tab():processEvent(focus_event("lose_focus"))
        tab():processEvent(focus_event("gain_focus"))
      end },
    }
    if diag.tab_selected_name ~= nil then
      local receivers = {
        { label = "tab", get = tab },
        { label = "row", get = row },
        { label = "row's parent", get = function() return row():getParent() end },
        { label = "menu", get = function() return menu end },
      }
      for _, receiver in ipairs(receivers) do
        tries[#tries + 1] = { label = "selected 1 to the " .. receiver.label, action = function()
          receiver.get():processEvent(tab_selected_event(1))
        end }
      end
      for _, receiver in ipairs(receivers) do
        tries[#tries + 1] = { label = "selected 2, then 1 to the " .. receiver.label, action = function()
          receiver.get():processEvent(tab_selected_event(2))
          receiver.get():processEvent(tab_selected_event(1))
          tab():processEvent(focus_event("gain_focus"))
        end }
      end
    end
    tries[#tries + 1] = { label = "row RefreshContent, gain_focus", action = function()
      row():RefreshContent()
      tab():processEvent(focus_event("gain_focus"))
    end }
    run_tries(menu, "LONE TAB", tries,
      function() return has_visible_text(menu, LISTED_PISTOL_TEXT) end,
      function(winner) if winner ~= nil then diag.lone_tab_works = true end end)
  end

  -- Test B, two tabs: switch to the pistols as 0.21 did, then try to get
  -- the other tab off the screen. ROW lines show what the game does after.
  local function test_remove_tab(menu)
    local pistols_number, extra_number = nil, nil
    local function extra_tab() return find_class_tab(menu, extra_number) end
    local function extra_is_gone()
      local tab = extra_tab()
      return tab == nil or safe_call(tab, "IsVisible") == false or safe_call(tab, "GetAlpha") == 0
    end

    local removals = {
      { label = "SetVisible(false)", action = function() extra_tab():SetVisible(false) end },
      { label = "SetAlpha(0)", action = function() extra_tab():SetAlpha(0, 0) end },
      { label = "class restricted, row RefreshContent", action = function()
        diag.picker_extra_class = nil
        diag.picker_seen = {}            -- log again what is asked now
        find_class_tab(menu, pistols_number):getParent():RefreshContent()
      end },
    }
    local switch = { { label = "gain_focus", action = function()
      for _, entry in ipairs(list_class_tabs(menu)) do
        if first_text(entry.widget) == PISTOLS_TAB_TEXT then pistols_number = entry.number
        elseif extra_number == nil then extra_number = entry.number end
        watch_events(entry.widget, "tab " .. entry.number)
      end
      if pistols_number == nil or extra_number == nil then error("tabs not found: " .. tab_row_text(menu)) end
      local tab = find_class_tab(menu, pistols_number)
      log_widget_functions("tab", tab)
      log_widget_functions("row", tab:getParent())
      log_widget_functions("row's parent", tab:getParent():getParent())
      tab:processEvent(focus_event("gain_focus"))
    end } }
    run_tries(menu, "TWO TABS", switch,
      function() return has_visible_text(menu, LISTED_PISTOL_TEXT) end,
      function(winner)
        if winner ~= nil then run_tries(menu, "REMOVE TAB", removals, extra_is_gone, function() end) end
      end)
  end

  local function test_tabs(menu)
    if diag.picker_equipped == nil then return end       -- a pistol is equipped, or it is the melee slot
    watch_tab_row(menu)
    if diag.picker_extra_class ~= nil then test_remove_tab(menu) else test_lone_tab(menu) end
  end

  -- Before any menu is built: is it the weapon picker, opened in Cursed?
  -- (lock_seen_on = the game said "locked" on the loadout screen before it.)
  local function update_picker(game_name, menu_data)
    diag.picker_open = diag.flips_on and diag.lock_seen_on and is_weapon_picker(game_name)
    if not diag.picker_open then return end
    diag.picker_slot = safe_get(menu_data, "weaponSlot")
    if not diag.picker_wrapped then
      diag.picker_wrapped = true
      wrap_picker_function("Restrictions", CLASS_CHECK_HASH, "class check", restrict_class)
      wrap_picker_function("Restrictions", WEAPON_CHECK_HASH, "weapon check", restrict_weapon)
    end
    diag.picker_seen = {}
    log_picker("OPEN data: " .. object_detail_text(menu_data))
    note_equipped_weapon(menu_data)
  end

  -- Log the texts visible in the picker (tab names, weapon names, locks).
  local function log_picker_texts(menu, already_logged)
    local visited = 0
    local function visit(widget, depth)
      visited = visited + 1
      if visited > 4000 or depth > 24 then return end
      if safe_call(widget, "IsVisible") == false or safe_call(widget, "GetAlpha") == 0 then return end
      local text = safe_call(widget, "getText")
      if type(text) == "string" and text ~= "" and not already_logged[text] then
        already_logged[text] = true
        log_picker("TEXT " .. short_text(text))
      end
      local child = safe_call(widget, "getFirstChild")
      while child ~= nil do
        visit(child, depth + 1)
        child = safe_call(child, "getNextSibling")
      end
    end
    visit(menu, 0)
    log_picker("TEXTS DONE, parts seen=" .. visited)
  end

  local function start_picker_texts(menu)
    local my_menu_number = diag.menus_seen
    local already_logged = {}
    for _, delay_ms in ipairs(PICKER_TEXT_TIMES_MS) do
      local timer = new_menu_timer(menu)
      if timer ~= nil then
        run_later(timer, delay_ms, function()
          if diag.enabled and diag.menus_seen == my_menu_number then log_picker_texts(menu, already_logged) end
        end)
      end
    end
  end

  ---------------------------------------------------------------------------
  -- The menu hook: wrap MenuBuilder.buildMenu, which builds every menu.
  ---------------------------------------------------------------------------
  local menu_builder, original_build_menu, our_build_menu

  local function is_traced_menu(game_name)
    for _, name in ipairs(TRACED_MENU_NAMES) do
      if is_name(game_name, name) then return name end
    end
    return nil
  end

  local function before_menu_built(game_name, menu_data)
    local traced = is_traced_menu(game_name)
    if traced and TRACE_CALLS then start_trace_window(traced) end   -- wraps the modules on first use
    update_flips_for_menu(game_name)                 -- flips go on top of the tracer wrappers
    update_picker(game_name, menu_data)
  end

  local function after_menu_built(game_name, menu)
    diag.menus_seen = diag.menus_seen + 1
    local name = readable_menu_name(game_name)
    local number = diag.menus_seen
    log_line("MENU OPEN #" .. number .. " " .. name .. " stack=" .. menu_stack_text())
    -- Only in Cursed: elsewhere the game never says "locked".
    if menu ~= nil and diag.lock_seen_on and name_in_list(game_name, FLIP_ON_MENU_NAMES) then
      show_padlock_icons(menu, name)
    end
    if menu ~= nil and diag.picker_open then
      test_tabs(menu)
      start_picker_texts(menu)
    end
    if LOG_WIDGET_TREES and menu ~= nil then
      run_later(menu, 1500, function() log_tree(menu, "#" .. number .. " " .. name) end)
    end
  end

  local function try_hook()
    menu_builder = rawget(_G, "MenuBuilder")
    local current = safe_get(menu_builder, "buildMenu")
    if type(current) ~= "function" then return false end
    if current == our_build_menu then return true end

    original_build_menu = current
    our_build_menu = function(game_name, scoped_data, ...)
      if diag.enabled then pcall(before_menu_built, game_name, scoped_data) end
      local results = pack(original_build_menu(game_name, scoped_data, ...))
      if diag.enabled then pcall(after_menu_built, game_name, results[1]) end
      return unpack(results, 1, results.count)
    end
    local ok = pcall(function() menu_builder.buildMenu = our_build_menu end)
    if ok then log_line("hooked MenuBuilder.buildMenu (try " .. diag.hook_tries .. ")") end
    return ok
  end

  -- Undo everything (used when this file is loaded again).
  diag.stop = function()
    diag.tracing = false
    diag.flips_on = false
    unwrap_modules()
    if menu_builder ~= nil and our_build_menu ~= nil then
      pcall(function()
        if menu_builder.buildMenu == our_build_menu then menu_builder.buildMenu = original_build_menu end
      end)
    end
    diag.enabled = false
  end

  -- MenuBuilder may not exist yet when this file loads: retry every second.
  local function keep_trying()
    if not diag.enabled then return end
    diag.hook_tries = diag.hook_tries + 1
    if try_hook() then return end
    if diag.hook_tries >= MAX_HOOK_TRIES then
      log_line("gave up: MenuBuilder.buildMenu not found")
      return
    end
    if not run_later(lui_root(), HOOK_RETRY_MS, keep_trying) then
      log_line("could not hook and has no timer to retry (try " .. diag.hook_tries .. ")")
    end
  end

  log_line("loaded, version " .. VERSION)
  keep_trying()
end
