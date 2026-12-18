-- Cursed Vanilla Plus: the ammo count in the circle of the weapon corner (the user, 2026-12-18).
--
-- Bottom right of the match HUD, the Aetherium theme draws a circle with a picture of
-- the weapon in your hands, and the ammo count left of it. With a gun we hide the
-- picture and put the ammo count in the middle of the circle, and the fire mode icons
-- go under the circle. With a melee weapon (game name "<game>_me_...", such as
-- sat_me_knife) nothing changes: its icon stays in the circle. The Ballistic Knife
-- has ammo, so it is treated as a gun (the user, 2026-12-18).
--
-- How the corner is made (public dump of the game's screen files, and the UI
-- inspector in a match, 2026-12-18): the widget ZMHUDLoadoutWidget holds
--   - the weapon picture twice (type WeaponImage): a faint copy behind, and the main one,
--   - the ammo count (type ZMAmmoCounterPanel, with an AmmoCounterPanel in it): the clip
--     number, under it the reserve, and with an akimbo gun a second clip number on the
--     left. Left of the numbers it has the scorestreak part, which moves along.
--   - the fire mode icons (type WeaponAltInstruction), at the bottom left.
-- With the Aetherium theme the game does not move these parts itself, so we can.
--
-- Centring: the game has no way to measure a text, and its number boxes keep their
-- width. So the width comes from the number of digits (DIGIT_WIDTH, read from a
-- screenshot), and the panel is moved so that the numbers' middle is the circle's middle.
--
-- The Pack-a-Punch tier (I, II, III): the game puts it closer to the circle's middle than
-- the ammo mod icon on the other side. While the corner has the game's look we move only
-- the tier, opposite the ammo mod (the user, 2026-12-18).
--
-- Only with the Aetherium theme. The ammo in the circle only where our HUD shows
-- (cursed_vanilla_plus_hud_theme_post.lua), the tier in every Zombies mode. Log lines "[cvp] ammo in circle: ..."
-- in cod25\poi_reg.log.

