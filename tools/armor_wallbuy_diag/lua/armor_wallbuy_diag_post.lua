-- Armor Wall Buy diagnostic, the screen part.
--
-- The game has the titles "Level II Armor Vest" and "Level III Armor Vest", but
-- no "Level I". While you own no vest, the GSC part gives the wall the text of
-- the vest pickup ("Armor Vest: Lv1."). This file replaces that title on the
-- screen with the game's own level 2 title, with "II" changed to "I".
--
-- Where the title lives: _DataSources.cg.hud.hints.interactiveObject.title, the
-- value behind the purchase prompt (a "data source": the HUD shows what it holds).
--
-- Writes lines starting with "[awd]" to Kronos's log, cod25\poi_reg.log.

do
  local LEVEL_1_PICKUP_TEXT = "shared_hintstrings/armor_vest_lv1_pickup"
  local LEVEL_2_TITLE_TEXT = "shared_hintstrings/wallbuy_armor_hint_level_ii"
  local CHECK_EVERY_MS = 50
  local MAX_LOGGED_TITLES = 15
  local CONTROLLER = 0

  -- If this file runs again (UI reload), the old copy stops.
  local previous_copy = rawget(_G, "ArmorWallbuyDiag")
  if type(previous_copy) == "table" then previous_copy.active = false end
  local state = { active = true, logged_titles = {}, logged_title_count = 0, replaced_before = false }
  rawset(_G, "ArmorWallbuyDiag", state)

  local function log_line(message)
    pcall(function() rawget(_G, "KRONOS").log("[awd] " .. tostring(message)) end)
  end

  -- Reading a field a game object does not have can throw an error. Names can
  -- be stored as text or as a hash, so try both.
  local function get_field(object, name)
    if object == nil then return nil end
    local succeeded, value = pcall(function() return object[name] end)
    if succeeded and value ~= nil then return value end
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    succeeded, value = pcall(function() return object[xhash(name)] end)
    if succeeded then return value end
    return nil
  end

  local function find_title_source()
    local source = rawget(_G, "_DataSources")
    for _, name in ipairs({ "cg", "hud", "hints", "interactiveObject", "title" }) do
      source = get_field(source, name)
    end
    return source
  end

  -- Game texts carry invisible marker characters; leave them out to compare.
  local function without_markers(text) return (text:gsub("%c", "")) end

  local function translate(text_name)
    local localize = get_field(rawget(_G, "Engine"), "Localize")
    if type(localize) ~= "function" then return nil end
    local succeeded, text = pcall(localize, text_name)
    if succeeded and type(text) == "string" and text ~= "" and text ~= text_name then return text end
    return nil
  end

  local function log_new_title(title)
    if state.logged_titles[title] or state.logged_title_count >= MAX_LOGGED_TITLES then return end
    state.logged_titles[title] = true
    state.logged_title_count = state.logged_title_count + 1
    log_line("title on screen: '" .. without_markers(title) .. "'")
  end

  local function replace_level_1_title()
    local source = find_title_source()
    local get_value, set_value = get_field(source, "GetValue"), get_field(source, "SetValue")
    if type(get_value) ~= "function" or type(set_value) ~= "function" then return end
    local succeeded, title = pcall(get_value, source, CONTROLLER)
    if not succeeded or title == nil or title == "" then return end
    if type(title) ~= "string" then
      if not state.logged_title_type then
        state.logged_title_type = true
        log_line("title is not text but " .. type(title) .. ": " .. tostring(title))
      end
      return
    end
    log_new_title(title)

    local pickup_title = translate(LEVEL_1_PICKUP_TEXT)
    local level_2_title = translate(LEVEL_2_TITLE_TEXT)
    if pickup_title == nil or level_2_title == nil then return end
    if without_markers(title) ~= without_markers(pickup_title) then return end

    local level_1_title = level_2_title:gsub("II", "I", 1)
    local was_set, error_message = pcall(set_value, source, CONTROLLER, level_1_title)
    if not state.replaced_before then
      state.replaced_before = true
      log_line("title replaced with '" .. without_markers(level_1_title) .. "': " .. tostring(was_set) .. " " .. tostring(error_message))
    end
  end

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(replace_level_1_title)
    if not succeeded and not state.logged_error then
      state.logged_error = true
      log_line("ERROR: " .. tostring(error_message))
    end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  log_line("screen part ready; level 1 pickup text: " .. tostring(translate(LEVEL_1_PICKUP_TEXT)) .. ", level 2 title: " .. tostring(translate(LEVEL_2_TITLE_TEXT)))
  check_again()
end
