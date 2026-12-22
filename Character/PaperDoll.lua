-- The paperdoll tab in DragonUI's look (characterpanel/insets, innerborder, sidebar, model, modelcontrols; MIT,
-- (c) NeticSoul): retail ground and model trim, retail stat headers over a class crest, quality-coloured slots.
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
local CREST_H, CREST_ALPHA = 355, 0.55
local TITLE_H, TITLE_TOP, HEADER_HL_ALPHA = 26, 3, 0.35

local function cell(tex, c)
  tex:SetTexture(c[1])
  tex:SetTexCoord(c[2], c[3], c[4], c[5])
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

-- Retail stat headers (sidebar.lua): one title bar per category, its label centred, Blizzard's +/- and frame hidden.
-- The bar spans the 20 px toolbar Blizzard clicks to collapse, so collapsing and drag-sorting stay stock.
local STAT_ART = { "BgTop", "BgBottom", "BgMiddle", "BgMinimized", "CollapsedIcon", "ExpandedIcon" }
local headers = setmetatable({}, { __mode = "k" })

function CharacterUI.StatHeader(category) return headers[category] end

local function titleBar(owner, category, layer)
  local tex = owner:CreateTexture(nil, layer)
  cell(tex, TITLE)
  tex:SetPoint("TOPLEFT", category, "TOPLEFT", 0, TITLE_TOP)
  tex:SetPoint("TOPRIGHT", category, "TOPRIGHT", 0, TITLE_TOP)
  tex:SetHeight(TITLE_H)
  return tex
end

local function statHeaders()
  local i = 1
  while _G["CharacterStatsPaneCategory" .. i] do
    local category = _G["CharacterStatsPaneCategory" .. i]
    local name = category:GetName()
    for _, s in ipairs(STAT_ART) do _G[name .. s]:SetAlpha(0) end
    headers[category] = titleBar(category, category, "BACKGROUND")
    local glow = titleBar(_G[name .. "Toolbar"], category, "HIGHLIGHT")
    glow:SetBlendMode("ADD")
    glow:SetAlpha(HEADER_HL_ALPHA)
    local label = _G[name .. "NameText"]
    label:ClearAllPoints()
    label:SetPoint("CENTER", category, "TOP", 0, TITLE_TOP - TITLE_H / 2)
    i = i + 1
  end
  local _, class = UnitClass("player")
  if CREST[class] then
    local crest = CharacterStatsPane:CreateTexture(nil, "BACKGROUND", nil, -3)
    cell(crest, CREST[class])
    crest:SetPoint("TOPLEFT", CharacterStatsPane, "TOPLEFT", 0, 0)
    crest:SetPoint("TOPRIGHT", CharacterStatsPane, "TOPRIGHT", 0, 0)
    crest:SetHeight(CREST_H)
    crest:SetAlpha(CREST_ALPHA)
    CharacterUI.classPlate = crest
  end
end

CharacterUI.AddPart({
  install = function()
    hooksecurefunc("PaperDollItemSlotButton_Update", paintSlot)
    hooksecurefunc("PaperDollBgDesaturate", afterDesaturate)
    CharacterModelFrameControlFrame:HookScript("OnShow", controlsShown)
    ground()
    modelTrim()
    statHeaders()
  end,
  refresh = function()
    paintSlots()
    modelBackdrop()
    modelControls()
  end,
})
