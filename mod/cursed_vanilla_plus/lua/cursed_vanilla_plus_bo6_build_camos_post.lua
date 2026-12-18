-- Cursed Vanilla Plus: your BO6 Zombie Builds keep their camo in a match.
--
-- A BO6 weapon from the Mystery Box or the ground gets the attachments of your
-- Zombie Build, but came without its camo (the user, 2026-12-18).
--
-- Why: the game cannot keep a Zombie Build for a BO6 weapon, so Kronos keeps it
-- (Assets/Lua/bo6_zombie_builds_post.lua) as text in 40 settings of the game
-- (dvars), kronos_bo6_zmb to kronos_bo6_zmb39, and gives it to you in the match
-- (custom_scripts/zm_bo6_builds.gsc). For a build saved in the Gunsmith, Kronos
-- writes down the attachments and the place of the build in your list, not the
-- camo. The match script does read a camo, "name@c=...", when there is one.
--
-- How: every few seconds in the menus we go through those builds, ask the game for
-- the camo of each saved build and add what is missing. A camo you change later is
-- followed, and one you take off is removed. Nothing is written when all is right.
-- Kronos's own Lua keeps our entries when it writes another weapon's build.
--
-- The text, weapon by weapon:
--   t10_sm_p21_pparis90=0;       the weapon and its blueprint
--   t10_sm_p21_pparis90@a=...;   attachments        @v=...;  their blueprints
--   t10_sm_p21_pparis90@i=98;    the build's place in your list (only a saved build)
--   t10_sm_p21_pparis90@c=...;   the camo (ours)
-- A setting holds at most 900 characters, and a weapon is never split over two.

