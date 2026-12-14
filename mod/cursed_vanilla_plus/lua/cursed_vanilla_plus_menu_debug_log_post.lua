-- Cursed Vanilla Plus: the menu part's debug log. Changes nothing in the
-- game.
--
-- Writes a few lines to Kronos's own log, cod25\poi_reg.log, while the
-- loadout menus are open. Every line starts with "[cvp]", so it is easy to
-- find. Kronos starts that log from scratch at every game start.
--
-- The menu part (cursed_vanilla_plus_menu_loadout_post.lua) calls add_line().
-- Lua files of a mod cannot include each other, so they meet in a global
-- table: CursedVanillaPlusMenuLog. Without this file the menu part works
-- the same, it just writes no log.

do
  ---------------------------------------------------------------------------
  -- Settings
  ---------------------------------------------------------------------------
  local DEBUG_LOG = true                 -- false: write nothing
  local LINE_START = "[cvp] "

  local menu_log = {}

  function menu_log.add_line(message)
    if not DEBUG_LOG then return end
    pcall(function() rawget(_G, "KRONOS").log(LINE_START .. tostring(message)) end)
  end

  rawset(_G, "CursedVanillaPlusMenuLog", menu_log)
end
