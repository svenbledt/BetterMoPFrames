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
    assert(a.ns.UF:Get(key, "options.nameLayout") == "default", key .. ": layout changes the look by default")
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

return T
