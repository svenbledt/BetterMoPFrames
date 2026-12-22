-- Quest and gossip windows: retail chrome, the retail parchment page, red buttons along the bottom and
-- retail quest-giver icons. DragonUI's modules/questdialog.lua (MIT, (c) NeticSoul) for the look,
-- DragonflightUI's ChangeQuestFrame / ChangeGossipFrame for what 5.4.8 needs: both windows are already
-- 338x496 ButtonFrameTemplates here, so only their page, scroll-bar trim, buttons and icons change.
local _, ns = ...

local DialogsUI = ns.DialogsUI

local PARCHMENT = "Dialogs\\questbackgroundparchment"
local PAGE_COORDS = { 0.0009765625, 0.29296875, 0.0009765625, 0.3984375 }
local PAGE_X, PAGE_Y, PAGE_W, PAGE_H = 7, -62, 299, 407
local ICON_SIZE = 16

local IN_PROGRESS = { file = "Dialogs\\inprogressquesticons", w = 14, h = 16,
  coords = { 0.578125, 0.828125, 0.015625, 0.296875 } }
local REPEATABLE = { file = "Dialogs\\repeatablequesticon" }
local AVAILABLE = { file = "Dialogs\\availablequesticon" }
local TURN_IN = { file = "Dialogs\\activequesticon" }
-- Keyed by file name (Interface\GossipFrame\..., build 18414), so an icon already ours maps to itself.
local QUEST_ICONS = {
  availablequesticon = AVAILABLE, activequesticon = TURN_IN, dailyactivequesticon = REPEATABLE,
  repeatablequesticon = REPEATABLE, incompletequesticon = IN_PROGRESS, inprogressquesticons = IN_PROGRESS,
}

-- QuestFrame.xml, build 18414: each panel's own QuestBG page and its scroll frame.
local QUEST_PANELS = {
  { "QuestFrameDetailPanel", "QuestDetailScrollFrame" },
  { "QuestFrameProgressPanel", "QuestProgressScrollFrame" },
  { "QuestFrameRewardPanel", "QuestRewardScrollFrame" },
  { "QuestFrameGreetingPanel", "QuestGreetingScrollFrame" },
}
local QUEST_BUTTONS = {
  { "QuestFrameAcceptButton", "BOTTOMLEFT" }, { "QuestFrameCompleteButton", "BOTTOMLEFT" },
  { "QuestFrameCompleteQuestButton", "BOTTOMLEFT" }, { "QuestFrameDeclineButton", "BOTTOMRIGHT" },
  { "QuestFrameGoodbyeButton", "BOTTOMRIGHT" },
  { "QuestFrameGreetingGoodbyeButton", "BOTTOMRIGHT" },
}

local function fileName(texture)
  local path = texture and texture:GetTexture()
  if type(path) ~= "string" then return "" end
  return (path:lower():match("([^\\/]+)$") or ""):gsub("%.%a+$", "")
end

local function page(owner, x, y)
  local tex = owner:CreateTexture(nil, "BACKGROUND")
  tex:SetDrawLayer("BACKGROUND", 1)
  tex:SetTexture(ns.UF.Media(PARCHMENT))
  tex:SetTexCoord(unpack(PAGE_COORDS))
  tex:SetSize(PAGE_W, PAGE_H)
  tex:SetPoint("TOPLEFT", owner, "TOPLEFT", x, y)
  return tex
end

-- The retail parchment over a stock QuestBG page (hidden by alpha), shown until `ledger` runs.
local pages = {}
function DialogsUI.Parchment(ledger, owner, stockPage, x, y)
  ledger:Alpha(stockPage, 0)
  pages[owner] = pages[owner] or page(owner, x or PAGE_X, y or PAGE_Y)
  ledger:Own(pages[owner])
end

-- UIPanelScrollFrameTemplate's stone trim beside the bar; the retail page has none.
function DialogsUI.HideScrollTrim(ledger, scroll)
  local name = scroll and scroll:GetName()
  if not name then return end
  for _, part in ipairs({ "Top", "Middle", "Bottom" }) do ledger:Alpha(_G[name .. part], 0) end
end

-- NPC name centred between the portrait ring and the close button, in gold.
local function dressTitle(ledger, window, holder, label)
  if not (holder and label) then return end
  ledger:Point(holder, "TOPLEFT", window, "TOPLEFT", 60, -5)
  ledger:AddPoint(holder, "TOPRIGHT", window, "TOPRIGHT", -24, -5)
  local font = label:GetFontObject()
  label:SetFontObject(GameFontNormal)
  ledger:Undo(function() label:SetFontObject(font) end)
  ledger:Point(label, "TOPLEFT", holder, "TOPLEFT", 0, 0)
  ledger:AddPoint(label, "TOPRIGHT", holder, "TOPRIGHT", 0, 0)
end

function DialogsUI.CornerButton(ledger, window, name, corner)
  local button = _G[name]
  if not button then return end
  ledger:Point(button, corner, window, corner, corner == "BOTTOMLEFT" and 6 or -6, 4)
  DialogsUI.RedButton(button, ledger)
