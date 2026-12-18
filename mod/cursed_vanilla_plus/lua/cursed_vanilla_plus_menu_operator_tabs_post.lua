-- Cursed Vanilla Plus: BO7 and BO6 tabs on the operator select screen.
--
-- With Kronos's "BO6 Operators" setting on, the operator grid holds the BO7
-- operators (in the user's order, see cursed_vanilla_plus_menu_operators_post.lua)
-- and then the BO6 ones. This file splits the grid in two tabs, BO7 and BO6, with
-- a small header above the grid: BO7 and BO6, the number in the game's colour. The right stick, left
-- or right, or a click on a tab switches tabs; the stick icon shows only while a
-- gamepad is in use.
-- The screen opens on the tab of the equipped operator. Without BO6 operators there are no tabs and
-- nothing changes.
--
-- How the game does it: the operator screen (SoloOperatorSelect) keeps its list
-- in its field _operators and draws the grid from it: each tile reads
-- _operators[ its number ]. The grid redraws with its own methods SetNumRows,
-- SetNumChildren and RefreshContent.
--
-- How: when the game builds the screen, we keep it (the hook is in
-- cursed_vanilla_plus_menu_fix_runner_post.lua). A timer watches its list: when
-- the game puts a new list there, we keep that whole list and give the screen
-- only the chosen game's part, then redraw the grid. A BO7 operator has the
-- field lootIndex, a BO6 one has none (proven in-game, 2026-12-17).
--
-- The game has tab rows of its own on this screen, but in Zombies they are off
-- and turning them on breaks the screen (tested 2026-12-17). Where the game's own
-- tabs are on (Multiplayer, Warzone), this file stands aside.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local TAB_NAMES = { "BO7", "BO6" }
  -- The game's icon for "right stick, left or right" (RS with two arrows), the one
  -- beside the game's own tab rows; left of the tabs, hidden with mouse and keyboard.
  local STICK_ICON = "[{button_stick_horizontal_r}]"
  -- The right stick: a push this far left or right switches tabs, once; it
  -- must come back near the middle before the next switch.
  local STICK_PUSHED = 0.6
  local STICK_CENTERED = 0.3
  -- No stick event for this long also counts as back in the middle.
  local STICK_QUIET_MS = 300
  -- The header's place in the screen's own units (1920 wide, 1080 high), right
  -- of the "124/124" count above the grid. Scaled down like the weapon lists' header
  -- (the user, 2026-12-18): 34 high instead of 40, with the same middle.
  local HEADER_PLACE = { left = 245, top = 657, width = 210, height = 34 }
  -- The tabs: their left edge in the header and the width of each. A tab shows
  -- its picture, the user's own (images/cvp_tab_bo7.png and cvp_tab_bo6.png, 2:1
  -- like the tab); without it, "BO" in white and the number in its colour.
  local TAB_PICTURES = { "cvp_tab_bo7", "cvp_tab_bo6" }
  local TABS_LEFT = 40
  local TAB_PLACE = { width = 68 }                        -- 2 wide for 1 high, like the pictures
  local TAB_GAP = 20                                     -- empty space between the tabs
  local TAB_LETTERS = "BO"
  local TAB_NUMBERS = { "7", "6" }
  -- Where "BO" ends and the number starts, from the tab's left edge.
  local NUMBER_LEFT = 38
  local TAB_TEXT_SIZE = 22
  -- Heavier than the bold font: each text is drawn twice, this far apart.
  local EXTRA_BOLD = 1
  local LETTERS_COLOR = { r = 1, g = 1, b = 1 }
  local NUMBER_COLORS = { { r = 0.62, g = 0.3, b = 1 },       -- BO7: purple
                          { r = 1, g = 0.5, b = 0.1 } }        -- BO6: orange
  local OTHER_TAB_ALPHA = 0.45                           -- the tab not chosen, dimmed
  local STICK_ICON_SIZE = 18                             -- 0.75 of the first build's 24
  local STICK_ICON_WIDTH = 36
  -- The button picture sits low in its text box: this much higher, to line up with
  -- the middle of the tabs (the user, 2026-12-18, both screens).
  local STICK_ICON_RAISE = 4
  -- Red, green and blue, from 0 to 1.
  local LINE_COLOR = { r = 0.18, g = 0.84, b = 1 }    -- under the chosen tab
  local CHECK_EVERY_MS = 150

  ---------------------------------------------------------------------------
  -- Names of the game
  ---------------------------------------------------------------------------
  local OPERATOR_SCREEN_WIDGET = "0x6f5877a0229c03a2"   -- SoloOperatorSelect
  local OPERATOR_GRID = "0x6f9269969df7d039"            -- the grid, a part of the screen
  local GAME_TAB_ROW = "0x80d06d74ad5d2a5c"             -- the game's own tab row, a part of the screen
  local ITEM_DETAILS_WIDGET = "0x2bf79e19a8b0091c"      -- the skin screen of an operator (ItemDetails)
  -- LOADOUT: () -> are the game's own game tabs on? No in Zombies.
  local GAME_TABS_ON = "0xfb636265a05082e6"
  -- CONDITIONS: () -> does the grid start with the shuffle tile? The grid then
  -- has one tile more than the list.
  local HAS_SHUFFLE_TILE = "0x46478178a93ec857"
  -- OPERATOR: (controller, for showcase) -> the equipped operator
  local EQUIPPED_OPERATOR = "0x986cfa242ed0c24a"
  -- OPERATOR: (grid, list, operator, tiles before the list) -> its place {x, y} in the grid
  local PLACE_IN_GRID = "0xb0a40fac7a2f4c0f"
  -- The event a widget gets while the right stick is pushed (the game's own tab
  -- rows listen for it the same way).
  local RIGHT_STICK_EVENT = "0xdbc220b2d867b42c"
  -- The event a widget that handles the mouse gets when a click ends; its field
  -- "inside" says whether the pointer was over the widget (the game's own tabs
  -- take their clicks this way).
  local CLICK_EVENT = "0xe6b5f268c17d0d24"
  -- LUI: (controller) -> is the player on mouse and keyboard? The game's tab rows
  -- hide their stick prompt with it.
  local USING_MOUSE_AND_KEYBOARD = "0x63f8d1201ea0ad95"
  -- The right stick's sideways value, a field of the stick events.
  local STICK_SIDEWAYS_FIELD = "rightStickYaw"

  local fix = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",   -- builds every widget of the game: (widget, options) -> the widget
    only_for = OPERATOR_SCREEN_WIDGET,
  }

  -- The runner gives the fix its game_hash at the first build; until then (this
  -- file loaded again) the same call it makes.
  local function key(hash)
    if fix.game_hash then return fix.game_hash("PushXHash", hash) end
    return rawget(_G, "CLUA").PushXHash(hash)
  end

  -- One table for every copy of this file: a copy loaded again takes over.
  local tabs = rawget(_G, "CursedVanillaPlusOperatorTabs") or {}
  rawset(_G, "CursedVanillaPlusOperatorTabs", tabs)
  tabs.copy = (tabs.copy or 0) + 1
  local this_copy = tabs.copy

  ---------------------------------------------------------------------------
  -- Small helpers
  ---------------------------------------------------------------------------
  local function is_bo6(operator) return operator.lootIndex == nil end

  local function has_bo6(operators)
    for _, operator in ipairs(operators) do
      if is_bo6(operator) then return true end
    end
    return false
  end

  -- The operators of tab 1 (BO7) or tab 2 (BO6), in the list's order.
  local function operators_of_tab(operators, tab)
    local result = {}
    for _, operator in ipairs(operators) do
      if is_bo6(operator) == (tab == 2) then result[#result + 1] = operator end
    end
    return result
  end

  local function game_function(module_name, hash)
    local module = rawget(_G, module_name)
    return type(module) == "table" and module[key(hash)] or nil
  end

  local function shuffle_tiles(screen)
    local has_shuffle_tile = game_function("CONDITIONS", HAS_SHUFFLE_TILE)
    local succeeded, answer = pcall(has_shuffle_tile)
    return (succeeded and answer and not screen._forShowcase) and 1 or 0
  end

  ---------------------------------------------------------------------------
  -- The header: the right stick's icon, BO7, BO6, a line under the chosen one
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

  -- The text look of a tab: "BO" in white and the number in its colour.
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
  local function build_tab(header, screen, tab, log_line)
    local button = LUI.UIElement.new()
    local left = tab_left(tab)
    button:SetAnchorsAndPosition(0, 1, 0, 1, left, left + TAB_PLACE.width, 0, HEADER_PLACE.height)
    header:addElement(button)
    -- The tab's picture (a PNG in the mod's images folder, shown by its name);
    -- the text instead when the picture cannot be loaded.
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
    -- "actionable" ones, so the tab joins that list (as the game's own grid does:
    -- SetHandleMouse, then RegisterActionable). The tab is in the menu by now.
    button:SetHandleMouse(true)
    local registered, why_not = pcall(function() button:RegisterActionable() end)
    log_line(registered and "tabs take clicks" or ("ERROR: tabs cannot take clicks: " .. tostring(why_not)))
    button:registerEventHandler(key(CLICK_EVENT), function(_, event)
      if type(event) ~= "table" then return end
      log_line("click heard on " .. TAB_NAMES[tab] .. (event.inside and "" or ", outside"))
      if event.inside and tabs.on_click then pcall(tabs.on_click, screen, tab) end
    end)
    return button
  end

  local function build_header(screen, log_line)
    local header = LUI.UIElement.new()
    header:SetAnchorsAndPosition(0, 1, 0, 1, HEADER_PLACE.left, HEADER_PLACE.left + HEADER_PLACE.width,
      HEADER_PLACE.top, HEADER_PLACE.top + HEADER_PLACE.height)
    screen:addElement(header)
    local stick_icon = new_text(header, STICK_ICON, 0, STICK_ICON_WIDTH, STICK_ICON_SIZE)
    local icon_top = (HEADER_PLACE.height - STICK_ICON_SIZE) / 2 - STICK_ICON_RAISE
    stick_icon:SetAnchorsAndPosition(0, 1, 0, 1, 0, STICK_ICON_WIDTH, icon_top, icon_top + STICK_ICON_SIZE)
    local tab_looks = {}
    for tab in ipairs(TAB_NAMES) do
      tab_looks[tab] = build_tab(header, screen, tab, log_line)
    end
    -- The right stick, heard on the header itself like the game's own tab rows.
    -- Nothing is answered, so every other widget still gets the stick too.
    header:registerEventHandler(key(RIGHT_STICK_EVENT), function(_, event)
      if type(event) == "table" and tabs.on_stick then pcall(tabs.on_stick, screen, event) end
    end)
    local line = LUI.UIImage.new()
    line:SetRGB(LINE_COLOR)
    line:SetAnchorsAndPosition(0, 1, 0, 1, TABS_LEFT + 8, TABS_LEFT + TAB_PLACE.width - 8, HEADER_PLACE.height - 3, HEADER_PLACE.height)   -- never the whole header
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
  local function show_stick_icon(screen, state)
    local using_mouse = rawget(_G, "LUI")[key(USING_MOUSE_AND_KEYBOARD)]
    local succeeded, answer = pcall(using_mouse, screen._controllerIndex or 0)
    local on_mouse = succeeded and answer == true
    if on_mouse ~= state.on_mouse then
      state.on_mouse = on_mouse
      state.header.stick_icon:SetVisible(not on_mouse)
      state.log_line(on_mouse and "mouse and keyboard: stick icon hidden" or "gamepad: stick icon shown")
    end
  end

  ---------------------------------------------------------------------------
  -- Give the screen the chosen tab's operators and redraw the grid
  ---------------------------------------------------------------------------
  local function redraw_grid(screen, state, operators, first_time)
    local grid = screen[key(OPERATOR_GRID)]
    local extra = shuffle_tiles(screen)
    local columns = grid:GetNumColumns()
    -- Empty the grid first, as the game does before it draws a new list
    -- (ResetOperatorGrid): a grid redraws its tiles at once when its size
    -- changes, and a tile past the end of the new list would read nothing.
    grid:SetNumRows(-1)
    grid:SetNumChildren(-1)
    screen._operators = operators
    screen._operatorCount = #operators
    state.shown = operators
    -- A tile only reads the list again when its number changes: forget them all.
    local tile = grid:getFirstChild()
    while tile ~= nil do
      tile._operatorIndex = nil
      tile = tile:getNextSibling()
    end
    -- The number of tiles before the number of rows: with rows but no tile count
    -- yet, the grid fills every cell of those rows it shows, past the end of the
    -- list too (seen in-game 2026-12-17: an error at the bottom of the BO6 tab).
    grid:SetNumChildren(#operators + extra)
    grid:SetNumRows(math.ceil((#operators + extra) / columns))
    grid:RefreshContent()

    -- Focus when the screen opens: back from the skin screen, the operator whose
    -- skins you saw; else the equipped operator if it is in this tab; else the
    -- first operator of the tab.
    local place = { x = extra, y = 0 }
    local function place_of(wanted)
      if wanted == nil then return nil end
      for _, operator in ipairs(operators) do
        if operator.ref == wanted then
          local found = game_function("OPERATOR", PLACE_IN_GRID)(grid, operators, wanted, extra)
          if type(found) == "table" and tonumber(found.x) and tonumber(found.y) then return found end
        end
      end
      return nil
    end
    if first_time then
      local found_back = pcall(function() place = place_of(state.start_operator) or error("not here") end)
      if not found_back then
        place = { x = extra, y = 0 }
        pcall(function()
          local equipped = game_function("OPERATOR", EQUIPPED_OPERATOR)(screen._controllerIndex, screen._forShowcase)
          place = place_of(equipped) or place
        end)
      end
    end
    grid:SetFocusedPosition(place, true, false)
    pcall(function() grid:SetTargetLine(LUI.DIRECTION.vertical, place.y, false, true) end)
    pcall(function() grid:UpdateScrolling() end)
    pcall(function()
      local focused = grid:GetElementAtPosition(place.x, place.y)
      if focused and not focused.isRandom and focused._operatorPreviewCallback then focused:_operatorPreviewCallback() end
    end)
  end

  -- If the redraw fails, the screen gets the game's whole list back and this
  -- screen keeps no tabs: never leave the grid and the list out of step.
  local function show_tab(screen, state, tab, first_time)
    state.tab = tab
    local operators = operators_of_tab(state.all, tab)
    local succeeded, error_message = pcall(redraw_grid, screen, state, operators, first_time)
    if not succeeded then
      state.log_line("ERROR while redrawing, tabs off for this screen: " .. tostring(error_message))
      state.broken = true
      state.header.widget:SetVisible(false)
      local restored, restore_error = pcall(redraw_grid, screen, state, state.all, false)
      if not restored then state.log_line("ERROR while giving the whole list back: " .. tostring(restore_error)) end
      return
    end
    show_chosen_tab(state.header, tab)
    state.log_line(TAB_NAMES[tab] .. " tab: " .. #operators .. " operators")
  end

  ---------------------------------------------------------------------------
  -- Watch the screen's list
  ---------------------------------------------------------------------------
  -- The tab of the equipped operator (the user, 2026-12-18), or nil.
  local function equipped_tab(screen, operators)
    local succeeded, equipped = pcall(function()
      return game_function("OPERATOR", EQUIPPED_OPERATOR)(screen._controllerIndex, screen._forShowcase)
    end)
    for _, operator in ipairs(operators) do
      if succeeded and equipped ~= nil and operator.ref == equipped then
        local tab = is_bo6(operator) and 2 or 1
        screen.cvp_operator_tabs.log_line("equipped operator is on the " .. TAB_NAMES[tab] .. " tab")
        return tab
      end
    end
    screen.cvp_operator_tabs.log_line("equipped operator not in the list: " .. tostring(equipped))
    return nil
  end

  local function check_screen()
    local screen = tabs.screen
    if screen == nil then return end
    local state = screen.cvp_operator_tabs
    if state.header and not state.broken then show_stick_icon(screen, state) end
    local operators = screen._operators
    if type(operators) ~= "table" or operators == state.shown or operators == state.all or state.broken then return end
    -- A new list from the game.
    state.all = operators
    if not has_bo6(operators) then
      state.shown = operators
      if state.header then state.header.widget:SetVisible(false) end
      state.log_line("no BO6 operators: no tabs")
      return
    end
    state.header = state.header or build_header(screen, state.log_line)
    state.header.widget:SetVisible(true)
    show_stick_icon(screen, state)
    local first_time = state.tab == nil
    show_tab(screen, state, state.tab or state.start_tab or equipped_tab(screen, operators) or 1, first_time)
  end

  -- Switches when the screen has tabs and the list on it is ours.
  local function can_switch(screen)
    local state = screen and screen.cvp_operator_tabs
    if state == nil then return nil, "no screen" end
    if state.broken then return nil, "tabs off after an error" end
    if state.header == nil or state.shown == state.all then return nil, "no tabs on this list" end
    return state
  end

  local function on_click(screen, tab)
    local state = can_switch(screen)
    if state == nil then return end
    if state.tab ~= tab then show_tab(screen, state, tab, false) end
    state.log_line("clicked " .. TAB_NAMES[tab])
  end

  local function on_stick(screen, event)
    local sideways = event[STICK_SIDEWAYS_FIELD]
    if type(sideways) ~= "number" then return end
    tabs.quiet_ms = 0
    local state = can_switch(screen)
    if state == nil then return end
    -- Each different case written once: what the stick sends, and why a push did nothing.
    state.log_line(string.format("right stick at %.1f", sideways))
    if math.abs(sideways) < STICK_CENTERED then
      tabs.stick_ready = true
      return
    end
    if math.abs(sideways) < STICK_PUSHED then return end
    if tabs.stick_ready == false then
      state.log_line("right stick: held, waits for the middle")
      return
    end
    tabs.stick_ready = false   -- only a push that switches counts
    show_tab(screen, state, state.tab == 1 and 2 or 1, false)
  end

  -- answers: the new screen.
  function fix.change_answers(answers, log_line)
    local screen = answers[1]
    if screen == nil then return end
    local game_tabs_on = game_function("LOADOUT", GAME_TABS_ON)
    local succeeded, on = pcall(game_tabs_on)
    if (succeeded and on) or screen[key(GAME_TAB_ROW)] ~= nil then
      log_line("the game's own tabs are on: left alone")
      return
    end
    -- Back from the skin screen: start on the tab it was opened from, on the
    -- operator whose skins you saw (once).
    screen.cvp_operator_tabs = { log_line = log_line, start_tab = tabs.return_tab, start_operator = tabs.return_operator }
    tabs.return_tab, tabs.return_operator = nil, nil
    tabs.screen = screen
    log_line("watching the operator screen")
  end

  ---------------------------------------------------------------------------
  -- Start: the timer
  ---------------------------------------------------------------------------
  -- A copy of this file loaded again only swaps tabs.on_stick (the headers
  -- already built call it through tabs).
  tabs.on_stick = on_stick
  tabs.on_click = on_click

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if tabs.copy ~= this_copy then return end
    -- No stick event for a while: the stick is back in the middle.
    tabs.quiet_ms = (tabs.quiet_ms or 0) + CHECK_EVERY_MS
    if tabs.quiet_ms >= STICK_QUIET_MS then tabs.stick_ready = true end
    local succeeded, error_message = pcall(check_screen)
    if not succeeded then
      local screen = tabs.screen
      local state = screen and screen.cvp_operator_tabs
      if state then state.log_line("ERROR: " .. tostring(error_message)) end
    end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()

  -- The skin screen (ItemDetails): opening an operator's skins and backing out
  -- builds a new operator screen. That one starts on the tab you came from;
  -- opening the operator screen any other way starts on the equipped operator's tab.
  local details_fix = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",
    only_for = ITEM_DETAILS_WIDGET,
  }
  function details_fix.change_answers(answers, log_line)
    local screen = tabs.screen
    local state = screen and screen.cvp_operator_tabs
    if state == nil or state.tab == nil or state.broken or state.header == nil then return end
    tabs.return_tab = state.tab
    -- The operator in focus (the one whose skins open): the grid's focused tile.
    local got, operator = pcall(function() return screen[key(OPERATOR_GRID)]:GetVisibleChildInFocus()._operatorInfo end)
    tabs.return_operator = got and type(operator) == "table" and operator.ref or nil
    log_line("skin screen opened from the " .. TAB_NAMES[state.tab] .. " tab"
      .. (tabs.return_operator ~= nil and ", on an operator" or ", no operator in focus"))
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["operator tabs"] = fix
  fixes["operator tabs: skin screen"] = details_fix
end
