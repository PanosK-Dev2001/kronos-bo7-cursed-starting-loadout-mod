-- Cursed Vanilla Plus: start the game in Black Ops 7, not in Call of Duty HQ.
--
-- When the game starts it shows Call of Duty HQ (HOME, ALL GAMES, STORE...), and
-- you have to pick Black Ops 7 to get to its menu (ENDGAME, CO-OP CAMPAIGN,
-- MULTIPLAYER, ZOMBIES). This file presses that launch for you, once per game
-- start, as soon as Call of Duty HQ has finished its own start-up popups. It
-- uses the game's own launch action, so nothing is skipped that the launch needs.
-- Coming back to Call of Duty HQ later (the back arrow) is left alone.
--
-- It does nothing when the Vega Menu mod is on: Vega does the same, and two
-- launches would be one too many. It also does nothing when the game is told to
-- start in Multiplayer or Warzone. The intro videos and news popups stay as they are.
--
-- Words used here:
--   COD HQ menu    the game's menu "mainmenu": the Call of Duty HQ screen.
--   BO7 menu       the game's menu "gamemainmenu": the Black Ops 7 mode select.
--   topmost menu   the menu you see; LUI.FlowManager.GetTopmostMenu() tells which.

do
  ---------------------------------------------------------------------------
  -- Names the game uses
  ---------------------------------------------------------------------------
  local COD_HQ_MENU = "mainmenu"
  local BO7_MENU = "gamemainmenu"
  -- The game's DataSources.alwaysLoaded field: true once Call of Duty HQ has
  -- shown (or skipped) its start-up popups.
  local HQ_POPUPS_DONE = "mainMenuIntroPopupsFlowComplete"
  -- A setting (dvar) of the game: true when it skips its start-up screens itself.
  local SKIP_BOOT_FLOW_SETTING = "lui_skip_boot_flow"
  -- CONDITIONS functions: true when the game must start in Multiplayer or Warzone.
  local FORCED_TO_MULTIPLAYER = "forcemproot"
  local FORCED_TO_WARZONE = "forcewzroot"
  -- The global table the Vega Menu mod keeps its state in: there when Vega is on.
  local VEGA_MENU_STATE = "BO7ZMMenuBackground"

  ---------------------------------------------------------------------------
  -- Timings
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 100             -- short, so Call of Duty HQ is hardly seen
  local GIVE_UP_AFTER_MS = 600000        -- stop looking after 10 minutes without an HQ screen

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first,
  -- and whether the launch was already done this game start is kept.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusBootIntoBo7")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    launch_done = type(previous_copy) == "table" and previous_copy.launch_done == true,
    waited_ms = 0,
    logged = {},                         -- lines we only want once in the log
  }
  rawset(_G, "CursedVanillaPlusBootIntoBo7", state)

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  local function log_once(message)
    if state.logged[message] then return end
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil then return end
    state.logged[message] = true
    menu_log.add_line("boot into BO7: " .. message)
  end

  local function to_hash(name)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local succeeded, hash = pcall(xhash, name)
    if succeeded then return hash end
    return nil
  end

  -- Reading a field a game object does not have can throw an error. Fields can
  -- be stored under their name or its hash, so try both.
  local function get_field(object, name)
    if object == nil then return nil end
    local succeeded, value = pcall(function() return object[name] end)
    if succeeded and value ~= nil then return value end
    local hash = to_hash(name)
    if hash == nil then return nil end
    succeeded, value = pcall(function() return object[hash] end)
    if succeeded then return value end
    return nil
  end

  -- function(...) for a game function that may be missing; nil when it fails.
  local function call_function(object, function_name, ...)
    local game_function = get_field(object, function_name)
    if type(game_function) ~= "function" then return nil end
    local succeeded, result = pcall(game_function, ...)
    if succeeded then return result end
    return nil
  end

  -- Menu names arrive as text or as a hash. Equal hashes read the same as text.
  local function is_name(value, name)
    return value ~= nil and (tostring(value) == name or tostring(value) == tostring(to_hash(name)))
  end

  ---------------------------------------------------------------------------
  -- The checks
  ---------------------------------------------------------------------------
  -- The menu you see: its name and the player's controller number.
  local function topmost_menu()
    local flow_manager = get_field(rawget(_G, "LUI"), "FlowManager")
    local menu_info = call_function(flow_manager, "GetTopmostMenu")
    if type(menu_info) ~= "table" then return nil, 0 end
    local name = get_field(menu_info, "name") or get_field(get_field(menu_info, "menu"), "id")
    return name, get_field(menu_info, "controller") or 0
  end

  local function hq_popups_done(controller)
    local always_loaded = get_field(rawget(_G, "DataSources"), "alwaysLoaded")
    local popups_done = get_field(always_loaded, HQ_POPUPS_DONE)
    local get_value = get_field(popups_done, "GetValue")
    if type(get_value) == "function" then
      local succeeded, done = pcall(get_value, popups_done, controller)
      if succeeded and done then return true end
    end
    return call_function(rawget(_G, "Dvar"), "GetDvarBool", SKIP_BOOT_FLOW_SETTING) == true
  end

  local function forced_to_other_game()
    local conditions = rawget(_G, "CONDITIONS")
    return call_function(conditions, FORCED_TO_MULTIPLAYER) == true
      or call_function(conditions, FORCED_TO_WARZONE) == true
  end

  -- true: nothing more to do this game start.
  local function check_once()
    if state.launch_done then return true end
    if rawget(_G, VEGA_MENU_STATE) ~= nil then
      log_once("the Vega Menu mod is on and does this itself: left to Vega")
      return true
    end
    local menu_name, controller = topmost_menu()
    if is_name(menu_name, BO7_MENU) then
      state.launch_done = true
      log_once("already in the BO7 menu, nothing to do")
      return true
    end
    if not is_name(menu_name, COD_HQ_MENU) then return false end
    if forced_to_other_game() then
      log_once("the game is told to start in Multiplayer or Warzone: left alone")
      return true
    end
    if not hq_popups_done(controller) then return false end
    local launch = get_field(rawget(_G, "CODHQ"), "launchgameaction")
    if type(launch) ~= "function" then
      log_once("ERROR: the game's launch action (CODHQ.launchgameaction) is missing")
      return true
    end
    state.launch_done = true
    local succeeded, error_message = pcall(launch, controller)
    if succeeded then
      log_once("Call of Duty HQ was open: launched Black Ops 7 (controller " .. tostring(controller) .. ")")
    else
      log_once("ERROR in the launch: " .. tostring(error_message))
    end
    return true
  end

  ---------------------------------------------------------------------------
  -- Start, and undo (used when this file is loaded again)
  ---------------------------------------------------------------------------
  function state.stop()
    state.active = false
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)

  local function check_again()
    if not state.active then return end
    local succeeded, finished = pcall(check_once)
    if not succeeded then
      log_once("ERROR: " .. tostring(finished))
      return
    end
    if finished then return end
    state.waited_ms = state.waited_ms + CHECK_EVERY_MS
    if state.waited_ms >= GIVE_UP_AFTER_MS then
      log_once("no Call of Duty HQ screen in 10 minutes: stopped looking")
      return
    end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
