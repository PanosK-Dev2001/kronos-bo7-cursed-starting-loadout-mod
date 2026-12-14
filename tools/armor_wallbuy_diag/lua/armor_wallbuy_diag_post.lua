-- Armor Wall Buy diagnostic, the screen part.
--
-- PAUSED since 0.9 (2026-12-14): this file changes nothing on the screen. To
-- switch it on again, remove the "-- PAUSED: " in front of the two lines at the
-- end of this file.
--
-- The game has the titles "Level II Armor Vest" and "Level III Armor Vest", but
-- no "Level I". While you own no vest, the GSC part gives the wall the text of
-- the vest pickup ("Armor Vest: Lv1."). This file then writes the game's own
-- level 2 title, with "II" changed to "I", on the purchase prompt.
--
-- What we look at:
--   the title source   _DataSources.cg.hud.hints.interactiveObject.title, the
--                      value behind the prompt. In a match it is a hash (a number
--                      made from the text's name), not text.
--   the title widget   the piece of the screen that shows it. 0.7 searched for
--                      the prompt "zminteractiveobjectbutton" and never found it.
--                      Now we catch the prompt when the game builds it, and else
--                      search the screen for the text "Armor Vest: Lv1." itself.
--
-- Writes lines starting with "[awd]" to Kronos's log, cod25\poi_reg.log.

do
  local LEVEL_1_PICKUP_TEXT = "shared_hintstrings/armor_vest_lv1_pickup"
  local LEVEL_2_TITLE_TEXT = "shared_hintstrings/wallbuy_armor_hint_level_ii"
  local PROMPT_WIDGET = "zminteractiveobjectbutton"
  local CHECK_EVERY_MS = 50
  local CHECKS_BETWEEN_SEARCHES = 20     -- search at most once a second
  local MAX_SEARCHES = 30                -- then give up: a search costs time
  local MAX_WIDGETS_TO_SEARCH = 20000
  local MAX_LOGGED_TITLES = 25
  local CONTROLLER = 0
  local NO_TITLE = "xhash: #x40"         -- what the title source holds without a prompt (0.6 log)

  -- If this file runs again (UI reload), the old copy stops.
  local previous_copy = rawget(_G, "ArmorWallbuyDiag")
  if type(previous_copy) == "table" then previous_copy.active = false end
  local state = {
    active = true,
    logged = {},                         -- lines already written once
    logged_title_count = 0,
    title_widget = nil,                  -- once found
    checks_until_search = 0,
    searches = 0,
  }
  rawset(_G, "ArmorWallbuyDiag", state)

  local function log_line(message)
    pcall(function() rawget(_G, "KRONOS").log("[awd] " .. tostring(message)) end)
  end

  local function log_once(message)
    if state.logged[message] then return end
    state.logged[message] = true
    log_line(message)
  end

  local function to_hash(name)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local succeeded, hash = pcall(xhash, name)
    if succeeded then return hash end
    return nil
  end

  -- Reading a field a game object does not have can throw an error. Names can
  -- be stored as text or as a hash, so try both.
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

  local function read_title_source()
    local source = rawget(_G, "_DataSources")
    for _, name in ipairs({ "cg", "hud", "hints", "interactiveObject", "title" }) do
      source = get_field(source, name)
    end
    return call_method(source, "GetValue", CONTROLLER)
  end

  local function translate(text_name)
    local localize = get_field(rawget(_G, "Engine"), "Localize")
    if type(localize) ~= "function" then return nil end
    local succeeded, text = pcall(localize, text_name)
    if succeeded and type(text) == "string" and text ~= "" and text ~= text_name then return text end
    return nil
  end

  -- Game texts carry style codes: "^" plus one character. Leave them (and
  -- invisible characters) out to compare, and ignore upper and lower case.
  local function plain(text) return (text:gsub("%^.", ""):gsub("%c", ""):lower()) end

  ---------------------------------------------------------------------------
  -- Finding the title on the screen
  ---------------------------------------------------------------------------
  -- Names arrive as text or as a hash. Two equal hashes look the same as text.
  local function is_name(value, name)
    return value ~= nil and (tostring(value) == name or tostring(value) == tostring(to_hash(name)))
  end

  -- Every widget the game builds by name goes through this function.
  local function catch_prompt_when_built()
    local menu_builder = rawget(_G, "MenuBuilder")
    local original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then log_line("BuildRegisteredType not found"); return end
    menu_builder.BuildRegisteredType = function(widget_name, ...)
      local widget, second, third = original_build(widget_name, ...)
      if state.active and widget ~= nil and is_name(widget_name, PROMPT_WIDGET) then
        state.title_widget = get_field(widget, "text")
        log_line("prompt built, title widget: " .. tostring(state.title_widget ~= nil))
      end
      return widget, second, third
    end
  end

  -- The title widget: part "text" of the prompt, or any widget showing the text.
  local function find_title_below(root, pickup_text)
    local to_search, position = { root }, 1
    while to_search[position] ~= nil and position <= MAX_WIDGETS_TO_SEARCH do
      local widget = to_search[position]
      if is_name(get_field(widget, "id"), PROMPT_WIDGET) and get_field(widget, "text") ~= nil then
        return get_field(widget, "text"), "by name", position
      end
      local shown_text = call_method(widget, "getText")
      if type(shown_text) == "string" and plain(shown_text) == plain(pickup_text) then
        return widget, "by its text", position
      end
      local child = call_method(widget, "getFirstChild")
      while child ~= nil do
        to_search[#to_search + 1] = child
        child = call_method(child, "getNextSibling")
      end
      position = position + 1
    end
    return nil, "not found", position - 1
  end

  local function find_title_widget(pickup_text)
    if state.title_widget ~= nil then
      if call_method(state.title_widget, "getParent") ~= nil then return state.title_widget end
      state.title_widget = nil           -- that screen is gone
    end
    state.checks_until_search = state.checks_until_search - 1
    if state.checks_until_search > 0 or state.searches >= MAX_SEARCHES then return nil end
    state.checks_until_search = CHECKS_BETWEEN_SEARCHES
    state.searches = state.searches + 1

    local roots = { main = LUI.GetRoot() }
    local get_player_root = get_field(get_field(LUI, "UIRoot"), "GetRootForControllerIndex")
    if type(get_player_root) == "function" then
      local succeeded, player_root = pcall(get_player_root, CONTROLLER)
      if succeeded then roots.player = player_root end
    end
    for root_name, root in pairs(roots) do
      local title_widget, how, searched = find_title_below(root, pickup_text)
      log_line("search " .. state.searches .. ", " .. root_name .. " root: " .. how .. ", widgets=" .. searched)
      if title_widget ~= nil then
        state.title_widget = title_widget
        return title_widget
      end
    end
    return nil
  end

  local function show_level_1_title()
    local source_title = read_title_source()
    local description = "title source=" .. tostring(source_title) .. " (" .. type(source_title) .. ")"
    if not state.logged[description] and state.logged_title_count < MAX_LOGGED_TITLES then
      state.logged_title_count = state.logged_title_count + 1
      log_once(description)
    end
    local source_text = tostring(source_title)
    if source_title == nil or source_text == "" or source_text == NO_TITLE then return end

    local pickup_text, level_2_title = translate(LEVEL_1_PICKUP_TEXT), translate(LEVEL_2_TITLE_TEXT)
    if pickup_text == nil or level_2_title == nil then log_once("texts could not be translated"); return end
    local title_widget = find_title_widget(pickup_text)
    if title_widget == nil then return end

    local level_1_title = level_2_title:gsub("II", "I", 1)
    local shown_text = call_method(title_widget, "getText")
    if shown_text == level_1_title then return end
    -- Two ways to know it is the level 1 title, in case one does not work.
    local is_level_1 = is_name(source_title, LEVEL_1_PICKUP_TEXT)
      or (type(shown_text) == "string" and plain(shown_text) == plain(pickup_text))
    if not is_level_1 then return end
    log_once("title was " .. tostring(shown_text) .. ", now " .. level_1_title)
    call_method(title_widget, "setText", level_1_title)
  end

  ---------------------------------------------------------------------------
  -- Start
  ---------------------------------------------------------------------------
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(show_level_1_title)
    if not succeeded then log_once("ERROR: " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  -- PAUSED: catch_prompt_when_built()
  log_line("screen part 0.9 loaded, PAUSED; hash of the level 1 text: " .. tostring(to_hash(LEVEL_1_PICKUP_TEXT)))
  -- PAUSED: check_again()
end
