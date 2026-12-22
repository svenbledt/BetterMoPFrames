-- The name of whoever pinged the minimap, in their class colour: DragonUI's minimap_ping.lua (MIT,
-- (c) NeticSoul). 5.4.8 draws the ping itself (no MinimapPing frame), so the label sits at the ping's
-- offset, the one 3.3.5's Minimap_SetPing gave MinimapPing (x and y scaled by the map's size).
local _, ns = ...
local Ping = {}
ns.MinimapPing = Ping

local SHOWN_FOR = 5

local function hide()
  if Ping.label then Ping.label:Hide() end
  if Ping.timer then Ping.timer:Hide() end
end

local function build(map)
  Ping.label = map:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  Ping.timer = CreateFrame("Frame", nil, map)
  Ping.timer:Hide()
  Ping.timer:SetScript("OnUpdate", function()
    if GetTime() >= (Ping.hideAt or 0) then hide() end
  end)
end

function Ping:Show(unit, x, y)
  local map = _G["Minimap"]
  if not (map and ns.MinimapUI:Active() and ns.UF:Get("minimap", "options.ping")) or not unit
    or UnitIsUnit(unit, "player") then
    return hide()
  end
  if not self.label then build(map) end
  local _, class = UnitClass(unit)
  local color = class and RAID_CLASS_COLORS[class] or { r = 1, g = 0.82, b = 0 }
  self.label:ClearAllPoints()
  self.label:SetPoint("TOP", map, "CENTER", (x or 0) * map:GetWidth(), (y or 0) * map:GetHeight() - 12)
  self.label:SetText(UnitName(unit))
  self.label:SetTextColor(color.r, color.g, color.b)
  self.label:Show()
  self.hideAt = GetTime() + SHOWN_FOR
  self.timer:Show()
end

ns:RegisterEvent("MINIMAP_PING", function(_, unit, x, y) Ping:Show(unit, x, y) end)
