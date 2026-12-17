-- Cursed Vanilla Plus: menu parts the user does not want (2026-12-18), hidden:
--   - the level widget at the left of the menus' top bar (emblem, prestige level and
--     XP ring, "1000"). The two groups right of it stay: the menu buttons and the party.
--   - the box at the bottom right of the Black Ops 7 main menu that explains the
--     mode in focus ("ROUND BASED CO-OP SURVIVAL ...", with its picture).
--
-- How: the game builds every widget with MenuBuilder.BuildRegisteredType(type,
-- options). When it builds one of these types we hide the new widget: invisible and
-- see-through, and it takes no mouse clicks. The UI inspector found the types
-- (tools/ui_inspector, 2026-12-18): the level widget is built inside the top bar's
-- right group, the mode box inside the main menu.
--
-- The hook on the game function is in cursed_vanilla_plus_menu_fix_runner_post.lua.

do
  ---------------------------------------------------------------------------
  -- Settings: the widget types to hide (the game's names, hashes), each with a
  -- name for the log. Take one out of the list to show it again.
  ---------------------------------------------------------------------------
  local HIDDEN_PARTS = {
    { widget_type = "0xddc1f7838e9f0e4e", name = "level in the top bar" },
    { widget_type = "0x3a8b7ba4b90a9302", name = "mode box of the main menu" },
  }

  local function call_method(object, method_name, ...)
    local method = object and object[method_name]
    if type(method) ~= "function" then return nil end
    local succeeded, answer = pcall(method, object, ...)
    if succeeded then return answer end
    return nil
  end

  local function hide(widget)
    call_method(widget, "SetVisible", false)
    call_method(widget, "SetAlpha", 0, 0)        -- 0: at once
    call_method(widget, "SetHandleMouse", false)
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end

  for _, part in ipairs(HIDDEN_PARTS) do
    local fix = {
      module_name = "MenuBuilder",
      function_name = "BuildRegisteredType",   -- builds every widget of the game: (type, options) -> the widget
      only_for = part.widget_type,
    }
    -- answers: the new widget.
    function fix.change_answers(answers, log_line)
      if answers[1] == nil then return end
      hide(answers[1])
      log_line("hidden")
    end
    fixes["hidden " .. part.name] = fix
  end
end
