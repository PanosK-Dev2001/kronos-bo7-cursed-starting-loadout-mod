-- Cursed Vanilla Plus: the GobbleGum HUD.
--
-- Two fixes, in every Zombies mode and with every HUD theme (the user's
-- decision, 2026-12-15). Only the second one in Directed, and in standard, Survival
-- and Rogue Run with the HUD option of CVP OPTIONS off (2026-12-19): our script then sets GAME_HUD_DVAR to 1.
--   1. EMPTY SLOTS: the GobbleGum slots on the match HUD (right side) stayed on
--      the screen as empty circles after you used the GobbleGum in them. We hide
--      each empty slot. The other slots stay where they are. When every
--      slot is empty, the "Open" prompt under them goes too. And D-pad left,
--      which opens the GobbleGum menu, does nothing then (section 4).
--   2. THE FRAME: in the GobbleGum overview the "START :: EQUIPPED" frame
--      covered about two and a half GobbleGums instead of the first three. The
--      game pins the frame to the left edge of the pack and the row of
--      GobbleGums to its middle; where a screen draws the pack wider than its
--      file says (the overview in a match: 870 instead of 695), the row moves
--      and the frame does not. We move the frame over the first three, and
--      centre it on them up and down too (it sat 5 low, on the pack's border).
--      Its "START :: EQUIPPED" text stayed behind too, and touched the frame: we
--      centre it above the second GobbleGum, a little above the frame (2026-12-17).
--
-- What we learned in a match (poi_reg.log, 2026-12-15):
--   - A slot's data says which GobbleGum is in it. An empty slot holds the
--     game's "no GobbleGum" value (10 in that match), and the game's own check
--     (GOBBLEGUM, HAS_GOBBLEGUM below) answers false.
--   - In the menus the frame sits 5 wider than the first three GobbleGums on
--     each side, centred on them. In the overview in a match it was 88 too far
--     to the left.
--
-- Writes a log to cod25\poi_reg.log, lines "[cvp] gobblegum hud: ...".
--
-- Words used here:
--   slot       one circle on the match HUD, a widget the game builds for each
--              GobbleGum place (3 of them).
--   frame      the "START :: EQUIPPED" box drawn over the first GobbleGums.
--   row        the row of five GobbleGums under that frame.
--   rectangle  where something really is on the screen: left, top, right, bottom.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  local HIDE_EMPTY_SLOTS = true
  local HIDE_OPEN_PROMPT_WHEN_ALL_EMPTY = true   -- the "Open" prompt under the slots, once every slot is empty
  local BLOCK_OPEN_WHEN_ALL_EMPTY = true          -- D-pad left skips the empty GobbleGum menu and goes to the weapon
  local CENTRE_FRAME_ON_FIRST_THREE = true
  local CENTRE_LABEL_ON_FIRST_THREE = true        -- the "START :: EQUIPPED" text over the frame, above the second GobbleGum
  local LABEL_GAP_ABOVE_FRAME = 5                 -- screen pixels (on 1920 x 1080) between the text's box and the frame; the game had -1

  ---------------------------------------------------------------------------
  -- Names in the game (all hashed: the real names come from the public dump
  -- of the game's screen files, the hashes are what the game uses)
  ---------------------------------------------------------------------------
  local SLOT_LIST_WIDGET = "0x91ac3e89b457d0b1"   -- ZMGobbleGumModalList: the 3 slots on the match HUD
  local FRAME_WIDGET = "0x5118c692e83630c8"       -- GobbleGumStartEquipped: the "START :: EQUIPPED" frame
  -- Parts and data, as fields.
  local SLOT_LIST = "0x29dc929234996ed2"          -- the list in SLOT_LIST_WIDGET that holds the slots
  local OPEN_PROMPT = "0x5f77d88236631736"        -- in SLOT_LIST_WIDGET: the text under the slots, D-pad icon and "Open"
  -- Not touched: "0xbd508949ec3104f9" in SLOT_LIST_WIDGET is the D-pad up / down hint beside the
  -- slots. The game shows it only while the GobbleGum menu is open (see the devlog, 2026-12-15).
  local ROW = "0xda540426d753409c"                -- the row of GobbleGums, next to the frame in its parent
  local LABEL = "0x00c5df7b7eff8b6a"              -- the "START :: EQUIPPED" text, next to the frame in its parent (GobbleGumPack)
  local SLOT_GOBBLEGUM = "0x83cf8e8f9081468b"     -- in a slot's data: which GobbleGum is in it
  -- In the game's global table GOBBLEGUM:
  local NO_GOBBLEGUM = "0x145efcb6929e31e1"       -- the value SLOT_GOBBLEGUM has when the slot is empty
  local HAS_GOBBLEGUM = "0xc1dbbf2e5176f527"      -- the game's own check: ( gobblegum, player ) -> true when not empty
  -- In the game's LUI.GobbleGumLayer:
  local IS_MENU_OPEN = "0x2a03d95d9e3a9a1c"       -- ( player ) -> true while the GobbleGum menu is open

  ---------------------------------------------------------------------------
  -- A dvar is a named value of the game that scripts and menu files share.
  local GAME_HUD_DVAR = "cvp_game_hud"

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 100
  local MAX_KEPT_WIDGETS = 6             -- of each kind; older ones are dropped
  local SMALL_DIFFERENCE = 1.5           -- close enough, on a screen of 1920 x 1080
  local MAX_MOVES_IN_A_ROW = 20          -- then we leave the frame where it is
  local MAX_LOG_LINES = 200

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusGobbleGumHud")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    slot_lists = {},                     -- { widget, player, last_logged }
    hidden = setmetatable({}, { __mode = "k" }),   -- slot or prompt we hid -> its alpha before; forgotten with it
    frames = {},                         -- { widget, moves, last_logged }
    log_lines = 0,
  }
  rawset(_G, "CursedVanillaPlusGobbleGumHud", state)

  ---------------------------------------------------------------------------
  -- Small helpers (the same as in cursed_vanilla_plus_self_revive_icon_post.lua)
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  -- Lines written before the log is there wait for it (the first ones, such as "ready").
  local waiting_lines = {}
  local function log_line(message)
    if state.log_lines >= MAX_LOG_LINES then return end
    state.log_lines = state.log_lines + 1
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil then
      waiting_lines[#waiting_lines + 1] = message
      return
    end
    for _, waiting in ipairs(waiting_lines) do menu_log.add_line("gobblegum hud: " .. waiting) end
    waiting_lines = {}
    menu_log.add_line("gobblegum hud: " .. message)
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

  -- object:method(...), or nothing when that fails.
  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local results = { pcall(method, object, ...) }
    if results[1] then return unpack(results, 2, 5) end
    return nil
  end

  -- Keep every value a function returned, even trailing nils.
  local function keep_all_results(...) return { count = select("#", ...), ... } end

  -- True when this match shows the game's own HUD: leave the slots alone.
  local function wants_game_hud()
    local xhashdvar = rawget(_G, "xhashdvar")
    local read_dvar = get_field(rawget(_G, "Dvar"), "GetDvarString")
    if type(xhashdvar) ~= "function" or type(read_dvar) ~= "function" then return false end
    local succeeded, value = pcall(function() return read_dvar(xhashdvar(GAME_HUD_DVAR)) end)
    return succeeded and tostring(value) == "1"
  end

  -- The widget's rectangle on the screen, or nil while it has none.
  local function measure(widget)
    local left, top, right, bottom = call_method(widget, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return nil end
    if right - left < 1 or bottom - top < 1 then return nil end
    return { left = left, top = top, right = right, bottom = bottom }
  end

  local function describe(rectangle)
    if rectangle == nil then return "no rectangle" end
    return string.format("%.0f,%.0f to %.0f,%.0f", rectangle.left, rectangle.top, rectangle.right, rectangle.bottom)
  end

  -- The widget's children, in order.
  local function children_of(widget)
    local children, child = {}, call_method(widget, "getFirstChild")
    while child ~= nil and #children < 20 do
      children[#children + 1] = child
      child = call_method(child, "getNextSibling")
    end
    return children
  end

  local function keep(list, entry)
    list[#list + 1] = entry
    if #list > MAX_KEPT_WIDGETS then table.remove(list, 1) end
  end

  ---------------------------------------------------------------------------
  -- 1. Catch the widgets when the game builds them. Every widget built by name
  -- goes through MenuBuilder.BuildRegisteredType.
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build

  local function hook_widget_builder()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then original_build = nil; return end
    local slot_list_hash = tostring(to_hash(SLOT_LIST_WIDGET))
    local frame_hash = tostring(to_hash(FRAME_WIDGET))
    our_build = function(widget_name, options, ...)
      local results = keep_all_results(original_build(widget_name, options, ...))
      if state.active and results[1] ~= nil then
        pcall(function()
          local built = tostring(widget_name)
          if built == slot_list_hash then
            local player = type(options) == "table" and options.controllerIndex or 0
            keep(state.slot_lists, { widget = results[1], player = player })
          elseif built == frame_hash then
            keep(state.frames, { widget = results[1], moves = 0 })
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
    log_line("ready, hide empty slots: " .. tostring(HIDE_EMPTY_SLOTS) .. ", centre the frame: " .. tostring(CENTRE_FRAME_ON_FIRST_THREE))
  end

  ---------------------------------------------------------------------------
  -- 2. Hide the empty slots.
  ---------------------------------------------------------------------------
  -- true, false, or nil when we can't tell (then the slot is left alone).
  local function slot_has_gobblegum(slot, player)
    local gobblegum = get_field(call_method(slot, "GetDataSource"), SLOT_GOBBLEGUM)
    if gobblegum == nil then return nil end
    local gobblegum_table = rawget(_G, "GOBBLEGUM")
    local has_gobblegum = get_field(gobblegum_table, HAS_GOBBLEGUM)
    if type(has_gobblegum) == "function" then
      local succeeded, answer = pcall(has_gobblegum, gobblegum, player)
      if succeeded and type(answer) == "boolean" then return answer end
    end
    local no_gobblegum = get_field(gobblegum_table, NO_GOBBLEGUM)
    local value = call_method(gobblegum, "GetValue", player)
    if value == nil or no_gobblegum == nil then return nil end
    return value ~= no_gobblegum
  end

  -- Hide a slot or prompt: see-through, its own alpha kept to give back later.
  -- Every time, not once: the game may show it again with its own animations.
  local function hide(widget)
    if widget == nil then return end
    if not state.hidden[widget] then
      -- Kept as it is, also 0: a widget the game had made see-through stays so.
      local alpha = call_method(widget, "GetAlpha")
      state.hidden[widget] = type(alpha) == "number" and alpha or 1
    end
    call_method(widget, "SetAlpha", 0, 0)
  end

  -- Give a widget we hid its own alpha back.
  local function show(widget)
    if widget == nil or not state.hidden[widget] then return end
    call_method(widget, "SetAlpha", state.hidden[widget], 0)
    state.hidden[widget] = nil
  end

  local function show_all_again()
    for widget in pairs(state.hidden) do pcall(show, widget) end
  end

  local function hide_empty_slots()
    for _, entry in ipairs(state.slot_lists) do
      local text, slots_with_gobblegum, empty_slots = "", 0, 0
      for position, slot in ipairs(children_of(get_field(entry.widget, SLOT_LIST))) do
        local has_gobblegum = slot_has_gobblegum(slot, entry.player)
        if has_gobblegum == false then
          hide(slot)
          empty_slots = empty_slots + 1
        elseif has_gobblegum == true then
          show(slot)    -- a GobbleGum came back into it
          slots_with_gobblegum = slots_with_gobblegum + 1
        end
        text = text .. " " .. position .. ":" .. (has_gobblegum == nil and "unknown" or has_gobblegum and "shown" or "hidden")
      end
      -- The "Open" prompt, only when every slot is known to be empty.
      local all_empty = HIDE_OPEN_PROMPT_WHEN_ALL_EMPTY and empty_slots > 0 and slots_with_gobblegum == 0 and not text:find("unknown", 1, true)
      local prompt = get_field(entry.widget, OPEN_PROMPT)
      if all_empty then hide(prompt) else show(prompt) end
      if all_empty then text = text .. ", Open prompt hidden" end
      if text ~= entry.last_logged then
        entry.last_logged = text
        log_line("slots" .. text)
      end
    end
  end

  ---------------------------------------------------------------------------
  -- 3. Centre the frame on the first three GobbleGums, and its label above them.
  ---------------------------------------------------------------------------
  -- Moves a widget by a distance in screen pixels. Its place in its parent is not
  -- in screen pixels (the screen may scale it), so the distance is scaled first.
  -- False when the widget has no place we can use.
  local function move_on_screen(widget, rectangle, distance, distance_down)
    local place = call_method(widget, "GetAnchorsAndPosition")
    if type(place) ~= "table" or type(place.left) ~= "number" or type(place.right) ~= "number" or type(place.top) ~= "number"
      or type(place.bottom) ~= "number" or place.right - place.left < 1 or place.bottom - place.top < 1 then return false end
    local scale = (rectangle.right - rectangle.left) / (place.right - place.left)
    local scale_down = (rectangle.bottom - rectangle.top) / (place.bottom - place.top)
    if scale <= 0 or scale_down <= 0 then return false end
    local move, move_down = distance / scale, distance_down / scale_down
    call_method(widget, "SetAnchorsAndPosition", place.leftAnchor, place.rightAnchor, place.topAnchor, place.bottomAnchor,
      place.left + move, place.right + move, place.top + move_down, place.bottom + move_down)
    return true
  end

  -- The "START :: EQUIPPED" text: the game centres it on the frame's first place,
  -- so it stays behind when we move the frame, and its box touches the frame (the
  -- tail of the Q reaches inside). We centre it on the first three GobbleGums, so
  -- above the second one, and keep it LABEL_GAP_ABOVE_FRAME above the frame. The
  -- text is centred in its box, so the box's middle is the text's middle.
  local function place_label(entry, parent, first_three, frame_rectangle)
    local label = get_field(parent, LABEL)
    local label_rectangle = measure(label)
    if label_rectangle == nil then return end
    local distance = (first_three.left + first_three.right - label_rectangle.left - label_rectangle.right) / 2
    local distance_down = (frame_rectangle.top - LABEL_GAP_ABOVE_FRAME) - label_rectangle.bottom
    local text = "label " .. describe(label_rectangle) .. string.format(", %.0f off to the side, %.0f up or down", distance, distance_down)
    if text ~= entry.label_last_logged then
      entry.label_last_logged = text
      log_line(text)
    end
    if math.abs(distance) <= SMALL_DIFFERENCE and math.abs(distance_down) <= SMALL_DIFFERENCE then
      entry.label_moves = 0
      return
    end
    entry.label_moves = entry.label_moves or 0
    if entry.label_moves >= MAX_MOVES_IN_A_ROW then return end    -- something keeps moving it back: leave it
    if move_on_screen(label, label_rectangle, distance, distance_down) then
      entry.label_moves = entry.label_moves + 1
      log_line(string.format("label moved by %.0f to the side, %.0f down (screen pixels)", distance, distance_down))
    end
  end

  local function centre_frame(entry)
    local frame = entry.widget
    local parent = call_method(frame, "getParent")
    if parent == nil then return end    -- not on a screen (yet, or any more)
    local frame_rectangle = measure(frame)
    if frame_rectangle == nil then return end
    -- The GobbleGums of the row, from left to right.
    local gobblegums = {}
    for _, item in ipairs(children_of(get_field(parent, ROW))) do
      local rectangle = measure(item)
      if rectangle ~= nil then gobblegums[#gobblegums + 1] = rectangle end
    end
    if #gobblegums < 3 then return end
    table.sort(gobblegums, function(a, b) return a.left < b.left end)
    local first_three = { left = gobblegums[1].left, right = gobblegums[3].right,
      top = math.min(gobblegums[1].top, gobblegums[2].top, gobblegums[3].top),
      bottom = math.max(gobblegums[1].bottom, gobblegums[2].bottom, gobblegums[3].bottom) }
    if CENTRE_LABEL_ON_FIRST_THREE then place_label(entry, parent, first_three, frame_rectangle) end

    -- How far the frame's middle is from the middle of the first three: to the
    -- right, and down.
    local distance = (first_three.left + first_three.right - frame_rectangle.left - frame_rectangle.right) / 2
    local distance_down = (first_three.top + first_three.bottom - frame_rectangle.top - frame_rectangle.bottom) / 2
    local text = "frame " .. describe(frame_rectangle) .. ", first three " .. describe(first_three) .. string.format(", %.0f off to the side, %.0f up or down", distance, distance_down)
    if text ~= entry.last_logged then
      entry.last_logged = text
      log_line(text)
    end
    if math.abs(distance) <= SMALL_DIFFERENCE and math.abs(distance_down) <= SMALL_DIFFERENCE then
      entry.moves = 0
      return
    end
    if entry.moves >= MAX_MOVES_IN_A_ROW then return end    -- something keeps moving it back: leave it
    if move_on_screen(frame, frame_rectangle, distance, distance_down) then
      entry.moves = entry.moves + 1
      log_line(string.format("frame moved by %.0f to the side, %.0f down (screen pixels)", distance, distance_down))
    end
  end

  ---------------------------------------------------------------------------
  -- 4. D-pad left skips the GobbleGum menu while every slot is empty. The game
  -- opens the menu in LUI.GobbleGumLayer.TrapsInput( layer, event, ... ): a
  -- D-pad left press sets "menu open", without asking whether you have any
  -- GobbleGum (its keyboard key does ask). An empty menu then acts strangely
  -- once you pick a GobbleGum up. We wrap that function and keep that one
  -- press from it. Its answer says who takes the press: true = the HUD, false =
  -- the weapon (select fire, a double tap inspects). We answer false, so the
  -- press goes to the weapon (answering true took it from the weapon, 2026-12-16).
  -- Everything else, the release too, goes to the game.
  ---------------------------------------------------------------------------
  local gobblegum_layer, original_traps_input, our_traps_input

  -- True when the newest slot list of this player has slots and all are empty.
  local function all_slots_empty(player)
    for position = #state.slot_lists, 1, -1 do
      local entry = state.slot_lists[position]
      if entry.player == player then
        local slots = children_of(get_field(entry.widget, SLOT_LIST))
        if #slots > 0 then
          for _, slot in ipairs(slots) do
            if slot_has_gobblegum(slot, player) ~= false then return false end
          end
          return true
        end
      end
    end
    return false
  end

  local function is_open_press_to_block(layer, event)
    if type(event) ~= "table" or event.qualifier ~= "dpad" or event.button ~= "left" or not event.down then return false end
    local player = get_field(layer, "_controllerIndex") or 0
    local is_menu_open = get_field(gobblegum_layer, IS_MENU_OPEN)
    if type(is_menu_open) == "function" and is_menu_open(player) ~= false then return false end    -- open, or can't tell: the game's
    if wants_game_hud() then return false end    -- the empty slots show, so the menu opens as the game has it
    if not all_slots_empty(player) then return false end
    log_line("D-pad left goes to the weapon: no GobbleGum to open")
    return true
  end

  local function hook_open_button()
    gobblegum_layer = get_field(rawget(_G, "LUI"), "GobbleGumLayer")
    local traps_input = get_field(gobblegum_layer, "TrapsInput")
    if type(traps_input) ~= "function" then return end
    original_traps_input = traps_input
    our_traps_input = function(layer, event, ...)
      if state.active and not state.input_seen then
        state.input_seen = true
        log_line("D-pad left: the GobbleGum layer passes input through our wrapper")
      end
      if state.active then
        local succeeded, block = pcall(is_open_press_to_block, layer, event)
        if succeeded and block then return false end    -- false: not the HUD's, the weapon gets it
      end
      return original_traps_input(layer, event, ...)
    end
    if pcall(function() gobblegum_layer.TrapsInput = our_traps_input end) then
      log_line("D-pad left: ready")
    else
      our_traps_input = nil
      log_line("D-pad left: the GobbleGum layer can't be changed, D-pad left stays as it is")
    end
  end

  ---------------------------------------------------------------------------
  -- Start, and undo (used when this file is loaded again)
  ---------------------------------------------------------------------------
  function state.stop()
    state.active = false
    if our_build ~= nil and menu_builder.BuildRegisteredType == our_build then
      menu_builder.BuildRegisteredType = original_build
    end
    if our_traps_input ~= nil and gobblegum_layer.TrapsInput == our_traps_input then
      pcall(function() gobblegum_layer.TrapsInput = original_traps_input end)
    end
    show_all_again()
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)

  local was_game_hud = false
  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(function()
      if original_build == nil then hook_widget_builder() end    -- MenuBuilder may come later than this file
      if BLOCK_OPEN_WHEN_ALL_EMPTY and original_traps_input == nil then hook_open_button() end    -- the same for the GobbleGum layer
      local game_hud = wants_game_hud()
      if game_hud ~= was_game_hud then
        was_game_hud = game_hud
        log_line(game_hud and "slots left to the game in this match" or "empty slots get hidden")
        if game_hud then show_all_again() end
      end
      if HIDE_EMPTY_SLOTS and not game_hud then hide_empty_slots() end
      if CENTRE_FRAME_ON_FIRST_THREE then
        for _, entry in ipairs(state.frames) do centre_frame(entry) end
      end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
