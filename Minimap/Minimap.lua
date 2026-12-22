local _, ns = ...

-- Retail minimap on Blizzard's own MinimapCluster. Art cells and offsets are DragonflightUI's
-- (Modules/Minimap/Minimap.mixin.lua; MIT, (c) Karl-Heinz Schneider); the art is Blizzard's.
local MinimapUI = ns:NewModule("MinimapUI", { enabled = true })
ns.MinimapUI = MinimapUI

local BLOCKERS = { "SexyMap", "Chinchilla", "ElvUI" }
function MinimapUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function MinimapUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

local SHEET, MICRO = "Minimap\\uiminimap2x", "Micromenu\\uimicromenu2x"
local BUTTON_BG = { 0.861328, 0.9375, 0.392578, 0.429688 }

ns.Settings:RegisterMovable({
  key = "minimap", module = "MinimapUI", frame = "MinimapCluster", guardDefault = true,
  defaults = { point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -10, -16 },
    options = { zoneText = true, clock = true, calendar = true, zoom = true, wheel = true, ping = true, collector = true,
      collectorAngle = 203, clockSize = 9, hide = false, hideInArena = false, unclamp = false, queueEye = true, buttonRing = true } },
}, "screen", "Minimap")
ns.Settings:Register("minimap", {
  { key = "options.zoneText", kind = "check", label = "Show zone name", group = "visibility", scope = "look" },
  { key = "options.clock", kind = "check", label = "Show clock", group = "visibility", scope = "look" },
  { key = "options.clockSize", kind = "slider", label = "Clock text size", min = 7, max = 18, step = 1,
    group = "visibility", scope = "look" },
  { key = "options.calendar", kind = "check", label = "Show calendar", group = "visibility", scope = "look" },
  { key = "options.zoom", kind = "check", label = "Show zoom buttons", group = "visibility", scope = "look" },
  { key = "options.wheel", kind = "check", label = "Zoom with the mouse wheel", group = "visibility", scope = "look" },
  { key = "options.hide", kind = "check", label = "Hide the minimap", group = "visibility", scope = "look" },
  { key = "options.hideInArena", kind = "check", label = "Hide the minimap in arena", group = "visibility",
    scope = "look" },
  { key = "options.unclamp", kind = "check", label = "Let it move past the screen edge", group = "features",
    scope = "look" },
  { key = "options.ping", kind = "check", label = "Name of whoever pings the minimap", group = "features", scope = "look" },
  { key = "options.collector", kind = "check", label = "Collect addon buttons behind one button", group = "features",
    scope = "look" },
  { key = "options.buttonRing", kind = "check", label = "Gold ring on addon buttons", group = "features", scope = "look" },
  { key = "options.queueEye", kind = "check", label = "Retail queue eye", group = "features", scope = "look" },
})

local function opt(key) return ns.UF:Get("minimap", "options." .. key) end
local function media(path) return ns.UF.Media(path) end

-- Hidden for good: Blizzard shows some of these again on its own updates.
local function banish(name)
  local region = _G[name]
  if not region then return end
  region:Hide()
  if not region.bmfBanished then
    region.bmfBanished = true
    hooksecurefunc(region, "Show", function(self) self:Hide() end)
  end
end

local function art(button, kind, file, coords)
  button["Set" .. kind .. "Texture"](button, media(file))
  local t = button["Get" .. kind .. "Texture"](button)
  if t then t:SetTexCoord(unpack(coords)) end
  return t
end

-- 5.4.8 has no sliced textures, so the bar is three: fixed caps and a stretched middle.
local function infoBar(map)
  local bar = CreateFrame("Frame", nil, _G["MinimapCluster"])
  bar:SetSize(140, 18)
  bar:SetPoint("BOTTOM", map, "TOP", 0, 14)
  local l, r, t, b = unpack(BUTTON_BG)
  local cap = (r - l) * 20 / 78
  local parts = {
    { "LEFT", l, l + cap, 10 }, { "RIGHT", r - cap, r, 10 },
  }
  for _, p in ipairs(parts) do
    local tex = bar:CreateTexture(nil, "BACKGROUND")
    tex:SetTexture(media(SHEET))
    tex:SetTexCoord(p[2], p[3], t, b)
    tex:SetSize(p[4], 18)
    tex:SetPoint(p[1], bar, p[1], 0, 0)
  end
  local mid = bar:CreateTexture(nil, "BACKGROUND")
  mid:SetTexture(media(SHEET))
  mid:SetTexCoord(l + cap, r - cap, t, b)
  mid:SetPoint("TOPLEFT", bar, "TOPLEFT", 10, 0)
  mid:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -10, 0)
  return bar
end

