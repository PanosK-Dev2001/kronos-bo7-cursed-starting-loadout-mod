-- Armor Wall Buy diagnostic, the screen part.
--
-- The game has the titles "Level II Armor Vest" and "Level III Armor Vest", but
-- no "Level I". While you own no vest, the GSC part gives the wall the text of
-- the vest pickup ("Armor Vest: Lv1."). This file then writes the game's own
-- level 2 title, with "II" changed to "I", on the purchase prompt.
--
-- What we look at:
--   the title source   _DataSources.cg.hud.hints.interactiveObject.title, the
--                      value behind the prompt. In a match it is NOT text but a
--                      hash (a number made from the text's name), which is why
--                      0.6 never replaced anything.
--   the prompt         the widget "zminteractiveobjectbutton"; its part "text"
--                      is the title you see. We only change what it shows.
--
-- Writes lines starting with "[awd]" to Kronos's log, cod25\poi_reg.log.

do
  local LEVEL_1_PICKUP_TEXT = "shared_hintstrings/armor_vest_lv1_pickup"
  local LEVEL_2_TITLE_TEXT = "shared_hintstrings/wallbuy_armor_hint_level_ii"
  local PROMPT_WIDGET = "zminteractiveobjectbutton"
  local CHECK_EVERY_MS = 50
  local CHECKS_BETWEEN_SEARCHES = 20     -- look for the prompt once a second
  local MAX_WIDGETS_TO_SEARCH = 4000
  local MAX_LOGGED_TITLES = 25
  local CONTROLLER = 0

  -- If this file runs again (UI reload), the old copy stops.
  local previous_copy = rawget(_G, "ArmorWallbuyDiag")
  if type(previous_copy) == "table" then previous_copy.active = false end
  local state = {
    active = true,
    logged = {},                         -- lines already written once
    logged_title_count = 0,
    prompt = nil,                        -- the prompt widget, once found
    checks_until_search = 0,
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
  -- The prompt on the screen
  ---------------------------------------------------------------------------
  local function find_prompt()
    if state.prompt ~= nil then
      if call_method(state.prompt, "getParent") ~= nil then return state.prompt end
      state.prompt = nil                 -- that screen is gone
    end
    state.checks_until_search = state.checks_until_search - 1
    if state.checks_until_search > 0 then return nil end
    state.checks_until_search = CHECKS_BETWEEN_SEARCHES

    local get_player_root = get_field(get_field(LUI, "UIRoot"), "GetRootForControllerIndex")
    local succeeded, root = false, nil
    if type(get_player_root) == "function" then succeeded, root = pcall(get_player_root, CONTROLLER) end
    if not succeeded or root == nil then root = LUI.GetRoot() end

    local prompt_hash = to_hash(PROMPT_WIDGET)
    local to_search, position = { root }, 1
    while to_search[position] ~= nil and position <= MAX_WIDGETS_TO_SEARCH do
      local widget = to_search[position]
      local id = get_field(widget, "id")
      if id ~= nil and (id == PROMPT_WIDGET or id == prompt_hash) then
        state.prompt = widget
        log_line("prompt found after " .. position .. " widgets")
        return widget
      end
      local child = call_method(widget, "getFirstChild")
      while child ~= nil do
        to_search[#to_search + 1] = child
        child = call_method(child, "getNextSibling")
      end
      position = position + 1
    end
    return nil
  end

  -- Is the wall's title the level 1 text? Ask the source first, by name hash;
  -- if hashes of texts are another kind of value, the shown text decides.
  local function is_level_1_title(source_title, shown_text, pickup_text)
    if source_title ~= nil and source_title == to_hash(LEVEL_1_PICKUP_TEXT) then return true end
    if type(source_title) == "string" and plain(source_title) == plain(pickup_text) then return true end
    return type(shown_text) == "string" and plain(shown_text) == plain(pickup_text)
  end

  local function show_level_1_title()
    local prompt = find_prompt()
    local title_widget = get_field(prompt, "text")
    if title_widget == nil then return end

    local source_title = read_title_source()
    local shown_text = call_method(title_widget, "getText")
    local description = "title source=" .. tostring(source_title) .. " (" .. type(source_title) .. "), shown=" .. tostring(shown_text)
    if not state.logged[description] and state.logged_title_count < MAX_LOGGED_TITLES then
      state.logged_title_count = state.logged_title_count + 1
      log_once(description)
    end

    local pickup_text, level_2_title = translate(LEVEL_1_PICKUP_TEXT), translate(LEVEL_2_TITLE_TEXT)
    if pickup_text == nil or level_2_title == nil then return end
    if not is_level_1_title(source_title, shown_text, pickup_text) then return end
    local level_1_title = level_2_title:gsub("II", "I", 1)
    if shown_text == level_1_title then return end
    call_method(title_widget, "setText", level_1_title)
    log_once("title replaced with " .. level_1_title)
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
  log_line("screen part 0.7 ready; hash of the level 1 text: " .. tostring(to_hash(LEVEL_1_PICKUP_TEXT)))
  check_again()
end
