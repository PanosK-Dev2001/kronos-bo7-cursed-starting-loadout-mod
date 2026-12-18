-- Cursed Vanilla Plus: the CVP SETTINGS box in the Zombies lobby (2026-12-18).
--
-- In the empty space above SELECT MATCH, on the PLAY tab, with a switch:
--   ARMOR IN STANDARD   standard and Survival matches start without an armor vest,
--                       as the Cursed modes do.
-- A click on it changes it. OFF until the player turns it on, then remembered.
-- TEST BUILD: the match only writes the switch to its log, the armor does not change yet.
--
-- Where it is remembered: in the settings Kronos keeps its BO6 Zombie Builds in
-- (kronos_bo6_zmb, kronos_bo6_zmb1 .. 39), as an entry of our own, "cvpnoarmor=1".
-- Kronos saves them to a file at every change and loads them when the game starts,
-- in the menus already. It keeps entries it does not know, and its match script only
-- reads those of BO6 weapons. (Its other saved setting, kronos_bo6_var, is nearly
-- full, and Kronos throws entries out of it to make room.)
-- The match gets the switch in two ways, until the test shows which one works: from
-- that entry, and from the dvar MATCH_DVAR. A dvar is a named value of the game that
-- both scripts and menu files can read.
--
-- The hook on the game function is in cursed_vanilla_plus_menu_fix_runner_post.lua.
-- Log lines "[cvp] lobby settings: ..." in cod25\poi_reg.log.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local TITLE = "CVP SETTINGS"
  -- entry: the name it is remembered under. match_dvar: what the match reads.
  local SWITCHES = {
    { text = "ARMOR IN STANDARD", entry = "cvpnoarmor", match_dvar = "cvp_start_without_armor" },
  }
  -- The box's place on the PLAY tab, which is 1920 wide and 1080 high. SELECT MATCH
  -- is at 90 to 520, from 857 down, with small decorations from about 820. There is
  -- room for a second row.
  local BOX_PLACE = { left = 90, top = 700, width = 430 }
  local TITLE_HEIGHT, ROW_HEIGHT, ROW_GAP = 24, 36, 6
  local TITLE_SIZE, ROW_TEXT_SIZE = 18, 20
  local TEXT_MARGIN = 12
  -- Red, green and blue, from 0 to 1.
  local ROW_COLOR, ROW_ALPHA = { r = 0.1, g = 0.11, b = 0.14 }, 0.85
  local TEXT_COLOR = { r = 1, g = 1, b = 1 }
  local ON_COLOR = { r = 0.18, g = 0.84, b = 1 }
  local OFF_COLOR = { r = 0.55, g = 0.57, b = 0.62 }
  local CHECK_EVERY_MS = 500
  local MAX_LOG_LINES = 60

  ---------------------------------------------------------------------------
  -- Names of the game and of Kronos
  ---------------------------------------------------------------------------
  local PLAY_TAB_WIDGET = "0x7b4082f076a1aac5"     -- ZMPlayMenu: the PLAY tab of the Zombies lobby
  -- The event a widget that handles the mouse gets when a click ends; its field
  -- "inside" says whether the pointer was over the widget.
  local CLICK_EVENT = "0xe6b5f268c17d0d24"
  local STORE_NAME, STORE_COUNT = "kronos_bo6_zmb", 40

  -- One table for every copy of this file: a copy loaded again takes over.
  local lobby = rawget(_G, "CursedVanillaPlusLobbySettings") or {}
  rawset(_G, "CursedVanillaPlusLobbySettings", lobby)
  lobby.copy = (lobby.copy or 0) + 1
  local this_copy = lobby.copy

  local log_lines = 0
  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or log_lines >= MAX_LOG_LINES then return end
    log_lines = log_lines + 1
    menu_log.add_line("lobby settings: " .. message)
  end

  ---------------------------------------------------------------------------
  -- Reading and writing dvars
  ---------------------------------------------------------------------------
  local dvar_hashes = {}
  local function dvar_hash(name)
    if dvar_hashes[name] == nil then
      local make_hash = rawget(_G, "xhashdvar") or rawget(_G, "CLUA").PushXHashDvar
      dvar_hashes[name] = make_hash(name)
    end
    return dvar_hashes[name]
  end

  local function read_dvar(name)
    return tostring(rawget(_G, "Dvar").GetDvarString(dvar_hash(name)) or "")
  end

  -- true when the game really took the value.
  local function write_dvar(name, value)
    rawget(_G, "Dvar").SetDvarString(dvar_hash(name), value)
    return read_dvar(name) == value
  end

  local function store_name(index) return index == 0 and STORE_NAME or STORE_NAME .. index end

  ---------------------------------------------------------------------------
  -- The remembered switches
  ---------------------------------------------------------------------------
  -- Where an entry is: the number of the setting, its text split around the entry,
  -- and the value. nil when it was never written.
  local function find_entry(entry)
    for index = 0, STORE_COUNT - 1 do
      local text = ";" .. read_dvar(store_name(index))
      local start, stop, value = text:find(";" .. entry .. "=([^;]*);")
      if start ~= nil then return index, text:sub(2, start), text:sub(stop + 1), value end
    end
    return nil
  end

  local function is_on(switch)
    local _, _, _, value = find_entry(switch.entry)
    return value == "1"
  end

  -- Changes only our own entry. A new one goes into the last empty setting: never
  -- into one that may still be waiting for the builds from Kronos's file.
  local function remember(switch, on)
    local entry_text = switch.entry .. "=" .. (on and "1" or "0") .. ";"
    local index, before, after = find_entry(switch.entry)
    if index == nil then
      for empty = STORE_COUNT - 1, 0, -1 do
        if read_dvar(store_name(empty)) == "" then index, before, after = empty, "", "" break end
      end
    end
    if index == nil then return false, "no empty setting" end
    local written = write_dvar(store_name(index), before .. entry_text .. after)
    -- Kronos's menu code remembers the settings for a moment: tell it to read them again.
    local kronos = rawget(_G, "KronosBo6ZombieBuilds")
    if type(kronos) == "table" then kronos.stale = true end
    return written, "setting " .. index
  end

  local function tell_match(switch, on)
    return write_dvar(switch.match_dvar, on and "1" or "0")
  end

  ---------------------------------------------------------------------------
  -- The box
  ---------------------------------------------------------------------------
  local function new_text(parent, text, size, height, alignment, color)
    local label = LUI.UIText.new()
    local top = (height - size) / 2
    label:SetAnchorsAndPosition(0, 1, 0, 1, TEXT_MARGIN, BOX_PLACE.width - TEXT_MARGIN, top, top + size)
    pcall(function() label:SetFont(rawget(_G, "FONT_HANDLE").PrimaryBold) end)
    label:SetFontSize(size * (tonumber(rawget(_G, "_PT")) or 1))
    pcall(function() label:SetAlignment(LUI.Alignment[alignment]) end)
    label:SetRGB(color)
    label:setText(text)
    parent:addElement(label)
    return label
  end

  local function new_part(parent, top, height)
    local part = LUI.UIElement.new()
    part:SetAnchorsAndPosition(0, 1, 0, 1, 0, BOX_PLACE.width, top, top + height)
    parent:addElement(part)
    return part
  end

  local function show_state(row, on)
    if row.on == on then return end
    row.on = on
    row.state_text:setText(on and "ON" or "OFF")
    row.state_text:SetRGB(on and ON_COLOR or OFF_COLOR)
  end

  local function change_switch(row)
    local on = not is_on(row.switch)
    local remembered, where = remember(row.switch, on)
    local really_on = is_on(row.switch)      -- what was kept: the box and the match always agree
    local told = tell_match(row.switch, really_on)
    show_state(row, really_on)
    log_line(row.switch.text .. " clicked: " .. (on and "ON" or "OFF")
      .. ", remembered " .. tostring(remembered) .. " (" .. where .. "), match dvar " .. tostring(told))
  end

  local function build_row(box, number, switch)
    local widget = new_part(box, TITLE_HEIGHT + (number - 1) * (ROW_HEIGHT + ROW_GAP), ROW_HEIGHT)
    local background = LUI.UIImage.new()
    background:SetRGB(ROW_COLOR)
    background:SetAlpha(ROW_ALPHA)
    background:SetAnchorsAndPosition(0, 1, 0, 1, 0, BOX_PLACE.width, 0, ROW_HEIGHT)
    widget:addElement(background)
    new_text(widget, switch.text, ROW_TEXT_SIZE, ROW_HEIGHT, "Left", TEXT_COLOR)
    local row = { switch = switch, widget = widget }
    row.state_text = new_text(widget, "", ROW_TEXT_SIZE, ROW_HEIGHT, "Right", OFF_COLOR)
    -- Clicks: the menu only looks under the pointer for widgets on its list of
    -- "actionable" ones, so the row joins that list, as the BO7 / BO6 tabs do.
    widget:SetHandleMouse(true)
    local registered, why_not = pcall(function() widget:RegisterActionable() end)
    if not registered then log_line("ERROR: no clicks: " .. tostring(why_not)) end
    widget:registerEventHandler(rawget(_G, "CLUA").PushXHash(CLICK_EVENT), function(_, event)
      if type(event) ~= "table" or not event.inside then return end
      local succeeded, error_message = pcall(change_switch, row)
      if not succeeded then log_line("ERROR after a click: " .. tostring(error_message)) end
    end)
    return row
  end

  local function build_box(screen)
    local box = LUI.UIElement.new()
    local height = TITLE_HEIGHT + #SWITCHES * (ROW_HEIGHT + ROW_GAP)
    box:SetAnchorsAndPosition(0, 1, 0, 1, BOX_PLACE.left, BOX_PLACE.left + BOX_PLACE.width,
      BOX_PLACE.top, BOX_PLACE.top + height)
    screen:addElement(box)
    new_text(new_part(box, 0, TITLE_HEIGHT), TITLE, TITLE_SIZE, TITLE_HEIGHT, "Left", TEXT_COLOR)
    local rows = {}
    for number, switch in ipairs(SWITCHES) do rows[number] = build_row(box, number, switch) end
    return rows
  end

  ---------------------------------------------------------------------------
  -- Start: the hook, and a timer that builds the box and keeps it right
  ---------------------------------------------------------------------------
  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["lobby settings"] = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",   -- builds every widget of the game: (type, options) -> the widget
    only_for = PLAY_TAB_WIDGET,
    -- answers: the new PLAY tab. It is not in the menu yet, so the timer adds the box.
    change_answers = function(answers)
      lobby.screen, lobby.rows, lobby.broken = answers[1], nil, false
    end,
  }

  local function check_lobby()
    local screen = lobby.screen
    if screen == nil or lobby.broken or screen:getParent() == nil then return end
    if lobby.rows == nil then
      lobby.broken = true                    -- stays so if building fails: never two boxes
      lobby.rows = build_box(screen)
      lobby.broken = false
      for _, row in ipairs(lobby.rows) do
        local index, _, _, value = find_entry(row.switch.entry)
        log_line("box shown, " .. row.switch.text .. " remembered as " .. tostring(value)
          .. (index and " (setting " .. index .. ")" or ""))
      end
    end
    for _, row in ipairs(lobby.rows) do
      local on = is_on(row.switch)
      if row.on ~= on then tell_match(row.switch, on) end
      show_state(row, on)
    end
  end

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if lobby.copy ~= this_copy then return end
    local succeeded, error_message = pcall(check_lobby)
    if not succeeded then log_line("ERROR: " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
