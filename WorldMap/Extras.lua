-- Map extras from DragonUI (MIT, (c) NeticSoul): player and cursor coordinates in the canvas corner
-- (modules/worldmap/coords.lua) and the map dimmed while you travel (modules/worldmap/fade.lua).
local _, ns = ...

local UI = ns.WorldMapUI
local INTERVAL, FORMAT = 0.1, "%s: %.1f, %.1f"

local Coords = { since = 0 }
UI.coords = Coords

-- GetCursorPosition is in screen pixels; the canvas carries its own scale.
local function cursorPoint()
  local detail = WorldMapDetailFrame
  local left, top = detail:GetLeft(), detail:GetTop()
  if not (left and top) then return end
  local scale = detail:GetEffectiveScale()
  local x, y = GetCursorPosition()
  x = (x / scale - left) / detail:GetWidth()
  y = (top - y / scale) / detail:GetHeight()
  if x < 0 or x > 1 or y < 0 or y > 1 then return end
  return x, y
end
UI.CursorMapPoint = cursorPoint

local function coordsTick(_, elapsed)
  Coords.since = Coords.since + elapsed
  if Coords.since < INTERVAL then return end
  Coords.since = 0
  local cx, cy = cursorPoint()
  if cx then Coords.cursor:SetFormattedText(FORMAT, "Cursor", cx * 100, cy * 100) else Coords.cursor:SetText("") end
  local px, py = GetPlayerMapPosition("player")
  if px and (px ~= 0 or py ~= 0) then
    Coords.player:SetFormattedText(FORMAT, PLAYER, px * 100, py * 100)
  else
    Coords.player:SetText("")
  end
end

local function line(frame)
  local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetShadowColor(0, 0, 0, 1)
  fs:SetShadowOffset(1, -1)
  return fs
end

local function buildCoords(ui)
  local frame = CreateFrame("Frame", "BetterMoPFramesWorldMapCoords", ui.border)
  frame:SetAllPoints(ui.border)
  frame:SetFrameLevel(ui.border:GetFrameLevel() + 6)
  frame:EnableMouse(false)
  Coords.player = line(frame)
  Coords.player:SetPoint("BOTTOMLEFT", ui.border, "BOTTOMLEFT", 12, 12)
  Coords.cursor = line(frame)
  Coords.cursor:SetPoint("BOTTOMLEFT", Coords.player, "TOPLEFT", 0, 2)
  frame:SetScript("OnUpdate", coordsTick)
  Coords.frame = frame
end

local function restyleCoords()
  if not Coords.frame then return end
  if UI.Opt("coords") then
    Coords.since = INTERVAL
    Coords.frame:Show()
  else
    Coords.frame:Hide()
  end
end

UI:AddPart({ Build = buildCoords, Restyle = restyleCoords })

-- SetAlpha is not protected, so this runs in combat too. Hovering the map brings it back, as on retail.
local Fade = { since = 0, current = 1 }
UI.fade = Fade

local function target()
  if not UI.Opt("fade") then return 1 end
  if (GetUnitSpeed("player") or 0) <= 0 then return 1 end
  if WorldMapFrame:IsMouseOver() or (UI.border:IsShown() and UI.border:IsMouseOver()) then return 1 end
  return UI.Opt("fadeAlpha")
end

local function apply(alpha)
  if alpha == Fade.current then return end
  Fade.current = alpha
  WorldMapFrame:SetAlpha(alpha)
end

local function fadeTick(_, elapsed)
  Fade.since = Fade.since + elapsed
  if Fade.since < INTERVAL then return end
  Fade.since = 0
  apply(target())
end

local function buildFade()
  local frame = CreateFrame("Frame", "BetterMoPFramesWorldMapFade", WorldMapFrame)
  frame:SetScript("OnUpdate", fadeTick)
  frame:SetScript("OnHide", function() apply(1) end)
  Fade.frame = frame
end

UI:AddPart({ Build = buildFade, Restyle = function() if Fade.frame then apply(target()) end end })
