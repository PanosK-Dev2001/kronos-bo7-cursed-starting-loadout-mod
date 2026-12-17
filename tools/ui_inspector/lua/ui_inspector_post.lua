-- UI Inspector: a test tool, not part of Cursed Vanilla Plus. Changes nothing in
-- the game (except FORCE_GAME_TABS, setting 7, a test switch): it only writes to the log.
--
-- For any HUD or menu change: which parts of the screen are where, under which
-- name, how see-through, hidden or not. Set what to look at in SETTINGS below,
-- deploy with .\deploy.ps1 -UiInspector, play, read the log.
-- (Before 2026-12-17 the HUD Numeral Diagnostic, which found why the Roman numeral
-- box III beside the ammo was brighter than I and II.)
--
-- The settings below are set for the menus (2026-12-17, BO7 / BO6 tabs): a text snapshot
-- of the whole screen each time another menu comes on top, the built widgets, and the
-- weapon lists. For the ammo corner again: REGION as written below,
-- SNAPSHOT_ON_WEAPON_SWITCH = true, SNAPSHOT_ON_MENU_CHANGE = false, TEXT_PARTS_ONLY = false.
--
-- Ways to look, each with its settings:
--   1. SNAPSHOTS of a part of the screen: every part that is on the screen inside
--      REGION, with its name, place, alpha and colour. Taken a moment after each
--      weapon switch, and/or every few seconds.
--   2. FOLLOWED WIDGETS: name widgets in FOLLOW_WIDGETS, and at every snapshot the
--      inspector logs everything inside them, hidden parts too, wherever they are.
--      This is how to see a part the game hides.
--   3. BUILT WIDGETS: logs the name and place of every widget the game builds, once
--      per name, to find the name of the widget you want to follow.
--   4. MENUS: logs which menu comes on top, and takes a snapshot a moment later.
--      With TEXT_PARTS_ONLY a snapshot lists every part with a text on the whole
--      screen, hidden ones too, with its text.
--   5. WEAPON LISTS: the rows of the weapon picker's grid each time they change, and
--      each weapon list the game reads, with the game code that read it. Read from
--      the places Kronos's own BO6 code uses (cod25\kronos\Assets\Lua\ui\LUIFPSCounter.lua).
--   6. INPUT: the events the menus get (gamepad buttons, sticks, keys), only logged.
-- Set now (2026-12-18) for the menus' top bar and the BO7 menu: snapshots of every
-- text when a menu comes on top, with the chain of widgets above the texts in
-- CHAIN_FOR_TEXTS, and the built widgets.
--
-- Log: Kronos's own log, cod25\poi_reg.log (rewritten at every game start).
-- Every line starts with "[uii]".

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  -- 1. Snapshots. The part of the screen to look at, on a screen of 1920 x 1080.
  --    The ammo corner:  { left = 1000, top = 760, right = 1920, bottom = 1080 }
  --    The whole screen: { left = 0, top = 0, right = 1920, bottom = 1080 }
  local REGION = { left = 0, top = 0, right = 1920, bottom = 1080 }
  local MAX_PART_WIDTH, MAX_PART_HEIGHT = 700, 330   -- bigger parts are whole screens or panels: left out
  local SHOW_HIDDEN_PARTS = false        -- true: also hidden and see-through parts in REGION
  local SNAPSHOT_ON_WEAPON_SWITCH = false
  local WAIT_AFTER_SWITCH_MS = 1500      -- the HUD animates after a weapon switch
  local SNAPSHOT_EVERY_SECONDS = 0       -- 0 = never; for menus, where nothing is switched
  local MAX_SNAPSHOTS = 30
  local LOG_WEAPON_VALUES = true         -- a few values of the weapon in your hands (see below)

  -- 2. Followed widgets: their names, as the game registers them (hashes), e.g.
  --    "0x9caf71225181fa24"  HudActiveWeapon: the Roman numeral boxes beside the ammo
  --    "0x2d83a37b2e55844a"  GobbleGumPack: the GobbleGum overview
  --    "0x830b559187400e41"  ButtonOperatorSelect: a tile of the operator select screen
  local FOLLOW_WIDGETS = {}
  -- A snapshot 2 s after a followed widget is built (at most this many times), with the
  -- chain of widgets above the newest one: where it sits on the screen.
  local SNAPSHOTS_AFTER_FOLLOWED_BUILT = 3

  -- 3. Built widgets.
  local LOG_BUILT_WIDGETS = true
  local MAX_BUILT_NAMES = 1500

  -- 4. Menus.
  local SNAPSHOT_ON_MENU_CHANGE = true
  local WAIT_AFTER_MENU_MS = 2000        -- menus animate in
  local TEXT_PARTS_ONLY = true           -- snapshots: every part with a text, anywhere, hidden too
  -- With TEXT_PARTS_ONLY: for a text that has one of these in it, the chain of widgets
  -- above it too (once per piece and snapshot), to find the part to hide. Set for the
  -- top bar's level and XP widget and the mode box of the BO7 menu (2026-12-18).
  local CHAIN_FOR_TEXTS = { "1000", "ROUND BASED", "Survive as long" }

  -- 5. Weapon lists.
  local LOG_WEAPON_GRID = false          -- the picker grid's rows, each time they change
  local LOG_WEAPON_LIST_READS = false    -- each weapon list the game reads, and who read it
  local MAX_LIST_READ_LINES = 120

  -- 6. Input: the events the game hands the menus (button presses, sticks). Each event
  -- name once; gamepad buttons with their fields, each different one once; stick
  -- movements of at least STICK_LOGGED, at most one every STICK_PAUSE_MS.
  local LOG_INPUT = false
  local MAX_INPUT_LINES = 300
  local STICK_LOGGED = 0.5
  local STICK_PAUSE_MS = 300

  -- 7. The game's own game tabs (BO7 / BO6 / MW3) on the weapon list and the operator
  -- screen. The game builds their row only when LOADOUT 0xfb63... answers yes; the
  -- operator screen fills and filters it only when CONDITIONS 0x65b2... answers yes.
  -- LOG_GAME_TAB_SWITCHES logs both answers (each different one once, with the file
  -- that asked); FORCE_GAME_TABS makes the first say yes everywhere and the second say
  -- yes only to the operator screen's two files.
  local LOG_GAME_TAB_SWITCHES = false
  local FORCE_GAME_TABS = false          -- tested 2026-12-17: breaks both screens, keep off
  local TAB_ROW_SWITCH = "0xfb636265a05082e6"           -- LOADOUT
  local PROJECT_FILTER_SWITCH = "0x65b2cac5b9de3065"    -- CONDITIONS
  local OPERATOR_SCREEN_FILES = { "18b681130b27a7ac", "3ba5ac9a640c57e3" }   -- operator grid, SoloOperatorSelect

  ---------------------------------------------------------------------------
  -- Limits and names
  ---------------------------------------------------------------------------
  local LINE_START = "[uii] "
  local CHECK_EVERY_MS = 250
  local MAX_LINES = 9000
  local MAX_NODES = 20000                -- per walk of the UI tree
  local MAX_DEPTH = 60
  local MAX_FOLLOWED_PER_NAME = 4        -- older ones are dropped
  local NAME_FIELD = "0x08b72e07b55c3ac0"     -- the name a parent knows a part by

  -- Weapon values read by the game's ammo panel (ZMAmmoCounterPanel), in
  -- _DataSources[ 0x08f7... ][ 0x95ee... ][ 0x4580... ][ 0xa0b6... ]. Found so far:
  -- b9be = Pack-a-Punch level, 054c = its numeral picture, f41b = the weapon's slot (0, 1, 2).
  local WEAPON_VALUE_PATH = { "0x08f73707b5922e00", "0x95ee2f82995715a1", "0x4580fab03b7eb9c0", "0xa0b610205f2c6e01" }
  local WEAPON_VALUES = { "0xb9be8bf7eb142070", "0x45963cd627ebe312", "0xf41be628ad55d0c0", "0x054c01bb888dcd82",
    "0x20314bccb6b5cf4c", "0xa6b5d80d724ad25e" }

  -- The weapon picker's grid rows, where Kronos fills in names and pictures of BO6
  -- weapons: _DataSources[ 0x08a9... ][ 0x41cb... ][ 0xf5e2... ][ 0x8c58... ][ 0x5ecb... ],
  -- with the number of rows in field b1e5, and row i at [ i ] with the weapon name in 535b.
  local WEAPON_GRID_PATH = { "0x08a94a07b5502cf8", "0x41cbd901b87fabb6", "0xf5e2f4190ce482de", "0x8c58f68f1b37dd22", "0x5ecb1da7ca511fb8" }
  local WEAPON_GRID_COUNT = "0xb1e5e28e4479a274"
  local WEAPON_GRID_ROW_NAME = "0x535bd91b0bf933c4"
  -- Engine[ f060... ]( name ) gives a game data bundle. A weapon list bundle has a list
  -- in field 41cb; each entry names a weapon in field 86d6. Kronos adds the BO6 weapons
  -- to these lists, marked with field 1a8f = true.
  local GET_BUNDLE = "0xf06093d047200548"
  local BUNDLE_LIST = "0x41cbd901b87fabb6"
  local LIST_ENTRY_WEAPON = "0x86d696ad252f1cb1"
  local LIST_ENTRY_ADDED = "0x1a8f1706b0f16d97"

  ---------------------------------------------------------------------------
  -- Helpers
  ---------------------------------------------------------------------------
  local lines, snapshots = 0, 0
  local function log_line(message)
    if lines >= MAX_LINES then return end
    lines = lines + 1
    pcall(function() rawget(_G, "KRONOS").log(LINE_START .. tostring(message)) end)
  end

  local function to_hash(name)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local succeeded, hash = pcall(xhash, name)
    if succeeded then return hash end
    return nil
  end

  local function get_field(object, name)
    if object == nil then return nil end
    local succeeded, value = pcall(function() return object[name] end)
    if succeeded and value ~= nil then return value end
    local hash = to_hash(name)
    if hash == nil then return nil end
    succeeded, value = pcall(function() return object[hash] end)
    if succeeded then return value end
    return nil
  end

  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local results = { pcall(method, object, ...) }
    if results[1] then return unpack(results, 2, 5) end
    return nil
  end

  local function keep_all_results(...) return { count = select("#", ...), ... } end

  local function player_number()
    local number = 0
    pcall(function() number = get_field(rawget(_G, "Engine"), "GetFirstActiveController")() or 0 end)
    return number
  end

  local function read_value(data_source)
    local succeeded, value = pcall(function() return data_source:GetValue(player_number()) end)
    if succeeded then return value end
    return nil
  end

  local function current_weapon_name()
    local data_sources = rawget(_G, "DataSources")
    local name = get_field(get_field(get_field(get_field(data_sources, "alwaysLoaded"), "player"), "currentWeapon"), "name")
    return read_value(name)
  end

  local function weapon_values_text()
    if not LOG_WEAPON_VALUES then return "" end
    local node = rawget(_G, "_DataSources")
    for _, step in ipairs(WEAPON_VALUE_PATH) do node = get_field(node, step) end
    local text = ", values:"
    for _, field in ipairs(WEAPON_VALUES) do
      text = text .. " " .. field:sub(3, 6) .. "=" .. tostring(read_value(get_field(node, field)))
    end
    return text
  end

  local function rectangle_of(part)
    local left, top, right, bottom = call_method(part, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return nil end
    return { left = left, top = top, right = right, bottom = bottom }
  end

  local function rectangle_text(rectangle)
    if rectangle == nil then return "no rect" end
    return string.format("rect=%.0f,%.0f to %.0f,%.0f", rectangle.left, rectangle.top, rectangle.right, rectangle.bottom)
  end

  -- One line about a part: depth, name, id, place, alpha, hidden or not, colour.
  local function part_text(part, depth, rectangle)
    local alpha = call_method(part, "GetAlpha")
    local r, g, b = call_method(part, "GetRGB")
    local colour = ""
    if type(r) == "number" then colour = string.format(" rgb=%.2f,%.2f,%.2f", r, g or -1, b or -1) end
    return string.format("d%d %s id=%s %s alpha=%s%s%s", depth,
      tostring(get_field(part, NAME_FIELD)), tostring(get_field(part, "id")), rectangle_text(rectangle),
      type(alpha) == "number" and string.format("%.2f", alpha) or tostring(alpha),
      call_method(part, "IsVisible") == false and " HIDDEN" or "", colour)
  end

  -- The part's text, without the game's invisible marker characters; nil without one.
  local function text_of(part)
    local text = call_method(part, "getText")
    if type(text) ~= "string" then return nil end
    text = text:gsub("%c", "")
    if text == "" then return nil end
    return text
  end

  -- The part's line when it belongs in a snapshot of REGION, else nil. With
  -- TEXT_PARTS_ONLY: every part with a text, anywhere, hidden too.
  local function region_text(part, depth)
    if TEXT_PARTS_ONLY then
      local text = text_of(part)
      if text == nil then return nil end
      return part_text(part, depth, rectangle_of(part)) .. ' text="' .. text:sub(1, 80) .. '"'
    end
    local rectangle = rectangle_of(part)
    if rectangle == nil then return nil end
    local width, height = rectangle.right - rectangle.left, rectangle.bottom - rectangle.top
    if width < 1 or height < 1 or width > MAX_PART_WIDTH or height > MAX_PART_HEIGHT then return nil end
    if rectangle.left < REGION.left or rectangle.top < REGION.top or rectangle.right > REGION.right + 1 or rectangle.bottom > REGION.bottom + 1 then return nil end
    if not SHOW_HIDDEN_PARTS then
      local alpha = call_method(part, "GetAlpha")
      if type(alpha) == "number" and alpha <= 0 then return nil end
      if call_method(part, "IsVisible") == false then return nil end
    end
    return part_text(part, depth, rectangle)
  end

  -- Walk a widget and everything inside it. line_of( part, depth ) gives its line or nil.
  -- Returns lines logged, parts looked at.
  local function walk(top_widget, line_of)
    local stack, nodes, logged = { { top_widget, 0 } }, 0, 0
    while #stack > 0 and nodes < MAX_NODES do
      local entry = table.remove(stack)
      local part, depth = entry[1], entry[2]
      nodes = nodes + 1
      local text = line_of(part, depth)
      if text ~= nil then
        log_line(text)
        logged = logged + 1
      end
      if depth < MAX_DEPTH then
        local children, child = {}, call_method(part, "getFirstChild")
        while child ~= nil and #children < 200 do
          children[#children + 1] = child
          child = call_method(child, "getNextSibling")
        end
        for position = #children, 1, -1 do stack[#stack + 1] = { children[position], depth + 1 } end
      end
    end
    return logged, nodes
  end

  ---------------------------------------------------------------------------
  -- Catching widgets when the game builds them (for 2 and 3)
  ---------------------------------------------------------------------------
  local menu_on_top = "none" -- name of the menu on top, as text (filled by 4)
  local newest_followed = nil                -- the followed widget built last
  local waited_after_followed_ms = nil       -- counting towards a snapshot after it was built
  local followed_snapshots = 0
  local followed = {}        -- name text -> list of widgets
  local follow_names = {}    -- name text -> the name as written in FOLLOW_WIDGETS
  local built_names, built_count = {}, 0
  local waiting_built = {}   -- { widget, name, waited_ms }: logged with their place a moment later

  -- follow_names, filled once xhash is there.
  local function know_follow_names()
    if next(follow_names) ~= nil then return end
    for _, name in ipairs(FOLLOW_WIDGETS) do
      local hash = to_hash(name)
      if hash ~= nil then follow_names[tostring(hash)] = name end
    end
  end

  local function hook_widget_builder()
    local menu_builder = rawget(_G, "MenuBuilder")
    local original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then return false end
    know_follow_names()
    menu_builder.BuildRegisteredType = function(widget_name, options, ...)
      local results = keep_all_results(original_build(widget_name, options, ...))
      if results[1] ~= nil then
        pcall(function()
          local name = tostring(widget_name)
          if follow_names[name] ~= nil then
            followed[name] = followed[name] or {}
            local list = followed[name]
            list[#list + 1] = results[1]
            if #list > MAX_FOLLOWED_PER_NAME then table.remove(list, 1) end
            log_line("followed widget built: " .. follow_names[name] .. ", menu " .. menu_on_top)
            newest_followed = results[1]
            if waited_after_followed_ms == nil and followed_snapshots < SNAPSHOTS_AFTER_FOLLOWED_BUILT then
              waited_after_followed_ms = 0
            end
          end
          if LOG_BUILT_WIDGETS and not built_names[name] and built_count < MAX_BUILT_NAMES then
            built_names[name] = true
            built_count = built_count + 1
            waiting_built[#waiting_built + 1] = { widget = results[1], name = name, waited_ms = 0 }
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    return true
  end

  local function log_waiting_built()
    for position = #waiting_built, 1, -1 do
      local entry = waiting_built[position]
      entry.waited_ms = entry.waited_ms + CHECK_EVERY_MS
      if entry.waited_ms >= 1000 then
        table.remove(waiting_built, position)
        local parent = call_method(entry.widget, "getParent")
        log_line("built " .. entry.name .. " id=" .. tostring(get_field(entry.widget, "id")) .. " " .. rectangle_text(rectangle_of(entry.widget))
          .. ", parent " .. (parent ~= nil and tostring(get_field(parent, "id")) or "none") .. ", menu " .. menu_on_top)
      end
    end
  end

  ---------------------------------------------------------------------------
  -- Snapshots
  ---------------------------------------------------------------------------
  local log_parents   -- below

  local function snapshot(reason)
    if snapshots >= MAX_SNAPSHOTS then return end
    snapshots = snapshots + 1
    log_line("=== snapshot " .. snapshots .. " (" .. reason .. "), menu " .. menu_on_top .. ", weapon " .. tostring(current_weapon_name()) .. weapon_values_text())
    -- The same walk finds the followed widgets on the screen: a widget's id is its name.
    -- The game can build a widget twice, one copy drawn and one kept off the screen (the
    -- numeral boxes, 2026-12-17), and the copy built first need not be the drawn one.
    know_follow_names()
    local found = {}           -- { widget, name, drawn }
    local seen = {}            -- widget -> true
    local chains, chained = {}, {}   -- texts whose chain of widgets is logged after the walk
    local logged, nodes = walk(LUI.GetRoot(), function(part, depth)
      local name = follow_names[tostring(get_field(part, "id"))]
      if name ~= nil and not seen[part] then
        seen[part] = true
        found[#found + 1] = { widget = part, name = name, drawn = true }
      end
      local line = region_text(part, depth)
      local text = line and TEXT_PARTS_ONLY and text_of(part)
      if text then
        for _, piece in ipairs(CHAIN_FOR_TEXTS) do
          if not chained[piece] and text:find(piece, 1, true) then
            chained[piece] = true
            chains[#chains + 1] = { part = part, piece = piece, text = text }
          end
        end
      end
      return line
    end)
    log_line("=== region: " .. logged .. " parts of " .. nodes .. " looked at")
    for _, chain in ipairs(chains) do
      log_line("=== widgets above the text \"" .. chain.text:sub(1, 60) .. "\" (" .. part_text(chain.part, 0, rectangle_of(chain.part)) .. ")")
      log_parents(chain.part)
    end
    for key, list in pairs(followed) do
      for _, widget in ipairs(list) do
        if not seen[widget] then
          seen[widget] = true
          found[#found + 1] = { widget = widget, name = follow_names[key], drawn = false }
        end
      end
    end
    for number, entry in ipairs(found) do
      log_line("=== followed " .. entry.name .. " #" .. number .. (entry.drawn and ", on the screen" or ", built but not on the screen"))
      walk(entry.widget, function(part, depth) return part_text(part, depth, rectangle_of(part)) end)
    end
    log_line("=== end of snapshot " .. snapshots)
  end

  -- The chain of widgets above a widget, up to the root: id, name, place, children.
  log_parents = function(widget)
    local part, depth = call_method(widget, "getParent"), 1
    while part ~= nil and depth <= 20 do
      local children, child = 0, call_method(part, "getFirstChild")
      while child ~= nil and children < 500 do
        children = children + 1
        child = call_method(child, "getNextSibling")
      end
      log_line("  parent " .. depth .. ": id=" .. tostring(get_field(part, "id")) .. " name=" .. tostring(get_field(part, NAME_FIELD))
        .. " " .. rectangle_text(rectangle_of(part)) .. (call_method(part, "IsVisible") == false and " HIDDEN" or "")
        .. ", " .. children .. " children")
      part, depth = call_method(part, "getParent"), depth + 1
    end
  end

  ---------------------------------------------------------------------------
  -- 4. Menus
  ---------------------------------------------------------------------------
  -- The name of the menu on top, as text ("none" when there is none).
  local function read_menu_on_top()
    local flow_manager = get_field(rawget(_G, "LUI"), "FlowManager")
    local get_topmost = get_field(flow_manager, "GetTopmostMenu")
    if type(get_topmost) ~= "function" then return "none" end
    local succeeded, menu_info = pcall(get_topmost)
    if not succeeded or type(menu_info) ~= "table" then return "none" end
    return tostring(get_field(menu_info, "name") or get_field(get_field(menu_info, "menu"), "id"))
  end

  -- True when another menu came on top since the last check.
  local function menu_changed()
    local name = read_menu_on_top()
    if name == menu_on_top then return false end
    menu_on_top = name
    log_line("menu on top: " .. name)
    return true
  end

  ---------------------------------------------------------------------------
  -- 5. Weapon lists
  ---------------------------------------------------------------------------
  -- Which game a weapon name belongs to: "BO7" (sat_), "BO6" (t10_) or "other".
  local function game_of(weapon_name)
    if type(weapon_name) ~= "string" then return "other" end
    if weapon_name:sub(1, 4) == "sat_" then return "BO7" end
    if weapon_name:sub(1, 4) == "t10_" then return "BO6" end
    return "other"
  end

  local function counts_text(counts)
    return "BO7 " .. counts.BO7 .. ", BO6 " .. counts.BO6 .. ", other " .. counts.other
  end

  -- The grid's rows: logged when they changed since the last check.
  local last_grid_text = nil
  local function log_weapon_grid()
    local grid = rawget(_G, "_DataSources")
    for _, step in ipairs(WEAPON_GRID_PATH) do grid = get_field(grid, step) end
    if grid == nil then return end
    local count = tonumber(read_value(get_field(grid, WEAPON_GRID_COUNT))) or 0
    local names, counts = {}, { BO7 = 0, BO6 = 0, other = 0 }
    for row_number = 0, count do
      local row = get_field(grid, row_number)
      local name = row ~= nil and read_value(get_field(row, WEAPON_GRID_ROW_NAME)) or nil
      if name ~= nil then
        names[#names + 1] = tostring(name)
        counts[game_of(name)] = counts[game_of(name)] + 1
      end
    end
    local text = count .. " rows (" .. counts_text(counts) .. "): " .. table.concat(names, " ")
    if text == last_grid_text then return end
    last_grid_text = text
    log_line("weapon grid, menu " .. menu_on_top .. ": " .. text)
  end

  -- Who called: the game code lines of the call chain, without this file's.
  local function caller_text()
    local trace = debug and debug.traceback and debug.traceback("", 3) or ""
    local places = {}
    for line in tostring(trace):gmatch("[^\n]+") do
      line = line:gsub("^%s+", "")
      local ours = line:find("stack traceback", 1, true) or line:find("ui_inspector", 1, true) or line:find("function 'pcall'", 1, true)
      if line ~= "" and not ours and #places < 10 then places[#places + 1] = line:sub(1, 90) end
    end
    return table.concat(places, " < ")
  end

  -- Wrap the bundle function once; it only logs the weapon lists it hands out.
  -- Kronos wraps this function too, also only once, so no wrapper is ever stacked twice.
  local list_reads = rawget(_G, "UiInspectorListReads")
  if type(list_reads) ~= "table" then
    list_reads = { logged = {}, lines = 0 }
    rawset(_G, "UiInspectorListReads", list_reads)
  end

  local function log_list_read(bundle_name, bundle)
    if list_reads.lines >= MAX_LIST_READ_LINES then return end
    local list = get_field(bundle, BUNDLE_LIST)
    if type(list) ~= "table" or type(list[1]) ~= "table" then return end
    local counts, added = { BO7 = 0, BO6 = 0, other = 0 }, 0
    for _, entry in ipairs(list) do
      counts[game_of(get_field(entry, LIST_ENTRY_WEAPON))] = counts[game_of(get_field(entry, LIST_ENTRY_WEAPON))] + 1
      if get_field(entry, LIST_ENTRY_ADDED) == true then added = added + 1 end
    end
    if counts.BO7 + counts.BO6 == 0 then return end
    local key = tostring(bundle_name) .. " " .. #list .. " " .. menu_on_top
    if list_reads.logged[key] then return end
    list_reads.logged[key] = true
    list_reads.lines = list_reads.lines + 1
    log_line("weapon list read: " .. tostring(bundle_name) .. ", " .. #list .. " entries (" .. counts_text(counts)
      .. ", added by Kronos " .. added .. "), menu " .. menu_on_top .. ", by " .. caller_text())
  end

  -- Our wrapper must sit on top of Kronos's, which adds the BO6 weapons to the lists:
  -- wait until Kronos wrapped it (its flag __kronosWonderBundleOnce), or 60 s at most.
  -- The wrapper calls list_reads.log, so a reloaded copy of this file logs with its own.
  list_reads.log = log_list_read
  local hook_tries = 0
  local function hook_list_reads()
    hook_tries = hook_tries + 1
    local engine = rawget(_G, "Engine")
    local key = to_hash(GET_BUNDLE)
    if type(engine) ~= "table" or key == nil then return false end
    local current = engine[key]
    if type(current) ~= "function" then
      if hook_tries == 240 then log_line("weapon list reads: no bundle function found") end
      return false
    end
    if current == list_reads.wrapper then return true end
    if not rawget(_G, "__kronosWonderBundleOnce") and hook_tries < 240 then return false end
    local original = current
    list_reads.wrapper = function(...)
      local results = keep_all_results(original(...))
      local bundle_name = ...
      pcall(list_reads.log, bundle_name, results[1])
      return unpack(results, 1, results.count)
    end
    engine[key] = list_reads.wrapper
    log_line("weapon list reads: hooked" .. (rawget(_G, "__kronosWonderBundleOnce") and ", on top of Kronos" or ", Kronos's wrapper not seen in 60 s"))
    return true
  end

  ---------------------------------------------------------------------------
  -- 6. Input
  ---------------------------------------------------------------------------
  -- Only logs: every event is passed on unchanged, with the game's own answer
  -- (changing those answers is what once broke the gamepad, see docs/NOTES.md).
  local input = rawget(_G, "UiInspectorInput")
  if type(input) ~= "table" then
    input = {}
    rawset(_G, "UiInspectorInput", input)
  end
  local input_lines, input_names, input_buttons = 0, {}, {}
  local clock_ms, last_stick_ms, last_event = 0, -1000000, nil

  -- The plain fields of an event, sorted: "button=left down=true ...".
  local function event_fields(event)
    local parts = {}
    pcall(function()
      for key, value in pairs(event) do
        local kind = type(value)
        if kind == "string" or kind == "number" or kind == "boolean" then
          parts[#parts + 1] = tostring(key) .. "=" .. tostring(value)
        elseif #parts < 30 then
          parts[#parts + 1] = tostring(key) .. ":" .. kind
        end
      end
    end)
    table.sort(parts)
    return table.concat(parts, " ")
  end

  -- A stick moved far enough: a number field (not the controller's) of STICK_LOGGED or more.
  local function stick_moved(event)
    local moved = false
    pcall(function()
      for key, value in pairs(event) do
        if type(value) == "number" and math.abs(value) >= STICK_LOGGED and math.abs(value) <= 1.5
          and not tostring(key):lower():find("controller", 1, true) then moved = true end
      end
    end)
    return moved
  end

  local function log_input(path, event)
    if not LOG_INPUT or input_lines >= MAX_INPUT_LINES or type(event) ~= "table" or event == last_event then return end
    last_event = event
    local name = tostring(event.name)
    local function line(text)
      input_lines = input_lines + 1
      log_line("input (" .. path .. ", menu " .. menu_on_top .. "): " .. text)
    end
    local first = not input_names[name]
    input_names[name] = true
    local worth_logging = first
    if name:find("stick", 1, true) then
      if stick_moved(event) and clock_ms - last_stick_ms >= STICK_PAUSE_MS then
        last_stick_ms = clock_ms
        worth_logging = true
      end
    elseif name:find("gamepad", 1, true) or name:find("key", 1, true) then
      local key = name .. " " .. tostring(event.button) .. " " .. tostring(event.down) .. " " .. tostring(event.key) .. " " .. tostring(event.qualifier) .. " " .. menu_on_top
      if not input_buttons[key] then
        input_buttons[key] = true
        worth_logging = true
      end
    end
    if worth_logging then line((first and "first " or "") .. name .. ": " .. event_fields(event)) end
  end
  input.log = log_input

  -- Listen on the menu root and on the class every widget shares. A copy of this
  -- file loaded again only swaps input.log.
  local function hook_input()
    if input.hooked then return true end
    input.hooked = true
    local root = LUI.GetRoot()
    local succeeded, error_message = pcall(function()
      local original = root.processEvent
      if type(original) ~= "function" then error("the root has no processEvent") end
      root.processEvent = function(self, event, ...)
        pcall(input.log, "root", event)
        return original(self, event, ...)
      end
    end)
    log_line("input: root " .. (succeeded and "hooked" or ("not hooked: " .. tostring(error_message))))
    succeeded, error_message = pcall(function()
      local element = get_field(rawget(_G, "LUI"), "UIElement")
      local original = element.processEvent
      if type(original) ~= "function" then error("UIElement has no processEvent") end
      element.processEvent = function(self, event, ...)
        pcall(input.log, "widget", event)
        return original(self, event, ...)
      end
    end)
    log_line("input: widgets " .. (succeeded and "hooked" or ("not hooked: " .. tostring(error_message))))
    return true
  end

  ---------------------------------------------------------------------------
  -- The game's own game tabs (setting 7)
  ---------------------------------------------------------------------------
  local game_tabs = rawget(_G, "UiInspectorGameTabs") or {}
  rawset(_G, "UiInspectorGameTabs", game_tabs)
  local switch_answers_seen = {}

  -- The game's Lua has debug.traceback but no debug.getinfo: the first place in
  -- the traceback that is not this file and not the game's C code.
  local function asking_file()
    local succeeded, trace = pcall(debug.traceback, "", 2)
    if not succeeded or type(trace) ~= "string" then return "?" end
    for place in trace:gmatch("[^\n]+") do
      place = place:gsub("^%s+", "")
      if place ~= "" and not place:find("ui_inspector", 1, true) and not place:find("stack traceback", 1, true)
        and not place:find("[C]", 1, true) then
        return (place:match("^(.-:%d+):") or place:sub(1, 60))
      end
    end
    return "?"
  end

  -- On the weapon list the row shows BO7 / BO6 / MW3 only while this flag is on;
  -- the game turns it off for Zombies. With FORCE_GAME_TABS it is turned on again
  -- for controller 0 whenever it is off. The row also needs the picker mode below
  -- to be the "weapon list" one; both are logged.
  local WEAPON_TABS_MODEL = { "0x08a94a07b5502cf8", "0x41cbd901b87fabb6", "0xf5e2f4190ce482de", "0x8c58f68f1b37dd22" }
  local SEVERAL_GAMES_FLAG = "0xab55c08417b4a338"
  local PICKER_MODE = "0xad24d66cac2db1e8"
  local flag_lines_seen = {}

  local function log_flag_once(line)
    if flag_lines_seen[line] then return end
    flag_lines_seen[line] = true
    log_line("game tabs: " .. line)
  end

  local function keep_several_games_flag_on()
    local model = rawget(_G, "_DataSources")
    for _, name in ipairs(WEAPON_TABS_MODEL) do model = get_field(model, name) end
    local flag, mode = get_field(model, SEVERAL_GAMES_FLAG), get_field(model, PICKER_MODE)
    if flag == nil then return end
    local menu = tostring(menu_on_top)
    local _, value = pcall(function() return flag:GetValue(0) end)
    local _, mode_value = pcall(function() return mode:GetValue(0) end)
    log_flag_once("several-games flag " .. tostring(value) .. ", picker mode " .. tostring(mode_value) .. ", menu " .. menu)
    if FORCE_GAME_TABS and value ~= true then
      local succeeded, error_message = pcall(function() flag:SetValue(0, true) end)
      log_flag_once("several-games flag set yes, menu " .. menu .. (succeeded and "" or (": " .. tostring(error_message))))
    end
  end

  local function is_operator_screen_file(file)
    for _, name in ipairs(OPERATOR_SCREEN_FILES) do
      if file:lower():find(name, 1, true) then return true end
    end
    return false
  end

  local function log_switch_answer(switch_name, file, answer, forced)
    local line = switch_name .. " asked by " .. file .. ": game says " .. tostring(answer) .. (forced and ", made yes" or "")
    if switch_answers_seen[line] then return end
    switch_answers_seen[line] = true
    log_line("game tabs: " .. line)
  end

  -- Wraps one switch; makes_yes(file) says when to answer yes. Passes everything
  -- else on unchanged.
  local function wrap_switch(module_name, hash_text, switch_name, makes_yes)
    local module = rawget(_G, module_name)
    local key = to_hash(hash_text)
    if type(module) ~= "table" or key == nil then return false end
    local original = rawget(module, key)
    if type(original) ~= "function" then return false end
    module[key] = function(...)
      local file = asking_file()
      local answers = (function(...) return { count = select("#", ...), ... } end)(original(...))
      local forced = FORCE_GAME_TABS and not answers[1] and makes_yes(file)
      if LOG_GAME_TAB_SWITCHES then pcall(log_switch_answer, switch_name, file, answers[1], forced) end
      if forced then answers[1] = true end
      return unpack(answers, 1, math.max(answers.count, 1))
    end
    log_line("game tabs: " .. switch_name .. " hooked" .. (FORCE_GAME_TABS and ", forced on" or ""))
    return true
  end

  local function hook_game_tabs()
    if not game_tabs.tab_row then
      game_tabs.tab_row = wrap_switch("LOADOUT", TAB_ROW_SWITCH, "tab row", function() return true end)
    end
    if not game_tabs.project_filter then
      game_tabs.project_filter = wrap_switch("CONDITIONS", PROJECT_FILTER_SWITCH, "operator filter", is_operator_screen_file)
    end
    return game_tabs.tab_row and game_tabs.project_filter
  end

  ---------------------------------------------------------------------------
  -- Start
  ---------------------------------------------------------------------------
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local hooked, last_weapon, waited_after_switch_ms, waited_ms = false, nil, nil, 0
  local list_reads_hooked, waited_after_menu_ms = false, nil
  local game_tabs_hooked = false

  local function check_again()
    local succeeded, error_message = pcall(function()
      if not hooked and (#FOLLOW_WIDGETS > 0 or LOG_BUILT_WIDGETS) then hooked = hook_widget_builder() end
      if LOG_BUILT_WIDGETS then log_waiting_built() end
      if LOG_WEAPON_LIST_READS and not list_reads_hooked then list_reads_hooked = hook_list_reads() end
      if menu_changed() and SNAPSHOT_ON_MENU_CHANGE then waited_after_menu_ms = 0 end
      if waited_after_menu_ms ~= nil then
        waited_after_menu_ms = waited_after_menu_ms + CHECK_EVERY_MS
        if waited_after_menu_ms >= WAIT_AFTER_MENU_MS then
          waited_after_menu_ms = nil
          snapshot("menu on top")
        end
      end
      if LOG_WEAPON_GRID then log_weapon_grid() end
      clock_ms = clock_ms + CHECK_EVERY_MS
      if LOG_INPUT then hook_input() end
      if (LOG_GAME_TAB_SWITCHES or FORCE_GAME_TABS) and not game_tabs_hooked then game_tabs_hooked = hook_game_tabs() end
      if LOG_GAME_TAB_SWITCHES or FORCE_GAME_TABS then keep_several_games_flag_on() end
      if waited_after_followed_ms ~= nil then
        waited_after_followed_ms = waited_after_followed_ms + CHECK_EVERY_MS
        if waited_after_followed_ms >= 2000 then
          waited_after_followed_ms = nil
          followed_snapshots = followed_snapshots + 1
          snapshot("followed widget built")
          log_line("=== above the newest followed widget:")
          log_parents(newest_followed)
        end
      end
      if SNAPSHOT_ON_WEAPON_SWITCH then
        local weapon = current_weapon_name()
        if weapon ~= nil and weapon ~= last_weapon then
          last_weapon = weapon
          waited_after_switch_ms = 0
        elseif waited_after_switch_ms ~= nil then
          waited_after_switch_ms = waited_after_switch_ms + CHECK_EVERY_MS
          if waited_after_switch_ms >= WAIT_AFTER_SWITCH_MS then
            waited_after_switch_ms = nil
            snapshot("weapon switch")
          end
        end
      end
      if SNAPSHOT_EVERY_SECONDS > 0 then
        waited_ms = waited_ms + CHECK_EVERY_MS
        if waited_ms >= SNAPSHOT_EVERY_SECONDS * 1000 then
          waited_ms = 0
          snapshot("every " .. SNAPSHOT_EVERY_SECONDS .. " s")
        end
      end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  log_line(string.format("ready: region %d,%d to %d,%d, weapon switch %s, every %s s, %d followed, built widgets %s, menus %s (texts %s), weapon grid %s, list reads %s",
    REGION.left, REGION.top, REGION.right, REGION.bottom, tostring(SNAPSHOT_ON_WEAPON_SWITCH), tostring(SNAPSHOT_EVERY_SECONDS),
    #FOLLOW_WIDGETS, tostring(LOG_BUILT_WIDGETS), tostring(SNAPSHOT_ON_MENU_CHANGE), tostring(TEXT_PARTS_ONLY),
    tostring(LOG_WEAPON_GRID), tostring(LOG_WEAPON_LIST_READS)) .. ", input " .. tostring(LOG_INPUT) .. ", game tabs " .. tostring(LOG_GAME_TAB_SWITCHES) .. (FORCE_GAME_TABS and " forced" or ""))
  check_again()
end
