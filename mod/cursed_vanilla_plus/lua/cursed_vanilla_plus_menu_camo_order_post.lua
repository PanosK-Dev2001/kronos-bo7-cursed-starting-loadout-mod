-- Cursed Vanilla Plus: the camo categories on the Camos screen of the Gunsmith
-- in the user's order (2026-12-17), and Kronos's BO7 Cut Content category split
-- in two: BO7 Cut (the 10 camos cut from the game) and BO7 PAP (the maps'
-- Pack-a-Punch and relic camos). On a BO6 weapon, BO7 Cut is called BO7: there it
-- holds every BO7 camo, and the tiles have their own order without Unlocked.
--
-- How the screen is made: when the Camos tab opens, the game fills a list of
-- tiles, WEAPON_CAMO_CATEGORY[0x2931b7f8ff93f2af] (Unlocked first, then one
-- tile for each of its categories), and builds the tab right after.
-- Kronos adds its MWII, MWIII, BO6 and BO7 Cut Content tiles at the end of the
-- list (in its LUIFPSCounter.lua), and answers for them in the game functions
-- it wraps.
--
-- How: just before the tab is built we split the BO7 Cut Content tile, put all
-- tiles in our order and note where each one went. Then the game functions that
-- turn a tile's number into its category answer from that note:
--   - the category a tile opens (WEAPON_CAMO_CATEGORY[0x9a9d38f26b83d305]),
--   - the arrows to the category before and after (0xe3f525aa32807849 and
--     0x3b7ace65b86ba5d5); they now go through every category in our order,
--     Kronos's too,
--   - the camos of an opened category (WEAPON_CAMO[0xcc8ead9ead6e2a32]): for
--     BO7 Cut and BO7 PAP it gets Kronos's 44 camos and keeps the right ones.
-- They answer only while the screen still shows our list.
--
-- Why not with the runner like the other fixes: Kronos wraps the function that
-- fills the tile list, and wraps it again whenever it sees another function
-- there, so we never wrap that one. It also wraps the tile-number function, and
-- may put itself on top of ours again; so each time the tab opens we check that
-- ours are on top, and put them there if not.
--
-- The hook on the game function (MenuBuilder.BuildRegisteredType) is in
-- cursed_vanilla_plus_menu_fix_runner_post.lua.

