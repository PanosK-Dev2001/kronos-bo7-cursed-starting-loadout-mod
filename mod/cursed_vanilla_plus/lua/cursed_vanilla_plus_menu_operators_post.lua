-- Cursed Vanilla Plus: hides and moves operators on the operator select screen.
--
-- How: one game function builds the list of operators for that screen, and
-- counts how many you have unlocked (the "60/60" above them). We take the
-- hidden ones out, lower that count, and give the moved ones their new place.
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
  -- These operators go right after one other operator, in this order.
  local MOVED_OPERATORS = {
    149896,                              -- cowboy with a black hat and sunglasses, 2 skins
    98182,                               -- skeleton officer with a cap, 14 skins
  }
  local MOVE_AFTER_OPERATOR = 122292     -- woman with reddish hair, 5 skins: the last of the first eight
  -- true: writes every operator to the log once, with its place, loot id and
  -- number of skins. Compare those with the screen to find a loot id.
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

  local fix = { module_name = "OPERATOR", function_hash = GET_OPERATORS }
  local logged_list_size = nil

  local function skin_count(operator, controller)
    local succeeded, count = pcall(function()
      local get_skin_count = rawget(_G, "OPERATOR")[fix.game_hash("PushXHash", GET_SKIN_COUNT)]
      return (get_skin_count(operator.ref, controller, true, true, operator.bundle))
    end)
    return succeeded and tostring(count) or "?"
  end

  local function log_operators(operators, log_line, controller)
    if not LOG_OPERATOR_LIST or logged_list_size == #operators then return end
    logged_list_size = #operators
    log_line("list of " .. #operators)
    for position, operator in ipairs(operators) do
      log_line(position .. " of " .. #operators .. ": loot id " .. tostring(operator.lootID)
        .. ", " .. tostring(operator.ref) .. ", name " .. tostring(operator.name)
        .. ", skins " .. skin_count(operator, controller))
    end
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

  -- The list with the moved operators in their new place, and how many moved.
  -- Without the operator they go after, everything keeps its place.
  local function put_in_new_place(operators)
    local operator_by_loot_id, is_moved = {}, {}
    for _, operator in ipairs(operators) do operator_by_loot_id[tonumber(operator.lootID) or 0] = operator end
    if operator_by_loot_id[MOVE_AFTER_OPERATOR] == nil then return operators, 0 end
    for _, loot_id in ipairs(MOVED_OPERATORS) do is_moved[loot_id] = true end

    local ordered_operators, moved_count = {}, 0
    for _, operator in ipairs(operators) do
      local loot_id = tonumber(operator.lootID)
      if not is_moved[loot_id] then ordered_operators[#ordered_operators + 1] = operator end
      if loot_id == MOVE_AFTER_OPERATOR then
        for _, moved_loot_id in ipairs(MOVED_OPERATORS) do
          if operator_by_loot_id[moved_loot_id] ~= nil then
            ordered_operators[#ordered_operators + 1] = operator_by_loot_id[moved_loot_id]
            moved_count = moved_count + 1
          end
        end
      end
    end
    return ordered_operators, moved_count
  end

  -- answers: the list of operators, and how many of them are unlocked.
  function fix.change_answers(answers, log_line, controller)
    local operators, unlocked_count = answers[1], answers[2]
    if type(operators) ~= "table" then return end
    log_operators(operators, log_line, controller)

    local shown_operators, hidden_unlocked_count = leave_out_hidden(operators)
    -- Never an empty screen, whatever is in the settings.
    if #shown_operators == 0 then return end
    local ordered_operators, moved_count = put_in_new_place(shown_operators)
    log_line("hidden: " .. (#operators - #shown_operators) .. " of " .. #operators .. ", moved: " .. moved_count)
    answers[1], answers[2] = ordered_operators, unlocked_count - hidden_unlocked_count
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["operators"] = fix
end
