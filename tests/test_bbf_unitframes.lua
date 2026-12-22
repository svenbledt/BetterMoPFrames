-- Unit-frame options added in the BetterBlizzFrames phase (package A), on the stock skins.
local T = {}

local function unitFrame(a, name, unit)
  local f = a.world:MakeFrame(name, true)
  f.unit = unit
  return f
end

-- The player, target and party frames with the regions the name options touch.
local function boot(load, before)
  local a = load()
  unitFrame(a, "PlayerFrame", "player"):SetMovable(true)
  a.world:MakeFrame("PlayerFrameHealthBar")
  a.world:MakeFrame("PlayerFrameManaBar")
  a.world:MakeFontString("PlayerName")
  a.world:MakeFontString("PlayerLevelText")
  unitFrame(a, "TargetFrame", "target")
  a.world:MakeFrame("TargetFrameHealthBar")
  a.world:MakeFrame("TargetFrameManaBar")
  a.world:MakeFontString("TargetFrameTextureFrameName")
  a.world:MakeFontString("TargetFrameTextureFrameLevelText")
  unitFrame(a, "PartyMemberFrame1", "party1")
  a.world:MakeFontString("PartyMemberFrame1Name")
  a.G.UnitLevel = function() return a.world.level or 90 end
  a.G.GetMaxPlayerLevel = function() return 90 end
  a.G.UnitPowerType = function() return 0, "MANA" end
  a.G.UnitClassification = function() return "normal" end
  a.G.UnitIsPlayer = function() return true end
  a.G.UnitReaction = function() return 4 end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function point(region)
  local p, rel, rp, x, y = region:GetPoint()
  return p, rel, rp, x, y
end

-- Owner's own request (2026-12-22): centred names are the default on player, target and focus.
function T.names_centred_by_default(load)
  local a = boot(load)
  for _, key in ipairs({ "player", "target", "focus" }) do
    assert(a.ns.UF:Get(key, "options.nameLayout") == "center", key .. ": name not centred by default")
  end
  local p = point(a.G.PlayerName)
  assert(p == "BOTTOM", "player name not drawn centred: " .. tostring(p))
end

function T.center_name_over_health_bar_level_stays(load)
  local a = boot(load)
  local UF = a.ns.UF
  UF:Set("player", "options.nameLayout", "center", "look")
  local p, rel, rp, x = point(a.G.PlayerName)
  assert(p == "BOTTOM" and rel == a.G.PlayerFrameHealthBar and rp == "TOP" and x == 0, "name not centred: " .. tostring(p))
  assert(a.G.PlayerName.justify == "CENTER", "name not centre-justified")
  local lp, lrel, lrp = point(a.G.PlayerLevelText)
  assert(lp == "BOTTOMRIGHT" and lrel == a.G.PlayerFrameHealthBar and lrp == "TOPRIGHT", "level left the outer end")
  UF:Set("player", "options.nameLayout", "default", "look")
  p = point(a.G.PlayerName)
  assert(p == "BOTTOMLEFT", "default point not restored")
end

function T.target_center_keeps_level_at_outer_left(load)
  local a = boot(load)
  a.ns.UF:Set("target", "options.nameLayout", "center", "look")
  local p, _, rp = point(a.G.TargetFrameTextureFrameName)
  assert(p == "BOTTOM" and rp == "TOP", "target name not centred")
  local lp, _, lrp = point(a.G.TargetFrameTextureFrameLevelText)
  assert(lp == "BOTTOMLEFT" and lrp == "TOPLEFT", "target level moved")
end

function T.mirror_swaps_name_and_level_sides(load)
  local a = boot(load)
  a.ns.UF:Set("player", "options.nameLayout", "mirror", "look")
  local p, _, rp = point(a.G.PlayerName)
  assert(p == "BOTTOMRIGHT" and rp == "TOPRIGHT", "player name not on the outer side")
  assert(a.G.PlayerName.justify == "RIGHT")
  local lp, _, lrp = point(a.G.PlayerLevelText)
  assert(lp == "BOTTOMLEFT" and lrp == "TOPLEFT", "player level not on the inner side")
  a.ns.UF:Set("target", "options.nameLayout", "mirror", "look")
  p = point(a.G.TargetFrameTextureFrameName)
  assert(p == "BOTTOMLEFT" and a.G.TargetFrameTextureFrameName.justify == "LEFT", "target name not mirrored")