do
  ---------------------------------------------------------------------------
  -- Settings
  ---------------------------------------------------------------------------
  -- The order of the tiles after Unlocked, as you read the screen. The game's
  -- categories by their name in the game files, Kronos's and ours by the name
  -- on the tile. A category not in this list comes after it.
  local TILE_ORDER = {
    "event",            -- Events
    "prestige",         -- Prestige
    "ranked",           -- Ranked Play
    "special",          -- CDL
    "blackcell",        -- BlackCell
    "incentive",        -- Promotional
    "progression",      -- Weeklies
    "rewards",          -- Other Camos
    "BO7 PAP",          -- ours: the maps' Pack-a-Punch and relic camos
    "BO6",              -- Kronos
    "MWIII",            -- Kronos
    "MWII",             -- Kronos
    "BO7 Cut",          -- ours: the camos cut from the game
  }
  -- On a BO6 weapon (the user, 2026-12-18): no Unlocked tile, and this order. There
  -- the BO7 Cut tile is called BO7 (see CUT_TILE_NAME_ON_BO6).
  local TILE_ORDER_ON_BO6 = {
    "incentive",        -- Promotional
    "BO7 Cut",          -- ours, called BO7 here: every BO7 camo
    "BO7 PAP",          -- ours
    "BO6",              -- Kronos
    "MWIII",            -- Kronos
    "MWII",             -- Kronos
  }
  local HIDE_UNLOCKED_ON_BO6 = true
  -- The screen fills its two rows column by column. true: put the tiles so the
  -- order above reads across the top row, then across the bottom row.
  -- false: down each column.
  local READ_ACROSS_ROWS = true
  local ROWS = 2

  -- Which of Kronos's BO7 Cut Content camos go to BO7 PAP, by their name in the
  -- game files; the rest stays in BO7 Cut. Lua patterns: ^ is "starts with".
  local PAP_CAMO_NAMES = { "^sat_camo_pap_", "^sat_camo_relic_" }
  -- BO7 PAP camos shown last: this one is also in another category.
  local LAST_PAP_CAMO_NAMES = { "^sat_camo_pap_global_" }
  local CUT_TILE_NAME, PAP_TILE_NAME = "BO7 Cut", "BO7 PAP"
  -- On a BO6 weapon (t10_...) Kronos's BO7 Cut Content holds every BO7 camo, not
  -- only the cut ones: there the BO7 Cut tile is called this (the user, 2026-12-18).
  -- It keeps BO7 Cut's place in TILE_ORDER.
  local CUT_TILE_NAME_ON_BO6 = "BO7"
  local BO6_WEAPON_NAME_START = "t10_"
  local PREVIEW_CAMOS = 5            -- camos shown on a tile, as on Kronos's tiles

  local LOG_CAMO_TILES = false       -- true: write the order and the split to the log

  ---------------------------------------------------------------------------
  -- Names of the game
  ---------------------------------------------------------------------------
  local CAMO_CATEGORIES_TAB = "0x362dd8d6deed5589"   -- the tab with the tiles
  -- In the game's WEAPON_CAMO_CATEGORY module
  local TILE_LIST = "0x2931b7f8ff93f2af"
  local CATEGORY_CAMOS = "0xa5b4e3922e70bfe6"        -- (controller, category, weapon) -> its camos
  local CATEGORY_AT = "0x9a9d38f26b83d305"           -- (controller, number) -> that category
  local CATEGORY_BEFORE = "0xe3f525aa32807849"       -- (controller, number) -> number, category before it
  local CATEGORY_AFTER = "0x3b7ace65b86ba5d5"        -- (controller, number) -> number, category after it
  local TILES_BEFORE_CATEGORIES = "0x6c9c8cfe88a4825e"  -- (controller) -> tiles before category number 1
  -- In the game's WEAPON_CAMO module
  local SHOW_CATEGORY_CAMOS = "0xcc8ead9ead6e2a32"   -- (controller, category) fills the camo grid
  local CAMO_GRID = "0x5e80d963c7f29703"             -- what it filled: { camoBundle = camo } each
  local CAMO_GRID_EXTRA = "0xa42ab09f53ac968e"       -- emptied with it
  -- The camo grid's count: DatasourceUtils[SET_COUNT]( data, controller, count ),
  -- with data = _DataSources[...] along this path
  local SET_COUNT = "0xcebeef9039cfa976"
  local CAMO_GRID_DATA_PATH = { "0x08a94a07b5502cf8", "0x41cbd901b87fabb6", "0xf5e2f4190ce482de",
    "0x8371b88bd6dadd70", "0x544d11cb2599012a", "0xb9ce399c9d45210f", "0xe386eaf2fe30c107" }
  -- Fields and other modules
  local LOOT_ID = "0x8028887f70bf5eba"                -- of a camo
  local SELECTED_SLOT, WEAPON_IN_SLOT = "0x77d09d94b38f7ab0", "0x5332ce251602c7a1"   -- LOADOUT
  local ITEM_REF, OWNS_ITEM = "0x3d5d69ba555e016d", "0x33568d3533d63f69"            -- LOOT

  local KRONOS_CUT_CONTENT = "BO7 Cut Content"       -- the name Kronos gives its tile

  local fix = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",
    only_for = CAMO_CATEGORIES_TAB,
  }

  local function key(hash) return fix.game_hash("PushXHash", hash) end

  -- BO7 PAP's category: a table of our own, as Kronos uses for its categories.
  -- The same table for as long as the game runs.
  local PAP_CATEGORY = rawget(_G, "CursedVanillaPlusPapCategory") or {}
  rawset(_G, "CursedVanillaPlusPapCategory", PAP_CATEGORY)

  -- What the screen shows now
  local screen = {
    tiles = nil,                -- the tile list we put in order
    tiles_before = 1,           -- tiles before category number 1 (Unlocked)
    category_at = {},           -- category number -> category
    reading_order = {},         -- the category tiles in reading order
    place_in_reading_order = {},  -- tile -> place in reading_order
    position = {},              -- tile -> position in the list
    kronos_cut_category = nil,  -- the category of Kronos's BO7 Cut Content tile
  }

  local function shows_our_list()
    return screen.tiles ~= nil and rawget(_G, "WEAPON_CAMO_CATEGORY")[key(TILE_LIST)] == screen.tiles
  end

  local function matches_any(text, patterns)
    for _, pattern in ipairs(patterns) do
      if text:find(pattern) then return true end
    end
    return false
  end

  local function camo_name(camo) return tostring(LOOT[key(ITEM_REF)](camo[key(LOOT_ID)])) end

  -- Kronos's 44 camos, split: the BO7 Cut ones, and the BO7 PAP ones with the
  -- last ones moved to the end.
  local function split_camos(camos, get_camo)
    local cut, pap, pap_last = {}, {}, {}
    for _, entry in ipairs(camos) do
      local name = camo_name(get_camo(entry))
      if not matches_any(name, PAP_CAMO_NAMES) then
        cut[#cut + 1] = entry
      elseif matches_any(name, LAST_PAP_CAMO_NAMES) then
        pap_last[#pap_last + 1] = entry
      else
        pap[#pap + 1] = entry
      end
    end
    for _, entry in ipairs(pap_last) do pap[#pap + 1] = entry end
    return cut, pap
  end

  -- Kronos's count text, "<colour>44<colour>/44", with other numbers.
  local function count_text(kronos_text, owned, total)
    local start, middle = tostring(kronos_text):match("^(.*%^)%d+(%^.*/)%d+$")
    if start == nil then return owned .. "/" .. total end
    return start .. owned .. middle .. total
  end

  -- name: the name on the tile; order_name: its name in TILE_ORDER.
  local function make_tile(kronos_tile, name, category, camos, controller, order_name)
    local tile = { name = name, cvp_name = order_name or name, bundle = category, isPremium = false, isLocked = false,
      command = kronos_tile.command, camoData = { count = 0 } }
    local owned = 0
    for _, camo in ipairs(camos) do
      local loot_id = camo[key(LOOT_ID)]
      if LOOT[key(OWNS_ITEM)](controller, loot_id) then owned = owned + 1 end
      if tile.camoData.count < PREVIEW_CAMOS then
        tile.camoData.count = tile.camoData.count + 1
        tile.camoData[tile.camoData.count] = { ref = LOOT[key(ITEM_REF)](loot_id), itemBundle = camo, lootID = loot_id }
      end
    end
    tile.totalCount, tile.unlockedCount = #camos, owned
    tile.countDescription = count_text(kronos_tile.countDescription, owned, #camos)
    return tile
  end

  -- The name we sort a tile by.
  local function tile_name(tile) return tostring(tile.cvp_name or tile.ref or tile.name) end

  local function put_tiles_in_order(controller, log_line)
    local camos_module = rawget(_G, "WEAPON_CAMO_CATEGORY")
    local tiles = camos_module[key(TILE_LIST)]
    if type(tiles) ~= "table" or tiles == screen.tiles then return end

    local weapon = LOADOUT[key(WEAPON_IN_SLOT)](controller, LOADOUT[key(SELECTED_SLOT)](controller))
    local on_bo6 = string.sub(tostring(weapon), 1, #BO6_WEAPON_NAME_START) == BO6_WEAPON_NAME_START

    -- 1. Split Kronos's BO7 Cut Content tile.
    local new_tiles = {}
    for _, tile in ipairs(tiles) do
      if tile.name == KRONOS_CUT_CONTENT and tile.bundle ~= nil then
        screen.kronos_cut_category = tile.bundle
        local camos = camos_module[key(CATEGORY_CAMOS)](controller, tile.bundle, weapon) or {}
        local cut, pap = split_camos(camos, function(camo) return camo end)
        local cut_name = on_bo6 and CUT_TILE_NAME_ON_BO6 or CUT_TILE_NAME
        if #cut > 0 then new_tiles[#new_tiles + 1] = make_tile(tile, cut_name, tile.bundle, cut, controller, CUT_TILE_NAME) end
        if #pap > 0 then new_tiles[#new_tiles + 1] = make_tile(tile, PAP_TILE_NAME, PAP_CATEGORY, pap, controller) end
        if LOG_CAMO_TILES then log_line(("%s of %s: %d camos, %d to %s"):format(KRONOS_CUT_CONTENT, tostring(weapon), #camos, #pap, PAP_TILE_NAME)) end
      else
        new_tiles[#new_tiles + 1] = tile
      end
    end

    -- 2. The reading order: the tiles without a category (Unlocked) first, then ours.
    -- On a BO6 weapon Unlocked can go: the game turns a tile into its category by
    -- its place minus TILES_BEFORE_CATEGORIES, and our answers use the same sum.
    local reading, placed = {}, {}
    for _, tile in ipairs(new_tiles) do
      if tile.bundle == nil then
        placed[tile] = true
        if not (on_bo6 and HIDE_UNLOCKED_ON_BO6) then reading[#reading + 1] = tile end
      end
    end
    local first_category = #reading + 1
    for _, wanted in ipairs(on_bo6 and TILE_ORDER_ON_BO6 or TILE_ORDER) do
      for _, tile in ipairs(new_tiles) do
        if not placed[tile] and tile_name(tile) == wanted then reading[#reading + 1] = tile; placed[tile] = true end
      end
    end
    for _, tile in ipairs(new_tiles) do
      if not placed[tile] then reading[#reading + 1] = tile; placed[tile] = true end
    end

    -- 3. The list order: the screen fills column by column.
    local list = reading
    if READ_ACROSS_ROWS then
      list = {}
      local columns = math.ceil(#reading / ROWS)
      for place, tile in ipairs(reading) do
        local row, column = math.floor((place - 1) / columns), (place - 1) % columns
        list[column * ROWS + row + 1] = tile
      end
    end

    -- 4. Into the game's own table, which the tab reads.
    for position = 1, math.max(#tiles, #list) do tiles[position] = list[position] end

    screen.tiles = tiles
    screen.tiles_before = tonumber(camos_module[key(TILES_BEFORE_CATEGORIES)](controller)) or 1
    screen.category_at, screen.position, screen.reading_order, screen.place_in_reading_order = {}, {}, {}, {}
    for position, tile in ipairs(tiles) do
      screen.position[tile] = position
      if tile.bundle ~= nil then screen.category_at[position - screen.tiles_before] = tile.bundle end
    end
    for place = first_category, #reading do
      local tile = reading[place]
      screen.reading_order[#screen.reading_order + 1] = tile
      screen.place_in_reading_order[tile] = #screen.reading_order
    end
    if LOG_CAMO_TILES then
      local names = {}
      for position, tile in ipairs(tiles) do names[position] = tile_name(tile) end
      log_line("tiles in the list: " .. table.concat(names, ", "))
    end
  end

  ---------------------------------------------------------------------------
  -- Our answers in the game functions
  ---------------------------------------------------------------------------
  local function category_at(previous)
    return function(controller, number, ...)
      if shows_our_list() and screen.category_at[number] ~= nil then return screen.category_at[number] end
      return previous(controller, number, ...)
    end
  end

  -- step: -1 for the arrow back, 1 for the arrow on. Both go round.
  local function neighbour_category(previous, step)
    return function(controller, number, ...)
      if shows_our_list() then
        local tile = screen.tiles[number + screen.tiles_before]
        local place = tile and screen.place_in_reading_order[tile]
        if place then
          local count = #screen.reading_order
          local neighbour = screen.reading_order[(place - 1 + step) % count + 1]
          return screen.position[neighbour] - screen.tiles_before, neighbour.bundle
        end
      end
      return previous(controller, number, ...)
    end
  end

  local function keep_camos_of(controller, wanted)
    local camo_module = rawget(_G, "WEAPON_CAMO")
    local grid = camo_module[key(CAMO_GRID)] or {}
    local cut, pap = split_camos(grid, function(entry) return entry.camoBundle end)
    local kept = wanted == PAP_CATEGORY and pap or cut
    camo_module[key(CAMO_GRID)] = kept
    camo_module[key(CAMO_GRID_EXTRA)] = {}
    local data = rawget(_G, "_DataSources")
    for _, step in ipairs(CAMO_GRID_DATA_PATH) do data = data[key(step)] end
    rawget(_G, "DatasourceUtils")[key(SET_COUNT)](data, controller, #kept)
  end

  local function show_category_camos(previous, log_line)
    return function(controller, category, ...)
      local kronos_category = screen.kronos_cut_category
      if kronos_category == nil or (category ~= PAP_CATEGORY and category ~= kronos_category) then
        return previous(controller, category, ...)
      end
      local answers = { count = 0 }
      local function keep_answers(...) answers = { count = select("#", ...), ... } end
      keep_answers(previous(controller, kronos_category, ...))
      local succeeded, error_message = pcall(keep_camos_of, controller, category)
      if not succeeded then log_line("ERROR keeping the camos of the category: " .. tostring(error_message)) end
      return unpack(answers, 1, answers.count)
    end
  end

  -- Puts our function on top of the game's, unless it is on top already. After
  -- a UI reload, the old copy's functions stay below and only pass calls on.
  local our_functions = {}
  local function keep_on_top(module_name, function_hash, make_ours, log_line)
    local module = rawget(_G, module_name)
    local function_key = key(function_hash)
    local current = module[function_key]
    if type(current) ~= "function" or current == our_functions[function_hash] then return end
    local ours = make_ours(current)
    module[function_key] = ours
    our_functions[function_hash] = ours
    log_line("our answers in " .. module_name .. "[" .. function_hash .. "]")
  end

  local function before_the_tab_shows(log_line, controller)
    keep_on_top("WEAPON_CAMO_CATEGORY", CATEGORY_AT, category_at, log_line)
    keep_on_top("WEAPON_CAMO_CATEGORY", CATEGORY_BEFORE, function(previous) return neighbour_category(previous, -1) end, log_line)
    keep_on_top("WEAPON_CAMO_CATEGORY", CATEGORY_AFTER, function(previous) return neighbour_category(previous, 1) end, log_line)
    keep_on_top("WEAPON_CAMO", SHOW_CATEGORY_CAMOS, function(previous) return show_category_camos(previous, log_line) end, log_line)
    put_tiles_in_order(controller, log_line)
  end

  -- The tab is built: (tab type, options).
  function fix.before_call(log_line, _, options)
    before_the_tab_shows(log_line, type(options) == "table" and options.controllerIndex or 0)
  end

  -- The Gunsmith's tabs: TAB[0xe48c3b2eb6514028]( menu, tab type, ... ) builds
  -- the tab, but does nothing when that tab is already open. Coming back from a
  -- category, the game fills the tile list again and calls this, and the open
  -- tab shows the new list; so we put it in order here too.
  local tab_fix = {
    module_name = "TAB",
    function_hash = "0xe48c3b2eb6514028",
  }
  function tab_fix.before_call(log_line, menu, tab_type)
    fix.game_hash = tab_fix.game_hash
    if tab_type ~= key(CAMO_CATEGORIES_TAB) then return end
    before_the_tab_shows(log_line, type(menu) == "table" and menu._controllerIndex or 0)
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["camo order"] = fix
  fixes["camo order (open tab)"] = tab_fix
end
