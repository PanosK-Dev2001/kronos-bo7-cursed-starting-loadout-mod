-- Cursed Vanilla Plus: the BO6 tile on the Camos screen of the Gunsmith looks
-- like the other tiles and says BO6, instead of showing the BlackCell logo.
--
-- Why it was wrong: the screen shows a few columns of tiles at a time and uses
-- its tile widgets again while you scroll. The BlackCell tile is "premium":
-- its name turns yellow and is hidden, the BlackCell logo is shown and its frame
-- is yellow. When that widget is used again for a normal tile, the game forgets
-- to undo this.
-- With the tiles Kronos adds, the one that got the old BlackCell widget was BO6.
--
-- How: when the game builds a tile, we add a watcher to it. The watcher is
-- called each time the widget gets a tile to show, and when that is a normal
-- one after a premium one, it undoes the premium look.
--
-- The hook on the game function is in cursed_vanilla_plus_menu_fix_runner_post.lua.

do
  ---------------------------------------------------------------------------
  -- Names of the game
  ---------------------------------------------------------------------------
  local CAMO_TILE_WIDGET = "0x20ed8920b4bf0da1"
  -- Parts of the widget
  local NAME_TEXT = "0x5bd2e7ffb1224e91"
  local BLACKCELL_LOGO = "0x1c828eac77b06b7f"
  local FRAME = "0x65366faf6a291813"     -- background, border and the glow of the selected tile
  -- The normal colour of the name, in the game's table of colours (SWATCHES)
  local COLOR_GROUP, NAME_COLOR = "0xd0fc60310d4a2ef9", "0x0871f5414ac580f9"
  -- What a tile shows, in the data the game gives the widget
  local TEXT_DATA, NAME_DATA = "0x4171ce3b7cadb207", "0x2d21d7cd66bd5a5d"
  local LOOK_DATA, IS_PREMIUM_DATA = "0x31adc8e93100b78e", "0x5941536f0f84a627"
  -- In the game's ACTIONS module: (widget, controller, look) gives a widget
  -- another look. Other screens use it to set this same frame back to normal.
  local SET_LOOK = "0x52ba1b6fe5fa3c7b"
  local NORMAL_LOOK = "0x7ad14c6e7156b923"

  local fix = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",   -- builds every widget of the game: (widget, options) -> the widget
    only_for = CAMO_TILE_WIDGET,
  }

  local function key(hash) return fix.game_hash("PushXHash", hash) end

  local function undo_premium_look(tile, controller)
    local name_text = tile[key(NAME_TEXT)]
    name_text:SetVisible(true)
    name_text:SetAlpha(1, 0)                 -- 0: at once
    name_text:SetRGB(rawget(_G, "SWATCHES")[key(COLOR_GROUP)][key(NAME_COLOR)], 0)
    tile[key(BLACKCELL_LOGO)]:SetVisible(false)
    rawget(_G, "ACTIONS")[key(SET_LOOK)](tile[key(FRAME)], controller, key(NORMAL_LOOK))
  end

  -- Only for the log.
  local function tile_name(tile, controller)
    local succeeded, name = pcall(function()
      return tile:GetDataSource()[key(TEXT_DATA)][key(NAME_DATA)]:GetValue(controller)
    end)
    return succeeded and tostring(name) or "?"
  end

  -- answers: the new widget.
  function fix.change_answers(answers, log_line, _, options)
    local tile = answers[1]
    if tile == nil then return end
    local controller = type(options) == "table" and options.controllerIndex or 0
    -- True while the widget has the premium look, or had it when we came.
    local may_look_premium = true

    local function get_is_premium(tile_data) return tile_data[key(LOOK_DATA)][key(IS_PREMIUM_DATA)] end
    local function on_new_tile(is_premium)
      if is_premium == true then
        may_look_premium = true
      elseif is_premium == false and may_look_premium then
        may_look_premium = false
        local succeeded, error_message = pcall(undo_premium_look, tile, controller)
        log_line(succeeded and ("normal look for " .. tile_name(tile, controller)) or ("ERROR: " .. tostring(error_message)))
      end
    end
    tile:AddDataSourceSubscriber(tile, get_is_premium, on_new_tile)
    log_line("watching the tiles")
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["camo categories"] = fix
end
