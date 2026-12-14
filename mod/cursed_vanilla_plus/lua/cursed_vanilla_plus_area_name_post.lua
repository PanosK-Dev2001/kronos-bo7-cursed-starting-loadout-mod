-- Cursed Vanilla Plus: only the area name of the compass.
--
-- At the top of the screen the game shows a compass, with the name of the area
-- you are in below it ("CUL-DE-SAC"). This file hides everything of the compass
-- except that name, and moves the name up. It shows the name for a few seconds
-- when you enter another area, then fades it out. The game still fills in the
-- name and its color.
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
  -- SETTINGS
  ---------------------------------------------------------------------------
  local SECONDS_VISIBLE = 5              -- after entering an area; 0 = always visible
  local DISTANCE_FROM_TOP = 30           -- of the middle of the name, on a screen 1080 high
  local FADE_IN_MS = 200
  local FADE_OUT_MS = 600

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
  local SCREEN_HEIGHT = 1080             -- the height DISTANCE_FROM_TOP is meant for
  local SMALL_DIFFERENCE = 1.5           -- close enough to the wanted place
  local MAX_CORRECTIONS = 40             -- then we leave the name where it is
  local VISIBLE = 0.9                    -- how solid the game draws the name (1 = fully)
  local NEARLY_INVISIBLE = 0.01          -- while we look for the right place
  -- The name's box in the game's own file, counted from the bottom middle of the heading.
  local NAME_LEFT, NAME_RIGHT, NAME_TOP, NAME_BOTTOM = -98, 98, 2, 28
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
    compasses = {},                      -- every compass on the screen, see remember_compass()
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

  -- The widget's rectangle on the screen, or nil while it has none.
  local function measure(widget)
    local left, top, right, bottom = call_method(widget, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return nil end
    if bottom - top < 1 then return nil end
    return { left = left, top = top, right = right, bottom = bottom }
  end

  local function describe(rectangle)
    if rectangle == nil then return "not on the screen" end
    return string.format("%.0f,%.0f to %.0f,%.0f", rectangle.left, rectangle.top, rectangle.right, rectangle.bottom)
  end

  ---------------------------------------------------------------------------
  -- 1. Catch the compass when the game builds it. Every widget built by name
  -- goes through MenuBuilder.BuildRegisteredType.
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build

  local function remember_compass(widget)
    local fade_timer = LUI.UIElement.new()    -- an empty widget of our own
    LUI.GetRoot():addElement(fade_timer)
    state.compasses[#state.compasses + 1] = {
      widget = widget,
      was_on_screen = false,
      is_logged = false,
      moved_by = 0,                      -- how far we moved the name down (negative: up)
      is_in_place = false,
      corrections = 0,
      last_top = nil,                    -- where the name was at the previous check
      area = nil,                        -- the area we showed last
      name_is = "hidden",                -- "hidden", "visible" or "fading"
      times_shown = 0,
      fade_timer = fade_timer,
    }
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

  ---------------------------------------------------------------------------
  -- 3. Move the name up
  ---------------------------------------------------------------------------
  -- The HUD can have its own scale. So we move the name, measure where it is now
  -- and correct the rest, until it fits. After that we only repeat the same
  -- place, so the name still moves along when the game shakes the HUD.
  local function keep_name_in_place(compass, area_name)
    if compass.name_is == "fading" then return end    -- don't disturb the game's animation
    call_method(area_name, "SetAnchorsAndPosition", 0.5, 0.5, 1, 0,
      NAME_LEFT, NAME_RIGHT, NAME_TOP + compass.moved_by, NAME_BOTTOM + compass.moved_by)
    if compass.is_in_place then return end

    local name, screen = measure(area_name), measure(LUI.GetRoot())
    if name == nil then return end
    local last_top = compass.last_top
    compass.last_top = name.top
    if last_top == nil or math.abs(last_top - name.top) > 0.5 then return end    -- still moving

    local screen_top, screen_height = 0, SCREEN_HEIGHT
    if screen ~= nil then screen_top, screen_height = screen.top, screen.bottom - screen.top end
    local wanted = screen_top + DISTANCE_FROM_TOP * screen_height / SCREEN_HEIGHT
    local too_low = (name.top + name.bottom) / 2 - wanted
    if math.abs(too_low) < SMALL_DIFFERENCE or compass.corrections >= MAX_CORRECTIONS then
      compass.is_in_place = true
      log_line("in place at " .. describe(name) .. " after " .. compass.corrections .. " corrections, screen " .. describe(screen))
      return
    end
    compass.corrections = compass.corrections + 1
    compass.moved_by = compass.moved_by - too_low
    compass.last_top = nil
  end

  ---------------------------------------------------------------------------
  -- 4. Show the name when you enter another area, then fade it out
  ---------------------------------------------------------------------------
  -- A newer name makes the waits of the older one worthless: times_shown tells.
  local function show_name(compass, area_name)
    compass.name_is = "visible"
    compass.times_shown = compass.times_shown + 1
    local this_time = compass.times_shown
    call_method(area_name, "SetAlpha", VISIBLE, FADE_IN_MS)
    if SECONDS_VISIBLE <= 0 then return end
    compass.fade_timer:Wait(FADE_IN_MS + SECONDS_VISIBLE * 1000).onComplete = function()
      if not state.active or compass.times_shown ~= this_time then return end
      compass.name_is = "fading"
      call_method(area_name, "SetAlpha", 0, FADE_OUT_MS)
      compass.fade_timer:Wait(FADE_OUT_MS).onComplete = function()
        if compass.times_shown == this_time then compass.name_is = "hidden" end
      end
    end
  end

  local function show_name_when_area_changes(compass, area_name)
    if compass.is_in_place then
      local area = call_method(area_name, "getText")
      if area ~= nil and area ~= "" and area ~= compass.area then
        compass.area = area
        log_line("showing " .. tostring(area))
        show_name(compass, area_name)
      end
    end
    -- Repeated, because the game's animations can show the name again.
    if compass.name_is == "hidden" then
      call_method(area_name, "SetAlpha", compass.is_in_place and 0 or NEARLY_INVISIBLE, 0)
    end
  end

  ---------------------------------------------------------------------------
  -- 5. All of it, for every compass on the screen
  ---------------------------------------------------------------------------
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
    if area_name == nil then return end
    keep_name_in_place(compass, area_name)
    show_name_when_area_changes(compass, area_name)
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
