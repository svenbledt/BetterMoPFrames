-- Offline test runner. From the addon root: lua tests\run_tests.lua [test_name ...]
-- Each test file returns a table of name -> function(env); env gives a fresh addon load.
package.path = "tests/?.lua;" .. package.path

local TESTS = {
  "test_core",
  "test_mirror",
  "test_pixel_border",
  "test_smooth_bars",
  "test_bbf_phase2",
  "test_bigdebuffs",
  "test_icontweaks",
  "test_micro",
  "test_minimap",
  "test_chat",
  "test_tooltip",
  "test_buffs",
  "test_bbf_auras",
  "test_bbf_party",
  "test_tracker",
  "test_windows",
  "test_items",
  "test_loot",
  "test_bagsort",
  "test_bags",
  "test_bagster",
  "test_ownership",
  "test_compare",
  "test_extras",
  "test_character",
  "test_worldmap",
  "test_collections",
  "test_professions",
  "test_spellbook",
  "test_spellbook_book",
  "test_dialogs",
  "test_darkmode",
  "test_nameplates",
  "test_auras",
  "test_profiles",
  "test_probe",
  "test_securequeue",
  "test_engine",
  "test_actionbars",
  "test_buttons",
  "test_skins",
  "test_bbf_castbars",
  "test_bbf_unitframes",
  "test_bbf_misc",
  "test_text",
  "test_settings",
  "test_widgets",
  "test_options",
  "test_editor",
}

local stub = require("wow_stub")

local function tocFiles()
  local files = {}
  for line in io.lines("BetterMoPFrames.toc") do
    line = line:gsub("%s+$", "")
    if line ~= "" and not line:match("^#") and line:match("%.lua$") then
      files[#files + 1] = (line:gsub("\\", "/"))
    end
  end
  return files
end

-- Folders of skins and UI modules; engine tests load without them. One line per module folder.
local UI_DIRS = {
  "UnitFrames/Skins/",
  "ActionBars/",
  "Minimap/",
  "Chat/",
  "Tooltip/",
  "Nameplates/",
  "Buffs/",
  "Tracker/",
  "Items/",
  "Bags/",
  "Loot/",
  "Windows/",
  "Extras/",
  "Character/",
  "WorldMap/",
  "Collections/",
  "Professions/",
  "Spellbook/",
  "Dialogs/",
  "DarkMode/",
}
local function uiModule(path)
  -- The retail window chrome is a shared helper the options kit draws with, not a module.
  if path == "Windows/Chrome.lua" then return false end
  for _, dir in ipairs(UI_DIRS) do
    if path:sub(1, #dir) == dir then return true end
  end
  return false
end

-- Loads every TOC Lua file into a clean stub world, as the client does. Options: skins = false leaves out
-- UnitFrames/Skins and the UI modules (engine tests); class sets the player's class before any file runs.
local function loadAddon(opts)
  local world = stub.newWorld()
  if opts and opts.class then world.G.UnitClass = function() return opts.class, opts.class end end
  local ns = {}
  for _, path in ipairs(tocFiles()) do
    if not (opts and opts.skins == false and uiModule(path)) then
      local chunk = assert(loadfile(path))
      setfenv(chunk, world.G)
      chunk("BetterMoPFrames", ns)
    end
  end
  return { ns = ns, world = world, G = world.G }
end

local selected = { ... }
if #selected == 0 then selected = TESTS end

local passed, failed = 0, 0
for _, name in ipairs(selected) do
  local cases = require(name)
  local names = {}
  for caseName in pairs(cases) do names[#names + 1] = caseName end
  table.sort(names)
  for _, caseName in ipairs(names) do
    local ok, err = pcall(cases[caseName], loadAddon)
    if ok then
      passed = passed + 1
    else
      failed = failed + 1
      print(string.format("FAIL %s.%s: %s", name, caseName, tostring(err)))
    end
  end
end

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
