-- Cursed Vanilla Plus: the game's own score feed in standard, Survival, Directed and Rogue Run matches.
--
-- The game shows a kill in the middle of the screen: "+150 Critical Melee Kill". Cursed
-- shows only numbers beside your player card instead. Kronos gives the other modes
-- the Cursed way too, in two halves:
--   1. its script cursedpointshud.gscc turns the text in the middle off
--   2. its menu file cursed_points_hud_post.lua draws the numbers beside the card
-- Directed always gets the game's own feed back, standard, Survival and Rogue Run with the HUD
-- option of CVP OPTIONS off. Our script (scripts/cursed_vanilla_plus.gsc) undoes half 1 and sets the dvar
-- SWITCH_DVAR to 1; this file then switches half 2 off, with the switch Kronos's file
-- has for it. A dvar is a named value of the game that scripts and menu files share.
-- In every other match Kronos's numbers stay as they are.
--
-- Log lines "[cvp] score feed: ..." in cod25\poi_reg.log.

do
  local SWITCH_DVAR = "cvp_game_hud"
  local KRONOS_NUMBERS = "LumenCursedPointsP2"     -- the global table of Kronos's file
  local CHECK_EVERY_MS = 250                       -- the menu files can load before the script has run

  -- One table for every copy of this file: a copy loaded again takes over.
  local shared = rawget(_G, "CursedVanillaPlusScoreFeed") or {}
  rawset(_G, "CursedVanillaPlusScoreFeed", shared)
  shared.copy = (shared.copy or 0) + 1
  local this_copy = shared.copy

  local function log_line(message)
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log ~= nil then menu_log.add_line("score feed: " .. message) end
  end

  local function wants_game_feed()
    return tostring(rawget(_G, "Dvar").GetDvarString(rawget(_G, "xhashdvar")(SWITCH_DVAR))) == "1"
  end

  local function check()
    local numbers = rawget(_G, KRONOS_NUMBERS)
    if type(numbers) ~= "table" or type(numbers.Disable) ~= "function" then return end
    if wants_game_feed() then
      if numbers.enabled then
        numbers.Disable()
        shared.switched_off = true
        log_line("the game's own feed, Kronos's numbers are off")
      end
    elseif shared.switched_off then
      -- Only when we switched them off ourselves.
      numbers.enabled = true
      shared.switched_off = false
      log_line("Kronos's numbers are on again")
    end
  end

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if shared.copy ~= this_copy then return end
    local succeeded, error_message = pcall(check)
    if not succeeded and not shared.logged_error then
      shared.logged_error = true
      log_line("ERROR: " .. tostring(error_message))
    end
    timer:Wait(CHECK_EVERY_MS).onComplete = check_again
  end
  check_again()
end