local function smaller(text, by)
  if not text then return end
  local path, size, flags = text:GetFont()
  if path and size then text:SetFont(path, size - by, flags) end
end

local function placeZone(bar)
  local button = _G["MinimapZoneTextButton"]
  if not button then return end
  button:SetParent(bar)
  button:ClearAllPoints()
  button:SetPoint("LEFT", bar, "LEFT", 4, 0)
  button:SetSize(92, 16)
  local text = _G["MinimapZoneText"]
  if text then
    text:ClearAllPoints()
    text:SetPoint("LEFT", button, "LEFT", 1, 0)
    text:SetPoint("RIGHT", button, "RIGHT", -1, 0)
    smaller(text, 2)
  end
end

local function placeClock(bar)
  LoadAddOn("Blizzard_TimeManager")
  local clock = _G["TimeManagerClockButton"]
  if not clock then return end
  local bg = clock:GetRegions()
  if bg and bg.SetAlpha then bg:SetAlpha(0) end
  clock:SetParent(bar)
  clock:ClearAllPoints()
  clock:SetSize(40, 16)
  clock:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
  local ticker = _G["TimeManagerClockTicker"]
  if ticker then
    ticker:ClearAllPoints()
    ticker:SetPoint("CENTER", clock, "CENTER", 0, 0)
  end
end

local function clockSize()
  local clock, ticker = _G["TimeManagerClockButton"], _G["TimeManagerClockTicker"]
  if not clock or not ticker then return end
  local path, _, flags = ticker:GetFont()
  local size = opt("clockSize") or 9
  if path then ticker:SetFont(path, size, flags) end
  clock:SetSize(math.max(40, size * 4), math.max(16, size + 4))
end

local function placeTracking(bar)
  local tracking, button = _G["MiniMapTracking"], _G["MiniMapTrackingButton"]
  if not tracking or not button then return end
  tracking:SetParent(bar)
  tracking:ClearAllPoints()
  tracking:SetPoint("RIGHT", bar, "LEFT", -1, 0)
  tracking:SetSize(18, 18)
  if _G["MiniMapTrackingIcon"] then _G["MiniMapTrackingIcon"]:SetAlpha(0) end
  if _G["MiniMapTrackingButtonBorder"] then _G["MiniMapTrackingButtonBorder"]:SetAlpha(0) end
  local bg = _G["MiniMapTrackingBackground"]
  if bg then
    bg:ClearAllPoints()
    bg:SetPoint("CENTER", tracking, "CENTER", 0, 0)
    bg:SetSize(18, 18)
    bg:SetTexture(media(SHEET))
    bg:SetTexCoord(unpack(BUTTON_BG))
  end
  button:ClearAllPoints()
  button:SetPoint("CENTER", tracking, "CENTER", 0, 0)
  button:SetSize(14, 15)
  art(button, "Normal", SHEET, { 0.291016, 0.349609, 0.507812, 0.535156 })
  art(button, "Highlight", SHEET, { 0.228516, 0.287109, 0.507812, 0.535156 })
  art(button, "Pushed", SHEET, { 0.228516, 0.287109, 0.507812, 0.535156 })
end

local function placeMail()
  local mail = _G["MiniMapMailFrame"]
  if not mail then return end
  if _G["MiniMapMailBorder"] then _G["MiniMapMailBorder"]:SetAlpha(0) end
  if _G["MiniMapMailIcon"] then _G["MiniMapMailIcon"]:SetAlpha(0) end
  mail:ClearAllPoints()
  mail:SetSize(19.5, 15)
  mail:SetPoint("TOPRIGHT", _G["MiniMapTracking"] or mail:GetParent(), "BOTTOMRIGHT", 2, -1)
  if not mail.bmfIcon then
    local icon = mail:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(media(SHEET))
    icon:SetTexCoord(0.08203125, 0.158203125, 0.5078125, 0.537109375)
    icon:SetSize(19.5, 15)
    icon:SetPoint("CENTER", mail, "CENTER", -3, 0)
    mail.bmfIcon = icon
  end
end

local function calendarButton(bar)
  local button = CreateFrame("Button", nil, bar)
  button:SetSize(18, 18)
  button:SetPoint("LEFT", bar, "RIGHT", 1, 0)
  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(button)
  bg:SetTexture(media(SHEET))
  bg:SetTexCoord(unpack(BUTTON_BG))
  art(button, "Normal", MICRO, { 0.258789, 0.321289, 0.494141, 0.654297 })
  art(button, "Pushed", MICRO, { 0.258789, 0.321289, 0.494141, 0.654297 })
  local hl = art(button, "Highlight", MICRO, { 0.258789, 0.321289, 0.330078, 0.490234 })
  if hl then hl:SetVertexColor(1, 1, 0) end
  button.day = button:CreateFontString(nil, "OVERLAY", "GameFontBlackSmall")
  button.day:SetPoint("CENTER", button, "CENTER", 0, 0.5)
  smaller(button.day, 4)
  button:SetScript("OnClick", function()
    local open = _G["GameTimeFrame_OnClick"]
    if open then open(_G["GameTimeFrame"]) end
  end)
  return button
