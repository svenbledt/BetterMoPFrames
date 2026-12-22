-- Retail "World Map" window over 5.4.8's windowed map: DragonUI's modules/worldmap/core.lua (MIT, (c) NeticSoul),
-- mapped to WorldMapFrame.lua build 18414. The canvas, its scale and every click stay Blizzard's; only the
-- chrome around it is ours. Rulings and what was left out: docs/2026-12-22-maps-port.md.
local _, ns = ...

local WorldMapUI = ns:NewModule("WorldMapUI", { enabled = true })
ns.WorldMapUI = WorldMapUI

local BLOCKERS = { "Mapster", "Carbonite", "ElvUI" }
function WorldMapUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function WorldMapUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({ key = "worldmap", module = "WorldMapUI", label = "World map",
  defaults = { options = { windowed = true, navbar = true, coords = true, fade = true, fadeAlpha = 0.5,
    questLog = true, zoom = true, arrow = true, groupPins = "color" } } })
ns.Settings:Register("worldmap", {
  { key = "options.windowed", kind = "check", label = "Open as a window (needs /reload)", group = "features", scope = "look" },
  { key = "options.navbar", kind = "check", label = "Breadcrumb bar", group = "features", scope = "look" },
  { key = "options.coords", kind = "check", label = "Player and cursor coordinates", group = "features", scope = "look" },
  { key = "options.fade", kind = "check", label = "Fade while moving", group = "features", scope = "look" },
  { key = "options.fadeAlpha", kind = "slider", label = "Opacity while moving", min = 0.1, max = 1, step = 0.05,
    group = "features", scope = "look" },
  { key = "options.questLog", kind = "check", label = "Quest list beside the map", group = "features", scope = "look" },
  { key = "options.zoom", kind = "check", label = "Mouse-wheel zoom on zone maps", group = "features", scope = "look" },
  { key = "options.arrow", kind = "check", label = "Retail player arrow", group = "features", scope = "look" },
  { key = "options.groupPins", kind = "select", label = "Group member pins", group = "features", scope = "look",
    choices = { { value = "color", label = "Class colours" }, { value = "icon", label = "Class icons" },
      { value = "blizzard", label = "Blizzard's" } } },
})

function WorldMapUI.Opt(key) return ns.UF:Get("worldmap", "options." .. key) end

-- Retail's title band (67) over the canvas, 2/3/2 px rails; DragonUI's numbers.
local BAND_H, INSET_L, INSET_R, INSET_B = 67, 2, 3, 2
WorldMapUI.BAND_H = BAND_H
local PORTRAIT = "Interface\\QuestFrame\\UI-QuestLog-BookIcon"
local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"
local RED = ns.UF.Media("Windows\\redbutton2x")
-- redbutton2x cells (DragonUI utils/atlas.lua): expand, pressed, disabled, highlight.
local EXPAND = { { 77 / 256, 113 / 256, 1 / 128, 39 / 128 }, { 77 / 256, 113 / 256, 81 / 128, 119 / 128 },
  { 77 / 256, 113 / 256, 41 / 128, 79 / 128 }, { 115 / 256, 151 / 256, 1 / 128, 39 / 128 } }

function WorldMapUI.IsWindowed()
  return WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE
end

