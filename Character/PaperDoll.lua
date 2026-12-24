-- The paperdoll tab in DragonUI's look (characterpanel/insets, innerborder, sidebar, model, modelcontrols; MIT,
-- (c) NeticSoul): retail ground and model trim, the stats pane over a class crest, quality-coloured slots.
-- 5.4.8's slot metal is already retail's Char-Paperdoll-Parts art, so the slots themselves stay stock.
local _, ns = ...

local CharacterUI = ns.CharacterUI
local Opt = CharacterUI.Opt
local SHEET_A, SHEET_B = CharacterUI.Media("characterinfoclasses-a"), CharacterUI.Media("characterinfoclasses-b")

-- DragonUI's utils/atlas.lua cells (retail's rects); MONK is the unlabelled crest on sheet A, row 2.
local GROUND = { CharacterUI.Media("characterpanelbackground"), 0.000977, 0.440430, 0.001953, 0.822266 }
local TITLE = { SHEET_A, 0.000977, 0.192383, 0.698242, 0.737305 }
local CREST = {
  MAGE = { SHEET_A, 0.000977, 0.193359, 0.000977, 0.347656 },
  PALADIN = { SHEET_A, 0.195312, 0.387695, 0.000977, 0.347656 },
  ROGUE = { SHEET_A, 0.389648, 0.582031, 0.000977, 0.347656 },
  WARLOCK = { SHEET_A, 0.583984, 0.776367, 0.000977, 0.347656 },
  WARRIOR = { SHEET_A, 0.778320, 0.970703, 0.000977, 0.347656 },
  MONK = { SHEET_A, 0.000977, 0.193359, 0.349609, 0.696289 },
  PRIEST = { SHEET_A, 0.195312, 0.387695, 0.349609, 0.696289 },
  SHAMAN = { SHEET_A, 0.389648, 0.582031, 0.349609, 0.696289 },
  DEATHKNIGHT = { SHEET_B, 0.000977, 0.193359, 0.001953, 0.695312 },
  DRUID = { SHEET_B, 0.389648, 0.582031, 0.001953, 0.695312 },
  HUNTER = { SHEET_B, 0.583984, 0.776367, 0.001953, 0.695312 },
}
local LINE = { SHEET_A, 0.000977, 0.154297, 0.769531, 0.788086 }

local function cell(tex, c)
  tex:SetTexture(c[1])
  tex:SetTexCoord(c[2], c[3], c[4], c[5])
end

local LINE_ALPHA = 0.3

-- Retail's bronze row band, on a stripe Blizzard made; also for the titles and equipment set rows (Lists.lua).
function CharacterUI.RowBand(tex)
  cell(tex, LINE)
  tex:SetAlpha(LINE_ALPHA)
end

local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs",
  "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand" }

-- Quality glow of DragonUI's itemquality.lua: poor and common faint, the rest strong.
-- Ruling: kept in this module until the bags port's ItemQuality is merged; while that one paints slots, this steps back.
local QUALITY_ALPHA = { [0] = 0.5, [1] = 0.5, [2] = 0.8, [3] = 0.8, [4] = 0.8 }
local borders = setmetatable({}, { __mode = "k" })

function CharacterUI.QualityBorder(slot) return borders[slot] end

local function itemQualityOwnsSlots()
  local other = ns.ItemQuality
  return other ~= nil and other:Active() and ns.UF:Get("itemQuality", "options.character") == true
end

local function border(slot)
  local tex = borders[slot]
  if tex then return tex end
  tex = slot:CreateTexture(nil, "OVERLAY", nil, 6)
  tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  tex:SetBlendMode("ADD")
  tex:SetPoint("CENTER", slot, "CENTER", 0, 0)
  -- 70/37 puts Blizzard's action-button ring on the slot edge rather than inside the icon.
  local w = slot:GetWidth() > 0 and slot:GetWidth() or 37
  tex:SetSize(w * 70 / 37, w * 70 / 37)
  borders[slot] = tex
  return tex
end

local function paintSlot(slot)
  local id = slot:GetID()
  local quality = Opt("quality") and not itemQualityOwnsSlots() and id >= 1 and id <= 19
    and GetInventoryItemQuality("player", id)
  if not quality or quality < Opt("minQuality") then
    if borders[slot] then borders[slot]:Hide() end
    return
  end
  local r, g, b = GetItemQualityColor(quality)
  local tex = border(slot)
  tex:SetVertexColor(r, g, b)
  tex:SetAlpha(QUALITY_ALPHA[quality] or 0.9)
  tex:Show()
end

local function paintSlots()
  for _, name in ipairs(SLOTS) do paintSlot(_G["Character" .. name .. "Slot"]) end
end

