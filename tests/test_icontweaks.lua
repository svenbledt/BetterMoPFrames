-- BBF iconTweaks.lua / levelTweaks.lua: move and size each icon and the level text inside the frames.
local T = {}

local function boot(load)
  local a = load()
  local w, G = a.world, a.G
  local f = w:MakeFrame("TargetFrame", true)
  f.unit = "target"
  w:MakeFrame("TargetFrameHealthBar")
  w:MakeFrame("TargetFrameManaBar")
  f:CreateTexture("TargetFramePortrait", "BACKGROUND")
  local level = w:MakeFontString("TargetFrameTextureFrameLevelText")
  level:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
  local leader = f:CreateTexture("TargetFrameTextureFrameLeaderIcon", "OVERLAY")
  leader:SetSize(16, 16)
  G.UnitExists = function() return true end
  G.UnitClassification = function() return "normal" end
  G.UnitPowerType = function() return 0, "MANA" end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  level:ClearAllPoints()
  level:SetPoint("CENTER", f, "BOTTOMRIGHT", -50, 20)
  leader:ClearAllPoints()
  leader:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -5)
  return a
end

function T.icons_move_and_scale_without_drift(load)
  local a = boot(load)
  local UF, G = a.ns.UF, a.G
  UF:Restyle("target")
  local _, _, _, bx, by = G.TargetFrameTextureFrameLevelText:GetPoint(1)
  local _, _, _, lbx, lby = G.TargetFrameTextureFrameLeaderIcon:GetPoint(1)
  UF:Set("target", "tweaks.Level.x", 6, "look")
  UF:Set("target", "tweaks.Level.scale", 1.5, "look")
  UF:Set("target", "tweaks.Leader.y", -4, "look")
  UF:Set("target", "tweaks.Leader.scale", 2, "look")
  UF:Restyle("target")
  local _, _, _, x, y = G.TargetFrameTextureFrameLevelText:GetPoint(1)
  assert(x == bx + 6 and y == by, "level not moved: " .. tostring(x) .. "," .. tostring(y))
  assert(select(2, G.TargetFrameTextureFrameLevelText:GetFont()) == 15, "level text not scaled")
  local _, _, _, lx, ly = G.TargetFrameTextureFrameLeaderIcon:GetPoint(1)
  assert(lx == lbx and ly == lby - 4 and G.TargetFrameTextureFrameLeaderIcon:GetWidth() == 32, "leader icon not moved/scaled")
  UF:Restyle("target")
  _, _, _, x = G.TargetFrameTextureFrameLevelText:GetPoint(1)
  assert(x == bx + 6, "offset added twice: " .. tostring(x))
  UF:Reset("target")
  _, _, _, x = G.TargetFrameTextureFrameLevelText:GetPoint(1)
  assert(x == bx and select(2, G.TargetFrameTextureFrameLevelText:GetFont()) == 10, "level not given back")
end

return T
