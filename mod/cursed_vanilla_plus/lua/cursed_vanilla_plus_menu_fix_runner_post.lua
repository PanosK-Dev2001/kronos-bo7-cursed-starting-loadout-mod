-- Cursed Vanilla Plus: the part all menu fixes share.
--
-- A menu fix changes what one function of the game answers: the list of maps,
-- the list of operators... Every fix has a file of its own, which holds only
-- its settings and its change. This file does the rest, the same way for all:
-- it finds the game function, calls it, lets the fix change the answer, and
-- passes that on. When a fix fails, the game gets its own answer.
--
-- Lua files of a mod cannot include each other and load in an unknown order,
-- so the fixes put themselves in a global table, CursedVanillaPlusMenuFixes,
-- and this file picks them up from there. One fix is a table with:
--   module_name      the game module the function is in, such as "Lobby"
--   function_hash    the function's name in the game, as a hash; or
--   function_name    the same as plain text, for the few that have one
--   only_for         optional, a hash: leave every call alone that does not
--                    have this as its first argument
--   change_answers   function( answers, log_line, ... ): changes the list
--                    "answers", which holds all the function returned. "..." is
--                    what the game gave the function, often starting with the
--                    number of the player (controller). Optional.
--   before_call      optional, function( log_line, ... ): runs just before the
--                    game function, with what the game gave it.
--   own_answer       optional, function( log_line, ... ): when it returns something,
--                    the game gets that and its own function is not called.
--   game_hash        filled in by this file: game_hash( kind, name ) gives the
--                    game's own hash of a name.
--
-- Words such as "hash", "wrap" and pcall are explained at the top of
-- cursed_vanilla_plus_menu_loadout_post.lua.

do
  local HOOK_RETRY_MS = 1000             -- pause between two looks for the game functions at game start
  local MIN_HOOK_TRIES = 2               -- always look twice: a fix may load after this file
  local MAX_HOOK_TRIES = 120             -- then give up (2 minutes)
  local MAX_LOG_LINES = 200              -- for each fix

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusMenuFixRunner")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    hooks = {},                          -- fix name -> the game function we wrapped for it
  }
  rawset(_G, "CursedVanillaPlusMenuFixRunner", state)

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  -- The game's own hash of a name; "kind" is the game function that makes it.
  -- Never compare hashes as text: the game drops a zero at the start there.
  local function game_hash(kind, name)
    return rawget(_G, "CLUA")[kind](name)
  end

  -- The game asks for its lists many times; every message is written once. The
  -- log is a file of its own, which may load after this one.
  local function new_log(fix_name)
    local already_logged, log_lines = {}, 0
    return function(message)
      local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
      if menu_log == nil or already_logged[message] or log_lines >= MAX_LOG_LINES then return end
      already_logged[message] = true
      log_lines = log_lines + 1
      menu_log.add_line(fix_name .. ": " .. message)
    end
  end

  -- Keep every value a function returned, even trailing nils.
  local function keep_all_results(...) return { count = select("#", ...), ... } end

  ---------------------------------------------------------------------------
  -- The hook. Wrap a function once and never again: Kronos wraps some of them
  -- too, and puts itself back on top whenever it sees another wrapper there.
  ---------------------------------------------------------------------------
  -- Returns true when it worked, or false and what is missing.
  local function hook_fix(fix_name, fix, log_line)
    local module = rawget(_G, fix.module_name)
    if type(module) ~= "table" then return false, "no module " .. fix.module_name end
    local function_key = fix.function_name or game_hash("PushXHash", fix.function_hash)
    local only_for = fix.only_for and game_hash("PushXHash", fix.only_for)
    local original_function = rawget(module, function_key)
    if type(original_function) ~= "function" then return false, "no function " .. (fix.function_name or fix.function_hash) .. " in " .. fix.module_name end

    local function wrapper(...)
      if only_for ~= nil and (...) ~= only_for then return original_function(...) end
      -- Looked up every time: the fix's file may have been loaded again.
      local current_fix = fixes[fix_name]
      current_fix.game_hash = game_hash
      if state.active and current_fix.own_answer ~= nil then
        local succeeded, answer = pcall(current_fix.own_answer, log_line, ...)
        if succeeded and answer ~= nil then return answer end
        if not succeeded then log_line("ERROR in our own answer: " .. tostring(answer)) end
      end
      if state.active and current_fix.before_call ~= nil then
        local succeeded, error_message = pcall(current_fix.before_call, log_line, ...)
        if not succeeded then log_line("ERROR before the call: " .. tostring(error_message)) end
      end
      local answers = keep_all_results(original_function(...))
      if not state.active or current_fix.change_answers == nil then return unpack(answers, 1, answers.count) end
      -- The fix gets a copy, so a fix that stops halfway changes nothing.
      local changed_answers = keep_all_results(unpack(answers, 1, answers.count))
      local succeeded, error_message = pcall(current_fix.change_answers, changed_answers, log_line, ...)
      if succeeded then return unpack(changed_answers, 1, answers.count) end
      log_line("ERROR: " .. tostring(error_message))
      return unpack(answers, 1, answers.count)
    end
    module[function_key] = wrapper
    state.hooks[fix_name] = { module = module, key = function_key, original = original_function, wrapper = wrapper }
    return true
  end

  -- Undo (used when this file is loaded again). With another wrapper on top of
  -- ours we can't take ours out; then it only passes everything on.
  function state.stop()
    state.active = false
    for _, hook in pairs(state.hooks) do
      if hook.module[hook.key] == hook.wrapper then hook.module[hook.key] = hook.original end
    end
  end

  -- The game's modules may not exist yet when this file loads. The timer is an
  -- empty widget of our own.
  local hook_tries, hook_timer, logs = 0, nil, {}
  local function keep_trying_to_hook()
    if not state.active then return end
    hook_tries = hook_tries + 1
    local all_hooked = true
    for fix_name, fix in pairs(fixes) do
      if state.hooks[fix_name] == nil then
        logs[fix_name] = logs[fix_name] or new_log(fix_name)
        local succeeded, hooked, missing = pcall(hook_fix, fix_name, fix, logs[fix_name])
        if succeeded and hooked then
          logs[fix_name]("ready")
        else
          all_hooked = false
          if hook_tries >= MAX_HOOK_TRIES then logs[fix_name]("gave up: " .. tostring(missing or hooked)) end
        end
      end
    end
    if hook_tries >= MAX_HOOK_TRIES or (all_hooked and hook_tries >= MIN_HOOK_TRIES) then return end
    if hook_timer == nil then
      hook_timer = LUI.UIElement.new()
      LUI.GetRoot():addElement(hook_timer)
    end
    hook_timer:Wait(HOOK_RETRY_MS).onComplete = function() pcall(keep_trying_to_hook) end
  end
  pcall(keep_trying_to_hook)
end