-- A map replacer later in the load order is not loaded yet at our OnInitialize, only enabled (DragonUI's check).
local function replacerPending()
  for _, name in ipairs(BLOCKERS) do
    local _, _, _, enabled, loadable = GetAddOnInfo(name)
    if enabled and loadable then return true end
  end
end

-- Blizzard reads miniWorldMap once, at VARIABLES_LOADED, after every ADDON_LOADED; set here, it opens windowed.
function WorldMapUI:OnInitialize()
  if self:Active() and not replacerPending() and WorldMapUI.Opt("windowed") and not GetCVarBool("miniWorldMap") then
    SetCVar("miniWorldMap", 1)
  end
end

local function art(tex, c)
  tex:SetTexture(RED)
  tex:SetTexCoord(c[1], c[2], c[3], c[4])
end

local sizeSaved
local function skinSizeButton(b, close)
  if not sizeSaved then
    sizeSaved = { width = b:GetWidth(), height = b:GetHeight(), tex = {} }
    for _, kind in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
      local tex = b["Get" .. kind .. "Texture"](b)
      sizeSaved.tex[kind] = tex and tex:GetTexture()
    end
  end
  for i, kind in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
    local tex = b["Get" .. kind .. "Texture"](b)
    if tex then art(tex, EXPAND[i]) end
  end
  b:SetSize(24, 24)
  b:ClearAllPoints()
  b:SetPoint("RIGHT", close, "LEFT", -1, 0)
end

-- Retail's round filter button in place of the 200 px "Map Options" box (DragonUI worldmap/pins.lua,
-- MIT): the breadcrumb gets that room. It opens the stock menu, so every option stays Blizzard's.
local FILTER = ns.UF.Media("WorldMap\\mapfilter")
local function buildFilter(border)
  local b = CreateFrame("Button", "BetterMoPFramesWorldMapFilter", border)
  b:SetSize(32, 32)
  b:SetFrameLevel(border:GetFrameLevel() + 5)
  b:SetPoint("TOPRIGHT", border, "TOPRIGHT", -10, -(BAND_H - 42))
  local ring = b:CreateTexture(nil, "OVERLAY")
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetSize(54, 54)
  ring:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  for setter, c in pairs({ SetNormalTexture = { 0.398438, 0.773438, 0.015625, 0.765625 },
    SetPushedTexture = { 0.007812, 0.382812, 0.015625, 0.765625 } }) do
    b[setter](b, FILTER)
    local tex = setter == "SetNormalTexture" and b:GetNormalTexture() or b:GetPushedTexture()
    tex:SetTexCoord(c[1], c[2], c[3], c[4])
    tex:ClearAllPoints()
    tex:SetSize(26, 26)
    tex:SetPoint("CENTER", b, "CENTER", 2, -2)
  end
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
  b:SetScript("OnClick", function(self)
    PlaySound("igMainMenuOptionCheckBoxOn")
    ToggleDropDownMenu(1, nil, WorldMapShowDropDown, self, 0, 0)
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(MAP_OPTIONS_TEXT)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local function build()
  local f, detail = WorldMapFrame, WorldMapDetailFrame
  local ground = CreateFrame("Frame", "BetterMoPFramesWorldMapGround", f)
  ground:SetFrameLevel(f:GetFrameLevel())
  ground:EnableMouse(false)
  local border = CreateFrame("Frame", "BetterMoPFramesWorldMapBorder", f)
  border:SetFrameLevel(WORLDMAP_POI_FRAMELEVEL + 20)
  border:EnableMouse(false)
  -- Zoom pins this to the screen while the canvas scrolls inside it; the chrome hangs off it, not the canvas.
  local canvas = CreateFrame("ScrollFrame", "BetterMoPFramesWorldMapCanvas", f)
  canvas:SetFrameLevel(f:GetFrameLevel())
  canvas:SetPoint("TOPLEFT", detail, "TOPLEFT", 0, 0)
  canvas:SetPoint("BOTTOMRIGHT", detail, "BOTTOMRIGHT", 0, 0)
  WorldMapUI.canvas = canvas
  border:SetPoint("TOPLEFT", canvas, "TOPLEFT", -INSET_L, BAND_H)
  ground:SetPoint("TOPLEFT", border, "TOPLEFT", 2, -21)
  ground:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -2, 2)
  local rock = ground:CreateTexture(nil, "BACKGROUND")
  rock:SetTexture(ROCK)
  rock:SetHorizTile(true)
  rock:SetVertTile(true)
  rock:SetAllPoints(ground)
  border.pieces = ns.Chrome.ApplyLayout(border, "PortraitFrameTemplateMinimizable")

  local separator = border:CreateTexture(nil, "BACKGROUND", nil, -5)
  ns.Chrome.SetAtlas(separator, "_UI-Frame-InnerTopTile")
  separator:SetHeight(3)
  separator:SetPoint("TOPLEFT", border, "TOPLEFT", INSET_L, -(BAND_H - 4))
  separator:SetPoint("TOPRIGHT", border, "TOPRIGHT", -INSET_R, -(BAND_H - 4))
  local portrait = border:CreateTexture(nil, "ARTWORK")
  portrait:SetTexture(PORTRAIT)
  portrait:SetSize(56, 56)
  portrait:SetPoint("TOPLEFT", border, "TOPLEFT", -2, 7)
  local title = border:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", border, "TOP", 0, -5)
  title:SetText(WORLD_MAP)

  WorldMapUI.border, WorldMapUI.ground, WorldMapUI.title = border, ground, title
  WorldMapUI:SetPanelWidth(0)
end

-- The quest list panel widens the window to the canvas's right.
function WorldMapUI:SetPanelWidth(width)
  self.panelWidth = width
  self.border:SetPoint("BOTTOMRIGHT", self.canvas, "BOTTOMRIGHT", INSET_R + width, -INSET_B)
end

