-- Reputation and currency tabs, titles and equipment sets in DragonUI's list look (characterpanel/listpane.lua, reputationpane.lua,
-- currencypane.lua, reputationdetail.lua; MIT, (c) NeticSoul): retail collapsible header bars and dialog popups.
-- DragonUI replaces both lists; Blizzard's 5.4.8 rows are restyled instead (why: docs/2026-12-22-character.md).
local _, ns = ...

local CharacterUI = ns.CharacterUI
local EXPAND = CharacterUI.Media("listexpand")

-- options_listexpand_* cells of DragonUI's atlas, drawn at BAR_H instead of their 26 px.
local BAR_H = 22
local LEFT = { 12, 0.007812, 0.101562, 0.656250, 0.859375 }
local MIDDLE = { 1, 0.000000, 0.007812, 0.218750, 0.421875 }
local RIGHT = { 28, 0.007812, 0.226562, 0.437500, 0.640625 }
local RIGHT_OPEN = { 28, 0.242188, 0.460938, 0.437500, 0.640625 }
local HEADER_INDENT = 12

local bars = setmetatable({}, { __mode = "k" })

function CharacterUI.ListBar(row) return bars[row] end

local function piece(row, c, layer)
  local tex = row:CreateTexture(nil, layer or "BACKGROUND")
  tex:SetTexture(EXPAND)
  tex:SetTexCoord(c[2], c[3], c[4], c[5])
  tex:SetSize(c[1] * BAR_H / 26, BAR_H)
  return tex
end

local function bar(row)
  local b = bars[row]
  if b then return b end
  b = { left = piece(row, LEFT), right = piece(row, RIGHT) }
  b.left:SetPoint("LEFT", row, "LEFT", 0, 0)
  b.right:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  b.middle = piece(row, MIDDLE)
  b.middle:SetPoint("TOPLEFT", b.left, "TOPRIGHT", 0, 0)
  b.middle:SetPoint("BOTTOMRIGHT", b.right, "BOTTOMLEFT", 0, 0)
  bars[row] = b
  return b
end

local function showBar(row, shown, expanded)
  if not shown and not bars[row] then return end
  local b = bar(row)
  for _, tex in pairs(b) do tex:SetShown(shown) end
  local c = expanded and RIGHT_OPEN or RIGHT
  b.right:SetTexCoord(c[2], c[3], c[4], c[5])
end

-- Reputation: top-level headers (expansions, "Inactive") get the bar and its chevron; child headers keep the +/-.
local function repInfo(i)
  local index = FauxScrollFrame_GetOffset(ReputationListScrollFrame) + i
  local _, _, _, _, _, _, _, _, isHeader, isCollapsed, hasRep, _, isChild = GetFactionInfo(index)
  return index, isHeader and not isChild, isCollapsed, hasRep
end

local function paintReputation()
  for i = 1, NUM_FACTIONS_DISPLAYED do
    local row = _G["ReputationBar" .. i]
    local _, top, collapsed = repInfo(i)
    top = row:IsShown() and top
    showBar(row, top, not collapsed)
    _G["ReputationBar" .. i .. "ExpandOrCollapseButton"]:SetAlpha(top and 0 or 1)
    local title = _G["ReputationBar" .. i .. "FactionName"]
    title:SetFontObject(top and GameFontNormal or GameFontHighlightSmall)
    if top then title:SetPoint("LEFT", row, "LEFT", HEADER_INDENT, 0) end
  end
end

-- The whole bar toggles, as DragonUI's header does; a header with its own standing keeps Blizzard's detail click.
local function repClick(row)
  local index, top, collapsed, hasRep = repInfo(row:GetID())
  if not top or hasRep then return end
  if collapsed then ExpandFactionHeader(index) else CollapseFactionHeader(index) end
end

local function dialog(frame, corner, close)
  if not frame then return end
  _G[corner]:SetAlpha(0)
  if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(1, 1, 1, 0) end
  ns.Chrome.Apply(frame, "Dialog", { stock = false, portrait = false, close = close })
end

CharacterUI.AddPart({
  install = function()
    for i = 1, NUM_FACTIONS_DISPLAYED do
      _G["ReputationBar" .. i]:HookScript("OnClick", repClick)
    end
    ReputationFrameFactionLabel:SetAlpha(0)
    ReputationFrameStandingLabel:SetAlpha(0)
    hooksecurefunc("ReputationFrame_Update", paintReputation)
    dialog(ReputationDetailFrame, "ReputationDetailCorner", ReputationDetailCloseButton)
  end,
})

-- Currency (Blizzard_TokenUI, load on demand). Its scroll calls the update it captured at load, so the scroll bar
-- repaints too.
local TOKEN_HEADER_ART = { "CategoryLeft", "CategoryRight", "CategoryMiddle", "ExpandIcon" }

