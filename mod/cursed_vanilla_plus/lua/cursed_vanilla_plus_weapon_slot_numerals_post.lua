-- Cursed Vanilla Plus: the Roman numeral boxes beside the ammo.
--
-- Beside the ammo the game draws one box per weapon slot: I, II and, with Mule
-- Kick, III. The box of the weapon in your hands lights up in that weapon's
-- rarity colour. Box III looked brighter than boxes I and II, whatever the
-- weapon (the user's report, 2026-12-17).
--
-- Why: each box is three parts in the game's widget HudActiveWeapon:
--   backer   the box, in the rarity colour at 40 percent (all three the same)
--   numeral  the text I, II or III
--   piece    a small picture in the full rarity colour over the box's left edge
-- The game shows box III's piece, but hides the pieces of boxes I and II (each
-- piece's visibility follows a different setting of the game). Seen in a match
-- with the HUD numeral diagnostic, now tools/ui_inspector (poi_reg.log, 2026-12-17): box III's piece was
-- on the screen in every look, the other two never.
--
-- What we do: show the pieces of boxes I and II whenever their numeral shows.
-- The game still gives them their colour and fades them in and out with the
-- selected box, exactly as it does box III's piece.
--
-- On in every Zombies mode, with every HUD theme, but not in standard and Survival
-- with the HUD option of CVP OPTIONS off (2026-12-18): our script
-- (scripts/cursed_vanilla_plus.gsc) sets the dvar SWITCH_DVAR to 1 there.
--
-- Writes a log to cod25\poi_reg.log, lines "[cvp] weapon slot numerals: ...".

do
  ---------------------------------------------------------------------------
  -- Names in the game (all hashed: the real names come from the public dump
  -- of the game's screen files, the hashes are what the game uses)
  ---------------------------------------------------------------------------
  local SWITCH_DVAR = "cvp_bright_weapon_slot_numerals"
  local WEAPON_WIDGET = "0x9caf71225181fa24"        -- HudActiveWeapon: the numeral boxes beside the ammo
  -- Parts of it, as fields. Box I is the top one.
  local BOXES = {
    { name = "I",   numeral = "0x2404156586a83911", piece = "0x103cc972c3535ea9" },
    { name = "II",  numeral = "0xf771aff3d07c0099", piece = "0x6e181d2f481b0b91" },
  }
  local BOX_III_PIECE = "0xcc78ab6175bb65bb"         -- only read, for the log: the piece the game does show

  ---------------------------------------------------------------------------
  -- Timings and limits
  ---------------------------------------------------------------------------
  local CHECK_EVERY_MS = 100
  local MAX_KEPT_WIDGETS = 6             -- older ones are dropped
  local MAX_LOG_LINES = 100

  ---------------------------------------------------------------------------
  -- State. If this file runs again (UI reload), the old copy is undone first.
  ---------------------------------------------------------------------------
  local previous_copy = rawget(_G, "CursedVanillaPlusWeaponSlotNumerals")
  if type(previous_copy) == "table" and type(previous_copy.stop) == "function" then
    pcall(previous_copy.stop)
  end

  local state = {
    active = true,                       -- false once a newer copy of this file took over
    widgets = {},                        -- { widget, last_logged }
    shown = setmetatable({}, { __mode = "k" }),   -- pieces we made visible; forgotten with them
    log_lines = 0,
  }
  rawset(_G, "CursedVanillaPlusWeaponSlotNumerals", state)

  ---------------------------------------------------------------------------
  -- Small helpers (the same as in cursed_vanilla_plus_gobblegum_hud_post.lua)
  ---------------------------------------------------------------------------
  -- The log is a file of its own, which may load after this one.
  local waiting_lines = {}
  local function log_line(message)
    if state.log_lines >= MAX_LOG_LINES then return end
    state.log_lines = state.log_lines + 1
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil then
      waiting_lines[#waiting_lines + 1] = message
      return
    end
    for _, waiting in ipairs(waiting_lines) do menu_log.add_line("weapon slot numerals: " .. waiting) end
    waiting_lines = {}
    menu_log.add_line("weapon slot numerals: " .. message)
  end

  local function to_hash(name)
    local xhash = rawget(_G, "xhash")
    if type(xhash) ~= "function" then return nil end
    local succeeded, hash = pcall(xhash, name)
    if succeeded then return hash end
    return nil
  end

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

  local function call_method(object, method_name, ...)
    local method = get_field(object, method_name)
    if type(method) ~= "function" then return nil end
    local results = { pcall(method, object, ...) }
    if results[1] then return unpack(results, 2, 5) end
    return nil
  end

  local function keep_all_results(...) return { count = select("#", ...), ... } end

  local function read_switch()
    local xhashdvar = rawget(_G, "xhashdvar")
    local read_dvar = get_field(rawget(_G, "Dvar"), "GetDvarString")
    if type(xhashdvar) ~= "function" or type(read_dvar) ~= "function" then return false end
    local succeeded, value = pcall(function() return read_dvar(xhashdvar(SWITCH_DVAR)) end)
    return succeeded and tostring(value) == "1"
  end

  -- "shown 1.00", "hidden" or "-" (no such part).
  local function describe(part)
    if part == nil then return "-" end
    if call_method(part, "IsVisible") ~= true then return "hidden" end
    local alpha = call_method(part, "GetAlpha")
    return type(alpha) == "number" and string.format("shown %.2f", alpha) or "shown"
  end

  ---------------------------------------------------------------------------
  -- 1. Catch the widget when the game builds it. Every widget built by name
  -- goes through MenuBuilder.BuildRegisteredType.
  ---------------------------------------------------------------------------
  local menu_builder, original_build, our_build

  local function hook_widget_builder()
    menu_builder = rawget(_G, "MenuBuilder")
    original_build = get_field(menu_builder, "BuildRegisteredType")
    if type(original_build) ~= "function" then original_build = nil; return end
    local widget_hash = tostring(to_hash(WEAPON_WIDGET))
    our_build = function(widget_name, options, ...)
      local results = keep_all_results(original_build(widget_name, options, ...))
      if state.active and results[1] ~= nil then
        pcall(function()
          if tostring(widget_name) == widget_hash then
            state.widgets[#state.widgets + 1] = { widget = results[1] }
            if #state.widgets > MAX_KEPT_WIDGETS then table.remove(state.widgets, 1) end
          end
        end)
      end
      return unpack(results, 1, results.count)
    end
    menu_builder.BuildRegisteredType = our_build
    log_line("ready")
  end

  ---------------------------------------------------------------------------
  -- 2. Show the pieces of boxes I and II while their numeral shows.
  ---------------------------------------------------------------------------
  local function brighten(entry)
    local text = " "
    for position, box in ipairs(BOXES) do
      local numeral = get_field(entry.widget, box.numeral)
      local piece = get_field(entry.widget, box.piece)
      if numeral ~= nil and piece ~= nil then
        local wanted = call_method(numeral, "IsVisible") == true
        if call_method(piece, "IsVisible") ~= wanted then
          call_method(piece, "SetVisible", wanted)
          if wanted then state.shown[piece] = true end
        end
      end
      text = text .. (position > 1 and ", " or "") .. box.name .. ": " .. describe(piece)
    end
    text = text .. ", III: " .. describe(get_field(entry.widget, BOX_III_PIECE))
    -- Logged when a piece shows or hides, not every fade.
    local short = text:gsub(" %d%.%d%d", "")
    if short ~= entry.last_logged then
      entry.last_logged = short
      log_line("pieces" .. text)
    end
  end

  -- Switched off (another mode): hide again the pieces we showed.
  local function undo()
    for piece in pairs(state.shown) do pcall(call_method, piece, "SetVisible", false) end
    state.shown = setmetatable({}, { __mode = "k" })
  end

  ---------------------------------------------------------------------------
  -- Start, and undo (used when this file is loaded again)
  ---------------------------------------------------------------------------
  function state.stop()
    state.active = false
    if our_build ~= nil and menu_builder.BuildRegisteredType == our_build then
      menu_builder.BuildRegisteredType = original_build
    end
    undo()
  end

  -- A timer is an empty widget of our own.
  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)

  local was_on = false
  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(function()
      if original_build == nil then hook_widget_builder() end    -- MenuBuilder may come later than this file
      local on = read_switch()
      if on ~= was_on then
        was_on = on
        log_line(on and "on" or "off")
        if not on then undo() end
      end
      if on then
        for _, entry in ipairs(state.widgets) do brighten(entry) end
      end
    end)
    if not succeeded then log_line("ERROR " .. tostring(error_message)) end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
