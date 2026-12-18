-- Cursed Vanilla Plus: the self-revive icon on the character portrait.
--
-- The game shows the self-revive icon (a cross in a circle) next to the armor
-- plates. You start without armor, so there would be a gap between your player
-- card and the cross. This file puts the cross on the bottom right corner of
-- the portrait. The game still decides when it shows; we only change its place
-- and size.
--
-- In the Cursed modes, and in standard and Survival with the HUD option of CVP OPTIONS
-- (cursed_vanilla_plus_hud_theme_post.lua asks for that). Our script (scripts/cursed_vanilla_plus.gsc)
-- sets the dvar SWITCH_DVAR to 1 there. A dvar is a named value of the game that
-- both scripts and screen files can read.
-- Only with the HUD theme Aetherium, too: see cursed_vanilla_plus_hud_theme_post.lua.
--
-- Words used here:
--   card       your own player card: portrait, health, plates and the cross.
--   icon       the widget of the cross. The cross itself is a picture inside it.
--   rectangle  where something really is on the screen: left, top, right, bottom.
--   place      where the icon is inside the card: its left and top, and its size
--              (1 = the game's size). The card has its own scale, so left and top
--              are not screen pixels.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local CROSS_SIZE = 0.36                -- part of the portrait's width
  local CROSS_OVERHANG = 0.15            -- part of the cross that sticks out of the corner

  ---------------------------------------------------------------------------
  -- Names in the game (all hashed: the real names are unknown unless noted)
  ---------------------------------------------------------------------------
  local CARD_WIDGET = "0xd30bf3e68fb029bb"
  local TEAMMATE_CARD_WIDGET = "0xe54b4026ff46fe99"
  -- Parts of the cards, as fields of them.
  local SELF_REVIVE_ICON = "0xd33144ce9e24a5bb"     -- on both kinds of card
  local CROSS_PICTURE = "0xdd40200319d54e84"        -- the cross, in that icon
  local HEALTH_BARS = "0x0cd5c9989138a349"          -- on your card these hold the portrait
  local PORTRAIT = "0x489f6653667638e3"
  local PORTRAIT_PICTURE = "0xb5a5cf4077b52cb2"     -- the character's picture in the portrait

  local SWITCH_DVAR = "cvp_self_revive_icon_on_portrait"

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 50
  local SWITCH_CHECK_EVERY_MS = 200      -- our script's switch and the HUD theme
  local SMALL_DIFFERENCE = 1.5           -- close enough, on a screen of 1920 x 1080
  local ICON_WIDTH, ICON_HEIGHT = 30, 60 -- the icon's size in the game's own file
  local MAX_CORRECTIONS_IN_A_ROW = 40    -- then we leave the icon where it is
  local MAX_LOG_LINES = 60

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusSelfReviveIcon")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    is_on = false,                       -- our script says so, and the HUD theme fits
    switch_logged = false,
    ms_until_switch_check = 0,
    card = nil,                          -- the newest player card and its parts
    icon = nil,
    cross = nil,
    portrait = nil,
    teammates = {},                      -- teammates' cards we still want to measure
    place = nil,                         -- where we put the icon: { left, top, size }
    game_place = nil,                    -- where the game had it, see remember_game_place()
    is_size_known = false,               -- false until we measured the cross in the game's size
    last_rectangles = nil,               -- what we measured at the previous check
    corrections = 0,                     -- how many in a row
    settled_rectangle = nil,             -- the cross's rectangle once it was in place
    log_lines = 0,
  }
  rawset(_G, "CursedVanillaPlusSelfReviveIcon", state)

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or state.log_lines >= MAX_LOG_LINES then return end
    state.log_lines = state.log_lines + 1
    menu_log.add_line("self-revive icon: " .. message)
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
    if right - left < 1 or bottom - top < 1 then return nil end
    return { left = left, top = top, right = right, bottom = bottom }
  end

  local function is_same_rectangle(a, b)
    return math.abs(a.left - b.left) < 0.5 and math.abs(a.top - b.top) < 0.5
      and math.abs(a.right - b.right) < 0.5 and math.abs(a.bottom - b.bottom) < 0.5
  end

  -- How far the middle of b is from the middle of a, to the right and down.
  local function distance_between(a, b)
    return (b.left + b.right - a.left - a.right) / 2, (b.top + b.bottom - a.top - a.bottom) / 2
  end

  local function describe(rectangle)
    if rectangle == nil then return "not on the screen" end
    return string.format("%.0f,%.0f to %.0f,%.0f", rectangle.left, rectangle.top, rectangle.right, rectangle.bottom)
  end

  ---------------------------------------------------------------------------
  -- 1. Catch the player card when the game builds it. Every widget built by
  -- name goes through MenuBuilder.BuildRegisteredType.
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build

  local function portrait_picture(portrait)
    return get_field(portrait, PORTRAIT_PICTURE) or portrait
  end

  local function remember_card(card)
    state.card = card
    state.ms_until_switch_check = 0    -- a new card: check the switch and the HUD theme right away
    state.icon = get_field(card, SELF_REVIVE_ICON)
    state.cross = get_field(state.icon, CROSS_PICTURE)
    state.portrait = portrait_picture(get_field(get_field(card, HEALTH_BARS), PORTRAIT))
    state.place, state.game_place, state.is_size_known = nil, nil, false
    state.last_rectangles, state.settled_rectangle, state.corrections = nil, nil, 0
    log_line("player card built, cross: " .. tostring(state.cross ~= nil) .. ", portrait: " .. tostring(state.portrait ~= nil))
  end

  local function remember_teammate_card(card)
    state.teammates[#state.teammates + 1] = {
      card = card,
      cross = get_field(get_field(card, SELF_REVIVE_ICON), CROSS_PICTURE),
      portrait = portrait_picture(get_field(card, PORTRAIT)),
    }
  end

  local function hook_widget_builder()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then original_build = nil; return end
    local card_hash, teammate_card_hash = tostring(to_hash(CARD_WIDGET)), tostring(to_hash(TEAMMATE_CARD_WIDGET))
    our_build = function(widget_name, ...)
      local results = keep_all_results(original_build(widget_name, ...))
      if state.active and results[1] ~= nil then
        local built = tostring(widget_name)
        if built == card_hash then pcall(remember_card, results[1]) end
        if built == teammate_card_hash then pcall(remember_teammate_card, results[1]) end
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
  end

  ---------------------------------------------------------------------------
  -- 2. Keep the icon on the portrait
  ---------------------------------------------------------------------------
  local function read_switch()
    local xhashdvar = rawget(_G, "xhashdvar")
    local read_dvar = get_field(rawget(_G, "Dvar"), "GetDvarString")
    if type(xhashdvar) ~= "function" or type(read_dvar) ~= "function" then
      log_line("cannot read dvars, the icon stays where it was")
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

  -- Anchors 0, 1, 0, 1: the numbers count from the card's top left corner.
  -- SetScale: 0 is the normal size, -0.2 is 80 percent.
  local function put_icon(place)
    state.place = place
    call_method(state.icon, "SetAnchorsAndPosition", 0, 1, 0, 1,
      place.left, place.left + ICON_WIDTH, place.top, place.top + ICON_HEIGHT)
    call_method(state.icon, "SetScale", place.size - 1, 0)
  end

  -- The icon's own place and scale in the game, so we can put it back.
  local function remember_game_place()
    local place = call_method(state.icon, "GetAnchorsAndPosition")
    local game_place = {}
    -- In the order SetAnchorsAndPosition wants them.
    for number, name in ipairs({ "leftAnchor", "rightAnchor", "topAnchor", "bottomAnchor", "left", "right", "top", "bottom" }) do
      game_place[number] = get_field(place, name)
      if type(game_place[number]) ~= "number" then
        log_line("cannot read the icon's own place (" .. name .. ")")
        return
      end
    end
    game_place.scale = call_method(state.icon, "GetScale")
    if type(game_place.scale) ~= "number" then game_place.scale = 0 end
    state.game_place = game_place
  end

  -- Gives the icon back to the game, at the place it had before we moved it.
  local function put_back()
    if state.place == nil then return end
    if state.game_place == nil then return end
    call_method(state.icon, "SetAnchorsAndPosition", unpack(state.game_place, 1, 8))
    call_method(state.icon, "SetScale", state.game_place.scale, 0)
    log_line("put back at left " .. state.game_place[5] .. ", top " .. state.game_place[7] .. ", scale " .. state.game_place.scale)
    -- As if the card was just built.
    state.place, state.game_place, state.is_size_known = nil, nil, false
    state.last_rectangles, state.settled_rectangle, state.corrections = nil, nil, 0
  end

  -- The rectangle we want for the cross.
  local function wanted_rectangle(portrait)
    local size = (portrait.right - portrait.left) * CROSS_SIZE
    local right = portrait.right + size * CROSS_OVERHANG
    local bottom = portrait.bottom + size * CROSS_OVERHANG
    return { left = right - size, top = bottom - size, right = right, bottom = bottom }
  end

  -- The card's scale is unknown and the game can move the icon back at any time.
  -- So we measure where the cross is, compare that with where it should be, and
  -- correct the difference, until it fits.
  local function keep_cross_on_portrait()
    if state.cross == nil or state.portrait == nil then return end
    if call_method(state.card, "getParent") == nil then return end    -- not on the screen (yet), or already closed
    local portrait = measure(state.portrait)
    if portrait == nil then return end
    if state.place == nil then
      log_line("portrait " .. describe(portrait) .. ", cross was at " .. describe(measure(state.cross)))
      remember_game_place()
      put_icon({ left = 0, top = 0, size = 1 })
      return
    end
    local cross = measure(state.cross)
    if cross == nil then return end

    -- The game moved the icon: put it back in our place right away. If it still
    -- does not fit after that, the steps below correct it.
    if state.settled_rectangle ~= nil then
      local moved_right, moved_down = distance_between(state.settled_rectangle, cross)
      if math.abs(moved_right) >= SMALL_DIFFERENCE or math.abs(moved_down) >= SMALL_DIFFERENCE then
        log_line("was moved to " .. describe(cross) .. ", putting it back")
        state.settled_rectangle, state.last_rectangles = nil, nil
        put_icon(state.place)
        return
      end
    end

    -- Only act when nothing is moving: two checks with the same result.
    local previous = state.last_rectangles
    state.last_rectangles = { cross = cross, portrait = portrait }
    if previous == nil or not is_same_rectangle(previous.cross, cross) or not is_same_rectangle(previous.portrait, portrait) then return end

    local wanted = wanted_rectangle(portrait)
    -- The size only once: the card's scale changes cross and portrait alike.
    if not state.is_size_known then
      state.is_size_known = true
      state.last_rectangles = nil
      state.pixels_per_unit = (cross.right - cross.left) / ICON_WIDTH    -- the picture is as wide as the icon
      put_icon({ left = state.place.left, top = state.place.top, size = (wanted.right - wanted.left) / (cross.right - cross.left) })
      return
    end

    local off_right, off_down = distance_between(cross, wanted)
    if math.abs(off_right) < SMALL_DIFFERENCE and math.abs(off_down) < SMALL_DIFFERENCE then
      if state.settled_rectangle == nil then log_line("in place at " .. describe(cross) .. " after " .. state.corrections .. " corrections") end
      state.settled_rectangle, state.corrections = cross, 0
      return
    end
    if state.corrections >= MAX_CORRECTIONS_IN_A_ROW then
      if state.corrections == MAX_CORRECTIONS_IN_A_ROW then
        state.corrections = state.corrections + 1
        log_line("gave up at " .. describe(cross) .. ", wanted " .. describe(wanted))
      end
      return
    end
    state.settled_rectangle, state.last_rectangles = nil, nil
    state.corrections = state.corrections + 1
    put_icon({
      left = state.place.left + off_right / state.pixels_per_unit,
      top = state.place.top + off_down / state.pixels_per_unit,
      size = state.place.size,
    })
  end

  -- Only for the log: where the game puts the cross on a teammate's card, so
  -- CROSS_SIZE and CROSS_OVERHANG can copy it.
  local function measure_teammate_cards()
    for position = #state.teammates, 1, -1 do
      local teammate = state.teammates[position]
      local cross, portrait = measure(teammate.cross), measure(teammate.portrait)
      local is_still = cross ~= nil and teammate.last_cross ~= nil and is_same_rectangle(cross, teammate.last_cross)
      teammate.last_cross = cross
      if is_still and portrait ~= nil and call_method(teammate.card, "getParent") ~= nil then
        log_line("teammate card: portrait " .. describe(portrait) .. ", cross " .. describe(cross))
        table.remove(state.teammates, position)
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
      if state.card ~= nil and state.ms_until_switch_check <= 0 then
        state.ms_until_switch_check = SWITCH_CHECK_EVERY_MS
        local is_on = read_switch() and theme_allows_it()
        if is_on ~= state.is_on or not state.switch_logged then log_line("switched on: " .. tostring(is_on)) end
        if state.is_on and not is_on then put_back() end
        state.is_on, state.switch_logged = is_on, true
        measure_teammate_cards()
      end
      if state.is_on then keep_cross_on_portrait() end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
