-- Mouse-wheel zoom and drag-to-pan on windowed zone maps: DragonUI's modules/worldmap/zoom.lua (MIT,
-- (c) NeticSoul) on 5.4.8's canvas layers (WorldMapFrame.xml build 18414). Only while zoomed, and only out of
-- combat, do the layers leave Blizzard's hierarchy; every click still lands on WorldMapButton's own handler.
local _, ns = ...

local UI = ns.WorldMapUI
local LEVELS = { 1, 1.5, 2, 2.5, 3 }
-- Every layer anchored to the detail frame, so moving it pans them all. The POI frame is laid out in
-- canvas pixels at scale 1 (WorldMapFrame_DisplayQuestPOI), hence zoom alone as its factor.
local SCALED = { "WorldMapDetailFrame", "WorldMapBlobFrame", "ScenarioPOIFrame", "WorldMapButton", "WorldMapPOIFrame" }
local CARRIED = { "WorldMapArchaeologyDigSites" }

local Zoom = { zoom = 1, level = 1, viewX = 0, viewY = 0, homes = {}, muted = {}, inside = true }
UI.zoom = Zoom

local function mapKey()
  return (GetCurrentMapAreaID() or 0) .. ":" .. (GetCurrentMapDungeonLevel() or 0)
end

-- SetParent re-levels the frame, which would reshuffle the map's layers.
local function moveTo(frame, parent)
  local level = frame:GetFrameLevel()
  frame:SetParent(parent)
  frame:SetFrameLevel(level)
end

local function points(frame)
  local list = {}
  for i = 1, frame:GetNumPoints() do list[i] = { frame:GetPoint(i) } end
  return list
end

local function restorePoints(frame, list)
  frame:ClearAllPoints()
  for _, p in ipairs(list) do frame:SetPoint(unpack(p)) end
end

-- Blizzard recomputes the blob hit box when this is nil, as its own size toggles do.
local function resetBlobHits() WorldMapBlobFrame.xRatio = nil end

local function clampView()
  local limit = 1 - 1 / Zoom.zoom
  Zoom.viewX = math.max(0, math.min(Zoom.viewX, limit))
  Zoom.viewY = math.max(0, math.min(Zoom.viewY, limit))
end

local function anchorDetail()
  local detail = WorldMapDetailFrame
  detail:ClearAllPoints()
  detail:SetPoint("TOPLEFT", Zoom.content, "TOPLEFT", -Zoom.viewX * detail:GetWidth(), Zoom.viewY * detail:GetHeight())
end

local function mute(frame)
  if frame:IsMouseEnabled() then
    frame:EnableMouse(false)
    Zoom.muted[frame] = true
  end
end

local function muteAll(...)
  for i = 1, select("#", ...) do mute((select(i, ...))) end
end

-- The clip hides pins past the view, but they would still take the mouse over the chrome around it.
local function setMapMouse(inside)
  Zoom.inside = inside
  WorldMapButton:EnableMouseWheel(inside)
  if inside then
    for frame in pairs(Zoom.muted) do frame:EnableMouse(true) end
    wipe(Zoom.muted)
  else
    mute(WorldMapButton)
    muteAll(WorldMapButton:GetChildren())
    muteAll(WorldMapPOIFrame:GetChildren())
  end
end

-- The clip freezes where the canvas is, so the chrome hung off it stays put while the canvas scrolls.
local function adopt()
  local canvas, f = UI.canvas, WorldMapFrame
  local left, top, w, h = canvas:GetLeft(), canvas:GetTop(), canvas:GetWidth(), canvas:GetHeight()
  canvas:ClearAllPoints()
  canvas:SetPoint("TOPLEFT", f, "TOPLEFT", (left or 0) - (f:GetLeft() or 0), (top or 0) - (f:GetTop() or 0))
  canvas:SetSize(w, h)
  Zoom.content:SetSize(w, h)
  Zoom.mapKey = mapKey()
  Zoom.detailPoints = points(WorldMapDetailFrame)
  for _, list in ipairs({ SCALED, CARRIED }) do
    for _, name in ipairs(list) do
      local frame = _G[name]
      Zoom.homes[frame] = { parent = frame:GetParent(), level = frame:GetFrameLevel(),
        scale = list == SCALED and frame:GetScale() or nil }
      moveTo(frame, Zoom.content)
    end
  end
  -- The zone label rides the map button; pinned to the view instead, at the size it had.
  local area = WorldMapFrameAreaFrame
  Zoom.area = { parent = area:GetParent(), scale = area:GetScale(), points = points(area) }
  local eff = area:GetEffectiveScale()
  moveTo(area, f)
  area:SetScale(eff / f:GetEffectiveScale())
  area:ClearAllPoints()
  area:SetPoint("TOP", canvas, "TOP", 0, -10)
end

local function apply()
  for frame, home in pairs(Zoom.homes) do
    if home.scale then frame:SetScale(home.scale * Zoom.zoom) end
  end
  clampView()
  anchorDetail()
  resetBlobHits()
  UI:OnLayout()
end

