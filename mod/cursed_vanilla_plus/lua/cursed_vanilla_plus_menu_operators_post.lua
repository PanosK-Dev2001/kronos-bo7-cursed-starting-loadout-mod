-- Cursed Vanilla Plus: hides and sorts operators on the operator select screen.
--
-- How: one game function builds the list of operators for that screen, and
-- counts how many you have unlocked (the "60/60" above them). We take the
-- hidden ones out, lower that count, and put the rest in our own order: the
-- order the user chose (docs/OPERATOR_ORDER.md), then any other BO7 operator by
-- name with the BlackCell ones last, then the BO6 operators (Kronos's BO6 Operators
-- setting) in the user's BO6 order. The user's cut BO6 operators are hidden too.
-- The game sorts by a number it stores with every operator, which looks random.
-- Nothing is locked or removed from your account: without this file the screen
-- is as before.
--
-- An operator is recognised by its loot id, the number the game gives every
-- item. Places in the list would not do: they change when operators are added.
--
-- The hook on the game function is in cursed_vanilla_plus_menu_fix_runner_post.lua.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  -- [loot id] = true
  local HIDDEN_OPERATORS = {
    [85076] = true,                      -- green robot, 1 skin
    [121342] = true,                     -- empty tile without a name, 0 skins
    [126298] = true,                     -- magenta placeholder "USS STUB"
    [102506] = true,                     -- plain magenta tile
    [91805] = true,                      -- grey mask and goggles, 2 skins
    [120829] = true,                     -- grey robot, 1 skin
    [81637] = true,                      -- grey mask and goggles, 4 skins
    [97857] = true,                      -- red-faced monster without a name, 1 skin
  }
  -- The order of the screen, the user's own choice of 2026-12-17 (rows 3 and 4
  -- changed once the same day); the same list
  -- is in docs/OPERATOR_ORDER.md. Place 1 is the shuffle tile, so the first
  -- operator here is place 2. The screen has 13 tiles in a row.
  local OPERATOR_ORDER = {
    -- row 1 (after the shuffle tile)
    92067,                               -- 2: DEMPSEY
    92068,                               -- 3: NIKOLAI
    92240,                               -- 4: TAKEO
    92069,                               -- 5: RICHTOFEN
    122294,                              -- 6: CARVER
    122018,                              -- 7: WEAVER
    122292,                              -- 8: GREY
    122002,                              -- 9: MAYA
    149896,                              -- 10: THE WARDEN, crew background
    98182,                               -- 11: T.E.D.D., crew background
    94508,                               -- 12: MASON
    91986,                               -- 13: HARPER
    -- row 2
    95280,                               -- 14: 50/50
    93423,                               -- 15: SAMUELS
    96946,                               -- 16: KARMA
    91966,                               -- 17: ANDERSON
    135693,                              -- 18: HUNTER KILLER
    130129,                              -- 19: JAVELIN
    143692,                              -- 20: SPECTRE
    92016,                               -- 21: VERMAAK
    98140,                               -- 22: WEI LIN
    123508,                              -- 23: SCORN
    94415,                               -- 24: KAGAN
    124262,                              -- 25: ATWOOD
    117220,                              -- 26: DORNE
    -- row 3
    149898,                              -- 27: BLACKJACK
    92061,                               -- 28: FALKNER
    98769,                               -- 29: GRIMM
    98980,                               -- 30: JURADO
    98347,                               -- 31: RAZOR
    99163,                               -- 32: ZAVERI
    97029,                               -- 33: REAPER EWR-3
    135574,                              -- 34: ROOK
    124934,                              -- 35: PHANTOM (grey balaclava)
    117515,                              -- 36: COMPETITOR, 21 skins
    117513,                              -- 37: COMPETITOR, 21 skins
    117514,                              -- 38: COMPETITOR, 29 skins
    117516,                              -- 39: COMPETITOR, 29 skins
    -- row 4
    125089,                              -- 40: THE REPLACER, the man with a beard
    123107,                              -- 41: THE REPLACER, the woman
    134466,                              -- 42: TERRY CREWS
    148781,                              -- 43: DOOM SLAYER
    134403,                              -- 44: ROBOCOP
    122570,                              -- 45: LUCY
    122561,                              -- 46: MAXIMUS
    122557,                              -- 47: THE GHOUL
    132198,                              -- 48: THURGOOD
    139833,                              -- 49: CATALYST (BlackCell)
    144423,                              -- 50: CIPHER (BlackCell)
    149897,                              -- 51: REVENANT (BlackCell)
    130292,                              -- 52: VALKYRIE (BlackCell)
    -- row 5
    140503,                              -- 53: NICK CAGE
  }
  -- The BO6 operators (Kronos's BO6 Operators setting), the user's own order of
  -- 2026-12-17 for the BO6 tab; the same list is in docs/OPERATOR_ORDER.md. A BO6
  -- operator has no loot id, so it is recognised by its name as the game shows
  -- it in English. Place 1 of the BO6 tab is the shuffle tile, so the first
  -- operator here is place 2. A BO6 operator not in this list comes after the
  -- last one here, by name.
  local BO6_OPERATOR_ORDER = {
    -- row 1 (after the shuffle tile)
    "CARVER", "WEAVER", "GREY", "MAYA", "KLAUS", "BRUTUS", "JOHN BLACK OPS",
    "THE REPLACER", "WOODS", "REZNOV", "ADLER", "PARK",
    -- row 2
    "ALVAREZ", "BAILEY", "BAYAN", "CAINE", "HUDSON", "MARSHALL", "NAZIR", "NIRAN",
    "PAYNE", "ROSSI", "SEV", "SIMS", "STITCH",
    -- row 3
    "STONE", "TORO", "WESTPOINT", "DOMINO", "MIL-SIM USEF", "MACE", "GOLIATH",
    "NOCTURNE", "VORTEX", "R0-Z3", "OMEN", "SOLACE", "T-800",
    -- row 4
    "EVE MACARRO", "LEONARDO", "DONATELLO", "MICHELANGELO", "RAPHAEL", "SPLINTER",
    "FRONT MAN", "LION MASK VIP", "PANTHER MASK VIP", "MASKED MANAGER",
    "MASKED SOLDIER", "MASKED WORKER", "YOUNG-HEE",
    -- row 5
    "JAY", "SETH ROGEN", "SILENT BOB", "BEAVIS", "BUTT-HEAD", "COACH BUZZCUT", "TODD",
    "STAN SMITH", "ROGER", "DREAD", "DEK", "PREDATOR", "FERAL PREDATOR",
    -- row 6
    "JASON", "THE FISHERMAN", "ALL DOLLED UP", "MY TIFFANY",
  }
  -- BO6 operators the user cut (2026-12-17): hidden like HIDDEN_OPERATORS. By name,
  -- for BO6 operators only (BO7 has a COMPETITOR too).
  local HIDDEN_BO6_OPERATORS = {
    ["CHOPPER"] = true, ["COMPETITOR"] = true, ["JACK"] = true, ["JILL"] = true,
  }
  -- For operators in neither order list (new BO7 ones, and new BO6 ones after them):
  -- true: by name, BlackCell last. false: they keep the game's order.
  local SORT_OTHER_OPERATORS = true
  -- true: writes every operator to the log once, as the screen shows them, with its
  -- place, name, loot id, number of skins, reference name, list of games and place
  -- in the game's own order. Use it to find a loot id, or to tell BO6 from BO7.
  local LOG_OPERATOR_LIST = false
  -- true: logs what the game passes when it asks for the list, and which game code
  -- asked (each different one once). For the BO7 / BO6 tabs: how to rebuild the grid.
  local LOG_CALLS = false

  ---------------------------------------------------------------------------
  -- Functions of the game, in its OPERATOR module
  ---------------------------------------------------------------------------
  -- (controller, options) -> the operators, how many of them are unlocked
  local GET_OPERATORS = "0xf984b15da88608ac"
  -- (operator, controller, true, true, details) -> how many skins it has
  local GET_SKIN_COUNT = "0xf70941b615b56058"
  -- A yes/no field of an operator: have you unlocked it?
  local IS_UNLOCKED_FIELD = "0x7a55e1714aecc27c"
  -- (operator, season) -> is it a BlackCell operator? The tile asks the same.
  local IS_BLACKCELL = "0x8c28fc94b77fed2a"
  -- The season an operator came with, a field of its details.
  local SEASON_FIELD = "0x28dfd5e2759ba3f8"
  -- The games an operator belongs to, a list in its details (see docs/NOTES.md).
  local GAMES_FIELD = "0xd55de59fd0461c20"

  local fix = { module_name = "OPERATOR", function_hash = GET_OPERATORS }
  local logged_list_size = nil

  local function skin_count(operator, controller)
    local succeeded, count = pcall(function()
      local get_skin_count = rawget(_G, "OPERATOR")[fix.game_hash("PushXHash", GET_SKIN_COUNT)]
      return (get_skin_count(operator.ref, controller, true, true, operator.bundle))
    end)
    return succeeded and tostring(count) or "?"
  end

  -- The name as you read it, in capitals, without the invisible bytes the game puts
  -- in front (a 0x1F before every name, seen in the log 2026-12-18) and without spaces
  -- around it (some end with one). Without one: "", so it comes first.
  local function readable_name(operator)
    local succeeded, name = pcall(function() return (rawget(_G, "Engine").Localize(operator.name)) end)
    if not succeeded or type(name) ~= "string" then return "" end
    return (string.upper(name):gsub("%c", ""):gsub("^%s+", ""):gsub("%s+$", ""))
  end

  -- A name to compare by: only its letters and digits, in capitals ("MIL-SIM USEF"
  -- is "MILSIMUSEF"), so a stray byte or space never breaks a match.
  local function name_key(name)
    return (string.upper(name):gsub("[^%w]", ""))
  end

  local hidden_bo6_keys = {}
  for name in pairs(HIDDEN_BO6_OPERATORS) do hidden_bo6_keys[name_key(name)] = true end

  -- A BO6 operator (added by Kronos's BO6 Operators setting) has no lootIndex; every
  -- BO7 operator has one. Proven for all 124 shown operators on 2026-12-17.
  local function is_bo6(operator)
    return operator.lootIndex == nil
  end

  -- The list without the hidden operators, and how many of those were unlocked.
  local function leave_out_hidden(operators)
    local shown_operators, hidden_unlocked_count = {}, 0
    for _, operator in ipairs(operators) do
      local hidden = HIDDEN_OPERATORS[tonumber(operator.lootID)]
        or (is_bo6(operator) and hidden_bo6_keys[name_key(readable_name(operator))])
      if not hidden then
        shown_operators[#shown_operators + 1] = operator
      elseif operator[fix.game_hash("PushXHash", IS_UNLOCKED_FIELD)] then
        hidden_unlocked_count = hidden_unlocked_count + 1
      end
    end
    return shown_operators, hidden_unlocked_count
  end

  local function is_blackcell(operator)
    local succeeded, answer = pcall(function()
      local season = operator.bundle[fix.game_hash("PushXHash", SEASON_FIELD)] or 0
      return (rawget(_G, "OPERATOR")[fix.game_hash("PushXHash", IS_BLACKCELL)](operator.ref, season))
    end)
    return succeeded and answer == true
  end

  -- The operator's list of games, as text: "{key=value ...}", or what it is when
  -- it is not a list.
  local function games_text(operator)
    local succeeded, text = pcall(function()
      local games = operator.bundle[fix.game_hash("PushXHash", GAMES_FIELD)]
      if type(games) ~= "table" then return type(games) .. " " .. tostring(games) end
      local parts = {}
      for key, value in pairs(games) do parts[#parts + 1] = tostring(key) .. "=" .. tostring(value) end
      return "{" .. table.concat(parts, " ") .. "}"
    end)
    return succeeded and text or ("error " .. tostring(text))
  end

  -- The names of an operator entry's fields (to find one that tells the games apart).
  local function field_names(operator)
    local names = {}
    pcall(function()
      for key, value in pairs(operator) do names[#names + 1] = tostring(key) .. ":" .. type(value) end
    end)
    table.sort(names)
    return table.concat(names, " ")
  end

  -- The operators as the screen shows them. Place 1 is the shuffle tile, so the
  -- first operator is place 2, as you count them on the screen. game_places:
  -- operator -> its place in the game's own list.
  local function log_operators(operators, log_line, controller, game_places)
    if not LOG_OPERATOR_LIST or logged_list_size == #operators then return end
    logged_list_size = #operators
    log_line("on the screen: " .. #operators .. " operators after the shuffle tile")
    if #operators > 0 then
      log_line("fields of the first operator: " .. field_names(operators[1]))
      log_line("fields of the last operator: " .. field_names(operators[#operators]))
    end
    for position, operator in ipairs(operators) do
      log_line("place " .. (position + 1) .. ": " .. readable_name(operator)
        .. ", loot id " .. tostring(operator.lootID)
        .. ", skins " .. skin_count(operator, controller)
        .. ", ref " .. tostring(operator.ref)
        .. ", games " .. games_text(operator)
        .. ", lootIndex " .. tostring(operator.lootIndex)
        .. ", status " .. tostring(operator.status)
        .. ", game's place " .. tostring(game_places[operator]))
    end
  end

  -- By name, BlackCell last. Same name: the game's order.
  local function sort_by_name(operators, log_line)
    local entries, blackcell_count = {}, 0
    for place, operator in ipairs(operators) do
      entries[place] = { operator = operator, place = place, name = readable_name(operator), blackcell = is_blackcell(operator) }
      if entries[place].blackcell then blackcell_count = blackcell_count + 1 end
    end
    table.sort(entries, function(a, b)
      if a.blackcell ~= b.blackcell then return b.blackcell end
      if a.name ~= b.name then return a.name < b.name end
      return a.place < b.place
    end)
    local sorted_operators, names = {}, {}
    for place, entry in ipairs(entries) do
      sorted_operators[place], names[place] = entry.operator, entry.name
    end
    log_line("sorted: " .. #entries .. ", BlackCell: " .. blackcell_count .. ": " .. table.concat(names, ", "))
    return sorted_operators
  end

  -- The BO6 operators: those in BO6_OPERATOR_ORDER first, in its order, then the
  -- others (new ones) by name. Two with the same name: the second is an "other".
  local function put_bo6_in_order(bo6_operators, log_line)
    local operator_by_name = {}
    for _, operator in ipairs(bo6_operators) do
      local name = name_key(readable_name(operator))
      if operator_by_name[name] == nil then operator_by_name[name] = operator end
    end
    local ordered_operators, is_placed, missing_names = {}, {}, {}
    for _, name in ipairs(BO6_OPERATOR_ORDER) do
      local operator = operator_by_name[name_key(name)]
      if operator ~= nil and not is_placed[operator] then
        ordered_operators[#ordered_operators + 1] = operator
        is_placed[operator] = true
      else
        missing_names[#missing_names + 1] = name
      end
    end
    local other_operators = {}
    for _, operator in ipairs(bo6_operators) do
      if not is_placed[operator] then other_operators[#other_operators + 1] = operator end
    end
    if SORT_OTHER_OPERATORS then other_operators = sort_by_name(other_operators, log_line) end
    for _, operator in ipairs(other_operators) do ordered_operators[#ordered_operators + 1] = operator end
    log_line("BO6: " .. #bo6_operators .. ", in the BO6 order: " .. (#ordered_operators - #other_operators)
      .. ", others: " .. #other_operators .. ", not found: " .. table.concat(missing_names, ", "))
    return ordered_operators
  end

  -- Our order first, then the other BO7 operators, then the BO6 ones. One that is
  -- not there is skipped.
  local function put_in_our_order(operators, log_line)
    local operator_by_loot_id, is_first = {}, {}
    for _, operator in ipairs(operators) do operator_by_loot_id[tonumber(operator.lootID) or 0] = operator end
    local ordered_operators, other_operators = {}, {}
    for _, loot_id in ipairs(OPERATOR_ORDER) do
      if operator_by_loot_id[loot_id] ~= nil and not is_first[loot_id] then
        ordered_operators[#ordered_operators + 1] = operator_by_loot_id[loot_id]
        is_first[loot_id] = true
      end
    end
    local first_count = #ordered_operators
    local bo6_operators = {}
    for _, operator in ipairs(operators) do
      if is_first[tonumber(operator.lootID)] then
        -- already placed
      elseif is_bo6(operator) then
        bo6_operators[#bo6_operators + 1] = operator
      else
        other_operators[#other_operators + 1] = operator
      end
    end
    if SORT_OTHER_OPERATORS then
      other_operators = sort_by_name(other_operators, log_line)
    end
    bo6_operators = put_bo6_in_order(bo6_operators, log_line)
    for _, operator in ipairs(other_operators) do ordered_operators[#ordered_operators + 1] = operator end
    for _, operator in ipairs(bo6_operators) do ordered_operators[#ordered_operators + 1] = operator end
    return ordered_operators, first_count
  end

  -- A value as short text; a table as {key=value ...}, one level deep.
  local function value_text(value)
    if type(value) ~= "table" then return type(value) .. " " .. tostring(value) end
    local parts = {}
    pcall(function()
      for key, field in pairs(value) do
        if #parts < 20 then parts[#parts + 1] = tostring(key) .. "=" .. tostring(field) end
      end
    end)
    table.sort(parts)
    return "{" .. table.concat(parts, " ") .. "}"
  end

  -- The game code that asked, without our own files.
  local function caller_text()
    local places = {}
    pcall(function()
      for line in debug.traceback("", 3):gmatch("[^\n]+") do
        line = line:gsub("^%s+", "")
        local ours = line:find("cursed_vanilla_plus", 1, true) or line:find("stack traceback", 1, true) or line:find("function 'pcall'", 1, true)
        if line ~= "" and not ours and #places < 8 then places[#places + 1] = line:sub(1, 80) end
      end
    end)
    return table.concat(places, " < ")
  end

  function fix.before_call(log_line, controller, options, ...)
    if not LOG_CALLS then return end
    log_line("asked with controller " .. tostring(controller) .. ", options " .. value_text(options)
      .. ", " .. select("#", ...) .. " more")
    log_line("asked by " .. caller_text())
  end

  -- answers: the list of operators, and how many of them are unlocked.
  function fix.change_answers(answers, log_line, controller)
    local operators, unlocked_count = answers[1], answers[2]
    if type(operators) ~= "table" then return end
    local game_places = {}
    for place, operator in ipairs(operators) do game_places[operator] = place end

    local shown_operators, hidden_unlocked_count = leave_out_hidden(operators)
    -- Never an empty screen, whatever is in the settings.
    if #shown_operators == 0 then return end
    local ordered_operators, first_count = put_in_our_order(shown_operators, log_line)
    log_line("hidden: " .. (#operators - #shown_operators) .. " of " .. #operators .. ", fixed places: " .. first_count)
    log_operators(ordered_operators, log_line, controller, game_places)
    answers[1], answers[2] = ordered_operators, unlocked_count - hidden_unlocked_count
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["operators"] = fix
end
