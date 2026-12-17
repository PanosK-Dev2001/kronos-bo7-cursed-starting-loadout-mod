-- Cursed Vanilla Plus: hides and sorts operators on the operator select screen.
--
-- How: one game function builds the list of operators for that screen, and
-- counts how many you have unlocked (the "60/60" above them). We take the
-- hidden ones out, lower that count, and put the rest in our own order: the
-- order the user chose (docs/OPERATOR_ORDER.md), then any operator that is not
-- in it, by name, the BlackCell ones last.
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
    135574,                              -- 20: ROOK
    143692,                              -- 21: SPECTRE
    92016,                               -- 22: VERMAAK
    98140,                               -- 23: WEI LIN
    123508,                              -- 24: SCORN
    94415,                               -- 25: KAGAN
    124262,                              -- 26: ATWOOD
    -- row 3
    149898,                              -- 27: BLACKJACK
    117220,                              -- 28: DORNE
    92061,                               -- 29: FALKNER
    98769,                               -- 30: GRIMM
    98980,                               -- 31: JURADO
    98347,                               -- 32: RAZOR
    99163,                               -- 33: ZAVERI
    97029,                               -- 34: REAPER EWR-3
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
  -- For operators not in OPERATOR_ORDER (new ones): true: by name, BlackCell last.
  -- false: they keep the game's order.
  local SORT_OTHER_OPERATORS = true
  -- true: writes every operator to the log once, as the screen shows them, with its
  -- place, name, loot id and number of skins. Use it to find a loot id.
  local LOG_OPERATOR_LIST = false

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

  local fix = { module_name = "OPERATOR", function_hash = GET_OPERATORS }
  local logged_list_size = nil

  local function skin_count(operator, controller)
    local succeeded, count = pcall(function()
      local get_skin_count = rawget(_G, "OPERATOR")[fix.game_hash("PushXHash", GET_SKIN_COUNT)]
      return (get_skin_count(operator.ref, controller, true, true, operator.bundle))
    end)
    return succeeded and tostring(count) or "?"
  end

  -- The list without the hidden operators, and how many of those were unlocked.
  local function leave_out_hidden(operators)
    local shown_operators, hidden_unlocked_count = {}, 0
    for _, operator in ipairs(operators) do
      if not HIDDEN_OPERATORS[tonumber(operator.lootID)] then
        shown_operators[#shown_operators + 1] = operator
      elseif operator[fix.game_hash("PushXHash", IS_UNLOCKED_FIELD)] then
        hidden_unlocked_count = hidden_unlocked_count + 1
      end
    end
    return shown_operators, hidden_unlocked_count
  end

  -- The name as you read it, in capitals. Without one: "", so it comes first.
  local function readable_name(operator)
    local succeeded, name = pcall(function() return (rawget(_G, "Engine").Localize(operator.name)) end)
    return succeeded and type(name) == "string" and string.upper(name) or ""
  end

  local function is_blackcell(operator)
    local succeeded, answer = pcall(function()
      local season = operator.bundle[fix.game_hash("PushXHash", SEASON_FIELD)] or 0
      return (rawget(_G, "OPERATOR")[fix.game_hash("PushXHash", IS_BLACKCELL)](operator.ref, season))
    end)
    return succeeded and answer == true
  end

  -- The operators as the screen shows them. Place 1 is the shuffle tile, so the
  -- first operator is place 2, as you count them on the screen.
  local function log_operators(operators, log_line, controller)
    if not LOG_OPERATOR_LIST or logged_list_size == #operators then return end
    logged_list_size = #operators
    log_line("on the screen: " .. #operators .. " operators after the shuffle tile")
    for position, operator in ipairs(operators) do
      log_line("place " .. (position + 1) .. ": " .. readable_name(operator)
        .. ", loot id " .. tostring(operator.lootID)
        .. ", skins " .. skin_count(operator, controller))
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

  -- Our order first, then the others. One that is not there is skipped.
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
    for _, operator in ipairs(operators) do
      if not is_first[tonumber(operator.lootID)] then other_operators[#other_operators + 1] = operator end
    end
    if SORT_OTHER_OPERATORS then other_operators = sort_by_name(other_operators, log_line) end
    for _, operator in ipairs(other_operators) do ordered_operators[#ordered_operators + 1] = operator end
    return ordered_operators, first_count
  end

  -- answers: the list of operators, and how many of them are unlocked.
  function fix.change_answers(answers, log_line, controller)
    local operators, unlocked_count = answers[1], answers[2]
    if type(operators) ~= "table" then return end

    local shown_operators, hidden_unlocked_count = leave_out_hidden(operators)
    -- Never an empty screen, whatever is in the settings.
    if #shown_operators == 0 then return end
    local ordered_operators, first_count = put_in_our_order(shown_operators, log_line)
    log_line("hidden: " .. (#operators - #shown_operators) .. " of " .. #operators .. ", fixed places: " .. first_count)
    log_operators(ordered_operators, log_line, controller)
    answers[1], answers[2] = ordered_operators, unlocked_count - hidden_unlocked_count
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["operators"] = fix
end
