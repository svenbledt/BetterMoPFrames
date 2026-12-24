local T = {}

local MICRO = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
  "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFDMicroButton", "CompanionsMicroButton",
  "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton" }
local BAGS = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }

-- This client's 12 shown buttons: HelpMicroButton is hidden, "?" is MainMenuMicroButton (probe 2026-12-22).
local function boot(load, before)
  local a = load()
  for _, name in ipairs(MICRO) do
    local b = a.world:MakeFrame(name)
    b:SetSize(28, 58)
    b:SetNormalTexture("Interface\\Buttons\\UI-MicroButton-Up")
    if name == "HelpMicroButton" then b:Hide() else b:Show() end
  end
  a.world:MakeTexture("MicroButtonPortrait")
  a.world:MakeTexture("GuildMicroButtonTabard")
  a.world:MakeTexture("PVPMicroButtonTexture")
  a.world:MakeTexture("MainMenuBarPerformanceBar")
  local pack = a.world:MakeFrame("MainMenuBarBackpackButton")
  pack:Show()
  a.world:MakeTexture("MainMenuBarBackpackButtonIconTexture")
  a.world:MakeTexture("MainMenuBarBackpackButtonNormalTexture")
  for i, name in ipairs(BAGS) do
    a.world:MakeFrame(name):Show()
    a.world:MakeTexture(name .. "IconTexture")
    a.world:MakeTexture(name .. "NormalTexture")
  end
  a.G.UpdateMicroButtons = function()
    a.G.SpellbookMicroButton:SetNormalTexture("Interface\\Buttons\\UI-MicroButton-Spellbook-Up")
    a.G.MainMenuMicroButton:ClearAllPoints()
    a.G.MainMenuMicroButton:SetPoint("BOTTOMLEFT", a.G.EJMicroButton, "BOTTOMRIGHT", -3, 0)
  end
  a.G.MoveMicroButtons = function() end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function art(button)
  local t = button:GetNormalTexture()
  if not t then return "", {} end
  return t:GetTexture() or "", { t:GetTexCoord() }
end

