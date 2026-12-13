-- Cursed Starting Loadout: the menu part.
--
-- Before a Cursed match, the Confirm Loadout (Ready Up) and Edit Loadout
-- screens lock every slot. This file changes that, in Cursed modes only:
--   1. The pistol (primary) and melee slots can be edited.
--   2. Tactical and lethal stay locked, and show the game's own padlock.
--   3. The primary slot's weapon picker offers pistols only, also when
--      something else is equipped.
-- The scripts folder then gives the player those weapons in the match.
-- The debug log is in cursed_starting_loadout_menu_debug_log_post.lua.
--
-- Words used here:
--   widget   one piece of a menu: a button, a text, an image...
--   module   a Lua table of game functions, such as CONDITIONS.
--   hash     the game stores most names as numbers; "#x0fa7..." is such a
--            name. The comment next to each one says what it is.
--   wrap     put our function in place of a game function. Ours calls the
--            original first and passes its answer on, changed or not.
--   class    a weapon's group in the game: weapon_pistol, weapon_assault...
--
-- Lua and game functions used here:
--   pcall            run something; an error comes back as a value instead of
--                    stopping the game (Lua's try/catch).
--   rawget(_G, name) read a global (a name every file can see); nil when it
--                    does not exist.
--   xhash(text)      the game's function that turns a name into its hash.
--   MenuBuilder.buildMenu( name, data )   builds a screen and returns it.
--   LUI.UIElement.new(), addElement       make an empty widget, put it in
--                    another one.
--   getFirstChild, getNextSibling         walk through the widgets inside a
--                    widget, one by one.
--   SetVisible       show or hide a widget.
--   Wait( ms ).onComplete                 run a function after a pause.
--   processEvent     tell a widget that something happened to it, such as
--                    "gain_focus": a controller moved onto it.
--
-- How each of these was found and proven: docs/NOTES.md.

do
  ---------------------------------------------------------------------------
  -- Names in the game
  ---------------------------------------------------------------------------
  local LOADOUT_SCREENS = { "ZMLoadoutConfirmation", "ZMLoadoutOverview" }   -- Ready Up, Edit Loadout
  -- Back on one of these, the player has left the loadout screens: map select,
  -- the Zombies menu, the main menu.
  local SCREENS_AFTER_LEAVING = { "ZMMatchSelection", "ZMMainMenu", "mainmenu" }
  local WEAPON_PICKER_SCREEN = "#x044300646996dd154"          -- the screen that lists weapons for a slot

  -- Functions of the game: the module each one is in, what it gets and answers.
  local IS_LOADOUT_LOCKED = "#x0fa74a555af5ae806"             -- CONDITIONS: (controller) -> locked in this mode?
  local IS_WEAPON_CLASS_RESTRICTED = "#x0d90a19e867ee86ba"    -- Restrictions: (class name) -> restricted?
  local IS_WEAPON_RESTRICTED = "#x01a8455c98823a980"          -- Restrictions: (weapon name) -> restricted?
  local GET_EQUIPPED_WEAPON = "#x05332ce251602c7a1"           -- LOADOUT: (controller, slot) -> weapon name
  local GET_WEAPON_CLASS = "#x05bc2faa8af806c59"              -- WEAPON: (weapon name) -> class name

  local EQUIPMENT_CARD_FILE = "#x43864af90e0c92084"           -- game file of the tactical and lethal cards

  local EQUIPMENT_CARD_IDS = {
    tactical = "xhash: #x055b8e2d341f05380",
    lethal = "xhash: #x0ad48027e9fe8a6e9",
  }
  local PADLOCK_ICON_ID = "xhash: #x01ffecc209dece68f"        -- part of each card, normally switched off
  local FIRST_TAB_ID = "#x0cb1a77bc71036960_1"                -- the picker's first tab

  local PRIMARY_SLOT = 0                                      -- the picker's "weaponSlot"; melee is 2
  -- Melee is allowed too, because the melee slot uses the same picker. The
  -- game has two melee classes and asks about both.
  local ALLOWED_WEAPON_CLASSES = { weapon_pistol = true, weapon_melee = true, weapon_melee2 = true }
  -- The second part of a weapon name is its kind: sat_PI_alcor, t10_ME_knife.
  local ALLOWED_WEAPON_KINDS = { pi = true, me = true }

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local SEARCH_RETRY_MS = 250            -- pause between two tries to find a widget
  local MAX_SEARCH_TRIES = 20            -- then give up (5 seconds)
  local MAX_SEARCH_DEPTH = 14            -- how many widgets inside each other to search
  local FOCUS_TAB_AFTER_MS = 600         -- let the picker finish opening first
  local HOOK_RETRY_MS = 1000             -- pause between two looks for MenuBuilder at game start
  local MAX_HOOK_TRIES = 120             -- then give up (2 minutes)

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedStartingLoadoutMenu")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    wrapped_functions = {},              -- game functions we wrapped, by hash
    screens_built = 0,                   -- goes up with every screen; tells a timer its screen is gone
    in_loadout_menus = false,            -- Confirm Loadout, Edit Loadout or a screen opened from them
    is_cursed = false,                   -- the game said "locked" on the latest loadout screen
    picker_open = false,                 -- the weapon picker is open, in Cursed
  }
  rawset(_G, "CursedStartingLoadoutMenu", state)

  ---------------------------------------------------------------------------
  -- Small helpers. Reading a field a game object does not have can throw an
  -- error, so every read goes through pcall (Lua's try/catch).
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one, so look it
  -- up every time.
  local function log_line(message)
    local menu_log = rawget(_G, "CursedStartingLoadoutMenuLog")
    if menu_log ~= nil then menu_log.add_line(message) end
  end

  local function get_field(object, name)
    local succeeded, value = pcall(function() return object[name] end)
    if succeeded then return value end
    return nil
  end

  -- object:method(...), or nil when that fails.
  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local succeeded, result = pcall(method, object, ...)
    if succeeded then return result end
    return nil
  end

  -- Run one of our own steps; an error is logged and never reaches the game.
  local function run_safely(step_name, step, ...)
    local succeeded, error_message = pcall(step, ...)
    if not succeeded then log_line("ERROR in " .. step_name .. ": " .. tostring(error_message)) end
  end

  -- Screen names arrive as text or as a hash.
  local function is_screen_in_list(screen_name, names)
    local xhash = rawget(_G, "xhash")
    for _, name in ipairs(names) do
      if screen_name == name then return true end
      if type(xhash) == "function" then
        local succeeded, hashed = pcall(xhash, name)
        if succeeded and screen_name == hashed then return true end
      end
    end
    return false
  end

  -- Keep every value a function returned, even trailing nils.
  local function keep_all_results(...) return { count = select("#", ...), ... } end

  -- Is this game file in the chain of calls that led here? Lua shows only
  -- the nearest callers of a long chain. How many game callers that covers
  -- depends on how deep our own calls are, so retest the tactical and lethal
  -- lock after changing the calls between here and the wrapper.
  local function was_called_from(game_file)
    local succeeded, call_chain = pcall(debug.traceback, "", 1)
    return succeeded and call_chain:find(game_file, 1, true) ~= nil
  end

  local function find_widget(start_widget, wanted_id, depth)
    depth = depth or 0
    if depth > MAX_SEARCH_DEPTH then return nil end
    if tostring(get_field(start_widget, "id")) == wanted_id then return start_widget end
    local child = call_method(start_widget, "getFirstChild")
    while child ~= nil do
      local found = find_widget(child, wanted_id, depth + 1)
      if found ~= nil then return found end
      child = call_method(child, "getNextSibling")
    end
    return nil
  end

  -- A timer is an empty widget of our own; it disappears with its screen.
  -- Never use a game widget: a second Wait() cancels the first one.
  local function new_timer(screen)
    local timer = LUI.UIElement.new()
    screen:addElement(timer)
    return timer
  end

  -- The action is skipped when another screen was built in the meantime:
  -- its widgets may be gone.
  local function run_later(timer, delay_ms, action)
    local this_screen = state.screens_built
    timer:Wait(delay_ms).onComplete = function()
      if state.active and state.screens_built == this_screen then run_safely("timer", action) end
    end
  end

  -- Call "try_once" until it returns true, the screen is gone, or we give up.
  local function keep_trying_on_screen(screen, first_delay_ms, goal, try_once)
    local timer = new_timer(screen)
    local tries = 0
    local function next_try()
      tries = tries + 1
      if try_once() then return end
      if tries >= MAX_SEARCH_TRIES then log_line("gave up: " .. goal); return end
      run_later(timer, SEARCH_RETRY_MS, next_try)
    end
    if first_delay_ms == 0 then next_try() else run_later(timer, first_delay_ms, next_try) end
  end

  ---------------------------------------------------------------------------
  -- Game functions: find them, call them, wrap them
  ---------------------------------------------------------------------------
  local function find_game_function(module_name, function_hash)
    local module = rawget(_G, module_name)
    if type(module) ~= "table" then return nil end
    for function_key, value in pairs(module) do
      if tostring(function_key) == "xhash: " .. function_hash and type(value) == "function" then
        return value, module, function_key
      end
    end
    return nil
  end

  local function call_game_function(module_name, function_hash, ...)
    local game_function = find_game_function(module_name, function_hash)
    if game_function == nil then return nil end
    local succeeded, answer = pcall(game_function, ...)
    if succeeded then return answer end
    return nil
  end

  -- change_answer( the game's answer, first argument ) returns the new answer.
  local function wrap_game_function(module_name, function_hash, change_answer)
    if state.wrapped_functions[function_hash] then return end
    local original_function, module, function_key = find_game_function(module_name, function_hash)
    if original_function == nil then log_line("not found: " .. module_name .. " " .. function_hash); return end

    local function wrapper(...)
      if not state.active then return original_function(...) end
      local results = keep_all_results(original_function(...))
      local succeeded, new_answer = pcall(change_answer, results[1], (...))
      if succeeded then results[1] = new_answer else log_line("ERROR in " .. function_hash .. ": " .. tostring(new_answer)) end
      return unpack(results, 1, results.count)
    end
    module[function_key] = wrapper
    state.wrapped_functions[function_hash] = { module = module, key = function_key, original = original_function, wrapper = wrapper }
  end

  ---------------------------------------------------------------------------
  -- 1. The lock: open for pistol and melee, kept for tactical and lethal.
  -- The game asks one question for the whole mode, without saying for which
  -- slot, so we look at which game file is asking.
  ---------------------------------------------------------------------------
  local function answer_lock_check(is_locked)
    if not state.in_loadout_menus or is_locked ~= true then return is_locked end
    state.is_cursed = true               -- only the Cursed modes say "locked" here
    -- Two steps on purpose: "return was_called_from(...)" would change how
    -- many callers it can see.
    local stays_locked = was_called_from(EQUIPMENT_CARD_FILE)
    return stays_locked
  end

  ---------------------------------------------------------------------------
  -- 2. The padlock icon on the tactical and lethal cards
  ---------------------------------------------------------------------------
  local function show_padlocks(screen)
    for card_name, card_id in pairs(EQUIPMENT_CARD_IDS) do
      keep_trying_on_screen(screen, 0, card_name .. " padlock not found", function()
        local card = find_widget(screen, card_id)
        local icon = card ~= nil and find_widget(card, PADLOCK_ICON_ID) or nil
        if icon == nil then return false end
        icon:SetVisible(true)
        return true
      end)
    end
  end

  ---------------------------------------------------------------------------
  -- 3. Pistols only in the primary slot's weapon picker
  ---------------------------------------------------------------------------
  local function answer_class_check(is_restricted, class_name)
    if not state.picker_open or is_restricted ~= false or type(class_name) ~= "string" or class_name == "" then
      return is_restricted
    end
    return not ALLOWED_WEAPON_CLASSES[class_name]
  end

  local function answer_weapon_check(is_restricted, weapon_name)
    if not state.picker_open or is_restricted ~= false or type(weapon_name) ~= "string" then return is_restricted end
    local weapon_kind = weapon_name:match("^%w+_(%a+)_")
    return weapon_kind ~= nil and not ALLOWED_WEAPON_KINDS[weapon_kind]         -- names we don't recognise stay allowed
  end

  -- The class of the equipped primary weapon, such as "weapon_assault".
  local function equipped_primary_class(controller)
    local weapon_name = call_game_function("LOADOUT", GET_EQUIPPED_WEAPON, controller, PRIMARY_SLOT)
    if type(weapon_name) ~= "string" then return nil end
    return call_game_function("WEAPON", GET_WEAPON_CLASS, weapon_name)
  end

  -- The picker opens on the class of the equipped weapon. If that is not a
  -- pistol, the list shows only that weapon, although PISTOLS is the only
  -- tab. Give the tab focus, once, like a controller does: then the game
  -- lists the pistols. Leave the tab alone after that: when the player picks
  -- a weapon, the game reuses it for BUILDS.
  local function list_the_pistols(picker, picker_data)
    local slot = get_field(picker_data, "weaponSlot")
    local controller = get_field(picker_data, "controllerIndex") or 0
    local class_name = slot == PRIMARY_SLOT and equipped_primary_class(controller) or nil
    log_line("weapon picker: slot " .. tostring(slot) .. ", equipped class " .. tostring(class_name))
    if type(class_name) ~= "string" or class_name == "" or ALLOWED_WEAPON_CLASSES[class_name] then return end

    keep_trying_on_screen(picker, FOCUS_TAB_AFTER_MS, "pistols tab not found", function()
      local pistols_tab = find_widget(picker, FIRST_TAB_ID)
      if pistols_tab == nil then return false end
      pistols_tab:processEvent({ name = "gain_focus", controller = controller, focusType = FocusType.Gamepad })
      log_line("pistols tab focused, the pistols should be listed now")
      return true
    end)
  end

  ---------------------------------------------------------------------------
  -- The hook: MenuBuilder.buildMenu builds every screen of the game
  ---------------------------------------------------------------------------
  local function before_screen_is_built(screen_name, screen_data)
    if is_screen_in_list(screen_name, LOADOUT_SCREENS) then
      wrap_game_function("CONDITIONS", IS_LOADOUT_LOCKED, answer_lock_check)
      wrap_game_function("Restrictions", IS_WEAPON_CLASS_RESTRICTED, answer_class_check)
      wrap_game_function("Restrictions", IS_WEAPON_RESTRICTED, answer_weapon_check)
      state.in_loadout_menus = true
      state.is_cursed = false            -- asked again while this screen is built
    elseif is_screen_in_list(screen_name, SCREENS_AFTER_LEAVING) then
      state.in_loadout_menus = false
    end

    state.picker_open = state.in_loadout_menus and state.is_cursed
      and tostring(screen_name):find(WEAPON_PICKER_SCREEN, 1, true) ~= nil
  end

  local function after_screen_is_built(screen_name, screen_data, screen)
    state.screens_built = state.screens_built + 1
    if screen == nil then return end
    if state.picker_open then
      list_the_pistols(screen, screen_data)
    elseif state.is_cursed and is_screen_in_list(screen_name, LOADOUT_SCREENS) then
      log_line("Cursed loadout screen: pistol and melee open, tactical and lethal locked")
      show_padlocks(screen)
    end
  end

  local menu_builder, original_build_menu, our_build_menu

  local function hook_build_menu()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build_menu = get_field(menu_builder, "buildMenu")
    if type(original_build_menu) ~= "function" then return false end
    our_build_menu = function(screen_name, screen_data, ...)
      if not state.active then return original_build_menu(screen_name, screen_data, ...) end
      run_safely("before_screen_is_built", before_screen_is_built, screen_name, screen_data)
      local results = keep_all_results(original_build_menu(screen_name, screen_data, ...))
      run_safely("after_screen_is_built", after_screen_is_built, screen_name, screen_data, results[1])
      return unpack(results, 1, results.count)
    end
    menu_builder.buildMenu = our_build_menu
    return true
  end

  -- Undo everything (used when this file is loaded again).
  function state.stop()
    state.active = false
    for _, wrapped in pairs(state.wrapped_functions) do
      if wrapped.module[wrapped.key] == wrapped.wrapper then wrapped.module[wrapped.key] = wrapped.original end
    end
    if our_build_menu ~= nil and menu_builder.buildMenu == our_build_menu then
      menu_builder.buildMenu = original_build_menu
    end
  end

  -- MenuBuilder may not exist yet when this file loads.
  local hook_tries, hook_timer = 0, nil
  local function keep_trying_to_hook()
    if not state.active then return end
    hook_tries = hook_tries + 1
    if hook_build_menu() then log_line("menu part ready"); return end
    if hook_tries >= MAX_HOOK_TRIES then log_line("gave up: MenuBuilder.buildMenu not found"); return end
    hook_timer = hook_timer or new_timer(LUI.GetRoot())
    run_later(hook_timer, HOOK_RETRY_MS, keep_trying_to_hook)
  end
  run_safely("start", keep_trying_to_hook)
end