function Zoom.Reset()
  if Zoom.zoom == 1 then return end
  Zoom.panning = nil
  setMapMouse(true)
  Zoom.zoom, Zoom.level, Zoom.viewX, Zoom.viewY = 1, 1, 0, 0
  for frame, home in pairs(Zoom.homes) do
    moveTo(frame, home.parent)
    frame:SetFrameLevel(home.level)
    if home.scale then frame:SetScale(home.scale) end
  end
  wipe(Zoom.homes)
  restorePoints(WorldMapDetailFrame, Zoom.detailPoints)
  local area, saved = WorldMapFrameAreaFrame, Zoom.area
  moveTo(area, saved.parent)
  area:SetScale(saved.scale)
  restorePoints(area, saved.points)
  local canvas = UI.canvas
  canvas:ClearAllPoints()
  canvas:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPLEFT", 0, 0)
  canvas:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", 0, 0)
  resetBlobHits()
  UI:OnLayout()
end

-- Encounter pins are placed once from the canvas scale (EncounterJournal_AddMapButtons) and would drift.
local function encounterPins()
  for _, child in ipairs({ WorldMapBossButtonFrame:GetChildren() }) do
    if child:IsShown() then return true end
  end
end

local function canZoom()
  return UI.Opt("zoom") and not InCombatLockdown() and UI.IsWindowed() and GetCurrentMapZone() ~= 0
    and not encounterPins()
end

-- Keeps the map point under the cursor where it is.
local function zoomTo(index)
  local mapX, mapY = UI.CursorMapPoint()
  if not mapX then return end
  local old, new = LEVELS[Zoom.level], LEVELS[index]
  if new == 1 then return Zoom.Reset() end
  if old == 1 then adopt() end
  Zoom.viewX = mapX - (mapX - Zoom.viewX) * old / new
  Zoom.viewY = mapY - (mapY - Zoom.viewY) * old / new
  Zoom.level, Zoom.zoom = index, new
  apply()
end

local function onWheel(_, delta)
  if not canZoom() then return end
  local index = math.max(1, math.min(#LEVELS, Zoom.level + (delta > 0 and 1 or -1)))
  if index ~= Zoom.level then zoomTo(index) end
end

-- On a zone map a left click does nothing, so Blizzard's own mouse-up after a drag is harmless.
local function onMouseDown(_, button)
  if button ~= "LeftButton" or Zoom.zoom == 1 or InCombatLockdown() then return end
  Zoom.panX, Zoom.panY = GetCursorPosition()
  Zoom.panViewX, Zoom.panViewY = Zoom.viewX, Zoom.viewY
  Zoom.panScale = WorldMapDetailFrame:GetEffectiveScale()
  Zoom.panning, Zoom.moved = true, false
end

local function stopPan()
  if not Zoom.panning then return end
  Zoom.panning = nil
  if Zoom.moved then resetBlobHits() end
end

local function updatePan()
  if not IsMouseButtonDown("LeftButton") then return stopPan() end
  local x, y = GetCursorPosition()
  local detail = WorldMapDetailFrame
  local oldX, oldY = Zoom.viewX, Zoom.viewY
  Zoom.viewX = Zoom.panViewX - (x - Zoom.panX) / Zoom.panScale / detail:GetWidth()
  Zoom.viewY = Zoom.panViewY + (y - Zoom.panY) / Zoom.panScale / detail:GetHeight()
  clampView()
  if Zoom.viewX == oldX and Zoom.viewY == oldY then return end
  Zoom.moved = true
  anchorDetail()
end

local function onUpdate()
  if Zoom.zoom == 1 then return end
  if InCombatLockdown() then return stopPan() end
  if Zoom.panning then return updatePan() end
  local inside = UI.canvas:IsMouseOver() and true or false
  if inside ~= Zoom.inside then setMapMouse(inside) end
end

local function build(ui)
  local content = CreateFrame("Frame", nil, ui.canvas)
  content:SetSize(1, 1)
  ui.canvas:SetScrollChild(content)
  Zoom.content = content
  ui.canvas:SetScript("OnUpdate", onUpdate)
  -- The canvas is a child of the map, so closing the map lands here too (size toggles close it first).
  ui.canvas:SetScript("OnHide", Zoom.Reset)
  WorldMapButton:EnableMouseWheel(true)
  WorldMapButton:HookScript("OnMouseWheel", onWheel)
  WorldMapButton:HookScript("OnMouseDown", onMouseDown)
  WorldMapButton:HookScript("OnMouseUp", function(_, button) if button == "LeftButton" then stopPan() end end)
  ns:RegisterEvent("WORLD_MAP_UPDATE", function()
    if Zoom.zoom ~= 1 and mapKey() ~= Zoom.mapKey then Zoom.Reset() end
  end)
  ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
    stopPan()
    Zoom.Reset()
  end)
end

local function restyle()
  if not Zoom.content then return end
  if not UI.Opt("zoom") or not UI.IsWindowed() then Zoom.Reset() end
end

UI:AddPart({ Build = build, Restyle = restyle, Layout = restyle })