-- 5.4.8 already greys and shades the race backdrop (PaperDollBgDesaturate, SetPaperDollBackground's overlay),
-- which is DragonUI's grey_model_backdrop; the setting off gives the art back its colour.
local MODEL_BG = { "TopLeft", "TopRight", "BotLeft", "BotRight" }

local function afterDesaturate()
  if Opt("greyModel") then return end
  for _, s in ipairs(MODEL_BG) do _G["CharacterModelFrameBackground" .. s]:SetDesaturated(false) end
  CharacterModelFrameBackgroundOverlay:SetAlpha(0)
end

local function modelBackdrop()
  if Opt("greyModel") then
    SetPaperDollBackground(CharacterModelFrame, "player")
    PaperDollBgDesaturate(1)
  else
    afterDesaturate()
  end
end

local CONTROL_BUTTONS = { "ZoomInButton", "ZoomOutButton", "PanButton", "RotateLeftButton", "RotateRightButton" }

local function modelControls()
  local mode = Opt("modelControls")
  for _, s in ipairs(CONTROL_BUTTONS) do
    _G["CharacterModelFrameControlFrame" .. s]:SetShown(mode ~= "reset")
  end
  if mode == "hide" then CharacterModelFrameControlFrame:Hide() end
end

local function controlsShown(self)
  if Opt("modelControls") == "hide" then self:Hide() end
end

-- Retail's paperdoll ground lies over the inset only while the paperdoll tab is up (the inset is shared).
local function ground()
  local tex = CharacterFrameInset:CreateTexture(nil, "BACKGROUND", nil, 1)
  cell(tex, GROUND)
  tex:SetAllPoints(CharacterFrameInset)
  tex:SetShown(PaperDollFrame:IsShown())
  PaperDollFrame:HookScript("OnShow", function() tex:Show() end)
  PaperDollFrame:HookScript("OnHide", function() tex:Hide() end)
  CharacterUI.ground = tex
end

-- Retail's UI-Frame-Inner trim (innerborder.lua) on the rect of 5.4.8's own Char-Paperdoll box and divider,
-- whose offsets from CharacterFrameInset (PaperDollFrame.xml) are kept: the weapon row sits inside the model.
local INNER = { "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Left", "Right", "Top", "Bottom", "Bottom2" }
local BOX = { left = 46, top = -4, right = -47, bottom = 31, divider = 27 }

local function modelTrim()
  for _, s in ipairs(INNER) do _G["PaperDollInnerBorder" .. s]:SetAlpha(0) end
  local trim = CreateFrame("Frame", nil, PaperDollFrame)
  trim:SetPoint("TOPLEFT", CharacterFrameInset, "TOPLEFT", BOX.left, BOX.top)
  trim:SetPoint("BOTTOMRIGHT", CharacterFrameInset, "BOTTOMRIGHT", BOX.right, BOX.bottom)
  trim:SetFrameLevel(CharacterModelFrame:GetFrameLevel() + 1)
  ns.Chrome.ApplyLayout(trim, "InsetFrameTemplate")
  local divider = trim:CreateTexture(nil, "BORDER", nil, -5)
  ns.Chrome.SetAtlas(divider, "_UI-Frame-InnerBotTile")
  divider:SetHeight(3)
  divider:SetPoint("BOTTOMLEFT", CharacterFrameInset, "BOTTOMLEFT", 0, BOX.divider)
  divider:SetPoint("BOTTOMRIGHT", CharacterFrameInset, "BOTTOMRIGHT", 0, BOX.divider)
  CharacterUI.modelTrim = trim
end

-- The stats pane at DragonUI's sidebar.lua proportions: the crest fills the pane, full-height title bars, an item
-- level headline, 15 px rows and a thin scroll bar. Blizzard's categories stay, so collapse and sorting are stock.
local STAT_ART = { "BgTop", "BgBottom", "BgMiddle", "BgMinimized", "CollapsedIcon", "ExpandedIcon" }
local HEADER_H, ROW_H, PAD, HEADER_HL_ALPHA = 40, 15, 4, 0.35
-- InsetRight is 203 px wide: 3 px trim a side, and an 11 px gutter for the scroll bar.
local PANE_W, GUTTER, CREST_W, CREST_H = 186, 11, 197, 355
local HEADLINE_H = HEADER_H + 24 + PAD
local PRIMARY_ALPHA = 0.22
local ARROW_TINT = { 0.82, 0.85, 0.90 }
local headers = setmetatable({}, { __mode = "k" })
local glows = setmetatable({}, { __mode = "k" })
local headline

function CharacterUI.StatHeader(category) return headers[category] end
function CharacterUI.PrimaryGlow(row) return glows[row] end

local function titleBar(owner, anchor, layer)
  local tex = owner:CreateTexture(nil, layer)
  cell(tex, TITLE)
  tex:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
  tex:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, 0)
  tex:SetHeight(HEADER_H)
  return tex
end

