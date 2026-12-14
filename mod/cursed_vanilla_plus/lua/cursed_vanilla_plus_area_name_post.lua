-- Cursed Vanilla Plus: only the area name of the compass.
--
-- At the top of the screen the game shows a compass, with the name of the area
-- you are in below it ("CUL-DE-SAC"). This file hides everything of the compass
-- except that name. The game still fills, shows and hides the name itself.
--
-- The name is a text inside the compass, so the compass as a whole has to stay:
-- we hide its other parts one by one. The game's animations can show a part
-- again, so we repeat it all the time.
--
-- On only in the Cursed modes: our script (scripts/cursed_vanilla_plus.gsc)
-- sets the dvar SWITCH_DVAR to 1 there. A dvar is a named value of the game that
-- both scripts and screen files can read.
--
-- Words used here:
--   compass    the whole widget at the top of the screen.
--   heading    the widget inside it with the degrees ("73") and the area name.
--   part       anything directly inside the compass or the heading.

do
  ---------------------------------------------------------------------------
  -- Names in the game (hashed, the comment says what we know about them)
  ---------------------------------------------------------------------------
  local COMPASS_WIDGET = "0x56cd14a086232b2f"       -- Compass
  local HEADING = "0xdd1a75b992b1fd93"              -- CompassDegree, a part of the compass
  local AREA_NAME = "0x02bb694a8a1c1c5e"            -- LocationCallout, a part of the heading
  local PART_NAME = "0x08b72e07b55c3ac0"            -- field of every part: its own name

  local SWITCH_DVAR = "cvp_show_only_area_name"

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 50
  local SWITCH_CHECK_EVERY_MS = 1000
  local MAX_PARTS = 100                  -- safety stop when going through the parts
  local MAX_LOG_LINES = 20

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusAreaName")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    is_on = false,                       -- what our script says
    switch_logged = false,
    ms_until_switch_check = 0,
    compasses = {},                      -- every compass on the screen: { widget, was_on_screen, is_logged }
    logged_area = nil,                   -- the last area name in the log
    log_lines = 0,
  }
  rawset(_G, "CursedVanillaPlusAreaName", state)

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or state.log_lines >= MAX_LOG_LINES then return end
    state.log_lines = state.log_lines + 1
    menu_log.add_line("area name: " .. message)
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

  -- object:method(...), or nothing when that fails.
  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local results = { pcall(method, object, ...) }
    if results[1] then return unpack(results, 2, 5) end
    return nil
  end

  -- Keep every value a function returned, even trailing nils.
  local function keep_all_results(...) return { count = select("#", ...), ... } end

  -- The widget's rectangle on the screen, as text for the log.
  local function describe_place(widget)
    local left, top, right, bottom = call_method(widget, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return "not on the screen" end
    return string.format("%.0f,%.0f to %.0f,%.0f", left, top, right, bottom)
  end

  ---------------------------------------------------------------------------
  -- 1. Catch the compass when the game builds it. Every widget built by name
  -- goes through MenuBuilder.BuildRegisteredType.
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build

  local function remember_compass(widget)
    state.compasses[#state.compasses + 1] = { widget = widget, was_on_screen = false, is_logged = false }
  end

  local function hook_widget_builder()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then original_build = nil; return end
    local compass_hash = tostring(to_hash(COMPASS_WIDGET))
    our_build = function(widget_name, ...)
      local results = keep_all_results(original_build(widget_name, ...))
      if state.active and results[1] ~= nil and tostring(widget_name) == compass_hash then
        pcall(remember_compass, results[1])
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
  end

  ---------------------------------------------------------------------------
  -- 2. Hide everything except the area name
  ---------------------------------------------------------------------------
  local function read_switch()
    local xhashdvar = rawget(_G, "xhashdvar")
    local read_dvar = get_field(rawget(_G, "Dvar"), "GetDvarString")
    if type(xhashdvar) ~= "function" or type(read_dvar) ~= "function" then
      log_line("cannot read dvars, the compass stays")
      return false
    end
    local succeeded, value = pcall(function() return read_dvar(xhashdvar(SWITCH_DVAR)) end)
    return succeeded and tostring(value) == "1"
  end

  -- Hides every part of the widget but one. Returns how many it hid, and
  -- whether it met the one to keep.
  local function hide_parts_except(widget, part_to_keep, name_to_keep)
    local hidden, is_kept = 0, false
    local part = call_method(widget, "getFirstChild")
    for _ = 1, MAX_PARTS do
      if part == nil then break end
      -- The game may hand out the same part as another Lua object: compare names too.
      if part == part_to_keep or tostring(get_field(part, PART_NAME)) == tostring(to_hash(name_to_keep)) then
        is_kept = true
      else
        call_method(part, "SetAlpha", 0, 0)    -- see-through, at once
        hidden = hidden + 1
      end
      part = call_method(part, "getNextSibling")
    end
    return hidden, is_kept
  end

  local function show_only_area_name(compass)
    local heading = get_field(compass.widget, HEADING)
    local area_name = get_field(heading, AREA_NAME)
    local hidden_in_compass, is_heading_kept = hide_parts_except(compass.widget, heading, HEADING)
    local hidden_in_heading, is_name_kept = hide_parts_except(heading, area_name, AREA_NAME)
    if not compass.is_logged then
      compass.is_logged = true
      log_line("hid " .. hidden_in_compass .. " parts of the compass and " .. hidden_in_heading .. " of the heading, kept heading: "
        .. tostring(is_heading_kept) .. ", area name: " .. tostring(is_name_kept))
    end
    -- Only for the log: the place of the name, to decide later where it should go.
    local area = call_method(area_name, "getText")
    if area ~= nil and area ~= "" and area ~= state.logged_area then
      state.logged_area = area
      log_line("now " .. tostring(area) .. " at " .. describe_place(area_name))
    end
  end

  local function update_compasses()
    for position = #state.compasses, 1, -1 do
      local compass = state.compasses[position]
      if call_method(compass.widget, "getParent") ~= nil then
        compass.was_on_screen = true
        show_only_area_name(compass)
      elseif compass.was_on_screen then
        table.remove(state.compasses, position)    -- closed by the game
      end
    end
  end

  ---------------------------------------------------------------------------
  -- Start, and undo (used when this file is loaded again)
  ---------------------------------------------------------------------------
  function state.stop()
    state.active = false
    if our_build ~= nil and menu_builder.BuildRegisteredType == our_build then
      menu_builder.BuildRegisteredType = original_build
    end
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)

  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(function()
      if original_build == nil then hook_widget_builder() end    -- MenuBuilder may come later than this file
      state.ms_until_switch_check = state.ms_until_switch_check - CHECK_EVERY_MS
      if #state.compasses > 0 and state.ms_until_switch_check <= 0 then
        state.ms_until_switch_check = SWITCH_CHECK_EVERY_MS
        local is_on = read_switch()
        if is_on ~= state.is_on or not state.switch_logged then log_line("switched on: " .. tostring(is_on)) end
        state.is_on, state.switch_logged = is_on, true
      end
      if state.is_on then update_compasses() end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