end

function MinimapUI:UpdateDay()
  if self.calendar then self.calendar.day:SetText(tostring((select(3, CalendarGetDate())))) end
end

local function placeZoom(map)
  local zoomIn, zoomOut = _G["MinimapZoomIn"], _G["MinimapZoomOut"]
  if not zoomIn or not zoomOut then return end
  local cells = {
    [zoomIn] = { 0.001953125, 0.068359375, 0.5390625, 0.572265625 },
    [zoomOut] = { 0.353515625, 0.419921875, 0.5, 0.533203125 },
  }
  zoomIn:ClearAllPoints()
  zoomIn:SetPoint("CENTER", map, "RIGHT", -5, -90)
  zoomOut:ClearAllPoints()
  zoomOut:SetPoint("CENTER", map, "BOTTOM", 90, 5)
  for button, coords in pairs(cells) do
    button:SetScale(0.55)
    for _, kind in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
      local t = art(button, kind, SHEET, coords)
      if t and kind == "Disabled" and t.SetDesaturated then t:SetDesaturated(true) end
    end
  end
end

local function onWheel(map, delta)
  if not opt("wheel") then return end
  local zoom = map:GetZoom() + (delta > 0 and 1 or -1)
  map:SetZoom(math.max(0, math.min(zoom, map:GetZoomLevels() - 1)))
end

function MinimapUI:Build()
  local map = _G["Minimap"]
  if self.border or not map then return end
  for _, name in ipairs({ "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MiniMapWorldMapButton", "GameTimeFrame" }) do
    banish(name)
  end
  local border = map:CreateTexture(nil, "ARTWORK", nil, 7)
  border:SetTexture(media(SHEET))
  border:SetTexCoord(0.001953125, 0.857421875, 0.056640625, 0.505859375)
  border:SetSize(156, 162)
  border:SetPoint("CENTER", map, "CENTER", 1, 0)
  self.border = border
  self.bar = infoBar(map)
  placeZone(self.bar)
  placeClock(self.bar)
  placeTracking(self.bar)
  placeMail()
  local difficulty = _G["MiniMapInstanceDifficulty"]
  if difficulty then
    difficulty:ClearAllPoints()
    difficulty:SetPoint("TOPRIGHT", self.bar, "BOTTOMRIGHT", 0, 0)
  end
  self.calendar = calendarButton(self.bar)
  self:UpdateDay()
  placeZoom(map)
  map:EnableMouseWheel(true)
  map:SetScript("OnMouseWheel", onWheel)
  self:Refresh()
end

local function shown(frame, on)
  if not frame then return end
  if on then frame:Show() else frame:Hide() end
end

-- BetterBlizzFrames' hide, hide in arena and unclamp; the stock clamp is remembered to hand back.
function MinimapUI:Visibility()
  local cluster, map = _G["MinimapCluster"], _G["Minimap"]
  local hide = opt("hide") or (opt("hideInArena") and select(2, IsInInstance()) == "arena")
  if hide then
    cluster:Hide()
    self.hidden = true
  elseif self.hidden then
    cluster:Show()
    self.hidden = nil
  end
  if opt("unclamp") then
    self.clamp = self.clamp or { cluster:IsClampedToScreen(), map:IsClampedToScreen() }
    cluster:SetClampedToScreen(false)
    map:SetClampedToScreen(false)
  elseif self.clamp then
    cluster:SetClampedToScreen(self.clamp[1])
    map:SetClampedToScreen(self.clamp[2])
    self.clamp = nil
  end
end

function MinimapUI:Refresh()
  if not self.border then return end
  shown(_G["MinimapZoneTextButton"], opt("zoneText"))
  shown(_G["TimeManagerClockButton"], opt("clock"))
  clockSize()
  shown(self.calendar, opt("calendar"))
  shown(_G["MinimapZoomIn"], opt("zoom"))
  shown(_G["MinimapZoomOut"], opt("zoom"))
  self:Visibility()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if MinimapUI:Active() then MinimapUI:Build() end
end)
ns:RegisterEvent("PLAYER_ENTERING_WORLD", function()
  MinimapUI:UpdateDay()
  if MinimapUI.border then MinimapUI:Visibility() end
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "minimap" then MinimapUI:Refresh() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", function() MinimapUI:Refresh() end)
