-- Addon minimap buttons gathered into a pop-out beside one toggle on the minimap rim: DragonUI's
-- minimap_collector.lua (MIT, (c) NeticSoul). Left-click opens it, right-click /bmf, shift the editor.
local _, ns = ...

local Collector = { managed = {} }
ns.MinimapCollector = Collector

local ICON = "Interface\\Icons\\INV_Misc_Head_Dragon_01"
local RING = { 0.861328, 0.9375, 0.392578, 0.429688 }
local SIZE, PER_ROW, CELL, PAD = 21, 5, 31, 7
local GOLD = { 1, 0.82, 0 }

-- Blizzard's own minimap buttons (5.4.8 Minimap.xml and friends) stay where they are.
local BLIZZARD = {}
for _, name in ipairs({ "MinimapZoneTextButton", "MinimapZoomIn", "MinimapZoomOut", "MiniMapWorldMapButton",
  "MinimapBackdrop", "MiniMapTracking", "MiniMapTrackingButton", "MiniMapMailFrame", "GameTimeFrame",
  "TimeManagerClockButton", "MiniMapInstanceDifficulty", "GuildInstanceDifficulty", "MiniMapChallengeMode",
  "QueueStatusMinimapButton", "MiniMapVoiceChatFrame", "MiniMapRecordingButton", "MinimapCompassTexture" }) do
  BLIZZARD[name] = true
