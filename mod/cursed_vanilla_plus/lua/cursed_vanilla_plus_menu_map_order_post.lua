-- Cursed Vanilla Plus: the maps in the right order on the Map Selection
-- screen, in every Zombies mode.
--
--   Standard, Directed, Cursed     Ashes of the Damned comes before Astra
--                                  Malorum.
--   Survival, Cursed Survival      Vandorn Farm, Exit 115, Zarya Cosmodrome
--                                  come first, in that order.
--   Rogue Run                      Endurance first, then map by map, from
--                                  Hardcore to Casual.
--
-- How: one game function builds the list of maps for the mode you picked. We
-- call it, put its rows in our order and pass them on. Every row carries its
-- own playlist (the mode and map to start), so a row still starts the map it
-- shows. The game's own data is not touched: Kronos looks maps up in it by
-- their position, so moving them there could start the wrong map.
--
-- Words used here:
--   row         one map in the list.
--   map name    the game file of a map, such as zm_sat_ruby (Astra Malorum).
--   map card    the name of the picture and texts of one row. Survival and
--               Rogue Run need it, because several of their rows are the same
--               map: Farm, Exit 115 and Zarya share one map name.
--
-- The hook on the game function is in cursed_vanilla_plus_menu_fix_runner_post.lua.

do
  ---------------------------------------------------------------------------
  -- SETTINGS: the order. Maps that are not listed keep their place.
  ---------------------------------------------------------------------------
  local MAP_NAME_ORDER = {
    "zm_sat_firefly",                    -- Ashes of the Damned
    "zm_sat_ruby",                       -- Astra Malorum
    "zm_sat_mantis",                     -- Paradox Junction
    "zm_sat_locust",                     -- Totenreich
    "zm_sat_hornet",                     -- Kowakujo
    "zm_sat_scarab",                     -- Rex Infernus
  }
  local SURVIVAL_CARD_ORDER = {
    "sat_zm_firefly_farm",               -- Vandorn Farm
    "sat_zm_firefly_exit115",            -- Exit 115
    "sat_zm_firefly_launchpad",          -- Zarya Cosmodrome
    "sat_zm_firefly_ashwood",            -- Ashwood
    "sat_zm_ruby_mars",                  -- Mars
    "sat_zm_mantis_future",              -- Nuked
    "sat_zm_locust_lighthouse",          -- Eidskallen Lighthouse
    "sat_zm_hornet_castle",              -- Tenshu
  }
  -- These cards are made and named by Kronos. If it ever renames them, Rogue
  -- Run simply shows Kronos's own order again.
  local ROGUE_RUN_CARD_ORDER = {
    "lumen_zm_rogue_card_09f6261fd8a91a5e",   -- Endurance
    "lumen_zm_rogue_card_14721d593df86cf3",   -- Kowakujo Hardcore
    "lumen_zm_rogue_card_175e7e687baf35ff",   -- Kowakujo Casual
    "lumen_zm_rogue_card_68d2d4ee6946f777",   -- Paradox Junction Hardcore
    "lumen_zm_rogue_card_345872dd354a7fe3",   -- Paradox Junction Casual
    "lumen_zm_rogue_card_50be99eafb07791f",   -- Astra Malorum Hardcore
    "lumen_zm_rogue_card_6d30db53dfc85895",   -- Astra Malorum Normal
    "lumen_zm_rogue_card_45f7e2545aa1b65b",   -- Astra Malorum Casual
  }

  -- Function of the game, in its Lobby module:
  -- (controller, solo or squad) -> the rows of the mode you picked.
  local GET_MAP_ROWS = "0x0abec982187838da"

  local fix = { module_name = "Lobby", function_hash = GET_MAP_ROWS }

  -- One detail of a row, such as its "mapName". Throws an error when the row
  -- does not have it; then the game keeps its own list.
  local function read_row_detail(row, detail_name, controller)
    return row.playlistDataSource[detail_name]:GetValue(controller)
  end

  -- The place of a name in an order list, or nil when it is not in there. The
  -- game hands names over as text or as a hash.
  local function place_in_order(order, wanted_name)
    for place, name in ipairs(order) do
      if wanted_name == name or wanted_name == fix.game_hash("PushXHashAsset", name) then return place end
    end
    return nil
  end

  ---------------------------------------------------------------------------
  -- The order
  ---------------------------------------------------------------------------
  -- Give the rows we know their right order. They swap places among
  -- themselves; every other row stays where it is.
  -- Returns the new list, or nil when no row or only one is known, or when two
  -- rows are the same map (then we can't tell them apart, so hands off).
  local function put_in_order(rows, order, detail_name, controller)
    local row_for_place = {}             -- place in our order -> row
    local known_positions = {}           -- where in the list the known rows are
    for position, row in ipairs(rows) do
      local place = place_in_order(order, read_row_detail(row, detail_name, controller))
      if place ~= nil then
        if row_for_place[place] ~= nil then return nil end
        row_for_place[place] = row
        known_positions[#known_positions + 1] = position
      end
    end
    if #known_positions < 2 then return nil end

    local ordered_rows = {}
    for position, row in ipairs(rows) do ordered_rows[position] = row end
    local next_known = 1
    for place = 1, #order do
      if row_for_place[place] ~= nil then
        ordered_rows[known_positions[next_known]] = row_for_place[place]
        next_known = next_known + 1
      end
    end
    return ordered_rows
  end

  local function describe_rows(rows, controller)
    local names = {}
    for position, row in ipairs(rows) do
      names[position] = tostring(read_row_detail(row, "mapName", controller)) .. "/"
        .. tostring(read_row_detail(row, "playMenuRef", controller))
    end
    return table.concat(names, ", ")
  end

  -- answers: the rows of the mode you picked. Map cards first: Survival and
  -- Rogue Run have rows that a map name alone can't tell apart.
  function fix.change_answers(answers, log_line, controller)
    local rows = answers[1]
    if type(rows) ~= "table" or #rows < 2 then return end
    local ordered_rows = put_in_order(rows, SURVIVAL_CARD_ORDER, "playMenuRef", controller)
      or put_in_order(rows, ROGUE_RUN_CARD_ORDER, "playMenuRef", controller)
      or put_in_order(rows, MAP_NAME_ORDER, "mapName", controller)
    log_line("the game's list: " .. describe_rows(rows, controller))
    if ordered_rows == nil then return end
    log_line("our list: " .. describe_rows(ordered_rows, controller))
    answers[1] = ordered_rows
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["map order"] = fix
end
