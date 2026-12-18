-- Cursed Vanilla Plus: the CVP OPTIONS button in the Zombies lobby and its page (2026-12-18).
--
-- The button stands above SELECT MATCH on the PLAY tab, for mouse and controller (up
-- from SELECT MATCH). It opens the game's own settings screen with one page in it, ours,
-- with an on/off row for each option. To add an option, add a line to OPTION_ROWS.
-- Every option is off until the player turns it on, then remembered.
-- TEST BUILD: the HUD option does nothing yet.
--
-- How the page gets there: the settings screen asks the game for its list of pages, and
-- for the data of each row (name, description, kind, how to read and change it). While
-- the screen is being built after a press on our button, we add our page to the first
-- answer; and we answer the second for our rows. The screen is opened at our page and
-- without its list of pages, so the player only sees ours. The game draws the rest, as it does for Kronos's Debug Options.
--
-- Where an option is remembered: in the settings Kronos keeps its BO6 Zombie Builds in
-- (kronos_bo6_zmb, kronos_bo6_zmb1 .. 39), as an entry of our own, "cvpnoarmor=1".
-- Kronos saves them to a file at every change and loads them when the game starts,
-- in the menus already. It keeps entries it does not know, and its match script only
-- reads those of BO6 weapons. (Its other saved setting, kronos_bo6_var, is nearly
-- full, and Kronos throws entries out of it to make room.) The match reads the same
-- entry: the game refuses a new dvar made by a menu file (tested 2026-12-18). A dvar is
-- a named value of the game that both scripts and menu files can read.
-- For a moment after the game starts, and after a match, those settings are still empty:
-- Kronos has not read its file yet. Writing then could replace what the file has. So a
-- change made too early waits in shared.wanted, and the timer writes it once they are there.
--
-- The hooks on the game functions are in cursed_vanilla_plus_menu_fix_runner_post.lua.
-- Log lines "[cvp] cvp options: ..." in cod25\poi_reg.log.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local BUTTON_TEXT, PAGE_TITLE = "CVP OPTIONS", "CVP OPTIONS"
  local ROWS_HEADING = "Standard and Survival matches"   -- above the rows; without one the game writes UNAVAILABLE
  -- id: any number no setting of the game has. entry: the name it is remembered under.
  local OPTION_ROWS = {
    { id = "0x6376700000000001", entry = "cvpnoarmor", name = "Cursed Armor Rework in Standard",
      description = "Standard and Survival matches start without an armor vest, and the armor wall sells level I, II and III, as in the Cursed modes. The Cursed modes always do this." },
    { id = "0x6376700000000002", entry = "cvphud", name = "Cursed HUD Rework in Standard",
      description = "Standard and Survival matches show the mod's HUD: the area name instead of the compass, the self-revive icon on the portrait, and the ammo count in the weapon circle. The Cursed modes always show it. Needs the Aetherium HUD theme." },
  }
  -- The button's place on the PLAY tab, which is 1920 wide and 1080 high. SELECT MATCH
  -- is at 90 to 520, from 857 down, with small decorations from about 820.
  local BUTTON_PLACE = { left = 90, top = 764, width = 430, height = 46 }
  local TEXT_SIZE, TEXT_MARGIN = 26, 12
  -- Red, green and blue, from 0 to 1.
  local BUTTON_COLOR, BUTTON_ALPHA = { r = 0.1, g = 0.11, b = 0.14 }, 0.85
  local TEXT_COLOR = { r = 1, g = 1, b = 1 }
  local SELECTED_TEXT_COLOR = { r = 0.18, g = 0.84, b = 1 }
  local CHECK_EVERY_MS = 500
  local MAX_CHECKS_TO_OPEN = 10                    -- 5 seconds for the page to open
  local CHECKS_UNTIL_NOTHING_SAVED = 10            -- settings still empty after 5 seconds in the lobby: the player has none
  local MAX_LOG_LINES = 80

  ---------------------------------------------------------------------------
  -- Names of the game and of Kronos
  ---------------------------------------------------------------------------
  local PLAY_TAB_WIDGET = "0x7b4082f076a1aac5"     -- ZMPlayMenu: the PLAY tab of the Zombies lobby
  local SELECT_MATCH = "0x7440db132e41f482"        -- the SELECT MATCH button, a field of that tab
  local BUTTON_WIDGET = "0xa1824a9a46f763c4"       -- MinimalButton: an empty button with the game's frame and sounds
  local SETTINGS_SCREEN = "0x62fef28ef5004504"     -- OptionsMenuLayout
  -- Events of a button.
  -- (0xb0a3c7cac3e03af5 is "got the focus", not "pressed": it opened the page on passing over.)
  local PRESSED_EVENT = "0xe7eefe998522ec88"
  local SELECTED_EVENT, LEFT_EVENT = "0x51573f49a6333a48", "0x3872fd384b8e9347"
  -- Functions. The first is in ACTIONS, the others are in OPTIONS.
  local OPEN_SETTINGS = "0x8ae007e284e3fc26"       -- (player, page id, by shortcut, without page list, refresh)
  local GET_PAGE_LIST = "0x8efe237d7efb0f68"       -- (player, pages to add) -> list of pages
  local GET_PAGES_BY_ID = "0x907ea00bf5887c1f"     -- the same pages -> page id to page
  local GET_PAGE = "0xfec7d49c20195a9e"            -- (player, page id) -> page; gives the title of the screen
  local GET_ROW = "0xe7686f7a9907efd8"             -- (row id) -> row data
  local GET_ROW_IF_ALLOWED = "0x9f6c4b08602983fb"  -- (row id, player) -> row data
  -- Fields of a page, of its groups and of a row.
  local FIELD_ID, FIELD_NAME = "0x08b72e07b55c3ac0", "0xc4bcadba8e631b86"
  local FIELD_LIST = "0xde7843f98867b161"
  local FIELD_LIST_FUNCTION = "0xae7778960a1afa85" -- page: the name of the OPTIONS function that gives its groups
  local FIELD_LOG_ID = "0x488ca93aa60dc466"
  local FIELD_ROW_ID = "0x7228576e3216368b"
  local FIELD_DESCRIPTION, FIELD_KIND = "0x0cc44970c8397929", "0xa79439ef7bfa9c2d"
  local FIELD_CHOICES, FIELD_DEFAULT = "0x4bc513f856980a8a", "0x1230e315819fab00"
  local FIELD_READ, FIELD_CHANGE = "0x7ce4fd9430e80cea", "0x6568640b035a56df"
  local OFF_CHOICE, ON_CHOICE = 1, 2               -- their places in the choices "Off", "On"
  -- Numbers of our own.
  local OUR_PAGE = "0x63767000000000ff"
  local OUR_LIST_FUNCTION = "0x63767000000000fe"
  -- What the settings screen remembers for the player. We put it back after our page,
  -- or the game's settings would open at the place our page was left.
  local REMEMBERED_BY_SCREEN = { "menuIndex", "selectedOption", "activeTabIndex", "activeSubTabIndexByTabIndex" }
  local STORE_NAME, STORE_COUNT = "kronos_bo6_zmb", 40

  -- One table for every copy of this file: a copy loaded again takes over.
  local shared = rawget(_G, "CursedVanillaPlusOptions") or {}
  rawset(_G, "CursedVanillaPlusOptions", shared)
  shared.copy = (shared.copy or 0) + 1
  shared.wanted = shared.wanted or {}              -- changes not written yet: entry -> "1" or "0"
  shared.lobby_checks = 0                          -- how often the timer saw the lobby
  local this_copy = shared.copy

  local log_lines = 0
  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or log_lines >= MAX_LOG_LINES then return end
    log_lines = log_lines + 1
    menu_log.add_line("cvp options: " .. message)
  end

  -- The game's own hash of a name. Ids of pages and rows are hashes of another kind.
  local function name_hash(name) return rawget(_G, "CLUA").PushXHash(name) end
  local function id_hash(id) return rawget(_G, "CLUA").PushXHashAsset(id) end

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
  -- The remembered options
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

  -- What the player chose last, also while it still waits to be written.
  local function is_on(option)
    local _, _, _, value = find_entry(option.entry)
    return (shared.wanted[option.entry] or value) == "1"
  end

  -- Kronos fills all its settings at once, so one with text in it is enough.
  local function are_settings_loaded()
    if shared.lobby_checks >= CHECKS_UNTIL_NOTHING_SAVED then return true end
    for index = 0, STORE_COUNT - 1 do
      if read_dvar(store_name(index)) ~= "" then return true end
    end
    return false
  end

  -- Changes only our own entry (value: "1" or "0"). A new one goes into the last empty setting.
  local function remember(option, value)
    local entry_text = option.entry .. "=" .. value .. ";"
    local index, before, after = find_entry(option.entry)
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

  -- Writes the changes that wait. Called at every change and by the timer.
  local function remember_wanted()
    if next(shared.wanted) == nil or not are_settings_loaded() then return end
    for _, option in ipairs(OPTION_ROWS) do
      local value = shared.wanted[option.entry]
      if value ~= nil then
        local written, where = remember(option, value)
        if written then
          shared.wanted[option.entry] = nil
          log_line(option.name .. " remembered as " .. value .. " (" .. where .. ")")
        elseif not shared.refused then
          shared.refused = true
          log_line("ERROR: " .. option.name .. " not remembered yet (" .. where .. "), trying again")
        end
      end
    end
  end

  -- For the log, once: what the options were when the settings had been loaded.
  local function log_loaded_options()
    if shared.logged_options or not are_settings_loaded() then return end
    shared.logged_options = true
    for _, option in ipairs(OPTION_ROWS) do
      local index, _, _, value = find_entry(option.entry)
      log_line("settings loaded, " .. option.name .. " was " .. tostring(value)
        .. (index and " (setting " .. index .. ")" or ""))
    end
  end

  ---------------------------------------------------------------------------
  -- Our page and its rows, in the form the settings screen wants
  ---------------------------------------------------------------------------
  -- Turns { [FIELD_...] = value } into a table the game can read: the fields get their
  -- hashes, and a field asked for by its plain name is found too.
  local function game_table(fields)
    local hashed = {}
    for field, value in pairs(fields) do hashed[name_hash(field)] = value end
    local hashes = rawget(_G, "XHash")
    if type(hashes) == "table" and hashes.SetAutoXHashMetatable then
      return hashes.SetAutoXHashMetatable(hashed, 0) or hashed
    end
    return hashed
  end

  -- place: its number in the game's list of pages.
  local function new_page(place)
    local page = {
      [name_hash(FIELD_ID)] = id_hash(OUR_PAGE),
      [name_hash(FIELD_NAME)] = function() return PAGE_TITLE end,
      [name_hash(FIELD_LIST_FUNCTION)] = name_hash(OUR_LIST_FUNCTION),
    }
    page.index = place
    return page
  end

  -- The page has one group with all our rows.
  local function page_groups()
    local rows = {}
    for number, option in ipairs(OPTION_ROWS) do rows[number] = game_table({ [FIELD_ROW_ID] = id_hash(option.id) }) end
    return { game_table({
      [FIELD_NAME] = function() return PAGE_TITLE end,
      [FIELD_LOG_ID] = "cvp_options",
      [FIELD_LIST] = { game_table({ [FIELD_NAME] = ROWS_HEADING, [FIELD_LIST] = rows }) },
    }) }
  end

  local function row_data(option)
    return game_table({
      [FIELD_ID] = id_hash(option.id),
      [FIELD_ROW_ID] = id_hash(option.id),
      [FIELD_NAME] = option.name,
      [FIELD_DESCRIPTION] = option.description,
      [FIELD_KIND] = "ToggleButton",
      [FIELD_CHOICES] = { "Off", "On" },
      [FIELD_DEFAULT] = OFF_CHOICE,
      [FIELD_READ] = function() return is_on(option) and ON_CHOICE or OFF_CHOICE end,
      [FIELD_CHANGE] = function(_, choice)
        local on = choice == ON_CHOICE
        shared.wanted[option.entry] = on and "1" or "0"
        log_line(option.name .. " set to " .. (on and "On" or "Off")
          .. (are_settings_loaded() and "" or ", waiting for the saved settings"))
        remember_wanted()
      end,
    })
  end

  local function option_with_id(id)
    for _, option in ipairs(OPTION_ROWS) do
      if id == id_hash(option.id) then return option end
    end
    return nil
  end

  ---------------------------------------------------------------------------
  -- Opening the page, and tidying up after it
  ---------------------------------------------------------------------------
  local function screen_memory(player)
    return LUI.FlowManager.GetPerControllerPersistentData(player)
  end

  local function open_page(player)
    local options = rawget(_G, "OPTIONS")
    local runner = rawget(_G, "CursedVanillaPlusMenuFixRunner")
    local hooks = type(runner) == "table" and runner.hooks or {}
    if type(options) ~= "table" or not hooks["cvp options: page list"] or not hooks["cvp options: pages by id"]
      or not hooks["cvp options: row"] or not hooks["cvp options: allowed row"] then
      log_line("ERROR: the settings screen is not ready")
      return
    end
    options[name_hash(OUR_LIST_FUNCTION)] = page_groups
    local memory, kept = screen_memory(player), {}
    for _, name in ipairs(REMEMBERED_BY_SCREEN) do
      kept[name] = memory[name]
      memory[name] = nil
    end
    shared.open_page = { player = player, kept = kept, checks = 0, seen = false, built = false }
    log_line("button pressed, opening the page")
    -- "By shortcut" is true: otherwise the screen opens the settings drawer when it closes.
    rawget(_G, "ACTIONS")[name_hash(OPEN_SETTINGS)](player, id_hash(OUR_PAGE), true, true, false)
  end

  local function put_back_memory(page)
    shared.open_page = nil
    local memory = screen_memory(page.player)
    for _, name in ipairs(REMEMBERED_BY_SCREEN) do memory[name] = page.kept[name] end
  end

  -- Called by the timer while our page is open or opening.
  local function check_page()
    local page = shared.open_page
    if page == nil then return end
    page.checks = page.checks + 1
    if LUI.FlowManager.IsInStack(name_hash(SETTINGS_SCREEN)) then
      if not page.seen then log_line("page open") end
      page.seen, page.gone = true, false
    elseif page.seen then
      -- One more round, so the screen has written its memory for the last time.
      if page.gone then put_back_memory(page) log_line("page closed") end
      page.gone = true
    elseif page.checks >= MAX_CHECKS_TO_OPEN then
      put_back_memory(page)
      log_line("ERROR: the page did not open")
    end
  end

  ---------------------------------------------------------------------------
  -- The button
  ---------------------------------------------------------------------------
  local function build_button(player)
    local place = BUTTON_PLACE
    local button = rawget(_G, "MenuBuilder").BuildRegisteredType(name_hash(BUTTON_WIDGET), { controllerIndex = player })
    button.id = "cvp_options_button"
    button:SetAnchorsAndPosition(0, 1, 0, 1, place.left, place.left + place.width, place.top, place.top + place.height)
    local background = LUI.UIImage.new()
    background:SetRGB(BUTTON_COLOR)
    background:SetAlpha(BUTTON_ALPHA)
    background:SetAnchorsAndPosition(0, 1, 0, 1, 0, place.width, 0, place.height)
    button:addElement(background)
    local label = LUI.UIText.new()
    local text_top = (place.height - TEXT_SIZE) / 2
    label:SetAnchorsAndPosition(0, 1, 0, 1, TEXT_MARGIN, place.width - TEXT_MARGIN, text_top, text_top + TEXT_SIZE)
    pcall(function() label:SetFont(rawget(_G, "FONT_HANDLE").PrimaryBold) end)
    label:SetFontSize(TEXT_SIZE * (tonumber(rawget(_G, "_PT")) or 1))
    pcall(function() label:SetAlignment(LUI.Alignment.Left) end)
    label:SetRGB(TEXT_COLOR)
    label:setText(BUTTON_TEXT)
    button:addElement(label)
    button:addEventHandler(name_hash(SELECTED_EVENT), function() label:SetRGB(SELECTED_TEXT_COLOR) end)
    button:addEventHandler(name_hash(LEFT_EVENT), function() label:SetRGB(TEXT_COLOR) end)
    button:addEventHandler(name_hash(PRESSED_EVENT), function(_, event)
      local succeeded, error_message = pcall(open_page, type(event) == "table" and event.controller or player)
      if not succeeded then log_line("ERROR after a press: " .. tostring(error_message)) end
      return true
    end)
    return button
  end

  -- The controller: up from SELECT MATCH goes to our button, and from there down goes
  -- back, up and right go where SELECT MATCH went. The game writes these routes again at
  -- times, so the timer looks every time.
  local function link_button()
    local select_match = shared.screen[name_hash(SELECT_MATCH)]
    local routes = select_match and select_match.navigation
    if type(routes) ~= "table" or routes.up == shared.button then return end
    shared.button.navigation = { up = routes.up, down = select_match, left = routes.left, right = routes.right }
    routes.up = shared.button
    if not shared.linked then log_line("controller: up from SELECT MATCH reaches the button") end
    shared.linked = true
  end

  ---------------------------------------------------------------------------
  -- Start: the hooks and the timer
  ---------------------------------------------------------------------------
  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end

  fixes["cvp options"] = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",   -- builds every widget of the game: (type, options) -> the widget
    only_for = PLAY_TAB_WIDGET,
    change_answers = function(answers, _, _, options)
      local screen = answers[1]
      local button = build_button(type(options) == "table" and options.controllerIndex or 0)
      screen:addElement(button)
      shared.screen, shared.button = screen, button
      log_line("button shown")
      link_button()
    end,
  }
  -- Our page joins the game's pages only while the screen is being built, so the settings
  -- drawer never lists it. The screen keeps the game's pages too: the gear button still
  -- works while our page is open.
  fixes["cvp options: screen"] = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",
    only_for = SETTINGS_SCREEN,
    before_call = function() if shared.open_page ~= nil then shared.open_page.built = false end end,
    change_answers = function() if shared.open_page ~= nil then shared.open_page.built = true end end,
  }
  -- With a second value the game prepares something of its own: not for us.
  local function wants_our_page(pages_to_add)
    return shared.open_page ~= nil and not shared.open_page.built and pages_to_add == nil
  end
  fixes["cvp options: page list"] = {
    module_name = "OPTIONS", function_hash = GET_PAGE_LIST,
    change_answers = function(answers, _, player, pages_to_add)
      if not wants_our_page(pages_to_add) then return end
      local pages = {}
      for place, page in ipairs(answers[1]) do pages[place] = page end
      pages[#pages + 1] = new_page(#pages + 1)
      answers[1] = pages
      screen_memory(player).menuIndex = #pages       -- the screen then selects our rows at once
    end,
  }
  fixes["cvp options: pages by id"] = {
    module_name = "OPTIONS", function_hash = GET_PAGES_BY_ID,
    change_answers = function(answers, _, _, pages_to_add)
      if not wants_our_page(pages_to_add) then return end
      local pages, count = {}, 0
      for id, page in pairs(answers[1]) do pages[id], count = page, count + 1 end
      pages[id_hash(OUR_PAGE)] = new_page(count + 1)
      answers[1] = pages
    end,
  }
  fixes["cvp options: page"] = {
    module_name = "OPTIONS", function_hash = GET_PAGE,
    own_answer = function(_, _, page_id)
      if page_id == id_hash(OUR_PAGE) then return new_page(1) end
    end,
  }
  local function answer_row(_, row_id)
    local option = row_id ~= nil and option_with_id(row_id)
    if option then return row_data(option) end
  end
  fixes["cvp options: row"] = { module_name = "OPTIONS", function_hash = GET_ROW, own_answer = answer_row }
  fixes["cvp options: allowed row"] = { module_name = "OPTIONS", function_hash = GET_ROW_IF_ALLOWED, own_answer = answer_row }

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if shared.copy ~= this_copy then return end
    local succeeded, error_message = pcall(check_page)
    if not succeeded then log_line("ERROR: " .. tostring(error_message)) end
    if shared.button ~= nil and shared.screen:getParent() ~= nil then
      shared.lobby_checks = shared.lobby_checks + 1
      for _, work in ipairs({ link_button, log_loaded_options, remember_wanted }) do
        succeeded, error_message = pcall(work)
        if not succeeded then log_line("ERROR: " .. tostring(error_message)) end
      end
    end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