function T.micro_cells_well_formed(load)
  local a = load()
  for name, cells in pairs(a.ns.MicroArt.CELLS) do
    assert(#cells == 4, name .. " needs Up/Down/Highlight/Disabled")
    for _, c in ipairs(cells) do
      local l, r, t, b = unpack(c)
      assert(l >= 0 and r <= 1 and t >= 0 and b <= 1 and l < r and t < b, name .. " cell out of the sheet")
    end
  end
end

function T.micro_buttons_get_retail_art(load)
  local a = boot(load)
  local path, coords = art(a.G.SpellbookMicroButton)
  assert(path:find("uimicromenu2x", 1, true), "spellbook keeps stock art: " .. path)
  assert(math.abs(coords[1] - 529 / 1024) < 1e-6 and math.abs(coords[3] - 1 / 512) < 1e-6, "spellbook not cell c8r0")
  local w, h = a.G.SpellbookMicroButton:GetSize()
  assert(w == 32 and h == 40, "micro button not retail size")
end

function T.game_menu_gets_game_menu_cell(load)
  local a = boot(load)
  local _, coords = art(a.G.MainMenuMicroButton)
  assert(math.abs(coords[1] - 133 / 1024) < 1e-6 and math.abs(coords[3] - 421 / 512) < 1e-6, "help not GameMenu c2r5")
end

function T.chain_skips_hidden_buttons(load)
  local a = boot(load)
  local _, rel = a.G.MainMenuMicroButton:GetPoint(1)
  assert(rel == a.G.StoreMicroButton, "game menu not chained to the store")
  local w = a.G.HelpMicroButton:GetSize()
  local _, last = a.G.HelpMicroButton:GetPoint(1)
  assert(last ~= a.G.MainMenuMicroButton or not a.G.HelpMicroButton:IsShown(), "hidden help chained")
  local _, rel2 = a.G.SpellbookMicroButton:GetPoint(1)
  assert(rel2 == a.G.CharacterMicroButton, "spellbook not chained to character")
end

function T.micro_art_survives_update(load)
  local a = boot(load)
  a.G.UpdateMicroButtons()
  local path = art(a.G.SpellbookMicroButton)
  assert(path:find("uimicromenu2x", 1, true), "UpdateMicroButtons put stock art back")
  local _, rel = a.G.MainMenuMicroButton:GetPoint(1)
  assert(rel == a.G.StoreMicroButton, "UpdateMicroButtons broke the chain")
end

function T.pvp_uses_faction_cell(load)
  local a = boot(load, function(a) a.G.UnitFactionGroup = function() return "Horde", "Horde" end end)
  local path, coords = art(a.G.PVPMicroButton)
  assert(path:find("micropvp", 1, true), "pvp keeps stock art")
  assert(math.abs(coords[1] - 118 / 256) < 1e-6, "horde not on the horde cell")
  assert(a.G.PVPMicroButtonTexture:GetAlpha() == 0, "stock faction icon still drawn")
end

-- PVPMicroButton_SetPushed / _SetNormal (18414) set the old icon to 0.5 and 1 on every click.
function T.clicking_never_brings_the_stock_icons_back(load)
  local a = boot(load)
  for _, name in ipairs({ "PVPMicroButtonTexture", "GuildMicroButtonTabard", "MainMenuBarPerformanceBar" }) do
    for _, alpha in ipairs({ 0.5, 1 }) do
      a.G[name]:SetAlpha(alpha)
      assert(a.G[name]:GetAlpha() == 0, name .. " drawn again at " .. alpha)
    end
  end
end

function T.character_shows_portrait_only(load)
  local a = boot(load)
  local w, h = a.G.MicroButtonPortrait:GetSize()
  assert(w == 18 and h == 24, "portrait not retail size")
  assert(a.G.CharacterMicroButton:GetNormalTexture():GetAlpha() == 0, "stock character frame still drawn")
end

function T.micro_untouched_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Bartender4" end end)
  local path = art(a.G.SpellbookMicroButton)
  assert(not path:find("uimicromenu2x", 1, true), "restyled with the module off")
end

function T.bags_get_retail_art(load)
  local a = boot(load)
  local w = a.G.MainMenuBarBackpackButton:GetSize()
  assert(w == 50, "backpack not retail size")
  assert(a.G.MainMenuBarBackpackButtonIconTexture:GetTexture():find("bagslots2x", 1, true), "backpack icon stock")
  local sw = a.G.CharacterBag0Slot:GetSize()
  assert(sw == 28, "bag slot not retail size")
  assert(a.G.CharacterBag0SlotNormalTexture:GetAlpha() == 0, "stock slot square still drawn")
  local _, rel = a.G.CharacterBag1Slot:GetPoint(1)
  assert(rel == a.G.CharacterBag0Slot, "bag slots not chained")
end

-- ItemButtonTemplate's pushed art is a square frame, drawn over the round bags while the mouse is down.
function T.bags_press_without_stock_square(load)
  local names = { "MainMenuBarBackpackButton", unpack(BAGS) }
  local a = boot(load, function(a)
    for _, name in ipairs(names) do a.G[name]:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress") end
  end)
  for _, name in ipairs(names) do
    local path = a.G[name]:GetPushedTexture():GetTexture()
    assert(path:find("bagslots2x", 1, true), name .. " pushed art is " .. path)
  end
end

function T.bag_collapse_hides_slots(load)
  local a = boot(load)
  local toggle = a.ns.MicroArt.bagToggle
  assert(toggle, "no bag toggle")
  toggle:Click()
  for _, name in ipairs(BAGS) do assert(not a.G[name]:IsShown(), name .. " shown while collapsed") end
  toggle:Click()
  for _, name in ipairs(BAGS) do assert(a.G[name]:IsShown(), name .. " hidden while open") end
end

function T.bag_collapse_saved(load)
  local a = boot(load)
  a.ns.MicroArt.bagToggle:Click()
  assert(a.ns.UF:Get("bags", "options.collapsed") == true, "collapse not saved")
  assert(a.ns:SetProfile("B"))
  assert(a.G.CharacterBag0Slot:IsShown(), "new profile kept the bags collapsed")
end

-- Review 2026-12-22 -------------------------------------------------------------------------

function T.bag_reset_reopens_slots(load)
  local a = boot(load)
  a.ns.MicroArt.bagToggle:Click()
  a.ns.UF:Reset("bags")
  assert(a.G.CharacterBag0Slot:IsShown(), "editor Reset left the bags collapsed")
end

-- Blizzard's stacked spot (vehicle UI, pet battles): row two starts at LFD under Character.
function T.stacked_spot_keeps_rows_apart(load)
  local inVehicle = false
  local a = boot(load, function(a)
    a.G.UnitHasVehicleUI = function() return inVehicle end
    a.G.MoveMicroButtons = function()
      a.G.LFDMicroButton:ClearAllPoints()
      a.G.LFDMicroButton:SetPoint("TOPLEFT", a.G.CharacterMicroButton, "BOTTOMLEFT", 0, 24)
    end
  end)
  inVehicle = true
  a.G.MoveMicroButtons()
  local p, rel, rp, _, y = a.G.LFDMicroButton:GetPoint(1)
  assert(rel == a.G.CharacterMicroButton and rp == "BOTTOMLEFT", "row two lost its start under Character")
  assert(y <= 0, "row two overlaps row one: y=" .. tostring(y))
  local w, h = a.G.SpellbookMicroButton:GetSize()
  assert(w <= 28 and h <= 35, "retail size kept in Blizzard's narrow spot")
  local _, rel2 = a.G.TalentMicroButton:GetPoint(1)
  assert(rel2 == a.G.SpellbookMicroButton, "row one not chained")
  inVehicle = false
  a.G.MoveMicroButtons()
  w = a.G.SpellbookMicroButton:GetSize()
  assert(w == 32, "retail size not back after the vehicle")
end

-- Owner screenshot 2026-12-22: bag icons square inside the round ring.
function T.bag_icons_round(load)
  local a = boot(load, function(a) a.G.CharacterBag0SlotIconTexture:SetTexture("Interface\\Icons\\INV_Misc_Bag_07") end)
  local icon = a.G.CharacterBag0SlotIconTexture
  assert(icon.portrait == "Interface\\Icons\\INV_Misc_Bag_07", "equipped bag icon not drawn round")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_10")
  assert(icon.portrait == "Interface\\Icons\\INV_Misc_Bag_10", "new bag icon not drawn round")
end

-- Owner 2026-12-22: "?" (MainMenuMicroButton here) drew only on hover, and sat past the screen edge.
function T.game_menu_latency_bar_hidden(load)
  local a = boot(load)
  assert(a.G.MainMenuBarPerformanceBar:GetAlpha() == 0, "latency bar covers the game menu art")
end

function T.micro_menu_fits_on_screen(load)
  local a = boot(load)
  local _, _, rp, x = a.G.CharacterMicroButton:GetPoint(1)
  assert(rp == "BOTTOMRIGHT", "micro menu not placed from the right edge")
  assert(x + 11 * 29 + 32 <= -4, "last micro button runs past the screen edge: x=" .. tostring(x))
end

-- Late probe 2026-12-22: something outside UpdateMicroButtons put the stock file back on "?".
function T.micro_art_pinned_against_resets(load)
  local a = boot(load)
  local b = a.G.MainMenuMicroButton
  b:SetNormalTexture("Interface\\Buttons\\UI-MicroButton-MainMenu-Up")
  assert(art(b):find("uimicromenu2x", 1, true), "button-level reset kept the stock file")
  b:GetNormalTexture():SetTexture("Interface\\Buttons\\UI-MicroButton-MainMenu-Up")
  assert(art(b):find("uimicromenu2x", 1, true), "texture-level reset kept the stock file")
  b:SetPushedTexture("Interface\\Buttons\\UI-MicroButton-MainMenu-Down")
  assert(b:GetPushedTexture():GetTexture():find("uimicromenu2x", 1, true), "pushed reset kept the stock file")
end

-- Owner screenshot 2026-12-22: stock highlight square on the character button.
function T.character_highlight_is_retail(load)
  local a = boot(load)
  local hl = a.G.CharacterMicroButton:GetHighlightTexture()
  assert(hl and hl:GetTexture():find("uimicromenu2x", 1, true), "character keeps the stock highlight")
end

-- Owner pet battle screenshot 2026-12-22: our 30px buttons sat ~20px above the panel box.
function T.stacked_spot_drops_below_stock_offset(load)
  local inBattle = false
  local a = boot(load, function(a)
    a.G.UnitHasVehicleUI = function() return inBattle end
    a.G.MoveMicroButtons = function(anchor, anchorTo, relAnchor, x, y)
      a.G.CharacterMicroButton:ClearAllPoints()
      a.G.CharacterMicroButton:SetPoint(anchor, anchorTo, relAnchor, x, y)
    end
  end)
  inBattle = true
  a.G.MoveMicroButtons("TOPLEFT", a.G.UIParent, "TOPLEFT", 10, -5)
  local _, _, _, x, y = a.G.CharacterMicroButton:GetPoint(1)
  assert(x == 10 and y == -31, "character not dropped 26px in Blizzard's spot: " .. tostring(y))
end

-- Owner screenshot 2026-12-22: after a pet battle the menu stayed on Blizzard's stock spot, because
-- Blizzard moves it back while C_PetBattles still reports the battle.
function T.menu_returns_after_pet_battle(load)
  local inBattle = false
  local a = boot(load, function(a)
    a.G.C_PetBattles = { IsInBattle = function() return inBattle end }
    a.G.MoveMicroButtons = function()
      a.G.CharacterMicroButton:ClearAllPoints()
      a.G.CharacterMicroButton:SetPoint("BOTTOMLEFT", a.G.UIParent, "BOTTOMLEFT", 500, 2)
    end
  end)
  inBattle = true
  a.G.MoveMicroButtons()
  a.world:Fire("PET_BATTLE_CLOSE")
  a.G.MoveMicroButtons()
  inBattle = false
  local watcher = a.ns.MicroArt.settle
  assert(watcher and watcher:GetScript("OnUpdate"), "nothing waits for the battle to clear")
  watcher:GetScript("OnUpdate")(watcher, 0.1)
  local _, _, rp = a.G.CharacterMicroButton:GetPoint(1)
  assert(rp == "BOTTOMRIGHT", "menu left on Blizzard's spot after the battle: " .. tostring(rp))
  assert(a.G.SpellbookMicroButton:GetWidth() == 32, "menu kept pet battle size")
  assert(not watcher:GetScript("OnUpdate"), "watcher kept running")
end

-- Owner screenshot 2026-12-22: on a vehicle the menu sat too low. OverrideActionBar.xml anchors Character by its
-- BOTTOMLEFT (544, 41), so only the pet battle's TOPLEFT anchor has the stock button's empty top to take off.
function T.vehicle_spot_keeps_blizzards_height(load)
  local inVehicle = false
  local a = boot(load, function(a)
    a.G.UnitHasVehicleUI = function() return inVehicle end
    a.G.MoveMicroButtons = function(anchor, to, rel, x, y)
      a.G.CharacterMicroButton:ClearAllPoints()
      a.G.CharacterMicroButton:SetPoint(anchor, to, rel, x, y)
    end
  end)
  inVehicle = true
  a.G.MoveMicroButtons("BOTTOMLEFT", a.G.UIParent, "BOTTOMLEFT", 544, 41, true)
  local _, _, _, _, y = a.G.CharacterMicroButton:GetPoint(1)
  assert(y == 41, "vehicle menu moved down: y=" .. tostring(y))
  a.G.MoveMicroButtons("TOPLEFT", a.G.UIParent, "TOPLEFT", -10, 27, true)
  _, _, _, _, y = a.G.CharacterMicroButton:GetPoint(1)
  assert(y == 1, "pet battle menu not lowered past the empty top: y=" .. tostring(y))
end

-- Players 2026-12-22: a setting to hide the micro menu and the bag bar.
function T.micro_menu_can_be_hidden(load)
  local a = boot(load)
  a.ns.UF:Set("micromenu", "options.hide", true, "look")
  for _, name in ipairs(MICRO) do
    assert(a.G[name]:GetAlpha() == 0 and not a.G[name]:IsMouseEnabled(), name .. " still drawn or clickable")
  end
  a.ns.UF:Set("micromenu", "options.hide", false, "look")
  assert(a.G.SpellbookMicroButton:GetAlpha() == 1 and a.G.SpellbookMicroButton:IsMouseEnabled(), "menu not back")
end

function T.hidden_micro_menu_shows_in_vehicle(load)
  local inVehicle = false
  local a = boot(load, function(a) a.G.UnitHasVehicleUI = function() return inVehicle end end)
  a.ns.UF:Set("micromenu", "options.hide", true, "look")
  inVehicle = true
  a.G.MoveMicroButtons()
  assert(a.G.CharacterMicroButton:GetAlpha() == 1, "vehicle bar lost its micro menu")
  inVehicle = false
  a.G.MoveMicroButtons()
  assert(a.G.CharacterMicroButton:GetAlpha() == 0, "menu back after the vehicle despite the setting")
end

-- The options window and the editor panel both build their rows from Settings:For.
function T.hide_switches_listed(load)
  local a = boot(load)
  for _, key in ipairs({ "micromenu", "bags" }) do
    local found = false
    for _, e in ipairs(a.ns.Settings:For(key)) do
      if e.key == "options.hide" and e.kind == "check" then found = true end
    end
    assert(found, key .. " has no hide switch in options or editor")
    assert(not a.ns.Extras.Is(key, "options.hide"), key .. " hide switch filed under Extras")
  end
end

function T.bag_bar_can_be_hidden(load)
  local a = boot(load)
  a.ns.UF:Set("bags", "options.hide", true, "look")
  local pack = a.G.MainMenuBarBackpackButton
  assert(pack:GetAlpha() == 0 and not pack:IsMouseEnabled(), "backpack still drawn or clickable")
  assert(a.G.CharacterBag0Slot:GetAlpha() == 0 and not a.G.CharacterBag0Slot:IsMouseEnabled(), "bag slot left")
  assert(not a.ns.MicroArt.bagToggle:IsMouseEnabled(), "bag arrow still clickable")
  assert(a.ns:SetProfile("B"))
  assert(pack:GetAlpha() == 1 and pack:IsMouseEnabled(), "new profile kept the bags hidden")
end

return T
