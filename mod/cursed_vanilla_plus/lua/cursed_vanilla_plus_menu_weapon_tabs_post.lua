-- Cursed Vanilla Plus: BO7 and BO6 tabs on the weapon lists of the Zombies loadout.
--
-- With Kronos's Carry Forward setting on, each weapon class (PISTOLS, SHOTGUNS...)
-- lists the BO7 and the BO6 weapons mixed together. This file splits the list in
-- two tabs, BO7 and BO6, with a small header above the list, the same as the
-- operator screen's (cursed_vanilla_plus_menu_operator_tabs_post.lua). The right
-- stick, left or right, or a click on a tab switches tabs; the stick icon shows
-- only while a gamepad is in use.
-- The weapon list opens on the tab of the equipped weapon; the chosen tab stays
-- while you switch classes with the bumpers and when you come back from the Gunsmith. A class without BO6 weapons shows no tabs and its
-- whole list.
--
-- How the game does it (public copy of the game's menu Lua, proven in the log
-- 2026-12-18):
--   The weapon list screen (WeaponBaseSelect, the "picker") fills its list with
--   the game function WEAPON[0x651a6c4adce94d00]( picker, controller ), each time
--   the class changes. That function puts the list in the picker's scoped data
--   (filteredWeaponDataList: the weapons, with a heading row such as SEASONAL or
--   PROGRESSION before each part) and, as its last step, hands that same list to
--   LOADOUT[0x2a4a8b69a4073ac3]( controller, list, blueprints ), which shows it.
--   Each weapon row holds its name in bundleData: sat_... is BO7, t10_... is BO6.
--
-- How: just before the list is shown, the list is cut down in place to the
-- chosen tab's weapons, and headings left with nothing under them go too. On
-- the BO6 tab all weapons stand under one heading. The
-- picker and the scoped data hold that same table, so all of them agree. A tab
-- switch asks the game to fill the list again (the game's own tabs do the same).
--
-- The game has tab rows of its own on this screen, but in Zombies they are off
-- and turning them on breaks the screen (tested 2026-12-17). Where the game's own
-- tabs are on (Multiplayer, Warzone), this file stands aside.
--
-- Words used here:
--   picker     the weapon list screen of one weapon class
--   heading    a row of the list that is a title (SEASONAL...), not a weapon

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local TAB_NAMES = { "BO7", "BO6" }
  -- How each tab's weapons are named: BO7 sat_..., BO6 t10_... (docs/NOTES.md).
  local NAME_STARTS = { "sat_", "t10_" }
  local LOG_WEAPON_LIST = false           -- log each list the game fills, weapon by weapon (the first step)
  local MAX_LOGGED_WEAPONS = 40           -- per list
  -- The game's icon for "right stick, left or right", left of the tabs, hidden
  -- with mouse and keyboard.
  local STICK_ICON = "[{button_stick_horizontal_r}]"
  -- The right stick: a push this far left or right switches tabs, once; it
  -- must come back near the middle before the next switch.
  local STICK_PUSHED = 0.6
  local STICK_CENTERED = 0.3
  -- No stick event for this long also counts as back in the middle.
  local STICK_QUIET_MS = 300
  -- The header's place in the screen's own units (1920 wide, 1080 high): just
  -- above the list (which starts at 90, 128), where the game's own tab row goes
  -- when it is on. The tabs line up with the list's left edge (left + TABS_LEFT =
  -- 90). Smaller and lower than the operator screen's (the user, 2026-12-18): the
  -- first build, 40 high from 82, sat too close to the screen's title.
  local HEADER_PLACE = { left = 50, top = 88, width = 210, height = 34 }
  -- The tabs, the same as on the operator screen: the user's own pictures
  -- (images/cvp_tab_bo7.png and cvp_tab_bo6.png); without them, the text.
  local TAB_PICTURES = { "cvp_tab_bo7", "cvp_tab_bo6" }
  local TABS_LEFT = 40
  local TAB_PLACE = { width = 68 }                        -- 2 wide for 1 high, like the pictures
  local TAB_GAP = 20                                     -- empty space between the tabs
  local TAB_LETTERS = "BO"
  local TAB_NUMBERS = { "7", "6" }
  local NUMBER_LEFT = 38                                 -- where "BO" ends and the number starts
  local TAB_TEXT_SIZE = 22
  local EXTRA_BOLD = 1                                   -- each text drawn twice, this far apart
  local LETTERS_COLOR = { r = 1, g = 1, b = 1 }
  local NUMBER_COLORS = { { r = 0.62, g = 0.3, b = 1 },       -- BO7: purple
                          { r = 1, g = 0.5, b = 0.1 } }        -- BO6: orange
  local OTHER_TAB_ALPHA = 0.45                           -- the tab not chosen, dimmed
  local STICK_ICON_SIZE = 18                             -- 0.75 of the operator screen's 24 (the user, 2026-12-18)
  local STICK_ICON_WIDTH = 36
  -- The button picture sits low in its text box: this much higher, to line up with
  -- the middle of the tabs (the user, 2026-12-18, both screens).
  local STICK_ICON_RAISE = 4
  local LINE_COLOR = { r = 0.18, g = 0.84, b = 1 }       -- under the chosen tab (red, green, blue, 0 to 1)
  local CHECK_EVERY_MS = 150
  -- The STATS / MASTERY panel beside the list switches by itself this often while the
  -- tabs are shown, since the right stick switches the tabs there (the user,
  -- 2026-12-17). 0 = never; then the panel stays as it is.
  local SWITCH_PANEL_EVERY_MS = 10000

  ---------------------------------------------------------------------------
  -- Names of the game
  ---------------------------------------------------------------------------
  local FILL_WEAPON_LIST = "0x651a6c4adce94d00"   -- WEAPON: (picker, controller) fills the picker's list
  local SHOW_WEAPON_LIST = "0x2a4a8b69a4073ac3"   -- LOADOUT: (controller, list, blueprints) shows it
  local WEAPON_NAME = "0x89e9c01960f4c582"        -- bundleData: the weapon's name, such as sat_pi_alcor
  local LOOT_ID = "0x8028887f70bf5eba"            -- bundleData: the weapon's loot id
  local IS_HEADING = "0xe960b8e9adb741b0"         -- a row that is a heading
  local HEADING_TEXT = "0x39f7fcec8fcb623d"       -- its text
  local GAME_TAB_ROW = "0x80d06d74ad5d2a5c"       -- the game's own tab row, a part of the picker
  local GET_EQUIPPED_WEAPON = "0x5332ce251602c7a1" -- LOADOUT: (controller, slot) -> name of the equipped weapon
  -- The builds list of the chosen weapon (CREATE NEW BUILD and the builds), a part
  -- of the picker. It has the focus in the builds view, after you pick a weapon.
  local BUILDS_LIST = "0x5021d169df7de2f8"
  -- Which view of the picker is open, the game's own value (public copy of
  -- WeaponBaseSelect, 2026-12-18): 1 the weapon list, 2 the builds. The numbers are in
  -- the table WeaponBuildUtils[VIEWS].
  local OPEN_VIEW = { "0x08a94a07b5502cf8", "0x41cbd901b87fabb6", "0xf5e2f4190ce482de", "0x8c58f68f1b37dd22", "0xad24d66cac2db1e8" }
  local VIEWS = "0xa8779724e5380640"
  local BUILDS_VIEW = "0x3a6129602c615ff1"
  -- LOADOUT: () -> are the game's own game tabs on? No in Zombies.
  local GAME_TABS_ON = "0xfb636265a05082e6"
  -- The event a widget gets while the right stick is pushed.
  local RIGHT_STICK_EVENT = "0xdbc220b2d867b42c"
  -- The event a widget that handles the mouse gets when a click ends ("inside":
  -- the pointer was over the widget).
  local CLICK_EVENT = "0xe6b5f268c17d0d24"
  -- LUI: (controller) -> is the player on mouse and keyboard?
  local USING_MOUSE_AND_KEYBOARD = "0x63f8d1201ea0ad95"
  local STICK_SIDEWAYS_FIELD = "rightStickYaw"
  -- How the game switches STATS / MASTERY (public copy of WeaponBaseSelect,
  -- 2026-12-18): the picker hears the gamepad button event, asks CONDITIONS if the
  -- right stick went left or right, and sets two on/off values (off = STATS, on =
  -- MASTERY) with DatasourceUtils; the second only when MASTERY says it is shown.
  local GAMEPAD_BUTTON_EVENT = "0x13db0863509199a1"
  local STICK_WENT_LEFT = "0xa8fd4d43f1b91b42"   -- CONDITIONS: (picker, event)
  local STICK_WENT_RIGHT = "0x52f6ced43ad4074f"  -- CONDITIONS: (picker, event)
  local SET_VALUE = "0x45c26814372f380e"         -- DatasourceUtils: (controller, value, on or off)
  local MASTERY_SHOWN = "0x73faf8416d26772b"     -- MASTERY: ()
  local PICKER_PANEL_VALUE = { "0x08a94a07b5502cf8", "0x41cbd901b87fabb6", "0xf5e2f4190ce482de", "0x8c58f68f1b37dd22", "0xc5afc092f2bf14c9" }
  local MASTERY_PANEL_VALUE = { "0x65bd4931568b0af6", "0x294fa1b3f0f5f070", "0x5da8a0d5db28bc7e", "0xc5afc092f2bf14c9" }
  -- The panel (LoadoutItemDetails), a part of the picker, and in it the right stick
  -- prompt left of STATS (built only when MASTERY is shown; gamepad only).
  local ITEM_DETAILS = "0x354c9534d2cdc8b2"
  local PANEL_STICK_PROMPT = "0x356cf8ff6e7ead5b"

  -- Two hooks (both through cursed_vanilla_plus_menu_fix_runner_post.lua): the
  -- fill, to know which picker is filling, and the show, to cut the list.
  local fill_fix = {
    module_name = "WEAPON",
    function_hash = FILL_WEAPON_LIST,
  }
  local show_fix = {
    module_name = "LOADOUT",
    function_hash = SHOW_WEAPON_LIST,
  }

  local function key(hash)
    if fill_fix.game_hash then return fill_fix.game_hash("PushXHash", hash) end
    if show_fix.game_hash then return show_fix.game_hash("PushXHash", hash) end
    return rawget(_G, "CLUA").PushXHash(hash)
  end

  -- One table for every copy of this file: a copy loaded again takes over.
  local weapons = rawget(_G, "CursedVanillaPlusWeaponTabs") or {}
  rawset(_G, "CursedVanillaPlusWeaponTabs", weapons)
  weapons.copy = (weapons.copy or 0) + 1
  local this_copy = weapons.copy

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  local function game_function(module_name, hash)
    local module = rawget(_G, module_name)
    return type(module) == "table" and module[key(hash)] or nil
  end

  -- A value the menus share, by its path in _DataSources.
  local function value_at(path)
    local value = rawget(_G, "_DataSources")
    for _, name in ipairs(path) do
      if value == nil then return nil end
      value = value[key(name)]
    end
    return value
  end

  local function is_heading(row) return row[key(IS_HEADING)] == true end

  local function weapon_name(row)
    local bundle = row.bundleData
    local name = type(bundle) == "table" and bundle[key(WEAPON_NAME)]
    return type(name) == "string" and name or ""
  end

  -- The tab of a weapon name: 1 (BO7), 2 (BO6) or nil (neither).
  local function tab_of_name(name)
    if type(name) ~= "string" then return nil end
    for tab, start in ipairs(NAME_STARTS) do
      if string.sub(name, 1, #start) == start then return tab end
    end
    return nil
  end

  local function tab_of(row) return tab_of_name(weapon_name(row)) end

  local function has_bo6(list)
    for _, row in ipairs(list) do
      if not is_heading(row) and tab_of(row) == 2 then return true end
    end
    return false
  end

  -- The rows of the BO6 tab: all its weapons under one heading, in the game's
  -- order (the user, 2026-12-18: the game splits them between SEASONAL and
  -- PROGRESSION, differently in each class). The heading is the list's first one:
  -- SEASONAL (the user, 2026-12-18), or PROGRESSION in a class that has no SEASONAL part.
  local function bo6_rows(list)
    local heading, weapons_of_tab = nil, {}
    for _, row in ipairs(list) do
      if is_heading(row) then
        heading = heading or row
      elseif tab_of(row) == 2 then
        weapons_of_tab[#weapons_of_tab + 1] = row
      end
    end
    if heading == nil then return weapons_of_tab end
    local result = { heading }
    for _, row in ipairs(weapons_of_tab) do result[#result + 1] = row end
    return result
  end

  -- The rows of one tab. BO7: its weapons, each of the game's headings only when
  -- a weapon of the tab follows it; a weapon of neither game stays on BO7.
  -- BO6: see bo6_rows.
  local function rows_of_tab(list, tab)
    if tab == 2 then return bo6_rows(list) end
    local result, waiting_heading = {}, nil
    for _, row in ipairs(list) do
      if is_heading(row) then
        waiting_heading = row
      elseif (tab_of(row) or 1) == tab then
        if waiting_heading then
          result[#result + 1] = waiting_heading
          waiting_heading = nil
        end
        result[#result + 1] = row
      end
    end
    return result
  end

  local function text_of(value)
    local succeeded, text = pcall(function() return rawget(_G, "Engine").Localize(value) end)
    if succeeded and type(text) == "string" then return text end
    return tostring(value)
  end

  local function log_list(list, log_line)
    log_line("list of " .. #list .. " rows")
    for index, row in ipairs(list) do
      if index > MAX_LOGGED_WEAPONS then break end
      if is_heading(row) then
        log_line("  row " .. index .. ": heading " .. text_of(row[key(HEADING_TEXT)]))
      else
        log_line("  row " .. index .. ": " .. weapon_name(row) .. ", loot id "
          .. tostring((row.bundleData or {})[key(LOOT_ID)]) .. ", tab " .. tostring(tab_of(row)))
      end
    end
  end

  ---------------------------------------------------------------------------
  -- The header: the right stick's icon, BO7, BO6, a line under the chosen one
  -- (the same look as the operator screen's)
  ---------------------------------------------------------------------------
  -- alignment: "Center" (the default), "Left" or "Right"; bold: the bold font.
  local function new_text(parent, text, left, width, size, alignment, bold)
    local label = LUI.UIText.new()
    local top = (HEADER_PLACE.height - size) / 2                -- in the middle of the header's height
    label:SetAnchorsAndPosition(0, 1, 0, 1, left, left + width, top, top + size)
    pcall(function()
      local fonts = rawget(_G, "FONT_HANDLE")
      label:SetFont(bold and fonts.PrimaryBold or fonts.PrimaryRegular or fonts.Primary)
    end)
    label:SetFontSize(size * (tonumber(rawget(_G, "_PT")) or 1))
    pcall(function() label:SetAlignment(LUI.Alignment[alignment or "Center"]) end)
    label:setText(text)
    parent:addElement(label)
    return label
  end

  local function tab_left(tab) return TABS_LEFT + (tab - 1) * (TAB_PLACE.width + TAB_GAP) end

  local function draw_tab_text(button, tab)
    for _, shift in ipairs({ 0, EXTRA_BOLD }) do
      local letters = new_text(button, TAB_LETTERS, shift, NUMBER_LEFT, TAB_TEXT_SIZE, "Right", true)
      letters:SetRGB(LETTERS_COLOR)
    end
    for _, shift in ipairs({ 0, EXTRA_BOLD }) do
      local number = new_text(button, TAB_NUMBERS[tab], NUMBER_LEFT + shift, TAB_PLACE.width - NUMBER_LEFT, TAB_TEXT_SIZE, "Left", true)
      number:SetRGB(NUMBER_COLORS[tab])
    end
  end

  -- One tab: a widget the mouse can click, with its picture in it.
  local function build_tab(header, picker, tab, log_line)
    local button = LUI.UIElement.new()
    local left = tab_left(tab)
    button:SetAnchorsAndPosition(0, 1, 0, 1, left, left + TAB_PLACE.width, 0, HEADER_PLACE.height)
    header:addElement(button)
    local picture_shown, why_not = pcall(function()
      local picture = RegisterMaterial(rawget(_G, "CLUA").PushXHashAsset(TAB_PICTURES[tab]))
      if not picture then error("no picture " .. TAB_PICTURES[tab]) end
      local image = LUI.UIImage.new()
      image:setImage(picture, 0)
      image:SetAnchorsAndPosition(0, 1, 0, 1, 0, TAB_PLACE.width, 0, HEADER_PLACE.height)
      button:addElement(image)
    end)
    if picture_shown then
      log_line("tab pictures shown")
    else
      log_line("no tab picture, text shown: " .. tostring(why_not))
      draw_tab_text(button, tab)
    end
    -- Clicks: the menu only looks under the pointer for widgets on its list of
    -- "actionable" ones, so the tab joins that list.
    button:SetHandleMouse(true)
    local registered, register_error = pcall(function() button:RegisterActionable() end)
    log_line(registered and "tabs take clicks" or ("ERROR: tabs cannot take clicks: " .. tostring(register_error)))
    button:registerEventHandler(key(CLICK_EVENT), function(_, event)
      if type(event) ~= "table" then return end
      log_line("click heard on " .. TAB_NAMES[tab] .. (event.inside and "" or ", outside"))
      if event.inside and weapons.on_click then pcall(weapons.on_click, picker, tab) end
    end)
    return button
  end

  local function build_header(picker, log_line)
    local header = LUI.UIElement.new()
    header:SetAnchorsAndPosition(0, 1, 0, 1, HEADER_PLACE.left, HEADER_PLACE.left + HEADER_PLACE.width,
      HEADER_PLACE.top, HEADER_PLACE.top + HEADER_PLACE.height)
    picker:addElement(header)
    local stick_icon = new_text(header, STICK_ICON, 0, STICK_ICON_WIDTH, STICK_ICON_SIZE)
    local icon_top = (HEADER_PLACE.height - STICK_ICON_SIZE) / 2 - STICK_ICON_RAISE
    stick_icon:SetAnchorsAndPosition(0, 1, 0, 1, 0, STICK_ICON_WIDTH, icon_top, icon_top + STICK_ICON_SIZE)
    local tab_looks = {}
    for tab in ipairs(TAB_NAMES) do
      tab_looks[tab] = build_tab(header, picker, tab, log_line)
    end
    -- The right stick, heard on the header itself. Nothing is answered, so every
    -- other widget still gets the stick too.
    header:registerEventHandler(key(RIGHT_STICK_EVENT), function(_, event)
      if type(event) == "table" and weapons.on_stick then pcall(weapons.on_stick, picker, event) end
    end)
    local line = LUI.UIImage.new()
    line:SetRGB(LINE_COLOR)
    line:SetAnchorsAndPosition(0, 1, 0, 1, TABS_LEFT + 8, TABS_LEFT + TAB_PLACE.width - 8, HEADER_PLACE.height - 3, HEADER_PLACE.height)
    header:addElement(line)
    return { widget = header, stick_icon = stick_icon, tabs = tab_looks, line = line }
  end

  local function show_chosen_tab(header, tab)
    for each_tab, button in ipairs(header.tabs) do
      button:SetAlpha(each_tab == tab and 1 or OTHER_TAB_ALPHA)
    end
    local left = tab_left(tab)
    header.line:SetAnchorsAndPosition(0, 1, 0, 1, left + 8, left + TAB_PLACE.width - 8,
      HEADER_PLACE.height - 3, HEADER_PLACE.height)
  end

  -- The stick icon only while a gamepad is in use.
  local function show_stick_icon(state)
    local using_mouse = rawget(_G, "LUI")[key(USING_MOUSE_AND_KEYBOARD)]
    local succeeded, answer = pcall(using_mouse, state.controller or 0)
    local on_mouse = succeeded and answer == true
    if on_mouse ~= state.on_mouse then
      state.on_mouse = on_mouse
      state.header.stick_icon:SetVisible(not on_mouse)
      state.log_line(on_mouse and "mouse and keyboard: stick icon hidden" or "gamepad: stick icon shown")
    end
  end

  ---------------------------------------------------------------------------
  -- The fill: which picker is filling its list
  ---------------------------------------------------------------------------
  local function game_tabs_on(picker)
    local succeeded, on = pcall(game_function("LOADOUT", GAME_TABS_ON))
    return (succeeded and on) or picker[key(GAME_TAB_ROW)] ~= nil
  end

  function fill_fix.before_call(log_line, picker, controller)
    weapons.filling = nil
    if picker == nil or game_tabs_on(picker) then return end
    local state = picker.cvp_weapon_tabs
    if state == nil then
      -- A new picker: show_fix picks the tab it opens on.
      state = { tab = 1, log_line = log_line }
      picker.cvp_weapon_tabs = state
      log_line("watching a weapon list")
    end
    state.controller = controller
    weapons.filling = picker
    weapons.picker = picker
  end

  -- Filled in further down: the STATS / MASTERY part (it needs in_builds_view).
  local panel = {}

  -- After the fill: the header, for the list that was shown.
  function fill_fix.change_answers(answers, log_line, picker)
    weapons.filling = nil
    local state = picker and picker.cvp_weapon_tabs
    if state == nil or state.broken then return end
    if not state.with_tabs then
      if state.header then state.header.widget:SetVisible(false) end
      return
    end
    state.header = state.header or build_header(picker, log_line)
    state.header.widget:SetVisible(true)
    state.panel_ms = 0
    if panel.take_over_stick then
      local succeeded, error_message = pcall(panel.take_over_stick, picker, state)
      if not succeeded then log_line("ERROR while taking the stick from STATS / MASTERY: " .. tostring(error_message)) end
    end
    if panel.show_prompt then pcall(panel.show_prompt, picker, state) end
    show_stick_icon(state)
    show_chosen_tab(state.header, state.tab)
  end

  ---------------------------------------------------------------------------
  -- The tab a list opens on
  ---------------------------------------------------------------------------
  -- The tab of the equipped weapon of the slot this picker is for, and its name. The
  -- picker knows it before it fills its list (_equippedWeapon, public copy of the
  -- picker's shared part, 2026-12-18); else the loadout is asked.
  local function equipped_tab(picker, controller)
    local _, name = pcall(function() return picker._equippedWeapon.weapon end)
    if tab_of_name(name) == nil then
      _, name = pcall(function() return game_function("LOADOUT", GET_EQUIPPED_WEAPON)(controller or 0, picker._weaponSlot) end)
    end
    return tab_of_name(name), tostring(name)
  end

  -- Which tab a new picker opens on, and why (for the log). Every screen the game
  -- builds is a new picker, also the one you come back to from the Gunsmith.
  --   1. The tab remembered in the screen's own data table, if the game kept it.
  --   2. Back in a weapon's builds (the open view is not the list): the tab you left.
  --   3. The tab of the equipped weapon (the user, 2026-12-18).
  --   4. BO7.
  local function opening_tab(picker, state, scoped)
    if TAB_NAMES[scoped.cvp_open_tab] then return scoped.cvp_open_tab, "the remembered tab" end
    local view_read, view = pcall(function() return value_at(OPEN_VIEW):GetValue(state.controller or 0) end)
    if view_read and (view == 2 or view == 3) and weapons.last_tab then return weapons.last_tab, "back from view " .. view end
    local tab, name = equipped_tab(picker, state.controller)
    return tab or 1, "equipped: " .. name
  end

  ---------------------------------------------------------------------------
  -- The show: the list cut to the chosen tab, in place
  ---------------------------------------------------------------------------
  function show_fix.before_call(log_line, controller, list)
    local picker = weapons.filling
    local state = picker and picker.cvp_weapon_tabs
    if state == nil or state.broken or type(list) ~= "table" then return end
    -- Only the list this picker is filling now, nothing else this function shows.
    local scoped = rawget(_G, "LUI").FlowManager.GetScopedData(picker)
    if scoped == nil or scoped.filteredWeaponDataList ~= list then return end
    if LOG_WEAPON_LIST then log_list(list, log_line) end
    state.with_tabs = has_bo6(list)
    if not state.with_tabs then
      log_line("a class without BO6 weapons: no tabs")
      return
    end
    if not state.opened then
      state.opened = true
      local why
      state.tab, why = opening_tab(picker, state, scoped)
      weapons.last_tab = state.tab
      log_line("opens on " .. TAB_NAMES[state.tab] .. ", " .. why)
    end
    -- The new rows first, then the list changed in one go: an error halfway
    -- leaves the game's own list.
    local rows = rows_of_tab(list, state.tab)
    for index = #list, 1, -1 do list[index] = nil end
    for index, row in ipairs(rows) do list[index] = row end
    log_line(TAB_NAMES[state.tab] .. " tab: " .. #rows .. " rows")
  end

  ---------------------------------------------------------------------------
  -- Switching tabs: the game fills the list again
  ---------------------------------------------------------------------------
  local function show_tab(picker, state, tab)
    local old_tab = state.tab
    state.tab = tab
    local succeeded, error_message = pcall(game_function("WEAPON", FILL_WEAPON_LIST), picker, state.controller)
    if not succeeded then
      -- Never leave a cut list behind: tabs off for this picker, whole list back.
      state.log_line("ERROR while switching, tabs off for this list: " .. tostring(error_message))
      state.tab = old_tab
      state.broken = true
      if state.header then state.header.widget:SetVisible(false) end
      local restored, restore_error = pcall(game_function("WEAPON", FILL_WEAPON_LIST), picker, state.controller)
      if not restored then state.log_line("ERROR while giving the whole list back: " .. tostring(restore_error)) end
      return
    end
    -- For the way back from the Gunsmith (see opening_tab).
    weapons.last_tab = tab
    pcall(function() rawget(_G, "LUI").FlowManager.GetScopedData(picker).cvp_open_tab = tab end)
  end

  -- In the builds view (a weapon picked, its builds open) the tabs take no right
  -- stick and no clicks (the user, 2026-12-18). The game's own value of the open view
  -- tells it. Asking only which list has the focus was not enough: the stick still
  -- switched tabs there (the user, 2026-12-18). The focus stays as a second sign.
  local function in_builds_view(picker)
    local state = picker.cvp_weapon_tabs
    local view_read, view, builds_view = pcall(function()
      return value_at(OPEN_VIEW):GetValue(state and state.controller or 0), game_function("WeaponBuildUtils", VIEWS)[key(BUILDS_VIEW)]
    end)
    if state and state.logged_view ~= tostring(view) then
      state.logged_view = tostring(view)
      state.log_line("open view: " .. tostring(view) .. ", the builds view is " .. tostring(builds_view))
    end
    if view_read and view ~= nil and view == builds_view then return true end
    local succeeded, answer = pcall(function()
      local builds = picker[key(BUILDS_LIST)]
      return builds ~= nil and (builds:isInFocus() or #builds:getAllFocusedChildren() > 0)
    end)
    return succeeded and answer == true
  end

  local function can_switch(picker)
    local state = picker and picker.cvp_weapon_tabs
    if state == nil then return nil end
    if state.broken or not state.with_tabs or state.header == nil then return nil end
    if in_builds_view(picker) then
      state.log_line("builds view: the tabs wait")
      return nil
    end
    return state
  end

  ---------------------------------------------------------------------------
  -- STATS / MASTERY: not on the stick while the tabs are shown, by itself instead
  ---------------------------------------------------------------------------
  -- Would the game switch the panel on this event? Only while our tabs are shown and
  -- the builds view is not open (there the stick works as in the game).
  local function stick_switches_panel(picker, event)
    local state = picker.cvp_weapon_tabs
    if state == nil or state.broken or not state.with_tabs or state.header == nil then return false end
    if in_builds_view(picker) then return false end
    local went = false
    for _, check in ipairs({ STICK_WENT_LEFT, STICK_WENT_RIGHT }) do
      local succeeded, answer = pcall(game_function("CONDITIONS", check), picker, event)
      if succeeded and answer then went = true end
    end
    return went
  end

  -- Wraps the picker's own handler of the gamepad buttons, once per picker: a right
  -- stick push left or right goes no further while the tabs are shown. Every other
  -- button, and the stick elsewhere, reaches the game's handler as before.
  function panel.take_over_stick(picker, state)
    if state.stick_taken then return end
    local name = key(GAMEPAD_BUTTON_EVENT)
    local game_handler = picker.m_eventHandlers and picker.m_eventHandlers[name]
    if type(game_handler) ~= "function" then
      state.log_line("STATS / MASTERY: no stick handler found, left alone")
      state.stick_taken = true
      return
    end
    picker:replaceEventHandler(name, function(widget, event)
      if stick_switches_panel(picker, event) then return true end
      return game_handler(widget, event)
    end)
    state.stick_taken = true
    state.log_line("STATS / MASTERY: the right stick now switches only the tabs")
  end

  -- Switches the panel as the stick would: both values to the other side.
  local function switch_panel(state)
    local set_value = game_function("DatasourceUtils", SET_VALUE)
    local picker_value = value_at(PICKER_PANEL_VALUE)
    if set_value == nil or picker_value == nil then return end
    local controller = state.controller or 0
    local mastery = picker_value:GetValue(controller) ~= true
    set_value(controller, picker_value, mastery)
    local succeeded, shown = pcall(game_function("MASTERY", MASTERY_SHOWN))
    local mastery_value = value_at(MASTERY_PANEL_VALUE)
    if succeeded and shown and mastery_value ~= nil then set_value(controller, mastery_value, mastery) end
    state.panel_switches = (state.panel_switches or 0) + 1
    if state.panel_switches <= 4 then state.log_line("STATS / MASTERY by itself: " .. (mastery and "MASTERY" or "STATS")) end
  end

  -- The RS prompt beside STATS / MASTERY: hidden while the stick switches the tabs
  -- (the user, 2026-12-18), back in the builds view and without tabs. Hiding the named
  -- part once was not enough: the icon stayed on the screen. So, on every check, every
  -- part of the picker with the RS prompt text is hidden (our own header left out),
  -- the named part too. The picker is searched again every PROMPT_SEARCH_EVERY_MS, in
  -- case the game builds a new panel.
  -- The game fades the prompt in again each time another weapon is selected, so also at
  -- every tab switch, and it showed until our next check (the user, 2026-12-18). So the
  -- prompt's text is emptied too: then there is nothing to fade in. The game sets the
  -- text only when it builds the prompt; we keep it and give it back.
  local PROMPT_TEXT = "stick_horizontal_r"
  local PROMPT_SEARCH_EVERY_MS = 1000
  local MAX_SEARCHED_PARTS = 3000

  local function find_prompts(picker, state)
    local found, stack, searched = {}, { picker }, 0
    local named = picker[key(ITEM_DETAILS)]
    named = named and named[key(PANEL_STICK_PROMPT)]
    if named ~= nil then found[#found + 1] = named end
    local our_header = state.header and state.header.widget
    while #stack > 0 and searched < MAX_SEARCHED_PARTS do
      local widget = table.remove(stack)
      searched = searched + 1
      local child = widget.getFirstChild and widget:getFirstChild()
      while child ~= nil do
        if child ~= our_header then
          local succeeded, text = pcall(function() return child:getText() end)
          local is_prompt = child.cvp_prompt_text ~= nil       -- emptied by us
            or (succeeded and type(text) == "string" and text:find(PROMPT_TEXT, 1, true) ~= nil)
          if is_prompt and child ~= named then
            found[#found + 1] = child
          end
          stack[#stack + 1] = child
        end
        child = child.getNextSibling and child:getNextSibling() or nil
      end
    end
    if #found ~= state.prompts_logged then
      state.prompts_logged = #found
      state.log_line("RS prompts beside STATS / MASTERY found: " .. #found .. " (" .. searched .. " parts searched)")
    end
    return found
  end

  local function hide_prompt(prompt, hide)
    prompt:SetVisible(not hide)
    if hide then
      if prompt.cvp_prompt_text == nil then
        local succeeded, text = pcall(function() return prompt:getText() end)
        prompt.cvp_prompt_text = succeeded and type(text) == "string" and text ~= "" and text or STICK_ICON
      end
      prompt:setText("", 0)
    elseif prompt.cvp_prompt_text ~= nil then
      prompt:setText(prompt.cvp_prompt_text, 0)
      prompt.cvp_prompt_text = nil
    end
  end

  function panel.show_prompt(picker, state)
    state.prompt_search_ms = (state.prompt_search_ms or PROMPT_SEARCH_EVERY_MS) + CHECK_EVERY_MS
    if state.prompts == nil or state.prompt_search_ms >= PROMPT_SEARCH_EVERY_MS then
      state.prompt_search_ms = 0
      state.prompts = find_prompts(picker, state)
    end
    local hide = state.stick_taken and state.with_tabs and not state.broken and not in_builds_view(picker)
    hide = hide == true
    if not hide and not state.prompt_hidden then return end   -- never hidden: the game's own
    for _, prompt in ipairs(state.prompts) do
      local succeeded, error_message = pcall(hide_prompt, prompt, hide)
      if not succeeded then state.log_line("ERROR with one RS prompt: " .. tostring(error_message)) end
    end
    if hide ~= state.prompt_hidden then
      state.log_line(hide and "RS prompt beside STATS / MASTERY hidden" or "RS prompt beside STATS / MASTERY back")
    end
    state.prompt_hidden = hide
  end

  local function on_screen(picker)
    local succeeded, parent = pcall(function() return picker:getParent() end)
    return succeeded and parent ~= nil and picker:IsVisible() ~= false
  end

  -- Called every CHECK_EVERY_MS.
  function panel.count(picker, state)
    if SWITCH_PANEL_EVERY_MS <= 0 or not state.stick_taken then return end
    if in_builds_view(picker) or not on_screen(picker) then
      state.panel_ms = 0
      return
    end
    state.panel_ms = (state.panel_ms or 0) + CHECK_EVERY_MS
    if state.panel_ms < SWITCH_PANEL_EVERY_MS then return end
    state.panel_ms = 0
    switch_panel(state)
  end

  local function on_click(picker, tab)
    local state = can_switch(picker)
    if state == nil then return end
    if state.tab ~= tab then show_tab(picker, state, tab) end
    state.log_line("clicked " .. TAB_NAMES[tab])
  end

  local function on_stick(picker, event)
    local sideways = event[STICK_SIDEWAYS_FIELD]
    if type(sideways) ~= "number" then return end
    weapons.quiet_ms = 0
    local state = can_switch(picker)
    if state == nil then return end
    if math.abs(sideways) < STICK_CENTERED then
      weapons.stick_ready = true
      return
    end
    if math.abs(sideways) < STICK_PUSHED then return end
    if weapons.stick_ready == false then return end
    weapons.stick_ready = false   -- only a push that switches counts
    show_tab(picker, state, state.tab == 1 and 2 or 1)
  end

  ---------------------------------------------------------------------------
  -- Start: the timer (stick back in the middle, stick icon)
  ---------------------------------------------------------------------------
  weapons.on_stick = on_stick
  weapons.on_click = on_click

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if weapons.copy ~= this_copy then return end
    weapons.quiet_ms = (weapons.quiet_ms or 0) + CHECK_EVERY_MS
    if weapons.quiet_ms >= STICK_QUIET_MS then weapons.stick_ready = true end
    local state = weapons.picker and weapons.picker.cvp_weapon_tabs
    if state and state.stick_taken then
      local succeeded, error_message = pcall(panel.show_prompt, weapons.picker, state)
      if not succeeded then state.log_line("ERROR with the RS prompt: " .. tostring(error_message)) end
    end
    if state and state.header and state.with_tabs and not state.broken then
      local succeeded, error_message = pcall(show_stick_icon, state)
      if not succeeded then state.log_line("ERROR: " .. tostring(error_message)) end
      succeeded, error_message = pcall(panel.count, weapons.picker, state)
      if not succeeded then state.log_line("ERROR in STATS / MASTERY: " .. tostring(error_message)) end
    end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["weapon tabs"] = fill_fix
  fixes["weapon tabs: list shown"] = show_fix
end
