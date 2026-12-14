-- Cursed Starting Loadout: the title "Level I Armor Vest".
--
-- The game has the titles "Level II Armor Vest" and "Level III Armor Vest", but
-- no "Level I". While you own no vest, our script (scripts/
-- cursed_starting_loadout_armor.gsc) gives the armor wall buy the text of the
-- level 1 vest pickup, "Armor Vest: Lv1.". This file then writes the game's own
-- level 2 title, with "II" changed to "I", on the purchase prompt.
-- If anything fails, the prompt simply keeps saying "Armor Vest: Lv1.".
--
-- Words used here:
--   prompt         the box "buy this for ...", the widget PROMPT_WIDGET. Its part
--                  "text" is the title.
--   title source   the value behind that title:
--                  _DataSources.cg.hud.hints.interactiveObject.title. It holds the
--                  number (hash) of a text, so it is the same in every language.

do
  ---------------------------------------------------------------------------
  -- Names the game uses
  ---------------------------------------------------------------------------
  local PROMPT_WIDGET = "zminteractiveobjectbutton"
  local TITLE_SOURCE_PATH = { "cg", "hud", "hints", "interactiveObject", "title" }
  local LEVEL_1_PICKUP_TITLE = "xhash: #x428a00f3964145e2f"   -- the text shared_hintstrings/armor_vest_lv1_pickup
  local LEVEL_2_TITLE_TEXT = "shared_hintstrings/wallbuy_armor_hint_level_ii"

  ---------------------------------------------------------------------------
  -- Timings
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 50              -- short, so the pickup text is hardly seen
  local CONTROLLER = 0                   -- the first player on this PC

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedStartingLoadoutArmorTitle")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    title_widget = nil,                  -- the title on the newest purchase prompt
    logged = {},                         -- lines we only want once in the log
  }
  rawset(_G, "CursedStartingLoadoutArmorTitle", state)

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  local function log_once(message)
    if state.logged[message] then return end
    local menu_log = rawget(_G, "CursedStartingLoadoutMenuLog")
    if menu_log == nil then return end
    state.logged[message] = true
    menu_log.add_line(message)
  end

  local function to_hash(name)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local succeeded, hash = pcall(xhash, name)
    if succeeded then return hash end
    return nil
  end

  -- Reading a field a game object does not have can throw an error. Fields can
  -- be stored under their name or its hash, so try both.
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

  -- object:method(...), or nil when that fails.
  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local succeeded, result = pcall(method, object, ...)
    if succeeded then return result end
    return nil
  end

  -- Widget names arrive as text or as a hash. Equal hashes read the same as text.
  local function is_name(value, name)
    return value ~= nil and (tostring(value) == name or tostring(value) == tostring(to_hash(name)))
  end

  -- Keep every value a function returned, even trailing nils.
  local function keep_all_results(...) return { count = select("#", ...), ... } end

  ---------------------------------------------------------------------------
  -- 1. Catch the purchase prompt when the game builds it. Every widget built by
  -- name goes through MenuBuilder.BuildRegisteredType.
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build

  local function hook_widget_builder()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then original_build = nil; return end
    our_build = function(widget_name, ...)
      local results = keep_all_results(original_build(widget_name, ...))
      if state.active and is_name(widget_name, PROMPT_WIDGET) then
        state.title_widget = get_field(results[1], "text")
        log_once("purchase prompt found, title part: " .. tostring(state.title_widget ~= nil))
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
  end

  ---------------------------------------------------------------------------
  -- 2. Write the title
  ---------------------------------------------------------------------------
  local function read_title_source()
    local source = rawget(_G, "_DataSources")
    for _, name in ipairs(TITLE_SOURCE_PATH) do source = get_field(source, name) end
    return call_method(source, "GetValue", CONTROLLER)
  end

  -- "Level I Armor Vest" in the player's language, or nil when that language
  -- does not write level 2 as "II".
  local function make_level_1_title()
    local localize = get_field(rawget(_G, "Engine"), "Localize")
    if type(localize) ~= "function" then return nil end
    local succeeded, level_2_title = pcall(localize, LEVEL_2_TITLE_TEXT)
    if not succeeded or type(level_2_title) ~= "string" then return nil end
    local level_1_title, changes = level_2_title:gsub("II", "I", 1)
    if changes == 0 then return nil end
    return level_1_title
  end

  local function show_level_1_title()
    if state.title_widget == nil then return end
    if tostring(read_title_source()) ~= LEVEL_1_PICKUP_TITLE then return end
    local level_1_title = make_level_1_title()
    if level_1_title == nil then log_once("no Level I title in this language"); return end
    if call_method(state.title_widget, "getText") == level_1_title then return end
    call_method(state.title_widget, "setText", level_1_title)
    log_once("armor title is now: " .. level_1_title)
  end

  ---------------------------------------------------------------------------
  -- Start, and undo (used when this file is loaded again)
  ---------------------------------------------------------------------------
  function state.stop()
    state.active = false
    if our_build ~= nil and menu_builder.BuildRegisteredType == our_build then
      menu_builder.BuildRegisteredType = original_build
    end
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)

  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(function()
      if original_build == nil then hook_widget_builder() end    -- MenuBuilder may come later than this file
      show_level_1_title()
    end)
    if not succeeded then log_once("ERROR in the armor title: " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