local function eachCategory(fn)
  local i = 1
  while _G["CharacterStatsPaneCategory" .. i] do
    fn(_G["CharacterStatsPaneCategory" .. i])
    i = i + 1
  end
end

-- The highest of strength, agility and intellect is the spec's main stat on any gear worn for it.
local MAIN_STATS = { STRENGTH = 1, AGILITY = 2, INTELLECT = 4 }

local function primaryRow()
  local best, row = 0, nil
  for i, stat in ipairs(PAPERDOLL_STATCATEGORIES.ATTRIBUTES.stats) do
    local _, value = UnitStat("player", MAIN_STATS[stat] or 3)
    if MAIN_STATS[stat] and value > best then best, row = value, i end
  end
  return row
end

local function paintGlow(row, on)
  local tex = glows[row]
  if on and not tex then
    local _, class = UnitClass("player")
    local c = RAID_CLASS_COLORS[class]
    tex = row:CreateTexture(nil, "BACKGROUND", nil, -1)
    tex:SetTexture(c.r, c.g, c.b, PRIMARY_ALPHA)
    tex:SetPoint("TOPLEFT", row, "TOPLEFT", -11, 0)
    tex:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 8, 0)
    glows[row] = tex
  end
  if tex then tex:SetShown(on) end
end

-- After Blizzard filled a category: our row height, retail's row band, and the height that follows from them.
local function fitCategory(category)
  if not headers[category] or not category.Category then return end
  local height = HEADER_H
  if not category.collapsed then
    local primary = category.Category == "ATTRIBUTES" and primaryRow() or nil
    local i = 1
    local row = _G[category:GetName() .. "Stat1"]
    while row do
      if row:IsShown() then
        row:SetHeight(ROW_H)
        height = height + ROW_H
      end
      if row.Bg then CharacterUI.RowBand(row.Bg) end
      paintGlow(row, i == primary)
      i = i + 1
      row = _G[category:GetName() .. "Stat" .. i]
    end
  end
  category:SetHeight(height)
end

local function headlineHeight() return Opt("itemLevel") and HEADLINE_H or 0 end

-- Blizzard anchors only the first category to the scroll child; the rest hang off the one above.
local function placeCategories()
  eachCategory(function(category)
    local point, rel, _, x = category:GetPoint(1)
    if point and not headers[rel] then
      category:ClearAllPoints()
      category:SetPoint("TOPLEFT", CharacterStatsPaneScrollChild, "TOPLEFT", x, -PAD - headlineHeight())
    end
  end)
end

local function growScrollChild()
  CharacterStatsPaneScrollChild:SetHeight(CharacterStatsPaneScrollChild:GetHeight() + headlineHeight())
end

-- Coloured by the mean quality of what is worn, shirt and tabard aside.
local function wornQuality()
  local sum, n = 0, 0
  for slot = 1, 17 do
    local quality = slot ~= 4 and GetInventoryItemQuality("player", slot)
    if quality then sum, n = sum + quality, n + 1 end
  end
  return n > 0 and math.floor(sum / n + 0.5) or 1
end

local function updateHeadline()
  headline:SetShown(Opt("itemLevel"))
  if not Opt("itemLevel") then return end
  PaperDollFrame_SetItemLevel(headline, "player")
  local average, equipped = GetAverageItemLevel()
  average, equipped = math.floor(average), math.floor(equipped)
  headline.Value:SetText(average == equipped and tostring(equipped) or equipped .. " / " .. average)
  local r, g, b = GetItemQualityColor(wornQuality())
  headline.Value:SetTextColor(r, g, b)
end

-- PaperDollFrame_SetItemLevel writes to <name>Label and <name>StatText and fills Blizzard's own tooltip.
local function buildHeadline()
  local name = "BetterMoPFramesStatItemLevel"
  headline = CreateFrame("Frame", name, CharacterStatsPaneScrollChild)
  headline:SetPoint("TOPLEFT", CharacterStatsPaneScrollChild, "TOPLEFT", 1, -PAD)
  headline:SetSize(PANE_W - 1, HEADLINE_H - PAD)
  headline.Bar = titleBar(headline, headline, "BACKGROUND")
  headline:CreateFontString(name .. "Label", "ARTWORK", "GameFontNormalSmall"):Hide()
  local title = headline:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  title:SetPoint("CENTER", headline, "TOP", 0, 1 - HEADER_H / 2)
  title:SetText(STAT_AVERAGE_ITEM_LEVEL)
  headline.Value = headline:CreateFontString(name .. "StatText", "ARTWORK", "GameFontNormalLarge")
  headline.Value:SetPoint("CENTER", headline, "TOP", 0, -HEADER_H - 11)
  headline:EnableMouse(true)
  headline:SetScript("OnEnter", function(self) PaperDollStatTooltip(self) end)
  headline:SetScript("OnLeave", function() GameTooltip:Hide() end)
  CharacterUI.headline = headline
