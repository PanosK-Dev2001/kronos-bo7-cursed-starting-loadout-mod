-- Cursed Vanilla Plus: chosen operators get a crew background on the operator
-- select screen, like the Zombies crew.
--
-- How the game does it: every operator tile has a crew image behind the
-- operator's picture. The game shows it only for operators made for this game
-- (the Zombies crew). Each time a tile gets an operator to show, the game calls
-- one function of the tile that shows or hides that image.
--
-- How: when the game builds a tile, we wrap that function. After the game's
-- own choice, a chosen operator gets its background. The screen reuses its
-- tiles while you scroll, so this runs again for every operator a tile gets.
--
-- The game's crew image is the background and an animated effect in one. The
-- user first wanted only the background (a plain colour of ours, "plain"),
-- then chose the crew's own image after all (2026-12-17).
--
-- The hook on the game function is in cursed_vanilla_plus_menu_fix_runner_post.lua.

do
  ---------------------------------------------------------------------------
  -- SETTINGS
  ---------------------------------------------------------------------------
  -- [loot id] = the look:
  --   "crew"   the game's own crew image, the same as the Zombies crew
  --   "plain"  only a background colour, PLAIN_BACKGROUND_COLOR
  local BACKGROUND_OPERATORS = {
    [149896] = "crew",                   -- THE WARDEN, place 10
    [98182] = "crew",                    -- T.E.D.D., place 11
  }
  -- BO6 operators (no loot id): by name as the game shows it in English, the
  -- BO6 tab's places (2026-12-17).
  local BACKGROUND_BO6_OPERATORS = {
    ["KLAUS"] = "crew",                  -- place 6 of the BO6 tab
    ["BRUTUS"] = "crew",                 -- place 7 of the BO6 tab
  }
  -- Red, green and blue, from 0 to 1. The screen shows it about 1.5 times as bright:
  -- this gives the crew's purple, about 116, 68, 120 of 255 on the screen.
  local PLAIN_BACKGROUND_COLOR = { r = 0.29, g = 0.15, b = 0.30 }

  ---------------------------------------------------------------------------
  -- Names of the game
  ---------------------------------------------------------------------------
  local OPERATOR_TILE_WIDGET = "0x830b559187400e41"   -- one tile of the operator grid
  -- Parts of the tile
  local CREW_IMAGE = "0x3281713f79b37c0c"             -- shown for the Zombies crew only
  local PICTURE = "0x2ab612888528489a"                -- the operator's picture
  -- A function of the tile: (tile, operator details) shows or hides CREW_IMAGE.
  local SHOW_CREW_IMAGE = "0x5bd0e218f082370c"

  local fix = {
    module_name = "MenuBuilder",
    function_name = "BuildRegisteredType",   -- builds every widget of the game: (widget, options) -> the widget
    only_for = OPERATOR_TILE_WIDGET,
  }

  local function key(hash) return fix.game_hash("PushXHash", hash) end

  -- Our own background, made once for each tile, under the picture.
  local function plain_background_of(tile)
    if tile.cvp_plain_background == nil then
      local background = LUI.UIImage.new()
      background:SetRGB(PLAIN_BACKGROUND_COLOR)
      -- The same place as the picture: the whole tile.
      background:SetAnchorsAndPosition(0, 0, 1, 0, 1, -1, -125, 0)
      background:addElementBefore(tile[key(PICTURE)])
      tile.cvp_plain_background = background
    end
    return tile.cvp_plain_background
  end

  -- A BO6 operator's name to compare by: only its letters and digits, in capitals
  -- (the game puts an invisible 0x1F byte before every name, and some end with a
  -- space). nil for a BO7 operator.
  local function bo6_name(operator)
    if type(operator) ~= "table" or operator.lootIndex ~= nil then return nil end   -- BO7: has a lootIndex
    local succeeded, name = pcall(function() return (rawget(_G, "Engine").Localize(operator.name)) end)
    if not succeeded or type(name) ~= "string" then return nil end
    return (string.upper(name):gsub("[^%w]", ""))
  end

  local background_by_bo6_name = {}
  for name, look in pairs(BACKGROUND_BO6_OPERATORS) do
    background_by_bo6_name[(string.upper(name):gsub("[^%w]", ""))] = look
  end

  -- After the game's choice: the look of the operator the tile shows now (the
  -- tile keeps that operator in _operatorInfo).
  local function give_background(tile, log_line)
    local loot_id = tonumber(tile._operatorLootID)
    local look = loot_id and BACKGROUND_OPERATORS[loot_id]
    if look == nil then
      local name = bo6_name(tile._operatorInfo)
      look = name and background_by_bo6_name[name]
      loot_id = name or loot_id
    end
    if look == "crew" then
      local crew_image = tile[key(CREW_IMAGE)]
      if crew_image == nil then
        log_line("no crew image on the tile, for " .. tostring(loot_id))
      else
        crew_image:SetVisible(true)
        log_line("crew image for " .. tostring(loot_id))
      end
    end
    if look == "plain" or tile.cvp_plain_background ~= nil then
      plain_background_of(tile):SetVisible(look == "plain")
      if look == "plain" then log_line("plain background for " .. tostring(loot_id)) end
    end
  end

  -- answers: the new tile.
  function fix.change_answers(answers, log_line)
    local tile = answers[1]
    if tile == nil then return end
    local show_crew_image = tile[key(SHOW_CREW_IMAGE)]
    if type(show_crew_image) ~= "function" then
      log_line("no crew image function on the tile")
      return
    end
    tile[key(SHOW_CREW_IMAGE)] = function(this_tile, ...)
      show_crew_image(this_tile, ...)
      local succeeded, error_message = pcall(give_background, this_tile, log_line)
      if not succeeded then log_line("ERROR: " .. tostring(error_message)) end
    end
    log_line("watching the tiles")
  end

  local fixes = rawget(_G, "CursedVanillaPlusMenuFixes")
  if type(fixes) ~= "table" then
    fixes = {}
    rawset(_G, "CursedVanillaPlusMenuFixes", fixes)
  end
  fixes["operator backgrounds"] = fix
end
