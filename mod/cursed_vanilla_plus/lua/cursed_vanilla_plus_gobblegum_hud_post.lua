-- Cursed Vanilla Plus: the GobbleGum HUD. FOR NOW THIS FILE ONLY WRITES A LOG
-- and changes nothing on the screen.
--
-- Two things look wrong, in every Zombies mode:
--   1. The GobbleGum slots on the match HUD (right side) stay on the screen as
--      empty circles after you use the GobbleGum in them.
--   2. In the GobbleGum overview the "START :: EQUIPPED" frame covers about two
--      and a half GobbleGums instead of the first three.
-- Before we change them we need to see, in a real match, how the game tells an
-- empty slot and where the frame and the GobbleGums really are. This file logs
-- that to cod25\poi_reg.log, lines "[cvp] gobblegum hud: ...".
--
-- Words used here:
--   slot       one circle on the match HUD, a widget the game builds for each
--              GobbleGum place (3 of them).
--   frame      the "START :: EQUIPPED" box drawn over the first GobbleGums.
--   row        the row of five GobbleGums under that frame.
--   rectangle  where something really is on the screen: left, top, right, bottom.
--
-- On in every Zombies mode and with every HUD theme (the user's decision,
-- 2026-12-15).

do
  ---------------------------------------------------------------------------
  -- Names in the game (all hashed: the real names come from the public dump
  -- of the game's screen files, the hashes are what the game uses)
  ---------------------------------------------------------------------------
  local SLOT_LIST_WIDGET = "0x91ac3e89b457d0b1"   -- ZMGobbleGumModalList: the 3 slots on the match HUD
  local SLOT_WIDGET = "0x2b865f045351bbd5"        -- ZMGobbleGumModalHUDItem: one slot
  local FRAME_WIDGET = "0x5118c692e83630c8"       -- GobbleGumStartEquipped: the "START :: EQUIPPED" frame
  -- Parts and data, as fields.
  local SLOT_LIST = "0x29dc929234996ed2"          -- the list in SLOT_LIST_WIDGET that holds the slots
  local ROW = "0xda540426d753409c"                -- the row of GobbleGums, next to the frame in its parent
  local SLOT_GOBBLEGUM = "0x83cf8e8f9081468b"     -- in a slot's data: which GobbleGum is in it
  -- In the game's global table GOBBLEGUM:
  local NO_GOBBLEGUM = "0x145efcb6929e31e1"       -- the value SLOT_GOBBLEGUM has when the slot is empty
  local HAS_GOBBLEGUM = "0xc1dbbf2e5176f527"      -- the game's own check: ( gobblegum, player ) -> true when not empty

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 1000
  local MAX_KEPT_WIDGETS = 6             -- of each kind; older ones are dropped
  local MAX_ROW_ITEMS_LOGGED = 6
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
    slots = {},                          -- slots built by name: { widget, player, last_logged }
    frames = {},                         -- { widget, last_logged }
    log_lines = 0,
  }
  rawset(_G, "CursedVanillaPlusGobbleGumHud", state)

  ---------------------------------------------------------------------------
  -- Small helpers (the same as in cursed_vanilla_plus_self_revive_icon_post.lua)
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil or state.log_lines >= MAX_LOG_LINES then return end
    state.log_lines = state.log_lines + 1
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

  -- The widget's rectangle on the screen, or nil while it has none.
  local function measure(widget)
    local left, top, right, bottom = call_method(widget, "getCurrentGlobalRect")
    if type(left) ~= "number" or type(top) ~= "number" or type(right) ~= "number" or type(bottom) ~= "number" then return nil end
    return { left = left, top = top, right = right, bottom = bottom }
  end

  local function describe(rectangle)
    if rectangle == nil then return "no rectangle" end
    return string.format("%.0f,%.0f to %.0f,%.0f (%.0f wide)", rectangle.left, rectangle.top, rectangle.right, rectangle.bottom, rectangle.right - rectangle.left)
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
    local slot_hash = tostring(to_hash(SLOT_WIDGET))
    local frame_hash = tostring(to_hash(FRAME_WIDGET))
    our_build = function(widget_name, options, ...)
      local results = keep_all_results(original_build(widget_name, options, ...))
      if state.active and results[1] ~= nil then
        pcall(function()
          local built = tostring(widget_name)
          local player = type(options) == "table" and options.controllerIndex or 0
          if built == slot_list_hash then
            keep(state.slot_lists, { widget = results[1], player = player })
            log_line("slot list built, player " .. tostring(player))
          elseif built == slot_hash then
            keep(state.slots, { widget = results[1], player = player })
            log_line("slot built by name, player " .. tostring(player))
          elseif built == frame_hash then
            keep(state.frames, { widget = results[1] })
            log_line("START :: EQUIPPED frame built")
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
    log_line("ready")
  end

  ---------------------------------------------------------------------------
  -- 2. Log the slots: their rectangle and what the game says is in them.
  ---------------------------------------------------------------------------
  local function describe_slot(slot, player)
    local gobblegum_table = rawget(_G, "GOBBLEGUM")
    local gobblegum = get_field(call_method(slot, "GetDataSource"), SLOT_GOBBLEGUM)
    local value = call_method(gobblegum, "GetValue", player)
    local text = describe(measure(slot)) .. ", gobblegum " .. tostring(value)
    text = text .. ", empty value " .. tostring(get_field(gobblegum_table, NO_GOBBLEGUM))
    local has_gobblegum = get_field(gobblegum_table, HAS_GOBBLEGUM)
    if type(has_gobblegum) == "function" and gobblegum ~= nil then
      local succeeded, answer = pcall(has_gobblegum, gobblegum, player)
      text = text .. ", game says has one: " .. (succeeded and tostring(answer) or "ERROR")
    end
    return text
  end

  local function log_slots()
    for _, entry in ipairs(state.slot_lists) do
      local list = get_field(entry.widget, SLOT_LIST)
      local slots = children_of(list)
      local text = "slot list " .. describe(measure(entry.widget)) .. ", list " .. describe(measure(list)) .. ", " .. #slots .. " children"
      for position, slot in ipairs(slots) do
        text = text .. " | " .. position .. ": " .. describe_slot(slot, entry.player)
      end
      if text ~= entry.last_logged then
        entry.last_logged = text
        log_line(text)
      end
    end
    for position, entry in ipairs(state.slots) do
      local text = "slot " .. position .. ": " .. describe_slot(entry.widget, entry.player)
      if text ~= entry.last_logged then
        entry.last_logged = text
        log_line(text)
      end
    end
  end

  ---------------------------------------------------------------------------
  -- 3. Log the frame: its rectangle, its parent, and the GobbleGums in the row
  -- next to it.
  ---------------------------------------------------------------------------
  local function log_frames()
    for position, entry in ipairs(state.frames) do
      local frame_rectangle = measure(entry.widget)
      local parent = call_method(entry.widget, "getParent")
      if frame_rectangle ~= nil and parent ~= nil then
        local row = get_field(parent, ROW)
        local text = "frame " .. position .. " " .. describe(frame_rectangle)
          .. ", parent " .. tostring(get_field(parent, "id")) .. " " .. describe(measure(parent))
          .. ", row " .. describe(measure(row))
        local items = children_of(row)
        text = text .. ", " .. #items .. " in the row"
        for item_position, item in ipairs(items) do
          if item_position > MAX_ROW_ITEMS_LOGGED then break end
          text = text .. " | " .. item_position .. ": " .. describe(measure(item))
        end
        if text ~= entry.last_logged then
          entry.last_logged = text
          log_line(text)
        end
      end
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
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)

  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(function()
      if original_build == nil then hook_widget_builder() end    -- MenuBuilder may come later than this file
      log_slots()
      log_frames()
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