end

local function skinCategory(category)
  local name = category:GetName()
  local toolbar, label, first = _G[name .. "Toolbar"], _G[name .. "NameText"], _G[name .. "Stat1"]
  for _, s in ipairs(STAT_ART) do _G[name .. s]:SetAlpha(0) end
  category:SetWidth(PANE_W - 1)
  headers[category] = titleBar(category, category, "BACKGROUND")
  local glow = titleBar(toolbar, category, "HIGHLIGHT")
  glow:SetBlendMode("ADD")
  glow:SetAlpha(HEADER_HL_ALPHA)
  toolbar:SetPoint("BOTTOMRIGHT", category, "TOPRIGHT", 0, -HEADER_H)
  label:ClearAllPoints()
  label:SetPoint("CENTER", category, "TOP", 0, 1 - HEADER_H / 2)
  first:ClearAllPoints()
  first:SetPoint("TOPLEFT", category, "TOPLEFT", 11, -HEADER_H)
  first:SetPoint("TOPRIGHT", category, "TOPRIGHT", -8, -HEADER_H)
  _G[name .. "ToolbarSortUpArrow"]:SetPoint("TOPRIGHT", toolbar, "TOPRIGHT", -22, -12)
  for _, s in ipairs({ "Up", "Down" }) do
    local arrow = _G[name .. "ToolbarSort" .. s .. "ArrowArrow"]
    arrow:SetDesaturated(true)
    arrow:SetVertexColor(unpack(ARROW_TINT))
  end
end

-- One place and one thin bar for all three sidebars. Blizzard's bar stays the pane's own (wheel, range) but unseen.
function CharacterUI.SidebarPane(pane, slider)
  local right = CharacterFrameInsetRight
  pane:ClearAllPoints()
  pane:SetPoint("TOPLEFT", right, "TOPLEFT", 3, -3)
  pane:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -3 - GUTTER, 2)
  local stock = pane:GetName() .. "ScrollBar"
  _G[stock]:SetAlpha(0)
  for _, s in ipairs({ "", "ScrollUpButton", "ScrollDownButton" }) do _G[stock .. s]:EnableMouse(false) end
  return ns.Kit.CreateScrollBar(pane, { scrollFrame = pane, slider = slider, x = GUTTER + 4, inset = 7,
    arrows = false })
end
CharacterUI.SIDEBAR_W = PANE_W

-- The slice of the crest behind `height` pixels at a sidebar's top, for a strip that has to cover rows.
function CharacterUI.CrestStrip(tex, height)
  local _, class = UnitClass("player")
  local c = CREST[class]
  if not c then return end
  tex:SetTexture(c[1])
  tex:SetTexCoord(c[2], c[2] + (c[3] - c[2]) * PANE_W / CREST_W, c[4], c[4] + (c[5] - c[4]) * height / CREST_H)
end

local function statsPane()
  local right = CharacterFrameInsetRight
  for _, s in ipairs({ "Top", "Bottom" }) do _G["CharacterStatsPane" .. s]:SetAlpha(0) end
  CharacterUI.statBar = CharacterUI.SidebarPane(CharacterStatsPane)
  CharacterStatsPaneScrollChild:SetWidth(PANE_W)
  eachCategory(skinCategory)
  buildHeadline()
  local _, class = UnitClass("player")
  if CREST[class] then
    local crest = right:CreateTexture(nil, "BACKGROUND", nil, -3)
    cell(crest, CREST[class])
    crest:SetPoint("TOPLEFT", right, "TOPLEFT", 3, -3)
    crest:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -3, 2)
    CharacterUI.classPlate = crest
  end
  hooksecurefunc("PaperDollFrame_UpdateStatCategory", fitCategory)
  hooksecurefunc("PaperDollFrame_UpdateStatScrollChildHeight", growScrollChild)
  hooksecurefunc("PaperDoll_UpdateCategoryPositions", placeCategories)
  hooksecurefunc("PaperDollFrame_UpdateStats", updateHeadline)
  hooksecurefunc("PaperDollFrame_CollapseStatCategory", function(category)
    fitCategory(category)
    PaperDollFrame_UpdateStatScrollChildHeight()
  end)
end

local function refreshStats()
  updateHeadline()
  placeCategories()
  if CharacterStatsPane:IsVisible() then PaperDollFrame_UpdateStats() end
end

CharacterUI.AddPart({
  install = function()
    hooksecurefunc("PaperDollItemSlotButton_Update", paintSlot)
    hooksecurefunc("PaperDollBgDesaturate", afterDesaturate)
    CharacterModelFrameControlFrame:HookScript("OnShow", controlsShown)
    ground()
    modelTrim()
    statsPane()
  end,
  refresh = function()
    paintSlots()
    modelBackdrop()
    modelControls()
    refreshStats()
  end,
})
