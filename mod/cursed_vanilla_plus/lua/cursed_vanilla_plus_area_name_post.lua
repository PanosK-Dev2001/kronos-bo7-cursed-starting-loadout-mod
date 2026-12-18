-- Cursed Vanilla Plus: only the area name of the compass.
--
-- At the top of the screen the game shows a compass, with the name of the area
-- you are in below it ("CUL-DE-SAC"). This file hides everything of the compass
-- except that name, and moves the name up. It shows the name for a few seconds
-- when you enter another area, then fades it out, together with the effect of
-- your HUD theme (purple lightning, for example). The game still fills in the
-- name, its color and the effect.
--
-- The name is a text inside the compass, so the compass as a whole has to stay:
-- we hide its other parts one by one. The game's animations can show a part
-- again, so we repeat it all the time.
--
-- In the Cursed modes, and in standard and Survival with the HUD option of CVP OPTIONS
-- (cursed_vanilla_plus_hud_theme_post.lua asks for that). Our script (scripts/cursed_vanilla_plus.gsc)
-- sets the dvar SWITCH_DVAR to 1 there. A dvar is a named value of the game that
-- both scripts and screen files can read.
-- Only with the HUD theme Aetherium, too: see cursed_vanilla_plus_hud_theme_post.lua.
--
-- Words used here:
--   compass    the whole widget at the top of the screen.
--   heading    the widget inside it with the degrees ("73") and the area name.
--   part       anything directly inside the compass or the heading.
--   item       something we move and show: the name, or a picture of the HUD theme.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local SECONDS_VISIBLE = 5              -- after entering an area; 0 = always visible
  local DISTANCE_FROM_TOP = 33           -- of the middle of the name, on a screen 1080 high
  local FADE_IN_MS = 200
  local FADE_OUT_MS = 600
  -- The compass has an effect of the HUD theme (purple lightning, for example).
  local THEME_EFFECT_SIZE = 0.75         -- 1 = as big as on the compass, 0 = no effect
  -- From the middle of the name to the middle of the effect: 1 = right behind the
  -- letters (they look 1 lower than their box), 21 = just under the name. The game
  -- always draws the name in front.
  local THEME_EFFECT_BELOW_NAME = 1

  ---------------------------------------------------------------------------
  -- Names in the game (hashed, the comment says what we know about them)
  ---------------------------------------------------------------------------
  local COMPASS_WIDGET = "0x56cd14a086232b2f"       -- Compass
  local HEADING = "0xdd1a75b992b1fd93"              -- CompassDegree, a part of the compass
  local AREA_NAME = "0x02bb694a8a1c1c5e"            -- LocationCallout, a part of the heading
  local THEME_PICTURE_1 = "0xca703c78cc727608"      -- parts of the compass: the HUD theme fills
  local THEME_PICTURE_2 = "0x0865d1a8dda4cc63"      -- these two pictures
  local PART_NAME = "0x08b72e07b55c3ac0"            -- field of every part: its own name

  local SWITCH_DVAR = "cvp_show_only_area_name"

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 50
  local SWITCH_CHECK_EVERY_MS = 200      -- our script's switch and the HUD theme
  local SCREEN_HEIGHT = 1080             -- the height DISTANCE_FROM_TOP is meant for
  local SMALL_DIFFERENCE = 1.5           -- close enough to the wanted place
  local MAX_CORRECTIONS = 40             -- then we leave the name where it is
  local NEARLY_INVISIBLE = 0.01          -- while we look for the right place
  -- The middle of the effect (the line and its glow together) is a bit above the middle
  -- of its picture: this part of the picture's height. Measured in a screenshot of the
  -- purple lightning.
  local EFFECT_ABOVE_MIDDLE = 0.03
  local MAX_PARTS = 100                  -- safety stop when going through the parts
  local MAX_LOG_LINES = 60

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusAreaName")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    is_on = false,                       -- our script says so, and the HUD theme fits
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
      items = nil,                       -- the name and the theme pictures, see find_items()
      hidden_parts = {},                 -- what we hid and how the game had it, see remember_alpha()
      area = nil,                        -- the area we showed last
      phase = "hidden",                  -- "hidden", "visible" or "fading"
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

  -- Only with the HUD theme our changes are made for. That check is a file of its
  -- own (cursed_vanilla_plus_hud_theme_post.lua), which may load after this one.
  local function theme_allows_it()
    local hud_theme = rawget(_G, "CursedVanillaPlusHudTheme")
    return hud_theme ~= nil and hud_theme.allows_our_hud()
  end

  -- Remembers how solid the game had a part (its alpha: 0 = see-through, 1 = solid),
  -- so we can put it back. The game's animations can show a part again: the most
  -- solid value we have seen counts, because a fade passes through lower ones.
  local function remember_alpha(hidden_parts, part)
    local alpha = call_method(part, "GetAlpha")
    if type(alpha) ~= "number" then return end
    local name = tostring(get_field(part, PART_NAME) or part)
    local known = hidden_parts[name]
    if known == nil then
      hidden_parts[name] = { widget = part, alpha = alpha }
    elseif alpha > known.alpha then
      known.alpha = alpha
    end
  end

  -- Hides every part of the widget except the ones to keep (a list of
  -- { widget, name }). Returns how many it hid and how many it kept.
  local function hide_parts_except(widget, parts_to_keep, hidden_parts)
    local hidden, kept = 0, 0
    local part = call_method(widget, "getFirstChild")
    for _ = 1, MAX_PARTS do
      if part == nil then break end
      local is_kept = false
      for _, part_to_keep in ipairs(parts_to_keep) do
        -- The game may hand out the same part as another Lua object: compare names too.
        if part == part_to_keep.widget or tostring(get_field(part, PART_NAME)) == tostring(to_hash(part_to_keep.name)) then is_kept = true end
      end
      if is_kept then
        kept = kept + 1
      else
        remember_alpha(hidden_parts, part)
        call_method(part, "SetAlpha", 0, 0)    -- see-through, at once
        hidden = hidden + 1
      end
      part = call_method(part, "getNextSibling")
    end
    return hidden, kept
  end

  ---------------------------------------------------------------------------
  -- 3. Move the name and the theme pictures to their places
  ---------------------------------------------------------------------------
  -- An item is something we move and show: the name or a theme picture. Its box
  -- is counted from the middle, as the game does (see the anchors).
  -- game_box is the item's own place in the game: half its width, its top, its bottom.
  local function new_item(title, widget, top_anchor, bottom_anchor, half_width, top, bottom, visible, game_box)
    local game_alpha = call_method(widget, "GetAlpha")
    if type(game_alpha) ~= "number" or game_alpha == 0 then game_alpha = visible end
    return {
      title = title, widget = widget,
      game_box = game_box, game_alpha = game_alpha,
      top_anchor = top_anchor, bottom_anchor = bottom_anchor,
      half_width = half_width, top = top, bottom = bottom,
      visible = visible,                 -- how solid it is while it shows (1 = fully)
      moved_by = 0,                      -- how far we moved it down (negative: up)
      was_at = nil,                      -- its rectangle before we moved it
      is_in_place = false,
      corrections = 0,
      last_top = nil,                    -- where it was at the previous check
      is_shown = false,
    }
  end

  local function find_items(compass, heading)
    local items = {}
    local area_name = get_field(heading, AREA_NAME)
    if area_name == nil then return items end
    -- The boxes are the ones from the game's own files; the pictures get smaller.
    items[1] = new_item("name", area_name, 1, 0, 98, 2, 28, 0.9, { 98, 2, 28 })
    if THEME_EFFECT_SIZE > 0 then
      for number, field in ipairs({ THEME_PICTURE_1, THEME_PICTURE_2 }) do
        local picture = get_field(compass.widget, field)
        if picture ~= nil then
          items[#items + 1] = new_item("theme picture " .. number, picture, 0.5, 0.5, 456 * THEME_EFFECT_SIZE, -64 * THEME_EFFECT_SIZE, 64 * THEME_EFFECT_SIZE, 1, { 456, -48, 80 })
        end
      end
    end
    return items
  end

  -- Where the middle of the item should be on the screen.
  local function wanted_middle(item, rectangle)
    local screen = measure(LUI.GetRoot())
    local screen_top, screen_height = 0, SCREEN_HEIGHT
    if screen ~= nil then screen_top, screen_height = screen.top, screen.bottom - screen.top end
    local pixel = screen_height / SCREEN_HEIGHT
    local name_middle = screen_top + DISTANCE_FROM_TOP * pixel
    if item.title == "name" then return name_middle end
    return name_middle + THEME_EFFECT_BELOW_NAME * pixel + (rectangle.bottom - rectangle.top) * EFFECT_ABOVE_MIDDLE
  end

  -- The HUD can have its own scale. So we move the item, measure where it is now
  -- and correct the rest, until it fits. After that we only repeat the same
  -- place, so the item still moves along when the game shakes the HUD.
  local function keep_in_place(item)
    local rectangle = measure(item.widget)
    if item.was_at == nil then
      if rectangle == nil then return end
      item.was_at = rectangle
      log_line(item.title .. " was at " .. describe(rectangle))
    end
    call_method(item.widget, "SetAnchorsAndPosition", 0.5, 0.5, item.top_anchor, item.bottom_anchor,
      -item.half_width, item.half_width, item.top + item.moved_by, item.bottom + item.moved_by)
    if item.is_in_place or rectangle == nil then return end

    local last_top = item.last_top
    item.last_top = rectangle.top
    if last_top == nil or math.abs(last_top - rectangle.top) > 0.5 then return end    -- still moving
    local too_low = (rectangle.top + rectangle.bottom) / 2 - wanted_middle(item, rectangle)
    if math.abs(too_low) < SMALL_DIFFERENCE or item.corrections >= MAX_CORRECTIONS then
      item.is_in_place = true
      log_line(item.title .. " in place at " .. describe(rectangle) .. " after " .. item.corrections .. " corrections")
      return
    end
    item.corrections = item.corrections + 1
    item.moved_by = item.moved_by - too_low
    item.last_top = nil
  end

  ---------------------------------------------------------------------------
  -- 4. Show them when you enter another area, then fade them out
  ---------------------------------------------------------------------------
  -- A newer name makes the waits of the older one worthless: times_shown tells.
  local function start_showing(compass)
    compass.phase = "visible"
    compass.times_shown = compass.times_shown + 1
    local this_time = compass.times_shown
    if SECONDS_VISIBLE <= 0 then return end
    compass.fade_timer:Wait(FADE_IN_MS + SECONDS_VISIBLE * 1000).onComplete = function()
      if not state.active or compass.times_shown ~= this_time then return end
      compass.phase = "fading"
      for _, item in ipairs(compass.items) do
        item.is_shown = false
        if item.is_in_place then call_method(item.widget, "SetAlpha", 0, FADE_OUT_MS) end
      end
      compass.fade_timer:Wait(FADE_OUT_MS).onComplete = function()
        if compass.times_shown == this_time then compass.phase = "hidden" end
      end
    end
  end

  local function start_showing_when_area_changes(compass)
    local name = compass.items[1]
    if not name.is_in_place then return end
    local area = call_method(name.widget, "getText")
    if area ~= nil and area ~= "" and area ~= compass.area then
      compass.area = area
      log_line("showing " .. tostring(area))
      start_showing(compass)
    end
  end

  -- Repeated, because the game's animations can show an item again.
  local function update_item(compass, item)
    if compass.phase == "fading" then return end    -- don't disturb the fade
    keep_in_place(item)
    if not item.is_in_place then
      call_method(item.widget, "SetAlpha", NEARLY_INVISIBLE, 0)
    elseif compass.phase == "hidden" then
      call_method(item.widget, "SetAlpha", 0, 0)
    elseif not item.is_shown then
      item.is_shown = true
      call_method(item.widget, "SetAlpha", item.visible, FADE_IN_MS)
    end
  end

  ---------------------------------------------------------------------------
  -- 5. All of it, for every compass on the screen
  ---------------------------------------------------------------------------
  local function show_only_area_name(compass)
    local heading = get_field(compass.widget, HEADING)
    if compass.items == nil then compass.items = find_items(compass, heading) end
    local kept_in_compass = { { widget = heading, name = HEADING } }
    if THEME_EFFECT_SIZE > 0 then
      kept_in_compass[2] = { name = THEME_PICTURE_1 }
      kept_in_compass[3] = { name = THEME_PICTURE_2 }
    end
    local hidden_in_compass, kept_here = hide_parts_except(compass.widget, kept_in_compass, compass.hidden_parts)
    local hidden_in_heading, kept_there = hide_parts_except(heading, { { widget = get_field(heading, AREA_NAME), name = AREA_NAME } }, compass.hidden_parts)
    if not compass.is_logged then
      compass.is_logged = true
      log_line("compass: hid " .. hidden_in_compass .. ", kept " .. kept_here .. "; heading: hid " .. hidden_in_heading
        .. ", kept " .. kept_there .. "; theme pictures: " .. math.max(#compass.items - 1, 0))
    end
    if #compass.items == 0 then return end
    start_showing_when_area_changes(compass)
    for _, item in ipairs(compass.items) do update_item(compass, item) end
  end

  -- Gives the compass back to the game, the way it was before we touched it.
  local function put_back(compass)
    local alphas = {}
    for name, part in pairs(compass.hidden_parts) do
      call_method(part.widget, "SetAlpha", part.alpha, 0)
      alphas[#alphas + 1] = name:sub(-4) .. "=" .. string.format("%.2f", part.alpha)    -- the end of its name is enough to tell it apart
    end
    for _, item in ipairs(compass.items or {}) do
      local half_width, top, bottom = item.game_box[1], item.game_box[2], item.game_box[3]
      call_method(item.widget, "SetAnchorsAndPosition", 0.5, 0.5, item.top_anchor, item.bottom_anchor, -half_width, half_width, top, bottom)
      call_method(item.widget, "SetAlpha", item.game_alpha, 0)
    end
    if compass.items ~= nil then
      log_line("put back " .. #alphas .. " parts (" .. table.concat(alphas, " ") .. ") and " .. #compass.items .. " items")
    end
    -- As if we had just met this compass. The higher times_shown stops our fades.
    compass.hidden_parts, compass.items, compass.area = {}, nil, nil
    compass.phase, compass.times_shown = "hidden", compass.times_shown + 1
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
        local is_on = read_switch() and theme_allows_it()
        if is_on ~= state.is_on or not state.switch_logged then log_line("switched on: " .. tostring(is_on)) end
        if state.is_on and not is_on then
          for _, compass in ipairs(state.compasses) do put_back(compass) end
        end
        state.is_on, state.switch_logged = is_on, true
      end
      if state.is_on then update_compasses() end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
