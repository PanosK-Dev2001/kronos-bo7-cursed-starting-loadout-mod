-- Loadout Menu Diagnostic (a Kronos "ui" mod, written in Lua)
--
-- Why it exists:
--   Before a Cursed match you can open "Edit Loadout", but the weapon, melee
--   and equipment slots are locked. We want to know HOW the game locks them,
--   so we can later unlock just the pistol and melee slots.
--
-- What it does:
--   Nothing in the game changes. It only writes lines to the Kronos client
--   log, cod25\poi_reg.log (rewritten at every game start). Every line we
--   write starts with "[lmd]" (Loadout Menu Diagnostic) so it is easy to find.
--
--   MENU OPEN   every menu the game opens: its name and the menus under it.
--   TREE        1.5 seconds after a menu opens (so its lists have filled in):
--               every widget inside it, one per line, indented by depth.
--
-- Words used below:
--   menu     a full screen or popup (main menu, lobby, loadout editor...).
--   widget   one piece of a menu: a button, a text, an image, a list...
--   LUI      the game's own UI system. Its functions are reached through
--            globals such as LUI, MenuBuilder and Engine.
--   hash     many game names are stored as numbers made from the text
--            (for example "ZMMainMenu" becomes a big number). xhash(text)
--            turns a text into that number so we can compare.
--
-- Written from scratch. Vega Menu and the Kronos HUD mods were read only to
-- learn which game functions exist (MenuBuilder.buildMenu, getFirstChild,
-- getNextSibling, Wait(...).onComplete); no code was copied.