end

local function restyleIcon(ledger, icon)
  local look = QUEST_ICONS[fileName(icon)]
  if look then icon:SetTexture(ns.UF.Media(look.file)) end
  local crop = look and look.coords or { 0, 1, 0, 1 }
  icon:SetTexCoord(crop[1], crop[2], crop[3], crop[4])
  ledger:Size(icon, look and look.w or ICON_SIZE, look and look.h or ICON_SIZE)
end

-- Blizzard re-stamps every shown row before this runs, so each one is read fresh from its own path.
local function restyleIcons(prefix, suffix, count)
  local ledger = DialogsUI.ledgers.quest
  if not (ledger and DialogsUI:Active()) then return end
  for i = 1, count do
    local button, icon = _G[prefix .. i], _G[prefix .. i .. suffix]
    if button and icon and button:IsShown() then restyleIcon(ledger, icon) end
  end
end

-- Any later stamp is restyled at once: a stock file swaps to ours (Blizzard re-stamps after accepting quests),
-- a foreign one (Questie) drops our sheet crop.
local stamping = false
local function dropSheetCrop(icon)
  if stamping then return end
  local ledger = DialogsUI.ledgers.quest
  stamping = true
  if ledger and DialogsUI:Active() then
    restyleIcon(ledger, icon)
  elseif not QUEST_ICONS[fileName(icon)] then
    icon:SetTexCoord(0, 1, 0, 1)
    icon:SetSize(ICON_SIZE, ICON_SIZE)
  end
  stamping = false
end

local hooked
local function hookIcons()
  if hooked then return end
  hooked = true
  local quests, gossips = MAX_NUM_QUESTS or 32, NUMGOSSIPBUTTONS or 32
  for i = 1, quests do
    local icon = _G["QuestTitleButton" .. i .. "QuestIcon"]
    if icon then hooksecurefunc(icon, "SetTexture", dropSheetCrop) end
  end
  for i = 1, gossips do
    local icon = _G["GossipTitleButton" .. i .. "GossipIcon"]
    if icon then hooksecurefunc(icon, "SetTexture", dropSheetCrop) end
  end
  -- The XML binds the greeting OnShow to the function itself, so hooking the global would never fire.
  if QuestFrameGreetingPanel then
    QuestFrameGreetingPanel:HookScript("OnShow", function() restyleIcons("QuestTitleButton", "QuestIcon", quests) end)
  end
  hooksecurefunc("GossipFrameUpdate", function() restyleIcons("GossipTitleButton", "GossipIcon", gossips) end)
end

local function iconsBack(ledger)
  ledger:Undo(function()
    for _, prefix in ipairs({ "QuestTitleButton%dQuestIcon", "GossipTitleButton%dGossipIcon" }) do
      for i = 1, 32 do
        local icon = _G[prefix:format(i)]
        if icon then icon:SetTexCoord(0, 1, 0, 1) end
      end
    end
  end)
end

local function dressQuest(ledger, window)
  ns.Chrome.Apply(window, "PortraitFrameTemplate")
  ledger:Undo(function() ns.Chrome.Restore(window) end)
  dressTitle(ledger, window, QuestNpcNameFrame, QuestFrameNpcNameText)
  for _, entry in ipairs(QUEST_PANELS) do
    local panel = _G[entry[1]]
    if panel then
      DialogsUI.Parchment(ledger, panel, _G[entry[1] .. "Bg"])
      DialogsUI.HideScrollTrim(ledger, _G[entry[2]])
    end
  end
  for _, entry in ipairs(QUEST_BUTTONS) do DialogsUI.CornerButton(ledger, window, entry[1], entry[2]) end
end

-- GossipFrame.xml's QuestBG page and the template's window ground are both "GossipFrameBg"; the global ends
-- on the ground, so the page is found by its file and the ground stays.
local function gossipPage(window)
  for _, region in ipairs({ window:GetRegions() }) do
    local path = region:GetObjectType() == "Texture" and region:GetTexture()
    if region ~= window.Bg and type(path) == "string" and path:lower():find("questframe\\questbg") then
      return region
    end
  end
end

local function dressGossip(ledger)
  local window = GossipFrame
  if not window then return end
  ns.Chrome.Apply(window, "PortraitFrameTemplate")
  ledger:Undo(function() ns.Chrome.Restore(window) end)
  dressTitle(ledger, window, GossipNpcNameFrame, GossipFrameNpcNameText)
  DialogsUI.Parchment(ledger, window, gossipPage(window))
  DialogsUI.HideScrollTrim(ledger, GossipGreetingScrollFrame)
  DialogsUI.CornerButton(ledger, window, "GossipFrameGreetingGoodbyeButton", "BOTTOMRIGHT")
end

DialogsUI.handlers.quest = function(ledger, window)
  dressQuest(ledger, window)
  dressGossip(ledger)
  hookIcons()
  iconsBack(ledger)
end