end

function T.name_offset_moves_the_name(load)
  local a = boot(load)
  a.ns.UF:Set("player", "options.nameLayout", "center", "look")
  a.ns.UF:Set("player", "options.nameX", 6, "look")
  a.ns.UF:Set("player", "options.nameY", -3, "look")
  local _, _, _, x, y = point(a.G.PlayerName)
  assert(x == 6 and y == 1 - 3, "offset not added: " .. tostring(x) .. "," .. tostring(y))
end

function T.name_options_are_registered_once_per_frame(load)
  local a = boot(load)
  for _, key in ipairs({ "player", "target", "focus" }) do
    local seen = {}
    for _, e in ipairs(a.ns.Settings:For(key)) do
      assert(not seen[e.key], key .. ": duplicate entry " .. e.key)
      seen[e.key] = true
    end
    assert(seen["options.nameLayout"] and seen["options.nameX"] and seen["options.nameY"], key .. ": name entries missing")
  end
end

function T.hide_realm_strips_server_from_names(load)
  local a = boot(load)
  assert(a.ns.UF:Get("target", "options.hideRealm") == true, "hide realm should default on")
  a.G.TargetFrameTextureFrameName:SetText("Bob" .. a.G.FOREIGN_SERVER_LABEL)
  assert(a.G.TargetFrameTextureFrameName:GetText() == "Bob", "foreign label kept: " .. a.G.TargetFrameTextureFrameName:GetText())
  a.G.PartyMemberFrame1Name:SetText("Ann-Stormrage")
  assert(a.G.PartyMemberFrame1Name:GetText() == "Ann", "realm kept on party name")
  a.ns.UF:Set("target", "options.hideRealm", false, "look")
  a.G.TargetFrameTextureFrameName:SetText("Bob" .. a.G.FOREIGN_SERVER_LABEL)
  assert(a.G.TargetFrameTextureFrameName:GetText() == "Bob (*)", "label stripped with the option off")
end

function T.hide_max_level_text(load)
  local a = boot(load)
  local UF = a.ns.UF
  UF:Set("player", "options.hideMaxLevel", true, "look")
  assert(a.G.PlayerLevelText:GetAlpha() == 0, "max level shown")
  a.world.level = 85
  UF:Restyle("player")
  assert(a.G.PlayerLevelText:GetAlpha() == 1, "below max hidden")
end

function T.extra_hides_follow_their_options(load)
  local a = boot(load, function(a)
    a.world:MakeTexture("PlayerLeaderIcon")
    a.world:MakeTexture("PlayerGuideIcon")
    a.world:MakeFrame("PlayerFrameGroupIndicator")
    a.world:MakeFontString("PlayerPVPTimerText")
    a.world:MakeTexture("TargetFrameTextureFrameLeaderIcon")
    a.world:MakeTexture("TargetFrameNameBackground")
    a.world:MakeTexture("TargetFrameFlash")
  end)
  local UF = a.ns.UF
  UF:Set("player", "options.hideLeader", true, "look")
  UF:Set("player", "options.hideGroup", true, "look")
  UF:Set("player", "options.hidePvP", true, "look")
  assert(a.G.PlayerLeaderIcon:GetAlpha() == 0 and a.G.PlayerGuideIcon:GetAlpha() == 0, "leader/guide shown")
  assert(a.G.PlayerFrameGroupIndicator:GetAlpha() == 0, "group number shown")
  assert(a.G.PlayerPVPTimerText:GetAlpha() == 0, "pvp timer shown")
  UF:Set("target", "options.hideLeader", true, "look")
  UF:Set("target", "options.hideNameBackground", true, "look")
  UF:Set("target", "options.hideCombatGlow", true, "look")
  a.G.TargetFrameFlash:Show()
  assert(a.G.TargetFrameTextureFrameLeaderIcon:GetAlpha() == 0, "target leader shown")
  assert(a.G.TargetFrameNameBackground:GetAlpha() == 0, "name background shown")
  assert(a.G.TargetFrameFlash:GetAlpha() == 0, "combat glow came back")
  for _, key in ipairs({ "hideLeader", "hideGroup", "hideNameBackground", "hideCombatGlow" }) do
    local skin = key == "hideGroup" and "player" or "target"
    assert(UF:Default(skin, "options." .. key) == false, key .. " should default off")
  end
end

