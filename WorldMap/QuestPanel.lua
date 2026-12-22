-- Quest list beside the windowed map: DragonUI's quest log side panel (modules/worldmap/questlog.lua and the
-- side toggle in core.lua, MIT, (c) NeticSoul). 5.4.8 already builds this map's quest list for its quest view
-- (WorldMapQuestScrollFrame, filled by WorldMapFrame_UpdateQuests in every size), so that list is moved into a
-- retail panel instead of rebuilt; selecting, tracking and POIs stay Blizzard's.
local _, ns = ...

local UI = ns.WorldMapUI
local LOG_BG, COLLAPSE = ns.UF.Media("WorldMap\\questlog-background"), ns.UF.Media("WorldMap\\questcollapse")
-- Blizzard's list is 283 wide and its scroll bar hangs 22 past it (UIPanelScrollFrameTemplate).
local LIST_W, LIST_H, LIST_X, LIST_Y, BAR_W = 283, 670, 6, 8, 22
local WIDTH = LIST_X + LIST_W + BAR_W + 9
-- DragonUI utils/atlas.lua cells: questcollapse-{show,hide}-{up,down}, mapcornershadow-right, questlog-main-background.
local CELLS = {
  show = { { 0, 32 / 256, 0, 32 / 128 }, { 32 / 256, 64 / 256, 0, 32 / 128 } },
  hide = { { 0, 32 / 256, 32 / 128, 64 / 128 }, { 32 / 256, 64 / 256, 32 / 128, 64 / 128 } },
}
local SHADOW = { 65 / 256, 110 / 256, 0, 53 / 128 }
local TOME = { 0, 307 / 512, 0, 510 / 512 }

local QP = { WIDTH = WIDTH }
UI.questPanel = QP

local function open() return UI.Opt("questLog") and true or false end

local function cell(tex, c)
  tex:SetTexture(COLLAPSE)
  tex:SetTexCoord(c[1], c[2], c[3], c[4])
end

local function refreshToggle()
  local state = open() and CELLS.hide or CELLS.show
  local b = QP.toggle
  cell(b:GetNormalTexture(), state[1])
  cell(b:GetPushedTexture(), state[2])
  cell(b:GetHighlightTexture(), state[1])
end

local function buildToggle(ui)
  local b = CreateFrame("Button", "BetterMoPFramesWorldMapQuestToggle", ui.border)
  b:SetSize(32, 32)
  b:SetFrameLevel(ui.border:GetFrameLevel() + 5)
  b:SetPoint("BOTTOMRIGHT", ui.canvas, "BOTTOMRIGHT", -5, 5)
  b:SetNormalTexture(COLLAPSE)
  b:SetPushedTexture(COLLAPSE)
  b:SetHighlightTexture(COLLAPSE)
  b:GetHighlightTexture():SetBlendMode("ADD")
  local shadow = ui.border:CreateTexture(nil, "ARTWORK")
  shadow:SetTexture(COLLAPSE)
  shadow:SetTexCoord(SHADOW[1], SHADOW[2], SHADOW[3], SHADOW[4])
  shadow:SetSize(45, 53)
  shadow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 5, -5)
  b:SetScript("OnClick", function() ns.UF:Set("worldmap", "options.questLog", not open(), "look") end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(open() and "Hide quest list" or "Show quest list")
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  QP.toggle, QP.shadow = b, shadow
end

local function build(ui)
  -- On the rock ground's level, under the list (a WorldMapFrame child one level up).
  local panel = CreateFrame("Frame", "BetterMoPFramesWorldMapQuestPanel", ui.ground)
  panel:EnableMouse(false)
  panel:SetPoint("TOPLEFT", ui.canvas, "TOPRIGHT", 1, 0)
  panel:SetPoint("BOTTOMLEFT", ui.canvas, "BOTTOMRIGHT", 1, 0)
  panel:SetWidth(WIDTH - 1)
  local tome = ui.ground:CreateTexture(nil, "BORDER")
  tome:SetTexture(LOG_BG)
  tome:SetTexCoord(TOME[1], TOME[2], TOME[3], TOME[4])
  tome:SetAllPoints(panel)
  QP.panel, QP.tome = panel, tome
  buildToggle(ui)
end

local function inPanel(list)
  list:ClearAllPoints()
  list:SetPoint("TOPLEFT", QP.panel, "TOPLEFT", LIST_X, -LIST_Y)
  list:SetPoint("BOTTOMLEFT", QP.panel, "BOTTOMLEFT", LIST_X, LIST_Y)
  list:SetWidth(LIST_W)
end

-- Where WorldMapFrame.xml puts it; its visibility there is Blizzard's (WorldMap_ToggleSizeUp, the map views).
local function handBack(list)
  list:ClearAllPoints()
  list:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPRIGHT", 6, 0)
  list:SetSize(LIST_W, LIST_H)
end

local function layout(ui)
  if not QP.panel then return end
  local list = WorldMapQuestScrollFrame
  local windowed = UI.IsWindowed()
  QP.toggle:SetShown(windowed)
  QP.shadow:SetShown(windowed)
  if not windowed then
    QP.panel:Hide()
    QP.tome:Hide()
    if QP.placed then handBack(list) end
    QP.placed = nil
    ui:SetPanelWidth(0)
    return
  end
  refreshToggle()
  local shown = open()
  QP.panel:SetShown(shown)
  QP.tome:SetShown(shown)
  ui:SetPanelWidth(shown and WIDTH or 0)
  if shown then
    inPanel(list)
    QP.placed = true
    list:Show()
  else
    list:Hide()
  end
end

UI:AddPart({ Build = build, Restyle = layout, Layout = layout })
