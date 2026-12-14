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
--   hash        the game stores most names as numbers; see
--               cursed_vanilla_plus_menu_loadout_post.lua, which also explains the
--               Lua functions used here.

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
  -- The game drops a zero at the start when it shows a hash as text, so don't
  -- search for this one by its text: game_hash() below gives the real thing.
  local GET_MAP_ROWS = "0x0abec982187838da"

  local HOOK_RETRY_MS = 1000             -- pause between two looks for that function at game start
  local MAX_HOOK_TRIES = 120             -- then give up (2 minutes)
  local MAX_LOG_LINES = 40

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusMapOrder")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = { active = true }        -- false once a newer copy of this file took over
  rawset(_G, "CursedVanillaPlusMapOrder", state)

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  local log_lines = 0
  local already_logged = {}

  -- The game asks for the list many times; every message is written once. The
  -- log is a file of its own, which may load after this one.
  local function log_once(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or already_logged[message] or log_lines >= MAX_LOG_LINES then return end
    already_logged[message] = true
    log_lines = log_lines + 1
    menu_log.add_line("map order: " .. message)
  end

  -- The game's own hash of a name; "kind" is the game function that makes it.
  local function game_hash(kind, name)
    return rawget(_G, "CLUA")[kind](name)
  end

  -- One detail of a row, such as its "mapName". Throws an error when the row
  -- does not have it; change_order_safely() catches that.
  local function read_row_detail(row, detail_name, controller)
    return row.playlistDataSource[detail_name]:GetValue(controller)
  end

  -- The place of a name in an order list, or nil when it is not in there. The
  -- game hands names over as text or as a hash.
  local function place_in_order(order, wanted_name)
    for place, name in ipairs(order) do
      if wanted_name == name or wanted_name == game_hash("PushXHashAsset", name) then return place end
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

  -- Map cards first: Survival and Rogue Run have rows that a map name alone
  -- can't tell apart.
  local function change_order(rows, controller)
    local ordered_rows = put_in_order(rows, SURVIVAL_CARD_ORDER, "playMenuRef", controller)
      or put_in_order(rows, ROGUE_RUN_CARD_ORDER, "playMenuRef", controller)
      or put_in_order(rows, MAP_NAME_ORDER, "mapName", controller)
    log_once("the game's list: " .. describe_rows(rows, controller))
    if ordered_rows == nil then return rows end
    log_once("our list: " .. describe_rows(ordered_rows, controller))
    return ordered_rows
  end

  -- Whatever goes wrong, the game gets its own list.
  local function change_order_safely(rows, controller)
    if type(rows) ~= "table" or #rows < 2 then return rows end
    local succeeded, result = pcall(change_order, rows, controller)
    if succeeded then return result end
    log_once("ERROR: " .. tostring(result))
    return rows
  end

  ---------------------------------------------------------------------------
  -- The hook. Wrap the function once and never again: Kronos wraps it too, and
  -- puts itself back on top whenever it sees another wrapper there.
  ---------------------------------------------------------------------------
  local lobby, rows_function_key, original_get_map_rows, our_get_map_rows

  -- Returns true when it worked, or false and what is missing.
  local function hook_map_rows()
    lobby = rawget(_G, "Lobby")
    if type(lobby) ~= "table" then return false, "no Lobby module" end
    rows_function_key = game_hash("PushXHash", GET_MAP_ROWS)
    original_get_map_rows = rawget(lobby, rows_function_key)
    if type(original_get_map_rows) ~= "function" then return false, "no map list function in Lobby" end

    our_get_map_rows = function(controller, ...)
      local rows = original_get_map_rows(controller, ...)
      if not state.active then return rows end
      return change_order_safely(rows, controller)
    end
    lobby[rows_function_key] = our_get_map_rows
    return true
  end

  -- Undo (used when this file is loaded again). With another wrapper on top of
  -- ours we can't take ours out; then it only passes the list on.
  function state.stop()
    state.active = false
    if our_get_map_rows ~= nil and lobby[rows_function_key] == our_get_map_rows then
      lobby[rows_function_key] = original_get_map_rows
    end
  end

  -- The Lobby module may not exist yet when this file loads. The timer is an
  -- empty widget of our own.
  local hook_tries, hook_timer = 0, nil
  local function keep_trying_to_hook()
    if not state.active then return end
    hook_tries = hook_tries + 1
    local succeeded, hooked, missing = pcall(hook_map_rows)
    if succeeded and hooked then log_once("ready"); return end
    if not succeeded then missing = "ERROR " .. tostring(hooked) end
    if hook_tries >= MAX_HOOK_TRIES then log_once("gave up: " .. tostring(missing)); return end
    if hook_timer == nil then
      hook_timer = LUI.UIElement.new()
      LUI.GetRoot():addElement(hook_timer)
    end
    hook_timer:Wait(HOOK_RETRY_MS).onComplete = function() pcall(keep_trying_to_hook) end
  end
  pcall(keep_trying_to_hook)
end
