-- UI Inspector: a test tool, not part of Cursed Vanilla Plus. Changes nothing in
-- the game: it only writes to the log.
--
-- For any HUD or menu change: which parts of the screen are where, under which
-- name, how see-through, hidden or not. Set what to look at in SETTINGS below,
-- deploy with .\deploy.ps1 -UiInspector, play, read the log.
-- (Before 2026-12-17 the HUD Numeral Diagnostic, which found why the Roman numeral
-- box III beside the ammo was brighter than I and II: the default settings below
-- still make the same look at the ammo corner.)
--
-- Three ways to look, each with its settings:
--   1. SNAPSHOTS of a part of the screen: every part that is on the screen inside
--      REGION, with its name, place, alpha and colour. Taken a moment after each
--      weapon switch, and/or every few seconds.
--   2. FOLLOWED WIDGETS: name widgets in FOLLOW_WIDGETS, and at every snapshot the
--      inspector logs everything inside them, hidden parts too, wherever they are.
--      This is how to see a part the game hides.
--   3. BUILT WIDGETS: logs the name and place of every widget the game builds, once
--      per name, to find the name of the widget you want to follow.
--
-- Log: Kronos's own log, cod25\poi_reg.log (rewritten at every game start).
-- Every line starts with "[uii]".

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  -- 1. Snapshots. The part of the screen to look at, on a screen of 1920 x 1080.
  --    The ammo corner:  { left = 1000, top = 760, right = 1920, bottom = 1080 }
  --    The whole screen: { left = 0, top = 0, right = 1920, bottom = 1080 }
  local REGION = { left = 1000, top = 760, right = 1920, bottom = 1080 }
  local MAX_PART_WIDTH, MAX_PART_HEIGHT = 700, 330   -- bigger parts are whole screens or panels: left out
  local SHOW_HIDDEN_PARTS = false        -- true: also hidden and see-through parts in REGION
  local SNAPSHOT_ON_WEAPON_SWITCH = true
  local WAIT_AFTER_SWITCH_MS = 1500      -- the HUD animates after a weapon switch
  local SNAPSHOT_EVERY_SECONDS = 0       -- 0 = never; for menus, where nothing is switched
  local MAX_SNAPSHOTS = 14
  local LOG_WEAPON_VALUES = true         -- a few values of the weapon in your hands (see below)

  -- 2. Followed widgets: their names, as the game registers them (hashes), e.g.
  --    "0x9caf71225181fa24"  HudActiveWeapon: the Roman numeral boxes beside the ammo
  --    "0x2d83a37b2e55844a"  GobbleGumPack: the GobbleGum overview
  local FOLLOW_WIDGETS = {}

  -- 3. Built widgets.
  local LOG_BUILT_WIDGETS = false
  local MAX_BUILT_NAMES = 300

  ---------------------------------------------------------------------------
  -- Limits and names
  ---------------------------------------------------------------------------
  local LINE_START = "[uii] "
  local CHECK_EVERY_MS = 250
  local MAX_LINES = 6000
  local MAX_NODES = 8000                 -- per walk of the UI tree
  local MAX_DEPTH = 60
  local MAX_FOLLOWED_PER_NAME = 4        -- older ones are dropped
  local NAME_FIELD = "0x08b72e07b55c3ac0"     -- the name a parent knows a part by

  -- Weapon values read by the game's ammo panel (ZMAmmoCounterPanel), in
  -- _DataSources[ 0x08f7... ][ 0x95ee... ][ 0x4580... ][ 0xa0b6... ]. Found so far:
  -- b9be = Pack-a-Punch level, 054c = its numeral picture, f41b = the weapon's slot (0, 1, 2).
  local WEAPON_VALUE_PATH = { "0x08f73707b5922e00", "0x95ee2f82995715a1", "0x4580fab03b7eb9c0", "0xa0b610205f2c6e01" }
  local WEAPON_VALUES = { "0xb9be8bf7eb142070", "0x45963cd627ebe312", "0xf41be628ad55d0c0", "0x054c01bb888dcd82",
    "0x20314bccb6b5cf4c", "0xa6b5d80d724ad25e" }

  ---------------------------------------------------------------------------
  -- Helpers
  ---------------------------------------------------------------------------
  local lines, snapshots = 0, 0
  local function log_line(message)
    if lines >= MAX_LINES then return end
    lines = lines + 1
    pcall(function() rawget(_G, "KRONOS").log(LINE_START .. tostring(message)) end)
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

  local function read_value(data_source)
    local succeeded, value = pcall(function() return data_source:GetValue(player_number()) end)
    if succeeded then return value end
    return nil
  end

  local function current_weapon_name()
    local data_sources = rawget(_G, "DataSources")
    local name = get_field(get_field(get_field(get_field(data_sources, "alwaysLoaded"), "player"), "currentWeapon"), "name")
    return read_value(name)
  end

  local function weapon_values_text()
    if not LOG_WEAPON_VALUES then return "" end
    local node = rawget(_G, "_DataSources")
    for _, step in ipairs(WEAPON_VALUE_PATH) do node = get_field(node, step) end
    local text = ", values:"
    for _, field in ipairs(WEAPON_VALUES) do
      text = text .. " " .. field:sub(3, 6) .. "=" .. tostring(read_value(get_field(node, field)))
    end
    return text
  end

  local function rectangle_of(part)
    local left, top, right, bottom = call_method(part, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return nil end
    return { left = left, top = top, right = right, bottom = bottom }
  end

  local function rectangle_text(rectangle)
    if rectangle == nil then return "no rect" end
    return string.format("rect=%.0f,%.0f to %.0f,%.0f", rectangle.left, rectangle.top, rectangle.right, rectangle.bottom)
  end

  -- One line about a part: depth, name, id, place, alpha, hidden or not, colour.
  local function part_text(part, depth, rectangle)
    local alpha = call_method(part, "GetAlpha")
    local r, g, b = call_method(part, "GetRGB")
    local colour = ""
    if type(r) == "number" then colour = string.format(" rgb=%.2f,%.2f,%.2f", r, g or -1, b or -1) end
    return string.format("d%d %s id=%s %s alpha=%s%s%s", depth,
      tostring(get_field(part, NAME_FIELD)), tostring(get_field(part, "id")), rectangle_text(rectangle),
      type(alpha) == "number" and string.format("%.2f", alpha) or tostring(alpha),
      call_method(part, "IsVisible") == false and " HIDDEN" or "", colour)
  end

  -- The part's line when it belongs in a snapshot of REGION, else nil.
  local function region_text(part, depth)
    local rectangle = rectangle_of(part)
    if rectangle == nil then return nil end
    local width, height = rectangle.right - rectangle.left, rectangle.bottom - rectangle.top
    if width < 1 or height < 1 or width > MAX_PART_WIDTH or height > MAX_PART_HEIGHT then return nil end
    if rectangle.left < REGION.left or rectangle.top < REGION.top or rectangle.right > REGION.right + 1 or rectangle.bottom > REGION.bottom + 1 then return nil end
    if not SHOW_HIDDEN_PARTS then
      local alpha = call_method(part, "GetAlpha")
      if type(alpha) == "number" and alpha <= 0 then return nil end
      if call_method(part, "IsVisible") == false then return nil end
    end
    return part_text(part, depth, rectangle)
  end

  -- Walk a widget and everything inside it. text_of( part, depth ) gives its line or nil.
  -- Returns lines logged, parts looked at.
  local function walk(top_widget, text_of)
    local stack, nodes, logged = { { top_widget, 0 } }, 0, 0
    while #stack > 0 and nodes < MAX_NODES do
      local entry = table.remove(stack)
      local part, depth = entry[1], entry[2]
      nodes = nodes + 1
      local text = text_of(part, depth)
      if text ~= nil then
        log_line(text)
        logged = logged + 1
      end
      if depth < MAX_DEPTH then
        local children, child = {}, call_method(part, "getFirstChild")
        while child ~= nil and #children < 200 do
          children[#children + 1] = child
          child = call_method(child, "getNextSibling")
        end
        for position = #children, 1, -1 do stack[#stack + 1] = { children[position], depth + 1 } end
      end
    end
    return logged, nodes
  end

  ---------------------------------------------------------------------------
  -- Catching widgets when the game builds them (for 2 and 3)
  ---------------------------------------------------------------------------
  local followed = {}        -- name text -> list of widgets
  local follow_names = {}    -- name text -> the name as written in FOLLOW_WIDGETS
  local built_names, built_count = {}, 0
  local waiting_built = {}   -- { widget, name, waited_ms }: logged with their place a moment later

  -- follow_names, filled once xhash is there.
  local function know_follow_names()
    if next(follow_names) ~= nil then return end
    for _, name in ipairs(FOLLOW_WIDGETS) do
      local hash = to_hash(name)
      if hash ~= nil then follow_names[tostring(hash)] = name end
    end
  end

  local function hook_widget_builder()
    local menu_builder = rawget(_G, "MenuBuilder")
    local original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then return false end
    know_follow_names()
    menu_builder.BuildRegisteredType = function(widget_name, options, ...)
      local results = keep_all_results(original_build(widget_name, options, ...))
      if results[1] ~= nil then
        pcall(function()
          local name = tostring(widget_name)
          if follow_names[name] ~= nil then
            followed[name] = followed[name] or {}
            local list = followed[name]
            list[#list + 1] = results[1]
            if #list > MAX_FOLLOWED_PER_NAME then table.remove(list, 1) end
            log_line("followed widget built: " .. follow_names[name])
          end
          if LOG_BUILT_WIDGETS and not built_names[name] and built_count < MAX_BUILT_NAMES then
            built_names[name] = true
            built_count = built_count + 1
            waiting_built[#waiting_built + 1] = { widget = results[1], name = name, waited_ms = 0 }
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    return true
  end

  local function log_waiting_built()
    for position = #waiting_built, 1, -1 do
      local entry = waiting_built[position]
      entry.waited_ms = entry.waited_ms + CHECK_EVERY_MS
      if entry.waited_ms >= 1000 then
        table.remove(waiting_built, position)
        local parent = call_method(entry.widget, "getParent")
        log_line("built " .. entry.name .. " id=" .. tostring(get_field(entry.widget, "id")) .. " " .. rectangle_text(rectangle_of(entry.widget))
          .. ", parent " .. (parent ~= nil and tostring(get_field(parent, "id")) or "none"))
      end
    end
  end

  ---------------------------------------------------------------------------
  -- Snapshots
  ---------------------------------------------------------------------------
  local function snapshot(reason)
    if snapshots >= MAX_SNAPSHOTS then return end
    snapshots = snapshots + 1
    log_line("=== snapshot " .. snapshots .. " (" .. reason .. "), weapon " .. tostring(current_weapon_name()) .. weapon_values_text())
    -- The same walk finds the followed widgets on the screen: a widget's id is its name.
    -- The game can build a widget twice, one copy drawn and one kept off the screen (the
    -- numeral boxes, 2026-12-17), and the copy built first need not be the drawn one.
    know_follow_names()
    local found = {}           -- { widget, name, drawn }
    local seen = {}            -- widget -> true
    local logged, nodes = walk(LUI.GetRoot(), function(part, depth)
      local name = follow_names[tostring(get_field(part, "id"))]
      if name ~= nil and not seen[part] then
        seen[part] = true
        found[#found + 1] = { widget = part, name = name, drawn = true }
      end
      return region_text(part, depth)
    end)
    log_line("=== region: " .. logged .. " parts of " .. nodes .. " looked at")
    for key, list in pairs(followed) do
      for _, widget in ipairs(list) do
        if not seen[widget] then
          seen[widget] = true
          found[#found + 1] = { widget = widget, name = follow_names[key], drawn = false }
        end
      end
    end
    for number, entry in ipairs(found) do
      log_line("=== followed " .. entry.name .. " #" .. number .. (entry.drawn and ", on the screen" or ", built but not on the screen"))
      walk(entry.widget, function(part, depth) return part_text(part, depth, rectangle_of(part)) end)
    end
    log_line("=== end of snapshot " .. snapshots)
  end

  ---------------------------------------------------------------------------
  -- Start
  ---------------------------------------------------------------------------
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local hooked, last_weapon, waited_after_switch_ms, waited_ms = false, nil, nil, 0

  local function check_again()
    local succeeded, error_message = pcall(function()
      if not hooked and (#FOLLOW_WIDGETS > 0 or LOG_BUILT_WIDGETS) then hooked = hook_widget_builder() end
      if LOG_BUILT_WIDGETS then log_waiting_built() end
      if SNAPSHOT_ON_WEAPON_SWITCH then
        local weapon = current_weapon_name()
        if weapon ~= nil and weapon ~= last_weapon then
          last_weapon = weapon
          waited_after_switch_ms = 0
        elseif waited_after_switch_ms ~= nil then
          waited_after_switch_ms = waited_after_switch_ms + CHECK_EVERY_MS
          if waited_after_switch_ms >= WAIT_AFTER_SWITCH_MS then
            waited_after_switch_ms = nil
            snapshot("weapon switch")
          end
        end
      end
      if SNAPSHOT_EVERY_SECONDS > 0 then
        waited_ms = waited_ms + CHECK_EVERY_MS
        if waited_ms >= SNAPSHOT_EVERY_SECONDS * 1000 then
          waited_ms = 0
          snapshot("every " .. SNAPSHOT_EVERY_SECONDS .. " s")
        end
      end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  log_line(string.format("ready: region %d,%d to %d,%d, weapon switch %s, every %s s, %d followed, built widgets %s",
    REGION.left, REGION.top, REGION.right, REGION.bottom, tostring(SNAPSHOT_ON_WEAPON_SWITCH), tostring(SNAPSHOT_EVERY_SECONDS),
    #FOLLOW_WIDGETS, tostring(LOG_BUILT_WIDGETS)))
  check_again()
end
