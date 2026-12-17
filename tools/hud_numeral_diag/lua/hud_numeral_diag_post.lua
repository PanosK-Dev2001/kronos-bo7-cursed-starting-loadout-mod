-- HUD Numeral Diagnostic: a test tool, not part of Cursed Vanilla Plus. Changes
-- nothing in the game.
--
-- Question: next to the ammo, the HUD shows a Roman numeral (I, II, III) in a
-- box with a coloured outline. With III the box looks brighter than with I or
-- II. Which part of the HUD is that box, and what differs (alpha, colour)?
--
-- How: each time the current weapon changes, wait a moment (the HUD animates),
-- then walk the whole UI tree and log every visible part in the bottom right
-- corner of the screen: its name, place, alpha and colour. Also log a few weapon
-- values the ammo panel of the game reads (one of them may be the numeral).
-- Comparing a snapshot with III to one with II shows the part that differs.
--
-- Log: Kronos's own log, cod25\poi_reg.log (rewritten at every game start).
-- Every line starts with "[hnd]".

do
  local LINE_START = "[hnd] "
  local CHECK_EVERY_MS = 250
  local WAIT_AFTER_SWITCH_MS = 1500      -- the HUD animates after a weapon switch
  local MAX_SNAPSHOTS = 14
  local MAX_LINES = 4000
  local MAX_NODES = 8000                 -- per walk of the UI tree
  local MAX_DEPTH = 60
  -- The bottom right corner, on a screen of 1920 x 1080.
  local REGION = { left = 1000, top = 760, right = 1920, bottom = 1080 }
  local MAX_PART_WIDTH, MAX_PART_HEIGHT = 700, 330   -- bigger parts are whole screens or panels

  -- Weapon values read by the game's ammo panel (ZMAmmoCounterPanel), in
  -- _DataSources[ 0x08f7... ][ 0x95ee... ][ 0x4580... ][ 0xa0b6... ].
  local WEAPON_VALUE_PATH = { "0x08f73707b5922e00", "0x95ee2f82995715a1", "0x4580fab03b7eb9c0", "0xa0b610205f2c6e01" }
  local WEAPON_VALUES = { "0xb9be8bf7eb142070", "0x45963cd627ebe312", "0xf41be628ad55d0c0", "0x054c01bb888dcd82",
    "0x20314bccb6b5cf4c", "0xa6b5d80d724ad25e" }
  local NAME_FIELD = "0x08b72e07b55c3ac0"     -- the name a parent knows a part by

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
    local node = rawget(_G, "_DataSources")
    for _, step in ipairs(WEAPON_VALUE_PATH) do node = get_field(node, step) end
    local text = ""
    for _, field in ipairs(WEAPON_VALUES) do
      text = text .. " " .. field:sub(3, 6) .. "=" .. tostring(read_value(get_field(node, field)))
    end
    return text
  end

  local function describe_part(part, depth)
    local left, top, right, bottom = call_method(part, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return nil end
    if right - left < 1 or bottom - top < 1 then return nil end
    if left < REGION.left or top < REGION.top or right > REGION.right + 1 or bottom > REGION.bottom + 1 then return nil end
    if right - left > MAX_PART_WIDTH or bottom - top > MAX_PART_HEIGHT then return nil end
    local alpha = call_method(part, "GetAlpha")
    if type(alpha) == "number" and alpha <= 0 then return nil end
    if call_method(part, "IsVisible") == false then return nil end
    local r, g, b = call_method(part, "GetRGB")
    local colour = "-"
    if type(r) == "number" then colour = string.format("%.2f,%.2f,%.2f", r, g or -1, b or -1) end
    return string.format("d%d %s id=%s rect=%.0f,%.0f to %.0f,%.0f alpha=%s rgb=%s", depth,
      tostring(get_field(part, NAME_FIELD)), tostring(get_field(part, "id")), left, top, right, bottom,
      type(alpha) == "number" and string.format("%.2f", alpha) or tostring(alpha), colour)
  end

  local function snapshot(weapon_name)
    snapshots = snapshots + 1
    log_line("=== snapshot " .. snapshots .. ", weapon " .. tostring(weapon_name) .. ", values:" .. weapon_values_text())
    local root = LUI.GetRoot()
    local stack, nodes, logged = { { root, 0 } }, 0, 0
    while #stack > 0 and nodes < MAX_NODES do
      local entry = table.remove(stack)
      local part, depth = entry[1], entry[2]
      nodes = nodes + 1
      local text = describe_part(part, depth)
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
    log_line("=== end of snapshot " .. snapshots .. ": " .. logged .. " parts of " .. nodes .. " looked at")
  end

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local last_weapon, switched_at_ms, waited_ms = nil, nil, 0

  local function check_again()
    local succeeded, error_message = pcall(function()
      local weapon = current_weapon_name()
      if weapon ~= nil and weapon ~= last_weapon then
        last_weapon = weapon
        waited_ms = 0
        switched_at_ms = 0
      elseif switched_at_ms ~= nil then
        waited_ms = waited_ms + CHECK_EVERY_MS
        if waited_ms >= WAIT_AFTER_SWITCH_MS then
          switched_at_ms = nil
          if snapshots < MAX_SNAPSHOTS then snapshot(last_weapon) end
        end
      end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  log_line("ready")
  check_again()
end