-- Every Blizzard widget below is re-anchored, never replaced; the size toggles re-anchor some, so this reruns.
local function windowed()
  local border = WorldMapUI.border
  border:Show()
  WorldMapUI.ground:Show()
  WorldMapFrameMiniBorderLeft:SetAlpha(0)
  WorldMapFrameMiniBorderRight:SetAlpha(0)
  WorldMapFrameTitle:SetAlpha(0)
  local close = WorldMapFrameCloseButton
  ns.Chrome.SkinCloseButton(close, border, 1, 0)
  close:ClearAllPoints()
  close:SetPoint("TOPRIGHT", border, "TOPRIGHT", 1, 0)
  close:SetFrameLevel(border:GetFrameLevel() + 5)
  local up = WorldMapFrameSizeUpButton
  skinSizeButton(up, close)
  up:SetFrameLevel(border:GetFrameLevel() + 5)
  WorldMapShowDropDown:Hide()
  WorldMapUI.filter = WorldMapUI.filter or buildFilter(border)
  WorldMapUI.filter:Show()
  local drag = WorldMapTitleButton
  drag:ClearAllPoints()
  drag:SetPoint("TOPLEFT", border, "TOPLEFT", 58, -1)
  drag:SetPoint("TOPRIGHT", border, "TOPRIGHT", -52, -1)
  drag:SetFrameLevel(border:GetFrameLevel() + 3)
end

-- The fullscreen map keeps Blizzard's own frame; FrameXML's anchors from WorldMap_ToggleSizeUp and the XML.
local function fullscreen()
  WorldMapUI.border:Hide()
  WorldMapUI.ground:Hide()
  WorldMapFrameTitle:SetAlpha(1)
  local close = WorldMapFrameCloseButton
  ns.Chrome.RestoreCloseButton(close)
  close:ClearAllPoints()
  close:SetPoint("TOPRIGHT", WorldMapPositioningGuide, "TOPRIGHT", 4, 4)
  if WorldMapUI.filter then WorldMapUI.filter:Hide() end
  local show = WorldMapShowDropDown
  show:ClearAllPoints()
  show:SetPoint("BOTTOMRIGHT", WorldMapPositioningGuide, "BOTTOMRIGHT", 10, -2)
  show:Show()
end

function WorldMapUI:OnModeChanged()
  if not self.border then return end
  if WorldMapUI.IsWindowed() then windowed() else fullscreen() end
  self:OnOpacity(WORLDMAP_SETTINGS.opacity)
  if self.OnLayout then self:OnLayout() end
end

-- WorldMapFrame_SetOpacity: the stock border's alpha rule (0.5 + (1 - opacity) * 0.5) applied to ours.
function WorldMapUI:OnOpacity(opacity)
  if not self.border then return end
  local alpha = 0.5 + (1 - (opacity or 0)) * 0.5
  self.border:SetAlpha(alpha)
  self.ground:SetAlpha(alpha)
  if WorldMapUI.IsWindowed() then
    WorldMapFrameMiniBorderLeft:SetAlpha(0)
    WorldMapFrameMiniBorderRight:SetAlpha(0)
  end
end

function WorldMapUI:Install()
  build()
  hooksecurefunc("WorldMap_ToggleSizeDown", function() WorldMapUI:OnModeChanged() end)
  hooksecurefunc("WorldMap_ToggleSizeUp", function() WorldMapUI:OnModeChanged() end)
  hooksecurefunc("WorldMapFrame_SetOpacity", function(opacity) WorldMapUI:OnOpacity(opacity) end)
  -- The fullscreen map's quest and plain views rescale the canvas without a size toggle.
  hooksecurefunc("WorldMapFrame_SetQuestMapView", function() WorldMapUI:OnLayout() end)
  hooksecurefunc("WorldMapFrame_SetFullMapView", function() WorldMapUI:OnLayout() end)
  for _, part in ipairs(self.parts) do part.Build(self) end
  self:OnModeChanged()
  self:Restyle()
end

-- Extras (breadcrumb, coordinates, fade, arrow, pins, zoom, quest list) register here: { Build(ui), Restyle(ui), Layout(ui) }.
WorldMapUI.parts = {}
function WorldMapUI:AddPart(part) self.parts[#self.parts + 1] = part end

function WorldMapUI:Restyle()
  if not self.border then return end
  for _, part in ipairs(self.parts) do
    if part.Restyle then part.Restyle(self) end
  end
end

function WorldMapUI:OnLayout()
  for _, part in ipairs(self.parts) do
    if part.Layout then part.Layout(self) end
  end
end

-- The map frame is built by FrameXML, so it exists at login; nothing here is protected.
ns:RegisterEvent("PLAYER_LOGIN", function()
  if WorldMapUI:Active() and _G.WorldMapFrame and _G.WorldMapDetailFrame then WorldMapUI:Install() end
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "worldmap" then WorldMapUI:Restyle() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() WorldMapUI:Restyle() end)