do
  ---------------------------------------------------------------------------
  -- SETTINGS (places in the widget's own units: the screen is 1080 high)
  ---------------------------------------------------------------------------
  -- Where the middle of the numbers goes: the circle's middle, measured on screenshots
  -- (2026-12-18, second look: at 259, 122 a gun's numbers were about 25 too far right
  -- and 15 too low; third look: 12 more to the left).
  local CIRCLE_MIDDLE = { x = 222, y = 107 }
  local DIGIT_WIDTH = 28             -- one digit of the clip number
  local RESERVE_DIGIT_WIDTH = 12     -- one digit of the reserve number under it
  -- From the top of the panel to the middle of the numbers (clip number and reserve)
  local NUMBERS_MIDDLE_Y = 50
  local DIGITS_WHEN_UNREAD = 2     -- when the game does not give the text of a number
  -- The fire mode icons, under the circle: their widget is 100 wide (the icons sit in its
  -- right part) and 27 high; the screen ends at 229.
  -- Its left end: the icons look centred under the circle there (2026-12-18, 12 left of
  -- the first try).
  local FIRE_MODE_LEFT = 183
  local FIRE_MODE_TOP = 198
  -- The scorestreak part (only seen when you have a scorestreak) is inside the ammo
  -- panel, left of the numbers. It stays in one place instead of moving with them:
  -- just left of the Roman numeral boxes, where the numbers were (80 x 80, its middle
  -- at the height the game gives it).
  local SCORESTREAK_PLACE = { left = -15, middle_y = 80, size = 80 }
  -- The ammo mod icon (the lightning...) and the Pack-a-Punch tier (I, II, III) are in
  -- the ammo panel too, right of the numbers. They stay on the circle's edge instead,
  -- the ammo mod under the left number and the tier under the right one (the user,
  -- 2026-12-18): their middles, in the corner. The circle's edge is about 81 from its
  -- middle (222, 107), measured on a screenshot; 37 left and right of it is under the
  -- akimbo numbers. Then 10 more to the right, both (the user, 2026-12-18).
  local AMMO_MOD_MIDDLE = { x = 195, y = 179 }
  local PAP_TIER_MIDDLE = { x = 269, y = 179 }
  -- The tier's middle while the corner has the game's look. The game has the ammo mod at
  -- 198, 196 and the tier at 258, 190. The circle looks centred at x 232 (also the middle
  -- of the two places above), so opposite the ammo mod is 266. Not the place above:
  -- there the tier would touch the weapon picture.
  local PAP_TIER_MIDDLE_GAME_LOOK = { x = 266, y = 195 }
  -- Melee weapons treated as guns: they have ammo (Lua patterns, the game name).
  local MELEE_WITH_AMMO = { "ballisticknife" }

  ---------------------------------------------------------------------------
  -- Names of the game (hashes)
  ---------------------------------------------------------------------------
  local LOADOUT_WIDGET = "0x05671cb57eb82497"     -- ZMHUDLoadoutWidget: the weapon corner
  local PICTURES = { "0x1636f88bf5d83896", "0x69cee846c0c6d4aa" }   -- the main picture and the faint one
  local AMMO_PANEL = "0x979c695fd683d45c"         -- AmmoCounterPanel
  local AMMO_PANEL_PLACE = { left = -125, right = 157, top = 40, bottom = 120 }   -- where the game puts it
  local AMMO_COUNTER_PANEL = "0xcc883c4f7bf18671" -- inside it: AmmoCounterPanel, as wide as it
  local AMMO_COUNTER = "0xbcc54b148b646f21"       -- inside that: the numbers
  local FIRE_MODE = "0xaba06547da296214"          -- WeaponAltInstruction: the fire mode icons
  local FIRE_MODE_PLACE = { left = 0, right = 100, top = 136.5, bottom = 163.5 }   -- where the game puts it
  local CLIP = "0xe42aadd653fd89a8"               -- clip number; right end at RIGHT_CLIP_END in the panel
  local LEFT_CLIP = "0xe42a9bd653fd6b12"          -- akimbo: the left gun's clip number
  local RESERVE = "0x22f67d3205d411a4"            -- reserve number, under the clip number
  -- Right ends of the numbers in the panel (UI inspector, akimbo pistol, 2026-12-18)
  local RIGHT_CLIP_END, LEFT_CLIP_END = 204.5, 131
  local SCORESTREAK = "0x18b65747a92461e5"         -- in the ammo panel, left of the numbers
  local SCORESTREAK_GAME_PLACE = { -148.5, -68.5, -40, 40 }   -- left end from the panel's left, height from its middle
  -- In the ammo panel, placed from its right edge and its middle (UI inspector, 2026-12-18)
  local AMMO_MOD_ICON = { part = "0x4126cc0e7b8196fd", size = 32, game_place = { 25, 57, 100, 132 } }
  local PAP_TIER_ICON = { part = "0xe0b3b9f107fab685", size = 20, game_place = { 91, 111, 100, 120 } }

  local CHECK_EVERY_MS = 100
  local MAX_KEPT_WIDGETS = 4
  local MAX_LOG_LINES = 60

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusAmmoInCircle")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,
    widgets = {},          -- { widget, changed, place }
    log_lines = 0,
  }
  rawset(_G, "CursedVanillaPlusAmmoInCircle", state)

  ---------------------------------------------------------------------------
  -- Helpers
  ---------------------------------------------------------------------------
  local waiting_lines = {}
  local function log_line(message)
    if state.log_lines >= MAX_LOG_LINES then return end
    state.log_lines = state.log_lines + 1
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil then
      waiting_lines[#waiting_lines + 1] = message
      return
    end
    for _, waiting in ipairs(waiting_lines) do menu_log.add_line("ammo in circle: " .. waiting) end
    waiting_lines = {}
    menu_log.add_line("ammo in circle: " .. message)
  end

  local function to_hash(name)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local succeeded, hash = pcall(xhash, name)
    if succeeded then return hash end
    return nil
  end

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

  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local results = { pcall(method, object, ...) }
    if results[1] then return unpack(results, 2, 5) end
    return nil
  end

  local function keep_all_results(...) return { count = select("#", ...), ... } end

  local function player_number()
    local number = 0
    pcall(function() number = get_field(rawget(_G, "Engine"), "GetFirstActiveController")() or 0 end)
    return number
  end

  -- The game name of the weapon in your hands, such as "sat_pi_alcor_mp+...", or nil.
  local function weapon_in_hands()
    local data_sources = rawget(_G, "DataSources")
    local name = get_field(get_field(get_field(get_field(data_sources, "alwaysLoaded"), "player"), "currentWeapon"), "name")
    local succeeded, value = pcall(function() return name:GetValue(player_number()) end)
    if succeeded and type(value) == "string" and value ~= "" then return value end
    return nil
  end

  local function keeps_its_icon(weapon_name)
    if weapon_name:find("^%w+_me_") == nil then return false end
    local base_name = weapon_name:match("^[^+]+")
    for _, pattern in ipairs(MELEE_WITH_AMMO) do
      if base_name:find(pattern) then return false end
    end
    return true
  end

  local function theme_allows()
    local hud_theme = rawget(_G, "CursedVanillaPlusHudTheme")
    return hud_theme ~= nil and hud_theme.allows_our_hud() == true
  end

  local function is_our_theme()
    local hud_theme = rawget(_G, "CursedVanillaPlusHudTheme")
    return hud_theme ~= nil and hud_theme.is_our_theme() == true
  end

  -- Digits in a shown number part: 0 when it is hidden, DIGITS_WHEN_UNREAD when the
  -- game gives no text, and "?" after the count in the second answer then.
  local function digits_of(part)
    if part == nil or call_method(part, "IsVisible") == false then return 0, "" end
    local alpha = call_method(part, "GetAlpha")
    if type(alpha) == "number" and alpha <= 0 then return 0, "" end
    local text = call_method(part, "getText")
    if type(text) ~= "string" then return DIGITS_WHEN_UNREAD, "?" end
    return #(text:gsub("[^%d]", "")), ""
  end

  ---------------------------------------------------------------------------
  -- 1. Catch the corner widget when the game builds it
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build
  local function hook_widget_builder()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then original_build = nil; return end
    local widget_hash = tostring(to_hash(LOADOUT_WIDGET))
    our_build = function(widget_name, options, ...)
      local results = keep_all_results(original_build(widget_name, options, ...))
      if state.active and results[1] ~= nil then
        pcall(function()
          if tostring(widget_name) == widget_hash then
            state.widgets[#state.widgets + 1] = { widget = results[1] }
            if #state.widgets > MAX_KEPT_WIDGETS then table.remove(state.widgets, 1) end
            log_line("weapon corner built")
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
    log_line("ready")
  end

  ---------------------------------------------------------------------------
  -- 2. Pictures and ammo count
  ---------------------------------------------------------------------------
  local function show_pictures(entry, shown)
    for _, name in ipairs(PICTURES) do
      local picture = get_field(entry.widget, name)
      if picture ~= nil and call_method(picture, "IsVisible") ~= shown then call_method(picture, "SetVisible", shown) end
    end
  end

  -- Every check: the game might move it back.
  local function place_ammo_panel(entry, left, top)
    local panel = get_field(entry.widget, AMMO_PANEL)
    local width = AMMO_PANEL_PLACE.right - AMMO_PANEL_PLACE.left
    local height = AMMO_PANEL_PLACE.bottom - AMMO_PANEL_PLACE.top
    call_method(panel, "SetAnchorsAndPosition", 0, 1, 0, 1, left, left + width, top, top + height)
    -- The scorestreak part is placed from the panel: put it back where it belongs.
    local scorestreak = get_field(panel, SCORESTREAK)
    if left == AMMO_PANEL_PLACE.left and top == AMMO_PANEL_PLACE.top then
      call_method(scorestreak, "SetAnchorsAndPosition", 0, 1, 0.5, 0.5, unpack(SCORESTREAK_GAME_PLACE))
    else
      local from_left = SCORESTREAK_PLACE.left - left
      local from_middle = SCORESTREAK_PLACE.middle_y - (top + height / 2)
      local half = SCORESTREAK_PLACE.size / 2
      call_method(scorestreak, "SetAnchorsAndPosition", 0, 1, 0.5, 0.5, from_left, from_left + SCORESTREAK_PLACE.size, from_middle - half, from_middle + half)
    end
    -- The ammo mod and the tier: on the circle's edge, or back.
    local at_game_place = left == AMMO_PANEL_PLACE.left and top == AMMO_PANEL_PLACE.top
    for _, icon in ipairs({ { AMMO_MOD_ICON, AMMO_MOD_MIDDLE }, { PAP_TIER_ICON, PAP_TIER_MIDDLE } }) do
      local part, middle = icon[1], icon[2]
      local place = part.game_place
      if not at_game_place then
        local from_right = middle.x - part.size / 2 - (left + width)
        local from_middle = middle.y - part.size / 2 - (top + height / 2)
        place = { from_right, from_right + part.size, from_middle, from_middle + part.size }
      end
      call_method(get_field(panel, part.part), "SetAnchorsAndPosition", 1, 0, 0.5, 0.5, unpack(place))
    end
  end

  -- The tier opposite the ammo mod, or where the game has it. The panel must be at the
  -- game's place: the tier is placed from its right edge and its middle.
  local function place_tier_in_game_look(entry, opposite_the_ammo_mod)
    local place = PAP_TIER_ICON.game_place
    if opposite_the_ammo_mod then
      local from_right = PAP_TIER_MIDDLE_GAME_LOOK.x - PAP_TIER_ICON.size / 2 - AMMO_PANEL_PLACE.right
      local from_middle = PAP_TIER_MIDDLE_GAME_LOOK.y - PAP_TIER_ICON.size / 2 - (AMMO_PANEL_PLACE.top + AMMO_PANEL_PLACE.bottom) / 2
      place = { from_right, from_right + PAP_TIER_ICON.size, from_middle, from_middle + PAP_TIER_ICON.size }
    end
    call_method(get_field(get_field(entry.widget, AMMO_PANEL), PAP_TIER_ICON.part), "SetAnchorsAndPosition", 1, 0, 0.5, 0.5, unpack(place))
    if entry.tier_moved ~= opposite_the_ammo_mod then
      log_line(opposite_the_ammo_mod and "tier opposite the ammo mod" or "tier in the game's place")
    end
    entry.tier_moved = opposite_the_ammo_mod
  end

  -- Where the panel goes so the numbers' middle is the circle's middle.
  local function ammo_place_in_circle(entry)
    local counter = get_field(get_field(get_field(entry.widget, AMMO_PANEL), AMMO_COUNTER_PANEL), AMMO_COUNTER)
    local clip_digits, clip_read = digits_of(get_field(counter, CLIP))
    local left_clip_digits, left_read = digits_of(get_field(counter, LEFT_CLIP))
    local reserve_digits, reserve_read = digits_of(get_field(counter, RESERVE))
    -- Right after a switch from a melee weapon the numbers can still be hidden: count
    -- them as unread instead of 0, so they do not start far off the middle.
    if clip_digits == 0 then clip_digits, clip_read = DIGITS_WHEN_UNREAD, "?" end
    local numbers_left = RIGHT_CLIP_END - math.max(clip_digits * DIGIT_WIDTH, reserve_digits * RESERVE_DIGIT_WIDTH)
    if left_clip_digits > 0 then numbers_left = LEFT_CLIP_END - left_clip_digits * DIGIT_WIDTH end
    local numbers_middle_x = (numbers_left + RIGHT_CLIP_END) / 2
    return math.floor(CIRCLE_MIDDLE.x - numbers_middle_x + 0.5), math.floor(CIRCLE_MIDDLE.y - NUMBERS_MIDDLE_Y + 0.5),
      clip_digits .. clip_read .. "/" .. left_clip_digits .. left_read .. "/" .. reserve_digits .. reserve_read
  end

  local function place_fire_mode(entry, under_the_circle)
    local place = FIRE_MODE_PLACE
    if under_the_circle then
      local left = FIRE_MODE_LEFT
      place = { left = left, right = left + 100, top = FIRE_MODE_TOP, bottom = FIRE_MODE_TOP + 27 }
    end
    -- The game anchors it to the bottom of the corner (200 high): the same place.
    call_method(get_field(entry.widget, FIRE_MODE), "SetAnchorsAndPosition", 0, 1, 0, 1, place.left, place.right, place.top, place.bottom)
  end

  local function put_back(entry)
    show_pictures(entry, true)
    place_ammo_panel(entry, AMMO_PANEL_PLACE.left, AMMO_PANEL_PLACE.top)
    place_fire_mode(entry, false)
  end

  local function update(entry, weapon_name)
    local wanted = weapon_name ~= nil and not keeps_its_icon(weapon_name) and theme_allows()
    if not wanted then
      if entry.changed then
        entry.changed = false
        put_back(entry)
        log_line("game's look for " .. tostring(weapon_name and weapon_name:match("^[^+]+")))
      end
      local move_tier = is_our_theme()
      if move_tier or entry.tier_moved then place_tier_in_game_look(entry, move_tier) end
      return
    end
    show_pictures(entry, false)
    local left, top, digits = ammo_place_in_circle(entry)
    place_ammo_panel(entry, left, top)
    place_fire_mode(entry, true)
    if not entry.changed or entry.digits ~= digits then
      log_line("ammo in the circle for " .. weapon_name:match("^[^+]+") .. ", digits " .. digits .. ", panel at " .. left .. "," .. top)
    end
    entry.changed, entry.digits = true, digits
  end

  ---------------------------------------------------------------------------
  -- Start, and undo (used when this file is loaded again)
  ---------------------------------------------------------------------------
  function state.stop()
    state.active = false
    if our_build ~= nil and menu_builder.BuildRegisteredType == our_build then
      menu_builder.BuildRegisteredType = original_build
    end
    for _, entry in ipairs(state.widgets) do
      if entry.changed then pcall(put_back, entry) end
      if entry.tier_moved then pcall(place_tier_in_game_look, entry, false) end
    end
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_now()
    if not state.active then return end
    local succeeded, error_message = pcall(function()
      if original_build == nil then hook_widget_builder() end    -- MenuBuilder may come later than this file
      if #state.widgets > 0 then
        local weapon_name = weapon_in_hands()
        for _, entry in ipairs(state.widgets) do update(entry, weapon_name) end
      end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
  end

  -- The check every CHECK_EVERY_MS alone left the game's place on screen for up to that
  -- long after a switch from a melee weapon (seen 2026-12-18). So we also check at once
  -- when the weapon in the hands changes: the game tells its subscribers then.
  local subscribed = false
  local function follow_weapon_switches()
    if subscribed then return end
    local data_sources = rawget(_G, "DataSources")
    local name = get_field(get_field(get_field(get_field(data_sources, "alwaysLoaded"), "player"), "currentWeapon"), "name")
    if name == nil then return end
    local succeeded = pcall(function()
      timer:SubscribeToModel(name:GetModel(player_number()), check_now)
    end)
    if succeeded then
      subscribed = true
      log_line("following weapon switches")
    end
  end

  local function check_again()
    if not state.active then return end
    follow_weapon_switches()
    check_now()
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
