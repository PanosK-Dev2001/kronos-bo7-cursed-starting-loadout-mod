-- Cursed Starting Loadout: the menu part.
--
-- Before a Cursed match, the Confirm Loadout (Ready Up) and Edit Loadout
-- screens lock every slot. This file changes that, in Cursed modes only:
--   1. The pistol (primary) and melee slots can be edited.
--   2. Tactical and lethal stay locked, and show the game's own padlock.
--   3. The primary slot's weapon picker offers pistols only. If something
--      else is equipped, the picker opens on that weapon for a moment, then
--      switches to the pistols and removes the other tab.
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
--
-- How each of these was found and proven: docs/NOTES.md.

do
  ---------------------------------------------------------------------------
  -- Names in the game
  ---------------------------------------------------------------------------
  local LOADOUT_SCREENS = { "ZMLoadoutConfirmation", "ZMLoadoutOverview" }   -- Ready Up, Edit Loadout
  local SCREENS_AFTER_LEAVING = { "ZMMatchSelection", "ZMMainMenu", "mainmenu" }
  local WEAPON_PICKER = "#x044300646996dd154"              -- the screen that lists weapons for a slot

  local LOCK_CHECK = "#x0fa74a555af5ae806"                 -- CONDITIONS: is the loadout locked in this mode?
  local CLASS_CHECK = "#x0d90a19e867ee86ba"                -- Restrictions: is this weapon class restricted?
  local WEAPON_CHECK = "#x01a8455c98823a980"               -- Restrictions: is this weapon restricted?
  local EQUIPPED_WEAPON = "#x05332ce251602c7a1"            -- LOADOUT: (controller, slot) -> weapon name
  local WEAPON_CLASS = "#x05bc2faa8af806c59"               -- WEAPON: (weapon name) -> class name

  local EQUIPMENT_CARD_FILE = "#x43864af90e0c92084"        -- game file of the tactical and lethal cards
  local TAB_ROW_FILE = "#x41db74a25852214a1"               -- game file that builds the picker's tabs

  local EQUIPMENT_CARDS = {
    tactical = "xhash: #x055b8e2d341f05380",
    lethal = "xhash: #x0ad48027e9fe8a6e9",
  }
  local PADLOCK_ICON = "xhash: #x01ffecc209dece68f"        -- part of each card, normally switched off
  local CLASS_TAB = "#x0cb1a77bc71036960_"                 -- a picker tab's id, followed by 1, 2, 3...
  local TAB_SELECTED_EVENT = "#x0b286975db5a765b3"         -- event all tabs get: tab "index" is now selected

  local PRIMARY_SLOT = 0                                   -- the picker's "weaponSlot"; melee is 2
  local PISTOL_CLASS = "weapon_pistol"
  -- Melee is allowed too, because the melee slot uses the same picker.
  local ALLOWED_CLASSES = { weapon_pistol = true, weapon_melee = true, weapon_melee2 = true }
  -- The second part of a weapon name is its kind: sat_PI_alcor, t10_ME_knife.
  local ALLOWED_KINDS = { pi = true, me = true }

  ---------------------------------------------------------------------------
  -- Timings
  ---------------------------------------------------------------------------
  local RETRY_MS = 250                   -- pause between two tries to find a widget
  local MAX_TRIES = 20
  local SWITCH_TAB_AFTER_MS = 600        -- let the picker finish opening first
  local RETURN_TO_PISTOLS_MS = 10        -- almost at once, but after the game has finished its own step
  local HOOK_RETRY_MS = 1000
  local MAX_HOOK_TRIES = 120

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedStartingLoadoutMenu")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,
    wrapped = {},                        -- game functions we wrapped, by hash
    screens_built = 0,                   -- goes up with every screen; tells a timer its screen is gone
    in_loadout_menus = false,
    is_cursed = false,                   -- the game said "locked" on the latest loadout screen
    picker_open = false,                 -- the weapon picker is open, in Cursed
    equipped_class = nil,                -- class of the equipped primary, only when it is not a pistol
    tab_classes = {},                    -- classes that got a tab, in order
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
    local ok, value = pcall(function() return object[name] end)
    if ok then return value end
    return nil
  end

  -- object:method(...), or nil when that fails.
  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local ok, result = pcall(method, object, ...)
    if ok then return result end
    return nil
  end

  -- Run one of our own steps; an error is logged and never reaches the game.
  local function run_safely(step_name, step, ...)
    local ok, problem = pcall(step, ...)
    if not ok then log_line("ERROR in " .. step_name .. ": " .. tostring(problem)) end
  end

  -- Screen names arrive as text or as a hash.
  local function is_one_of(screen_name, names)
    local xhash = rawget(_G, "xhash")
    for _, name in ipairs(names) do
      if screen_name == name then return true end
      if type(xhash) == "function" then
        local ok, hashed = pcall(xhash, name)
        if ok and screen_name == hashed then return true end
      end
    end
    return false
  end

  -- Keep every value a function returned, even trailing nils.
  local function pack(...) return { count = select("#", ...), ... } end

  -- Is this game file in the chain of calls that led here? Lua shows only
  -- the nearest callers of a long chain. How many game callers that covers
  -- depends on how deep our own calls are, so retest the tactical and lethal
  -- lock after changing the calls between here and the wrapper.
  local function was_called_from(game_file)
    local ok, call_chain = pcall(debug.traceback, "", 1)
    return ok and call_chain:find(game_file, 1, true) ~= nil
  end

  local function find_widget(start, wanted_id, depth)
    depth = depth or 0
    if depth > 14 then return nil end
    if tostring(get_field(start, "id")) == wanted_id then return start end
    local child = call_method(start, "getFirstChild")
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

  -- Call "try" until it returns true, the screen is gone, or we give up.
  local function keep_trying_on_screen(screen, first_delay_ms, what, try)
    local timer = new_timer(screen)
    local tries = 0
    local function next_try()
      tries = tries + 1
      if try() then return end
      if tries >= MAX_TRIES then log_line("gave up: " .. what); return end
      run_later(timer, RETRY_MS, next_try)
    end
    if first_delay_ms == 0 then next_try() else run_later(timer, first_delay_ms, next_try) end
  end

  ---------------------------------------------------------------------------
  -- Game functions: find them, call them, wrap them
  ---------------------------------------------------------------------------
  local function find_game_function(module_name, function_hash)
    local module = rawget(_G, module_name)
    if type(module) ~= "table" then return nil end
    for key, value in pairs(module) do
      if tostring(key) == "xhash: " .. function_hash and type(value) == "function" then
        return value, module, key
      end
    end
    return nil
  end

  local function call_game_function(module_name, function_hash, ...)
    local game_function = find_game_function(module_name, function_hash)
    if game_function == nil then return nil end
    local ok, answer = pcall(game_function, ...)
    if ok then return answer end
    return nil
  end

  -- change_answer( the game's answer, first argument ) returns the new answer.
  local function wrap_game_function(module_name, function_hash, change_answer)
    if state.wrapped[function_hash] then return end
    local original, module, key = find_game_function(module_name, function_hash)
    if original == nil then log_line("not found: " .. module_name .. " " .. function_hash); return end

    local function wrapper(...)
      if not state.active then return original(...) end
      local results = pack(original(...))
      local ok, new_answer = pcall(change_answer, results[1], (...))
      if ok then results[1] = new_answer else log_line("ERROR in " .. function_hash .. ": " .. tostring(new_answer)) end
      return unpack(results, 1, results.count)
    end
    module[key] = wrapper
    state.wrapped[function_hash] = { module = module, key = key, original = original, wrapper = wrapper }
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
    for card_name, card_id in pairs(EQUIPMENT_CARDS) do
      keep_trying_on_screen(screen, 0, card_name .. " padlock not found", function()
        local card = find_widget(screen, card_id)
        local icon = card ~= nil and find_widget(card, PADLOCK_ICON) or nil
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
    local is_allowed = ALLOWED_CLASSES[class_name] == true or class_name == state.equipped_class
    -- The tabs are built in the order they are asked about. Remember it, so
    -- we know which one is the pistols tab without reading its text.
    if is_allowed and was_called_from(TAB_ROW_FILE) then
      local known = false
      for _, name in ipairs(state.tab_classes) do known = known or name == class_name end
      if not known then state.tab_classes[#state.tab_classes + 1] = class_name end
    end
    return not is_allowed
  end

  local function answer_weapon_check(is_restricted, weapon_name)
    if not state.picker_open or is_restricted ~= false or type(weapon_name) ~= "string" then return is_restricted end
    local kind = weapon_name:match("^%w+_(%a+)_")
    return kind ~= nil and not ALLOWED_KINDS[kind]         -- names we don't recognise stay allowed
  end

  -- Before the picker is built: which class is equipped, if not a pistol?
  local function prepare_picker(picker_data)
    state.equipped_class = nil
    state.tab_classes = {}
    local slot = get_field(picker_data, "weaponSlot")
    if slot == PRIMARY_SLOT then
      local controller = get_field(picker_data, "controllerIndex") or 0
      local weapon_name = call_game_function("LOADOUT", EQUIPPED_WEAPON, controller, PRIMARY_SLOT)
      local class_name = type(weapon_name) == "string" and call_game_function("WEAPON", WEAPON_CLASS, weapon_name) or nil
      if type(class_name) == "string" and class_name ~= "" and not ALLOWED_CLASSES[class_name] then
        state.equipped_class = class_name
      end
    end
    log_line("weapon picker: slot " .. tostring(slot) .. ", extra tab " .. tostring(state.equipped_class))
  end

  local function tab_number_of(wanted_class)
    for number, class_name in ipairs(state.tab_classes) do
      if class_name == wanted_class then return number end
    end
    return nil
  end

  -- Select a tab the way a controller does: by giving it focus.
  local function select_tab(tab, controller)
    tab:processEvent({ name = "gain_focus", controller = controller, focusType = FocusType.Gamepad })
  end

  -- Take the extra tab off the screen. The tabs stand left to right, so if
  -- the pistols tab comes after it, move that one into its place.
  local function hide_extra_tab(extra_tab, pistols_tab, pistols_come_after)
    extra_tab:SetVisible(false)
    call_method(extra_tab, "SetHandleMouse", false)
    if not pistols_come_after then return end
    local free_place = call_method(extra_tab, "GetAnchorsAndPosition")
    local place = call_method(pistols_tab, "GetAnchorsAndPosition")
    if type(free_place) ~= "table" or type(place) ~= "table" then return end
    pistols_tab:SetAnchorsAndPosition(place.leftAnchor, place.rightAnchor, place.topAnchor, place.bottomAnchor,
      free_place.left, free_place.left + place.right - place.left, place.top, place.bottom)
  end

  -- The game still counts the hidden tab, so a shoulder button may select
  -- it. Then go straight back to the pistols.
  local function guard_extra_tab(picker, extra_tab, extra_number, return_to_pistols)
    local original = extra_tab.processEvent
    local timer = new_timer(picker)
    extra_tab.processEvent = function(tab, event, ...)
      local event_name = get_field(event, "name")
      local wants_focus = event_name == "gain_focus"
      local was_selected = tostring(event_name):find(TAB_SELECTED_EVENT, 1, true) ~= nil
        and get_field(event, "index") == extra_number
      if state.active and (wants_focus or was_selected) then
        log_line("the hidden tab was selected (" .. tostring(event_name) .. "), back to the pistols")
        run_safely("guard_extra_tab", run_later, timer, RETURN_TO_PISTOLS_MS, return_to_pistols)
        if wants_focus then return true end                -- true: handled, nothing left to do
      end
      return original(tab, event, ...)
    end
  end

  -- With a non-pistol equipped the picker opens on that weapon's tab. Switch
  -- to the pistols tab, then remove the other one: the game only needed it
  -- to have something to switch from.
  local function switch_to_pistols(picker, picker_data)
    if state.equipped_class == nil then return end
    log_line("tabs: " .. table.concat(state.tab_classes, ", "))
    local pistols_number = tab_number_of(PISTOL_CLASS)
    local extra_number = tab_number_of(state.equipped_class)
    if pistols_number == nil then return end               -- the player can still click the tab
    local controller = get_field(picker_data, "controllerIndex") or 0

    keep_trying_on_screen(picker, SWITCH_TAB_AFTER_MS, "pistols tab not found", function()
      local pistols_tab = find_widget(picker, CLASS_TAB .. pistols_number)
      if pistols_tab == nil then return false end
      select_tab(pistols_tab, controller)
      log_line("switched to the pistols, tab " .. pistols_number)

      local extra_tab = extra_number ~= nil and find_widget(picker, CLASS_TAB .. extra_number) or nil
      if extra_tab == nil then log_line("extra tab not found, it stays"); return true end
      local pistols_come_after = pistols_number > extra_number
      hide_extra_tab(extra_tab, pistols_tab, pistols_come_after)
      guard_extra_tab(picker, extra_tab, extra_number, function() select_tab(pistols_tab, controller) end)

      -- The game may still be drawing the switch: look again a moment later.
      run_later(new_timer(picker), RETRY_MS, function()
        log_line("extra tab hidden, still hidden after " .. RETRY_MS .. " ms: "
          .. tostring(call_method(extra_tab, "IsVisible") == false))
        hide_extra_tab(extra_tab, pistols_tab, pistols_come_after)
      end)
      return true
    end)
  end

  ---------------------------------------------------------------------------
  -- The hook: MenuBuilder.buildMenu builds every screen of the game
  ---------------------------------------------------------------------------
  local function before_screen_is_built(screen_name, screen_data)
    if is_one_of(screen_name, LOADOUT_SCREENS) then
      wrap_game_function("CONDITIONS", LOCK_CHECK, answer_lock_check)
      wrap_game_function("Restrictions", CLASS_CHECK, answer_class_check)
      wrap_game_function("Restrictions", WEAPON_CHECK, answer_weapon_check)
      state.in_loadout_menus = true
      state.is_cursed = false            -- asked again while this screen is built
    elseif is_one_of(screen_name, SCREENS_AFTER_LEAVING) then
      state.in_loadout_menus = false
    end

    state.picker_open = state.in_loadout_menus and state.is_cursed
      and tostring(screen_name):find(WEAPON_PICKER, 1, true) ~= nil
    if state.picker_open then prepare_picker(screen_data) end
  end

  local function after_screen_is_built(screen_name, screen_data, screen)
    state.screens_built = state.screens_built + 1
    if screen == nil then return end
    if state.picker_open then
      switch_to_pistols(screen, screen_data)
    elseif state.is_cursed and is_one_of(screen_name, LOADOUT_SCREENS) then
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
      local results = pack(original_build_menu(screen_name, screen_data, ...))
      run_safely("after_screen_is_built", after_screen_is_built, screen_name, screen_data, results[1])
      return unpack(results, 1, results.count)
    end
    menu_builder.buildMenu = our_build_menu
    return true
  end

  -- Undo everything (used when this file is loaded again).
  function state.stop()
    state.active = false
    for _, wrapped in pairs(state.wrapped) do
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