function T.hide_elite_dragon_beats_the_variant(load)
  local a = boot(load)
  a.G.UnitClassification = function() return "elite" end
  local UF = a.ns.UF
  UF:Restyle("target")
  local ring = UF.byKey.target.built[a.G.TargetFrame].ring
  assert(ring:IsShown(), "elite ring not shown")
  UF:Set("target", "options.hideElite", true, "look")
  assert(not ring:IsShown(), "elite ring still shown")
  UF:Set("target", "options.hideElite", false, "look")
  assert(ring:IsShown(), "elite ring not back")
end

function T.hide_target_of_target_frame_and_debuffs(load)
  local a = boot(load, function(a)
    unitFrame(a, "TargetFrameToT", "targettarget")
    a.G.TargetFrameToT.EnableMouse = function(self, on) self.mouse = on end
    for i = 1, 4 do a.world:MakeFrame("TargetFrameToTDebuff" .. i) end
  end)
  local UF = a.ns.UF
  UF:Set("targettarget", "options.hideDebuffs", true, "look")
  assert(a.G.TargetFrameToTDebuff3:GetAlpha() == 0, "tot debuffs shown")
  a.world.inCombat = true
  UF:Set("targettarget", "options.hideAlways", true, "place")
  assert(a.G.TargetFrameToT.mouse ~= false, "mouse changed in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.G.TargetFrameToT:GetAlpha() == 0 and a.G.TargetFrameToT.mouse == false, "tot not hidden")
  UF:Set("targettarget", "options.hideAlways", false, "place")
  assert(a.G.TargetFrameToT:GetAlpha() == 1 and a.G.TargetFrameToT.mouse == true, "tot not back")
end

function T.current_only_formats(load)
  local a = load()
  local UF = a.ns.UF
  assert(UF.StatusText(5300, 9000, "current") == "5.3k", "short current: " .. tostring(UF.StatusText(5300, 9000, "current")))
  assert(UF.StatusText(5300, 9000, "currentfull") == "5300", "full current")
  -- BBF swapStatusBarTexts: the percentage first, the value after it.
  assert(UF.StatusText(5300, 10600, "percentshort") == "50% (5.3k)", "swapped text: " .. tostring(UF.StatusText(5300, 10600, "percentshort")))
  local seen = {}
  for _, f in ipairs(UF.TEXT_FORMATS) do seen[f[1]] = true end
  assert(seen.current and seen.currentfull, "formats not offered")
end

function T.pet_colour_after_player_class(load)
  local a = boot(load, function(a)
    unitFrame(a, "PetFrame", "pet")
    local bar = a.world:MakeFrame("PetFrameHealthBar")
    bar.unit = "pet"
    a.G.UnitClass = function(unit) if unit == "player" then return "Mage", "MAGE" end return "Beast", nil end
    a.G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
  end)
  a.ns.UF:Set("pet", "bars.PetFrameHealthBar.colorMode", "owner", "look")
  local c = a.G.PetFrameHealthBar.statusBarColor
  assert(c[1] == 0.25 and c[3] == 0.92, "pet not in the player's class colour")
  local offered
  for _, e in ipairs(a.ns.Settings:For("pet")) do
    if e.key == "bars.PetFrameHealthBar.colorMode" then
      for _, ch in ipairs(e.choices) do if ch.value == "owner" then offered = true end end
    end
  end
  assert(offered, "owner colour not offered on the pet page")
end

function T.font_face_applies_and_restores(load)
  local a = boot(load)
  a.G.PlayerName:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
  local UF = a.ns.UF
  UF:Set("player", "options.font", "Fonts\\ARIALN.TTF", "look")
  local path, size = a.G.PlayerName:GetFont()
  assert(path == "Fonts\\ARIALN.TTF" and size == 10, "face not applied: " .. tostring(path))
  UF:Set("player", "options.fontSize", 14, "look")
  path, size = a.G.PlayerName:GetFont()
  assert(path == "Fonts\\ARIALN.TTF" and size == 14, "size reset the face")
  UF:Set("player", "options.font", "", "look")
  UF:Set("player", "options.fontSize", 0, "look")
  path, size = a.G.PlayerName:GetFont()
  assert(path == "Fonts\\FRIZQT__.TTF" and size == 10, "original font not restored")
  UF.db.overrides["player.options.font"] = "Interface\\Evil.ttf"
  assert(UF:Get("player", "options.font") == "", "unknown font accepted")
end

function T.flat_bar_texture_colours_the_bars(load)
  local a = boot(load, function(a)
    a.G.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 } }
  end)
  local UF = a.ns.UF
  UF:Set("player", "options.barTexture", "Interface\\TargetingFrame\\UI-StatusBar", "look")
  local hp, mp = a.G.PlayerFrameHealthBar, a.G.PlayerFrameManaBar
  assert(hp.statusBarTexture == "Interface\\TargetingFrame\\UI-StatusBar", "health texture not flat")
  assert(mp.statusBarTexture == "Interface\\TargetingFrame\\UI-StatusBar", "power texture not flat")
  assert(hp.statusBarColor[2] == 1 and hp.statusBarColor[1] == 0, "flat health not green")
  assert(mp.statusBarColor[3] == 1 and mp.statusBarColor[1] == 0, "flat mana not blue")
  UF:Set("player", "options.barTexture", "", "look")
  assert(hp.statusBarTexture:find("PortraitOn%-Bar%-Health"), "skin art not back")
  assert(hp.statusBarColor[1] == 1, "white tint not back")
  UF.db.overrides["player.options.barTexture"] = "Interface\\Evil"
  assert(UF:Get("player", "options.barTexture") == "", "unknown texture accepted")