end
-- Map pins of gathering and quest addons are buttons too (DragonUI's MAP_PIN_NAME_FRAGMENTS).
local PINS = { "Archy", "GatherMatePin", "GatherNote", "HandyNotesPin", "HelpOpenTicketButton", "QuestMapPOI",
  "QuestieFrame", "Questie_MiniMapNote", "Spy_MapNoteList_mini", "WorldMapPOIFrame", "ZGVMarker", "pfMap",
  "pfMinimap", "pfQuest", "pfquest", "TomTom" }

local function opt(key) return ns.UF:Get("minimap", "options." .. key) end
local function on() return ns.MinimapUI:Active() and opt("collector") end

local function isPin(name)
  for _, fragment in ipairs(PINS) do
    if name:find(fragment, 1, true) then return true end
  end
  return false
end

-- Nameless buttons are left alone: addon launchers are named (LibDBIcon10_*), map pins mostly are not.
local function launcher(button)
  if button == Collector.toggle or button:GetObjectType() ~= "Button" then return false end
  local name = button:GetName()
  if not name or BLIZZARD[name] or isPin(name) then return false end
  return (button:GetScript("OnClick") or button:GetScript("OnMouseUp") or button:GetScript("OnMouseDown")) ~= nil
end

-- Questie-style pin floods overflow GetChildren's C stack, hence the pcall (as DragonUI does).
local function scan(frame, out, nested)
  local ok, children = pcall(function() return { frame:GetChildren() } end)
  if not ok then return end
  for _, child in ipairs(children) do
    if launcher(child) then
      out[#out + 1] = child
    elseif not nested and child:GetObjectType() == "Frame" and not BLIZZARD[child:GetName() or ""] then
      scan(child, out, true)
    end
  end
end

local placing = false
local function place(button)
  local box = Collector.box
  local i = Collector.managed[button] - 1
  placing = true
  button:SetParent(box)
  button:SetFrameStrata(box:GetFrameStrata())
  button:SetFrameLevel(box:GetFrameLevel() + 2)
  button:SetScale(1)
  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", box, "TOPRIGHT", -(i % PER_ROW * CELL + PAD), -(math.floor(i / PER_ROW) * CELL + PAD))
  placing = false
  if box:IsShown() then button:Show() else button:Hide() end
end

-- LibDBIcon re-anchors its buttons on the minimap (drag, refresh); a managed one goes back in the box.
local function guard(button)
  if button.bmfCollectorHooked then return end
  button.bmfCollectorHooked = true
  local function back(self)
    if not placing and Collector.managed[self] then place(self) end
  end
  hooksecurefunc(button, "SetPoint", back)
  hooksecurefunc(button, "SetParent", back)
  button:HookScript("OnShow", function(self)
    if not Collector.managed[self] and on() then Collector:Refresh() end
  end)
end

local function remember(button)
  local points = {}
  for i = 1, button:GetNumPoints() do points[i] = { button:GetPoint(i) } end
  button.bmfOrigin = { parent = button:GetParent(), strata = button:GetFrameStrata(), level = button:GetFrameLevel(),
    scale = button:GetScale(), points = points }
end

local function restore(button)
  local o = button.bmfOrigin
  Collector.managed[button] = nil
  if not o then return end
  placing = true
  button:SetParent(o.parent)
  button:SetFrameStrata(o.strata)
  button:SetFrameLevel(o.level)
  button:SetScale(o.scale)
  button:ClearAllPoints()
  for _, p in ipairs(o.points) do button:SetPoint(unpack(p)) end
  placing = false
  button:Show()
  button.bmfOrigin = nil
end

local function line(box, a, b)
  local t = box:CreateTexture(nil, "OVERLAY")
  t:SetTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  t:SetPoint(a[1], box, a[2], 0, 0)
  t:SetPoint(b[1], box, b[2], 0, 0)
  return t
end

local function buildBox()
  -- On the cluster, so the box follows the minimap's scale.
  local box = CreateFrame("Frame", "BetterMoPFramesMinimapCollector", _G["MinimapCluster"] or UIParent)
  box:SetFrameStrata("MEDIUM")
  box:SetFrameLevel(24)
  box:Hide()
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Buttons\\WHITE8X8")
  bg:SetAllPoints(box)
  bg:SetGradientAlpha("HORIZONTAL", 0.1, 0.1, 0.1, 0, 0.1, 0.1, 0.1, 0.7)
  line(box, { "BOTTOMLEFT", "TOPLEFT" }, { "BOTTOMRIGHT", "TOPRIGHT" }):SetHeight(1)
  line(box, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" }):SetHeight(1)
  line(box, { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }):SetWidth(1)
  return box
end

local function placeToggle(toggle, angle)
  local map = _G["Minimap"]
  local radius = math.max(12, math.max(map:GetWidth(), map:GetHeight()) / 2 - SIZE / 2 + 6)
  local rad = math.rad(angle)
  toggle:ClearAllPoints()
  toggle:SetPoint("CENTER", map, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function cursorAngle()
  local map = _G["Minimap"]
  local cx, cy = map:GetCenter()
  local mx, my = GetCursorPosition()
  local scale = map:GetEffectiveScale()
  return math.deg(math.atan2(my / scale - cy, mx / scale - cx)) % 360
end

local function tooltip(self)
  local tt = _G["GameTooltip"]
  tt:SetOwner(self, "ANCHOR_LEFT")
  tt:SetText("Minimap buttons")
  tt:AddLine("Left-click to show or hide the addon buttons.", GOLD[1], GOLD[2], GOLD[3], true)
  tt:AddLine("Right-click to open the BetterMoPFrames options.", GOLD[1], GOLD[2], GOLD[3], true)
  tt:AddLine("Shift-click to open the editor mode.", GOLD[1], GOLD[2], GOLD[3], true)
  tt:AddLine("Drag to move", 0.7, 0.7, 0.7, true)
  tt:Show()
end

local function onClick(self, mouse)
  if self.dragged then
    self.dragged = nil
    return
  end
  if mouse == "RightButton" then
    ns.Options:Toggle()
  elseif IsShiftKeyDown() then
    if ns.Editor then ns.Editor:Toggle() end
  else
    Collector:Toggle()
  end
end

local function buildToggle()
  local map = _G["Minimap"]
  local toggle = CreateFrame("Button", "BetterMoPFramesMinimapCollectorToggle", map)
  toggle:SetSize(SIZE, SIZE)
  toggle:SetFrameLevel(map:GetFrameLevel() + 20)
  toggle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  toggle:RegisterForDrag("LeftButton")
  local ring = toggle:CreateTexture(nil, "BACKGROUND")
  ring:SetPoint("CENTER", toggle, "CENTER", 0, 0)
  ring:SetSize(SIZE + 4, SIZE + 4)
  ring:SetTexture(ns.UF.Media("Minimap\\uiminimap2x"))
  ring:SetTexCoord(unpack(RING))
  local icon = toggle:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(toggle)
  SetPortraitToTexture(icon, ICON)
  local hl = toggle:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(toggle)
  hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  hl:SetBlendMode("ADD")
  toggle:SetScript("OnClick", onClick)
  toggle:SetScript("OnEnter", tooltip)
  toggle:SetScript("OnLeave", function() _G["GameTooltip"]:Hide() end)
  toggle:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function() placeToggle(self, cursorAngle()) end)
  end)
  toggle:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    self.dragged = true
    ns.UF:Set("minimap", "options.collectorAngle", math.floor(cursorAngle() + 0.5), "look")
  end)
  return toggle
end

function Collector:Toggle()
  if not (self.box and on()) then return end
  if self.box:IsShown() then self.box:Hide() else self.box:Show() end
  for button in pairs(self.managed) do
    if self.box:IsShown() then button:Show() else button:Hide() end
  end
end

-- Every addon launcher on the minimap or in the box, once each; Minimap/Rings.lua dresses the same set.
function Collector:Launchers()
  local found, list, seen = {}, {}, {}
  if _G["Minimap"] then scan(_G["Minimap"], found) end
  if _G["MinimapBackdrop"] then scan(_G["MinimapBackdrop"], found) end
  for button in pairs(self.managed) do found[#found + 1] = button end
  for _, button in ipairs(found) do
    if not seen[button] then
      seen[button] = true
      list[#list + 1] = button
    end
  end
  return list
end

local refreshing = false
function Collector:Refresh()
  if refreshing then return end
  refreshing = true
  local ok, err = pcall(self.Rebuild, self)
  refreshing = false
  if not ok then geterrorhandler()(err) end
end

-- Restoring a button shows it, and its OnShow hook would refresh again (guarded above).
function Collector:Rebuild()
  if not _G["Minimap"] or not ns.MinimapUI.border then return end
  if not on() then
    for button in pairs(self.managed) do restore(button) end
    if self.box then self.box:Hide() end
    if self.toggle then self.toggle:Hide() end
    return
  end
  self.box = self.box or buildBox()
  self.toggle = self.toggle or buildToggle()
  self.toggle:Show()
  placeToggle(self.toggle, opt("collectorAngle"))
  self.box:ClearAllPoints()
  self.box:SetPoint("TOPRIGHT", self.toggle, "TOPLEFT", -5, 0)
  local list = {}
  for _, button in ipairs(self:Launchers()) do
    guard(button)
    if button.db and button.db.hide then
      if self.managed[button] then
        restore(button)
        button:Hide()
      end
    elseif self.managed[button] or button:IsShown() then
      list[#list + 1] = button
    end
  end
  table.sort(list, function(x, y) return x:GetName():lower() < y:GetName():lower() end)
  for i, button in ipairs(list) do
    if not self.managed[button] then remember(button) end
    self.managed[button] = i
    place(button)
  end
  local rows = math.max(1, math.ceil(#list / PER_ROW))
  self.box:SetSize(math.max(1, math.min(#list, PER_ROW)) * CELL + 2 * PAD, rows * CELL + 2 * PAD)
  if #list == 0 then self.box:Hide() end
end

-- Addons make their buttons at their own PLAYER_LOGIN, some later still; a second pass catches them.
local later = CreateFrame("Frame")
later:Hide()
later:SetScript("OnUpdate", function(self)
  if GetTime() < self.at then return end
  self:Hide()
  Collector:Refresh()
end)

ns:RegisterEvent("PLAYER_LOGIN", function() Collector:Refresh() end)
ns:RegisterEvent("PLAYER_ENTERING_WORLD", function()
  later.at = GetTime() + 2
  later:Show()
end)
hooksecurefunc(ns.MinimapUI, "Refresh", function() Collector:Refresh() end)