do
  ---------------------------------------------------------------------------
  -- Settings
  ---------------------------------------------------------------------------
  local LOG_PREFIX = "[lmd] "
  local TREE_DELAY_MS = 1500             -- wait before listing a menu's widgets
  local MAX_TREE_DEPTH = 12              -- how deep to go inside a menu
  local MAX_CHILDREN_PER_WIDGET = 80     -- stop listing after this many children
  local MAX_LINES_PER_TREE = 600         -- stop one menu's list after this many lines
  local MAX_LINES_TOTAL = 30000          -- stop logging after this many lines
  local MAX_HOOK_TRIES = 120             -- try to hook for about 2 minutes
  local HOOK_RETRY_MS = 1000

  -- A widget value is logged when its field name contains one of these words.
  local INTERESTING_WORDS = {
    "lock", "disab", "enabl", "restrict", "avail", "edit", "readonly",
    "hidden", "visible", "slot", "weapon", "melee", "category", "item",
    "loadout", "class", "state", "mode",
  }

  -- Menu names we can recognise even when the game gives us only a hash.
  -- Most are guesses; a guess that never matches costs nothing.
  local KNOWN_MENU_NAMES = {
    "mainmenu", "ZMMainMenu", "ZMPublicLobby", "privatematchlobby",
    "ZMMatchSelection", "ZMLoadoutOverview", "ZMLoadoutConfirmation",
    "ZMLoadoutSelect", "ZMLoadoutMenu", "ZMEditLoadout", "ZMClassSelect",
    "ZMWeaponSelect", "ZMWeaponSelection", "ZMMeleeSelect", "ZMGunsmith",
    "LoadoutOverview", "LoadoutEditor", "EditLoadout", "Loadout",
    "WeaponSelect", "WeaponSelection", "WeaponCategory", "WeaponCategories",
    "ChooseWeapon", "Gunsmith", "GunsmithMenu", "WeaponBuild",
    "ZMAugmentLandingMenu", "ZMAugmentListMenu", "AugmentSelectMenu",
    "editgobblegumloadoutbutton", "SystemOverlay_Compact", "PopupMessage",
  }

  ---------------------------------------------------------------------------
  -- Start-up: if this file runs a second time (UI reload), switch off the
  -- old copy first so we never log twice.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "LoadoutMenuDiag")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local diag = { enabled = true, lines_written = 0, menus_seen = 0, hook_tries = 0 }
  rawset(_G, "LoadoutMenuDiag", diag)

  ---------------------------------------------------------------------------
  -- Safe helpers. Game objects can throw an error when you read a field
  -- they do not have, so every read goes through pcall (Lua's try/catch).
  ---------------------------------------------------------------------------
  local function read_field(object, key) return object[key] end

  -- Turn a text into the game's hash number, or nil if not possible.
  local function to_hash(text)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local ok, value = pcall(xhash, text)
    if ok then return value end
    return nil
  end

  -- object[key], or object[hash of key], or nil. Never throws.
  local function safe_get(object, key)
    if object == nil then return nil end
    local ok, value = pcall(read_field, object, key)
    if ok and value ~= nil then return value end
    if type(key) == "string" then
      local hashed_key = to_hash(key)
      if hashed_key ~= nil then
        ok, value = pcall(read_field, object, hashed_key)
        if ok then return value end
      end
    end
    return nil
  end

  -- object:method(...), or nil when the method is missing or fails.
  local function safe_call(object, method_name, ...)
    local method = safe_get(object, method_name)
    if type(method) ~= "function" then return nil end
    local ok, result = pcall(method, object, ...)
    if ok then return result end
    return nil
  end

  -- true when a game name (text or hash) is the given text.
  local function is_name(game_name, text)
    if game_name == text then return true end
    if tostring(game_name) == text then return true end
    local hashed = to_hash(text)
    return hashed ~= nil and game_name == hashed
  end

  -- A readable name for a menu: the text itself, a known name that matches
  -- its hash, or the raw value as text.
  local function readable_menu_name(game_name)
    if type(game_name) == "string" then return game_name end
    for _, known in ipairs(KNOWN_MENU_NAMES) do
      if is_name(game_name, known) then return known end
    end
    return "unknown:" .. tostring(game_name)
  end

  ---------------------------------------------------------------------------
  -- Logging
  ---------------------------------------------------------------------------
  local function log_line(text)
    if not diag.enabled or diag.lines_written >= MAX_LINES_TOTAL then return end
    diag.lines_written = diag.lines_written + 1
    local line = LOG_PREFIX .. text
    local kronos = rawget(_G, "KRONOS")
    local kronos_log = safe_get(kronos, "log")
    if type(kronos_log) == "function" then
      pcall(kronos_log, line)
    else
      pcall(print, line)
    end
    if diag.lines_written == MAX_LINES_TOTAL then
      pcall(print, LOG_PREFIX .. "line limit reached, logging stops here")
    end
  end

  -- A short, one-line text for any Lua value.
  local function short_text(value)
    local text = tostring(value)
    text = text:gsub("[\r\n]+", " ")
    if #text > 80 then text = text:sub(1, 77) .. "..." end
    return text
  end

  -- true when a field name contains one of the INTERESTING_WORDS.
  local function is_interesting_field(field_name)
    local lower = string.lower(tostring(field_name))
    for _, word in ipairs(INTERESTING_WORDS) do
      if lower:find(word, 1, true) then return true end
    end
    return false
  end

  ---------------------------------------------------------------------------
  -- Describing one widget
  ---------------------------------------------------------------------------

  -- The field name the parent stores this child under (for example
  -- parent.Label = child gives "Label"), or "?" when there is none.
  local function field_name_in_parent(parent, child)
    if parent == nil then return "-" end
    local found = "?"
    pcall(function()
      for key, value in pairs(parent) do
        if value == child and type(key) == "string" then found = key; return end
      end
    end)
    return found
  end

  -- Simple values (true/false, numbers, short texts) stored on the widget
  -- whose field name looks related to locking or loadouts.
  local function interesting_values(widget)
    local parts = {}
    pcall(function()
      for key, value in pairs(widget) do
        local kind = type(value)
        if (kind == "boolean" or kind == "number" or kind == "string") and is_interesting_field(key) then
          parts[#parts + 1] = tostring(key) .. "=" .. short_text(value)
          if #parts >= 12 then return end
        end
      end
    end)
    table.sort(parts)
    return table.concat(parts, " ")
  end

  local function describe_widget(widget, parent)
    local parts = { "[" .. field_name_in_parent(parent, widget) .. "]" }

    local id = safe_get(widget, "id")
    if id ~= nil then parts[#parts + 1] = "id=" .. short_text(id) end

    local text = safe_call(widget, "getText") or safe_call(widget, "GetText")
    if text ~= nil and text ~= "" then parts[#parts + 1] = "text=\"" .. short_text(text) .. "\"" end

    local values = interesting_values(widget)
    if values ~= "" then parts[#parts + 1] = values end

    return table.concat(parts, " ")
  end

  ---------------------------------------------------------------------------
  -- Listing every widget in a menu (a "tree")
  ---------------------------------------------------------------------------
  local function log_tree(menu, menu_name)
    local lines_in_tree = 0
    local was_cut = false

    local function visit(widget, parent, depth)
      if lines_in_tree >= MAX_LINES_PER_TREE then was_cut = true; return end
      lines_in_tree = lines_in_tree + 1
      log_line(string.rep("  ", depth) .. describe_widget(widget, parent))

      if depth >= MAX_TREE_DEPTH then return end
      local child = safe_call(widget, "getFirstChild")
      local children_seen = 0
      while child ~= nil and children_seen < MAX_CHILDREN_PER_WIDGET do
        visit(child, widget, depth + 1)
        children_seen = children_seen + 1
        child = safe_call(child, "getNextSibling")
      end
      if child ~= nil then was_cut = true end
    end

    log_line("TREE BEGIN " .. menu_name)
    visit(menu, nil, 1)
    log_line("TREE END " .. menu_name .. " widgets=" .. lines_in_tree .. (was_cut and " (cut short)" or ""))
  end

  -- Run a function after a delay, using a widget's Wait timer.
  local function run_later(widget, delay_ms, action)
    local timer = safe_call(widget, "Wait", delay_ms)
    if timer == nil then return false end
    local ok = pcall(function()
      timer.onComplete = function() pcall(action) end
    end)
    return ok
  end

  ---------------------------------------------------------------------------
  -- What is open right now: the stack of menus, oldest first.
  ---------------------------------------------------------------------------
  local function menu_stack_text()
    local names = {}
    pcall(function()
      local engine = rawget(_G, "Engine")
      local root = safe_call(engine, "GetLuiRoot")
      if root == nil then
        local get_root = safe_get(rawget(_G, "LUI"), "GetRoot")
        if type(get_root) == "function" then root = get_root() end
      end
      local stack = safe_get(safe_get(root, "flowManager"), "menuInfoStack")
      if type(stack) ~= "table" then return end
      for i = 1, #stack do
        names[#names + 1] = readable_menu_name(safe_get(stack[i], "name"))
      end
    end)
    if #names == 0 then return "(unknown)" end
    return table.concat(names, " > ")
  end

  local function current_gametype()
    local value = safe_get(rawget(_G, "KRONOS"), "gametype")
    if type(value) == "function" then
      local ok, result = pcall(value)
      value = ok and result or nil
    end
    return value == nil and "?" or short_text(value)
  end

  ---------------------------------------------------------------------------
  -- The hook: wrap MenuBuilder.buildMenu, the game function that builds
  -- every menu. We call the original first and always return its result,
  -- so the game behaves exactly as before; our logging runs in a pcall.
  ---------------------------------------------------------------------------
  local function pack(...) return { count = select("#", ...), ... } end

  local menu_builder, original_build_menu, our_build_menu

  local function on_menu_built(game_name, menu)
    diag.menus_seen = diag.menus_seen + 1
    local name = readable_menu_name(game_name)
    local number = diag.menus_seen
    log_line("MENU OPEN #" .. number .. " " .. name .. " gametype=" .. current_gametype()
      .. " stack=" .. menu_stack_text())
    if menu == nil then return end
    local scheduled = run_later(menu, TREE_DELAY_MS, function()
      if diag.enabled then log_tree(menu, "#" .. number .. " " .. name) end
    end)
    if not scheduled then log_tree(menu, "#" .. number .. " " .. name .. " (no timer, listed at once)") end
  end

  local function try_hook()
    menu_builder = rawget(_G, "MenuBuilder")
    local current = safe_get(menu_builder, "buildMenu")
    if type(current) ~= "function" then return false end
    if current == our_build_menu then return true end

    original_build_menu = current
    our_build_menu = function(game_name, scoped_data, ...)
      local results = pack(original_build_menu(game_name, scoped_data, ...))
      if diag.enabled then pcall(on_menu_built, game_name, results[1]) end
      return unpack(results, 1, results.count)
    end
    local ok = pcall(function() menu_builder.buildMenu = our_build_menu end)
    if ok then log_line("hooked MenuBuilder.buildMenu (try " .. diag.hook_tries .. ")") end
    return ok
  end

  -- Undo the hook (used when this file is loaded again).
  diag.stop = function()
    diag.enabled = false
    if menu_builder ~= nil and our_build_menu ~= nil then
      pcall(function()
        if menu_builder.buildMenu == our_build_menu then menu_builder.buildMenu = original_build_menu end
      end)
    end
  end

  -- MenuBuilder may not exist yet when this file loads: retry every second.
  local function keep_trying()
    if not diag.enabled then return end
    diag.hook_tries = diag.hook_tries + 1
    if try_hook() then return end
    if diag.hook_tries >= MAX_HOOK_TRIES then
      log_line("gave up: MenuBuilder.buildMenu not found")
      return
    end
    local root = nil
    pcall(function() root = rawget(_G, "LUI").GetRoot() end)
    if not run_later(root, HOOK_RETRY_MS, keep_trying) then
      log_line("could not hook and has no timer to retry (try " .. diag.hook_tries .. ")")
    end
  end

  log_line("loaded, version 0.1")
  keep_trying()
end
