-- Cursed Vanilla Plus: which HUD theme is on?
--
-- Our HUD changes (the area name without the compass, and the self-revive icon
-- on the portrait) are made for the Aetherium theme, the one with the purple
-- lightning. With any other theme you get the game's normal HUD. This file
-- answers one question for both: may they change the HUD right now?
--
-- Every theme has a number of its own (its "loot id"). The game keeps the theme
-- you picked, with all its details, in a data source: a value of the game that
-- screen files can read. The compass gets its lightning from the same place.
--
-- Lua files of a mod cannot include each other, so they meet in a global table:
-- CursedVanillaPlusHudTheme. Without this file the HUD stays normal.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local ONLY_WITH_AETHERIUM = true       -- false: our HUD changes show with every theme

  local AETHERIUM_LOOT_ID = 123282

  local MAX_LOG_LINES = 10

  local hud_theme = {}
  local last_loot_id = "not read yet"
  local log_lines = 0

  -- The log is a file of its own, which may load after this one.
  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or log_lines >= MAX_LOG_LINES then return end
    log_lines = log_lines + 1
    menu_log.add_line("HUD theme: " .. message)
  end

  -- The game stores its names as hashes. Reading a field an object does not
  -- have can throw an error.
  local function get_field(object, name)
    if object == nil then return nil end
    local succeeded, value = pcall(function() return object[xhash(name)] end)
    if succeeded and value ~= nil then return value end
    succeeded, value = pcall(function() return object[name] end)
    if succeeded then return value end
    return nil
  end

  -- What a data source holds for you. The game numbers the players on one PC.
  local function read_value(data_source)
    local player_number = 0
    pcall(function() player_number = get_field(rawget(_G, "Engine"), "GetFirstActiveController")() or 0 end)
    local succeeded, value = pcall(function() return data_source:GetValue(player_number) end)
    if succeeded then return value end
    return nil
  end

  -- The number of the theme that is on, or nil when we cannot read it.
  local function read_loot_id()
    local theme = get_field(get_field(rawget(_G, "_DataSources"), "hud_editor"), "current_theme_bundle")
    local loot_id = get_field(read_value(theme), "lootid")
    if loot_id == nil then loot_id = read_value(get_field(theme, "lootid")) end
    return tonumber(loot_id)
  end

  -- True when the area name and the self-revive icon may change the HUD.
  function hud_theme.allows_our_hud()
    local loot_id = read_loot_id()
    if loot_id ~= last_loot_id then
      last_loot_id = loot_id
      log_line("number " .. tostring(loot_id) .. ", Aetherium: " .. tostring(loot_id == AETHERIUM_LOOT_ID))
    end
    return loot_id == AETHERIUM_LOOT_ID or not ONLY_WITH_AETHERIUM
  end

  rawset(_G, "CursedVanillaPlusHudTheme", hud_theme)
end