end

-- Owner 2026-12-23: every font and texture comes from LibSharedMedia-3.0 (copied into Libs/), by media name.
function T.shared_media_fonts_and_textures_by_name(load)
  local a = boot(load)
  local UF, G = a.ns.UF, a.G
  G.PlayerName:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
  local LSM = G.LibStub("LibSharedMedia-3.0")
  LSM:Register("font", "Test Serif", "Interface\\AddOns\\SharedMedia\\fonts\\serif.ttf")
  local offered
  for _, e in ipairs(a.ns.Settings:For("player")) do
    if e.key == "options.font" then
      for _, c in ipairs(e.choices()) do if c.value == "Test Serif" then offered = c.font == LSM:Fetch("font", "Test Serif") end end
    end
  end
  assert(offered, "another addon's registered font not offered")
  UF:Set("player", "options.font", "Morpheus", "look")
  assert(G.PlayerName:GetFont() == LSM:Fetch("font", "Morpheus"), "font by media name not applied")
  UF:Set("player", "options.font", "Test Serif", "look")
  assert(G.PlayerName:GetFont() == "Interface\\AddOns\\SharedMedia\\fonts\\serif.ttf", "registered font not applied")
  UF:Set("player", "options.barTexture", "Blizzard Raid Bar", "look")
  assert(G.PlayerFrameHealthBar.statusBarTexture == "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", "texture by name not applied")
  UF:Set("player", "options.font", "", "look")
  UF:Set("media", "options.font", "Arial Narrow", "look")
  assert(G.PlayerName:GetFont() == "Fonts\\ARIALN.TTF", "addon-wide font not used by a frame left on Default")
  UF:Set("media", "options.font", "", "look")
  assert(G.PlayerName:GetFont() == "Fonts\\FRIZQT__.TTF", "own font not back")
end

local CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles"

local function portraitWorld(a)
  for _, name in ipairs({ "PlayerFrame", "TargetFrame" }) do
    local f = a.G[name]
    f.portrait = a.world:MakeTexture(name == "PlayerFrame" and "PlayerPortrait" or "TargetFramePortrait")
  end
  a.world.targetIsPlayer = true
  a.G.UnitIsPlayer = function(unit) return unit == "player" or a.world.targetIsPlayer end
  a.G.UnitClass = function() return "Paladin", "PALADIN" end
  a.G.CLASS_ICON_TCOORDS = { PALADIN = { 0, 0.25, 0.5, 0.75 } }
  a.G.SetPortraitTexture = function(tex, unit) tex:SetTexture("portrait:" .. unit) end
  a.G.UnitFramePortrait_Update = function(self) a.G.SetPortraitTexture(self.portrait, self.unit) end
  a.G.GetSpecialization = function() return 2 end
  a.G.UnitIsUnit = function(u1, u2) return u1 == u2 end
  a.G.GetSpecializationInfo = function(i) return 66, "Protection", "", "Interface\\Icons\\Spec" .. i end
end

local function coords(tex) return table.concat(tex.texcoord or {}, ",") end