local function paintTokens()
  local offset, i = HybridScrollFrame_GetOffset(TokenFrameContainer), 1
  while _G["TokenFrameContainerButton" .. i] do
    local button = _G["TokenFrameContainerButton" .. i]
    local name, isHeader, isExpanded = GetCurrencyListInfo(offset + i)
    local header = name ~= nil and name ~= "" and isHeader
    showBar(button, header, isExpanded)
    for _, s in ipairs(TOKEN_HEADER_ART) do _G[button:GetName() .. s]:SetAlpha(header and 0 or 1) end
    if header then
      _G[button:GetName() .. "Name"]:SetPoint("LEFT", button, "LEFT", HEADER_INDENT, 0)
    end
    i = i + 1
  end
end

CharacterUI.AddPart({
  addon = "Blizzard_TokenUI",
  install = function()
    hooksecurefunc("TokenFrame_Update", paintTokens)
    TokenFrameContainerScrollBar:HookScript("OnValueChanged", paintTokens)
    dialog(TokenFramePopup, "TokenFramePopupCorner", TokenFramePopupCloseButton)
  end,
})

-- Titles and equipment sets: the other two sidebars, in the stats pane's look (titlespane.lua, equipmentpane.lua).
-- Blizzard's rows and buttons stay. Scrolling runs the update a pane saved at load, so its bar repaints rows too.
local CARD = { "BgTop", "BgMiddle", "BgBottom" }
local TITLE_GLOW = "Interface\\QuestFrame\\UI-QuestTitleHighlight"
local GAP, STRIP_H = 2, 26
local styled = setmetatable({}, { __mode = "k" })

local function yellowCheck(check)
  check:SetTexture(ns.UF.Media("Dialogs\\commonicons"))
  check:SetTexCoord(2 / 256, 66 / 256, 138 / 256, 202 / 256)
end

local function styleTitle(row)
  yellowCheck(row.Check)
  row.Check:ClearAllPoints()
  row.Check:SetPoint("RIGHT", row, "RIGHT", -8, 0)
  row:SetNormalFontObject(GameFontHighlightSmall)
  row.text:ClearAllPoints()
  row.text:SetPoint("LEFT", row, "LEFT", 10, 0)
  row.text:SetPoint("RIGHT", row, "RIGHT", -28, 0)
  row.text:SetJustifyH("LEFT")
  local glow = row:GetHighlightTexture()
  glow:SetTexture(TITLE_GLOW)
  glow:SetAlpha(0.4)
end

local function styleSet(row)
  yellowCheck(row.Check)
  row.HighlightBar:SetTexture(TITLE_GLOW)
  row.HighlightBar:SetTexCoord(0, 1, 0, 1)
end

-- Rows are made as the pane grows, and Blizzard recolours the stripes on every update.
local function paintRows(pane, style)
  for _, row in ipairs(pane.buttons or {}) do
    if not styled[row] then
      styled[row] = true
      for _, part in ipairs(CARD) do row[part]:SetAlpha(0) end
      row:SetWidth(CharacterUI.SIDEBAR_W - 3)
      style(row)
    end
    CharacterUI.RowBand(row.Stripe)
  end
end

local function sidebarList(pane, update, style)
  local bar = CharacterUI.SidebarPane(pane, pane.scrollBar)
  local function paint()
    paintRows(pane, style)
    bar.Update()
  end
  hooksecurefunc(update, paint)
  pane.scrollBar:HookScript("OnValueChanged", paint)
  paint()
  return bar
end

-- The strip behind the buttons hides rows scrolling under them, so it takes the crest's own top edge.
local function setButtons(pane)
  local ledger = ns.DialogsUI.NewLedger()
  local w = (CharacterUI.SIDEBAR_W - 3 * GAP) / 2
  for _, button in ipairs({ pane.EquipSet, pane.SaveSet }) do
    button:SetSize(w, 22)
    ns.DialogsUI.RedButton(button, ledger)
  end
  pane.EquipSet:ClearAllPoints()
  pane.EquipSet:SetPoint("TOPLEFT", pane, "TOPLEFT", GAP, -GAP)
  pane.SaveSet:ClearAllPoints()
  pane.SaveSet:SetPoint("LEFT", pane.EquipSet, "RIGHT", GAP, 0)
  local strip = pane.EquipSet.ButtonBackground
  strip:ClearAllPoints()
  strip:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
  strip:SetPoint("BOTTOMRIGHT", pane, "TOPRIGHT", 0, -STRIP_H)
  CharacterUI.CrestStrip(strip, STRIP_H)
end

CharacterUI.AddPart({
  install = function()
    CharacterUI.titlesBar = sidebarList(PaperDollTitlesPane, "PaperDollTitlesPane_Update", styleTitle)
    CharacterUI.setsBar = sidebarList(PaperDollEquipmentManagerPane, "PaperDollEquipmentManagerPane_Update", styleSet)
    setButtons(PaperDollEquipmentManagerPane)
  end,
})