do
  local CHECK_EVERY_MS = 2000
  local SETTING_NAME = "kronos_bo6_zmb"
  local SETTING_COUNT = 40
  local SETTING_SIZE = 900               -- the same as Kronos's
  local MAX_LOG_LINES = 60

  -- Names of the game (public copy of its menu Lua, 2026-12-18)
  local IN_MENUS = "0x112586a3f4fb490e"            -- Engine: () -> in the menus, not in a match
  local BUILD_LIST_INDEX = "0x63f4d0aba52160b4"    -- WeaponBuildUtils: (place) -> index in the saved list
  -- Functions of a saved build (the class WeaponBuildEntry):
  local IS_VALID = "0x296e1ad6c0c05ba1"
  local GET_WEAPON = "0xe8d8971e4e50aed8"
  local GET_CAMO = "0x8ba57ffc3d100343"

  local previous_copy = rawget(_G, "CursedVanillaPlusBo6BuildCamos")
  if type(previous_copy) == "table" then previous_copy.active = false end
  local state = { active = true, logged = {}, log_count = 0 }
  rawset(_G, "CursedVanillaPlusBo6BuildCamos", state)

  local function log_once(message)
    if state.logged[message] or state.log_count >= MAX_LOG_LINES then return end
    local menu_log = rawget(_G, "CursedVanillaPlusMenuLog")
    if menu_log == nil then return end
    state.logged[message] = true
    state.log_count = state.log_count + 1
    menu_log.add_line("BO6 build camos: " .. message)
  end

  -- Hashes are made once and kept.
  local hashes = {}
  local function key(hash)
    hashes[hash] = hashes[hash] or rawget(_G, "CLUA").PushXHash(hash)
    return hashes[hash]
  end
  local function setting_hash(index)
    local name = index == 0 and SETTING_NAME or SETTING_NAME .. index
    if hashes[name] == nil then
      local make_hash = rawget(_G, "xhashdvar") or rawget(_G, "PushXHashDvar") or rawget(_G, "CLUA").PushXHashDvar
      hashes[name] = make_hash(name)
    end
    return hashes[name]
  end

  local function read_settings()
    local texts = {}
    for index = 0, SETTING_COUNT - 1 do
      texts[index] = tostring(rawget(_G, "Dvar").GetDvarString(setting_hash(index)) or "")
    end
    return texts
  end

  -- The weapon an entry belongs to: "t10_x@a" -> "t10_x".
  local function weapon_of(name) return name:match("^(.-)@") or name end

  -- The settings as a list of weapons in their order, each with its entries. The
  -- first one is Kronos's own status line, "#".
  local function read_builds(texts)
    local builds, by_weapon = {}, {}
    for index = 0, SETTING_COUNT - 1 do
      for entry in texts[index]:gmatch("[^;]+") do
        local name, value = entry:match("^(.-)=(.*)$")
        if name and name ~= "" then
          local weapon = weapon_of(name)
          local build = by_weapon[weapon]
          if build == nil then
            build = { weapon = weapon, names = {}, values = {} }
            by_weapon[weapon] = build
            builds[#builds + 1] = build
          end
          if build.values[name] == nil then
            build.names[#build.names + 1] = name
            build.values[name] = value
          end
        end
      end
    end
    return builds
  end

  local function text_of(build)
    local parts = {}
    for _, name in ipairs(build.names) do
      if build.values[name] ~= nil then parts[#parts + 1] = name .. "=" .. build.values[name] .. ";" end
    end
    return table.concat(parts)
  end

  -- The camo of a saved build: its name, "" for no camo, or nil when the game does
  -- not know the build (then it is left alone).
  local function camo_of_saved_build(weapon, place)
    local list_index = rawget(_G, "WeaponBuildUtils")[key(BUILD_LIST_INDEX)](place)
    local saved = rawget(_G, "WeaponBuildEntry").new(0, list_index)
    if not saved[key(IS_VALID)](saved) or saved[key(GET_WEAPON)](saved) ~= weapon then return nil end
    local camo = saved[key(GET_CAMO)](saved)
    if type(camo) ~= "string" then return nil end
    if camo == "none" or camo == "camo_none" then return "" end
    if camo:find("[;=@,]") then return nil end    -- would break the text
    return camo
  end

  -- Puts the right camo in a build; true when something changed.
  local function fix_build(build)
    local place = tonumber(build.values[build.weapon .. "@i"])
    if build.weapon:sub(1, 4) ~= "t10_" or place == nil then return false end
    local succeeded, camo = pcall(camo_of_saved_build, build.weapon, place)
    if not succeeded then
      log_once("ERROR with " .. build.weapon .. ": " .. tostring(camo))
      return false
    end
    if camo == nil then
      log_once(build.weapon .. ": saved build " .. place .. " not found, left alone")
      return false
    end
    local camo_name = build.weapon .. "@c"
    local old_camo = build.values[camo_name]
    if camo == (old_camo or "") then return false end
    if old_camo == nil then build.names[#build.names + 1] = camo_name end
    build.values[camo_name] = camo ~= "" and camo or nil
    if #text_of(build) > SETTING_SIZE then
      build.values[camo_name] = old_camo
      log_once(build.weapon .. ": no room for its camo")
      return false
    end
    log_once(build.weapon .. ": camo " .. (camo ~= "" and camo or "removed"))
    return true
  end

  -- The builds shared out over the settings, as Kronos does; nil when they don't fit.
  local function settings_text(builds)
    local texts, index, current = {}, 0, ""
    for _, build in ipairs(builds) do
      local text = text_of(build)
      if #text > SETTING_SIZE then return nil end
      if #current + #text > SETTING_SIZE then
        texts[index] = current
        index, current = index + 1, ""
      end
      current = current .. text
    end
    texts[index] = current
    if index > SETTING_COUNT - 1 then return nil end
    for empty = index + 1, SETTING_COUNT - 1 do texts[empty] = "" end
    return texts
  end

  local function write_settings(old_texts, new_texts)
    local all_written = true
    for index = 0, SETTING_COUNT - 1 do
      if new_texts[index] ~= old_texts[index] then
        rawget(_G, "Dvar").SetDvarString(setting_hash(index), new_texts[index])
        if tostring(rawget(_G, "Dvar").GetDvarString(setting_hash(index)) or "") ~= new_texts[index] then all_written = false end
      end
    end
    -- Kronos's Lua remembers the settings for a moment: tell it to read them again.
    local kronos = rawget(_G, "KronosBo6ZombieBuilds")
    if type(kronos) == "table" then kronos.stale = true end
    return all_written
  end

  local function check_builds()
    if not rawget(_G, "Engine")[key(IN_MENUS)]() then return end
    if type(rawget(_G, "WeaponBuildEntry")) ~= "table" then return end    -- menu files not loaded yet
    local old_texts = read_settings()
    local builds = read_builds(old_texts)
    local changed = 0
    for _, build in ipairs(builds) do
      if fix_build(build) then changed = changed + 1 end
    end
    if changed == 0 then return end
    local new_texts = settings_text(builds)
    if new_texts == nil then
      log_once("ERROR: the builds don't fit in the settings, nothing written")
      return
    end
    if write_settings(old_texts, new_texts) then
      log_once("camos written for " .. changed .. " builds")
    else
      -- Never leave the builds half written.
      for index = 0, SETTING_COUNT - 1 do rawget(_G, "Dvar").SetDvarString(setting_hash(index), old_texts[index]) end
      state.active = false
      log_once("ERROR: the game refused the new text, the old one is back; stopped")
    end
  end

  local timer = LUI.UIElement.new()
  LUI.GetRoot():addElement(timer)
  local function check_again()
    if not state.active then return end
    local succeeded, error_message = pcall(check_builds)
    if not succeeded then log_once("ERROR: " .. tostring(error_message)) end
    if state.active then timer:Wait(CHECK_EVERY_MS).onComplete = check_again end
  end
  timer:Wait(CHECK_EVERY_MS).onComplete = check_again
end