function T.class_portrait_for_players_only(load)
  local a = boot(load, portraitWorld)
  local UF, tex = a.ns.UF, a.G.TargetFramePortrait
  UF:Set("target", "options.portrait", "class", "look")
  assert(tex:GetTexture() == CIRCLES and coords(tex) == "0,0.25,0.5,0.75", "class icon not shown: " .. tostring(tex:GetTexture()))
  a.G.UnitFramePortrait_Update(a.G.TargetFrame)
  assert(tex:GetTexture() == CIRCLES, "Blizzard's portrait update won")
  a.world.targetIsPlayer = false
  a.G.UnitFramePortrait_Update(a.G.TargetFrame)
  assert(tex:GetTexture() == "portrait:target" and coords(tex) == "0,1,0,1", "npc lost its portrait")
  a.world.targetIsPlayer = true
  UF:Set("target", "options.portrait", "default", "look")
  assert(tex:GetTexture() == "portrait:target" and coords(tex) == "0,1,0,1", "default portrait not restored")
end

function T.spec_portrait_for_the_player(load)
  local a = boot(load, portraitWorld)
  a.ns.UF:Set("player", "options.portrait", "spec", "look")
  assert(a.G.PlayerPortrait.portrait == "Interface\\Icons\\Spec2", "spec icon not used")
  local offered
  for _, e in ipairs(a.ns.Settings:For("target")) do
    if e.key == "options.portrait" then
      for _, c in ipairs(e.choices) do if c.value == "spec" then offered = true end end
    end
  end
  assert(not offered, "spec offered where only the player's spec is known")
end

function T.flip_portrait_mirrors_the_texture(load)
  local a = boot(load, portraitWorld)
  local UF, tex = a.ns.UF, a.G.TargetFramePortrait
  UF:Set("target", "options.flipPortrait", true, "look")
  assert(coords(tex) == "1,0,0,1", "portrait not flipped: " .. coords(tex))
  UF:Set("target", "options.portrait", "class", "look")
  assert(coords(tex) == "0.25,0,0.5,0.75", "class icon not flipped: " .. coords(tex))
  assert(UF:Default("target", "options.flipPortrait") == false and UF:Default("player", "options.flipPortrait") == nil)
end

local function indicatorWorld(a)
  local target = a.G.TargetFrame
  target.portrait = a.world:MakeTexture("TargetFramePortrait")
  target.healthbar = a.G.TargetFrameHealthBar
  target.healthbar.width, target.healthbar.height = 120, 20
  target.myHealPredictionBar = a.world:MakeTexture("TargetFrameMyHealPredictionBar")
  target.otherHealPredictionBar = a.world:MakeTexture("TargetFrameOtherHealPredictionBar")
  target.myHealPredictionBar:SetVertexColor(0, 0.827, 0.765)
  a.G.PlayerFrame.portrait = a.world:MakeTexture("PlayerPortrait")
  a.G.UnitExists = function() return true end
  a.world.absorb, a.world.health, a.world.race = 0, 90, "Scourge"
  a.G.UnitGetTotalAbsorbs = function() return a.world.absorb end
  a.G.UnitHealth = function() return a.world.health end
  a.G.UnitHealthMax = function() return 100 end
  a.G.UnitRace = function() return "Undead", a.world.race end
  a.G.GetSpellTexture = function(id) return "icon:" .. id end
  a.G.UnitClass = function() return "Paladin", "PALADIN" end
  a.G.CLASS_ICON_TCOORDS = { PALADIN = { 0, 0.25, 0.5, 0.75 } }
  a.G.IsStealthed = function() return a.world.stealthed end
  a.G.UnitFrameHealPredictionBars_Update = function() end
end

local function part(a, frame, key)
  for _, t in ipairs(frame.textures) do if t.indicator == key then return t end end
end

local function shownTextures(frame)
  local out = {}
  for _, t in ipairs(frame.textures) do if t:IsShown() then out[#out + 1] = tostring(t.texture) end end
  return table.concat(out, "|")
end

function T.indicators_default_off(load)
  local a = boot(load, indicatorWorld)
  for _, key in ipairs({ "combatIndicator", "absorbIndicator", "overshield", "barBackground" }) do
    assert(a.ns.UF:Default("target", "options." .. key) == false, key .. " should default off")
  end
  local shown = shownTextures(a.G.TargetFrame)
  assert(not shown:find("StateIcon") and not shown:find("icon:"), "indicator shown by default: " .. shown)
end

function T.combat_indicator_follows_unit_flags(load)
  local a = boot(load, indicatorWorld)
  a.ns.UF:Set("target", "options.combatIndicator", true, "look")
  assert(shownTextures(a.G.TargetFrame):find("icon:6770"), "out-of-combat (Sap) icon missing")
  a.world.inCombat = true
  a.world:Fire("UNIT_FLAGS", "target")
  assert(shownTextures(a.G.TargetFrame):find("UI%-StateIcon"), "combat swords missing")
end

function T.class_and_racial_indicators(load)
  local a = boot(load, indicatorWorld)
  a.ns.UF:Set("target", "options.classIndicator", true, "look")
  a.ns.UF:Set("target", "options.racialIndicator", true, "look")
  local shown = shownTextures(a.G.TargetFrame)
  assert(shown:find("UI%-Classes%-Circles"), "class icon missing")
  assert(shown:find("icon:7744"), "Will of the Forsaken missing: " .. shown)
  a.world.race = "Tauren"
  a.ns.UF:Restyle("target")
  assert(not shownTextures(a.G.TargetFrame):find("icon:"), "racial icon for a race without one")
end

function T.absorb_amount_and_overshield(load)
  local a = boot(load, indicatorWorld)
  local UF = a.ns.UF
  UF:Set("target", "options.absorbIndicator", true, "look")
  UF:Set("target", "options.overshield", true, "look")
  assert(not shownTextures(a.G.TargetFrame):find("Shield"), "absorb shown with none")
  a.world.absorb = 30000
  a.G.UnitHealthMax = function() return 100000 end
  a.world.health = 90000
  a.world:Fire("UNIT_ABSORB_AMOUNT_CHANGED", "target")
  assert(shownTextures(a.G.TargetFrame):find("Shield%-Overlay"), "absorb icon missing")
  local over
  for _, t in ipairs(a.G.TargetFrameHealthBar.textures) do if t:IsShown() and t.texture == "Interface\\RaidFrame\\Shield-Overlay" then over = t end end
  assert(over and math.abs(over.width - a.G.TargetFrameHealthBar:GetWidth() * 0.2) < 0.01, "overshield width " .. tostring(over and over.width))
  a.world.absorb = 5000
  a.G.UnitFrameHealPredictionBars_Update(a.G.TargetFrame)
  assert(not over:IsShown(), "overshield shown when the absorb fits")
end

function T.heal_prediction_green_hide_restore(load)
  local a = boot(load, indicatorWorld)
  local UF, mine = a.ns.UF, a.G.TargetFrameMyHealPredictionBar
  UF:Set("target", "options.healPrediction", "green", "look")
  assert(mine.vertex[1] == 0 and mine.vertex[2] == 1, "not green")
  UF:Set("target", "options.healPrediction", "hide", "look")
  assert(mine:GetAlpha() == 0, "not hidden")
  UF:Set("target", "options.healPrediction", "default", "look")
  assert(mine:GetAlpha() == 1 and mine.vertex[2] == 0.827, "stock colour not restored")
end

function T.stealth_border_and_player_elite(load)
  local a = boot(load, indicatorWorld)
  local UF = a.ns.UF
  UF:Set("player", "options.stealthIndicator", true, "look")
  assert(not shownTextures(a.G.PlayerFrame):find("Status"), "stealth border without stealth")
  a.world.stealthed = true
  a.world:Fire("UPDATE_STEALTH")
  assert(shownTextures(a.G.PlayerFrame):find("PortraitOn%-Status"), "stealth border missing")
  UF:Set("player", "options.eliteFrame", "rare", "look")
  assert(shownTextures(a.G.PlayerFrame):find("uiunitframeboss2x"), "elite ring missing")
  -- Owner 2026-12-23: silver sat higher than gold; DragonflightUI's player cut (Player.mixin.lua) drops it.
  local ring
  for _, r in ipairs({ a.G.PlayerFrame:GetRegions() }) do
    if (r:GetTexture() or ""):find("uiunitframeboss2x", 1, true) then ring = r end
  end
  assert(select(3, ring:GetTexCoord()) == 0.634765625, "silver ring uses the target's cut on the player")
  UF:Set("player", "options.eliteFrame", "none", "look")
  assert(not shownTextures(a.G.PlayerFrame):find("uiunitframeboss2x"), "elite ring stays")
end

return T
