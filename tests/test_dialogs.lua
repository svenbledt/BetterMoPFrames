local T = {}

-- Fakes shaped as FrameXML build 18414 builds them (wow-ui-source 86e516d0).
local PANEL_UP = "Interface\\Buttons\\UI-Panel-Button-Up"

-- UIPanelButtonTemplate (SharedUIPanelTemplates.xml): Left/Middle/Right parentKeys, no names.
local function panelButton(a, name, parent)
  local b = a.G.CreateFrame("Button", name, parent)
  for _, part in ipairs({ "Left", "Middle", "Right" }) do
    b[part] = b:CreateTexture(nil, "BACKGROUND")
    b[part]:SetTexture(PANEL_UP)
  end
  b:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
  b:SetSize(144, 21)
  return b
end

-- ButtonFrameTemplate regions (SharedUIPanelTemplates.xml).
local TEMPLATE = { "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "TopTileStreaks", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "BtnCornerLeft",
  "BtnCornerRight", "ButtonBottomBorder" }

local function buttonFrame(a, name, w, h)
  local f = a.world:MakeFrame(name)
  for _, s in ipairs(TEMPLATE) do f:CreateTexture(name .. s, "OVERLAY") end
  f.portrait = a.G[name .. "Portrait"]
  f.portrait:SetSize(60, 60)
  f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 7)
  local close = a.G.CreateFrame("Button", name .. "CloseButton", f)
  close:SetSize(32, 32)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4, 5)
  close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  f.CloseButton = close
  f:SetSize(w, h)
  return f
end

-- GameMenuFrame.xml / GameMenuFrame.lua.
local MENU_BUTTONS = { "GameMenuButtonHelp", "GameMenuButtonStore", "GameMenuButtonOptions", "GameMenuButtonUIOptions",
  "GameMenuButtonMacOptions", "GameMenuButtonKeybindings", "GameMenuButtonMacros", "GameMenuButtonRatings",
  "GameMenuButtonLogout", "GameMenuButtonQuit", "GameMenuButtonContinue" }

local function gameMenu(a)
  local G = a.G
  local menu = a.world:MakeFrame("GameMenuFrame")
  menu:SetSize(195, 270)
  menu:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background" })
  menu:CreateTexture("GameMenuFrameHeader", "ARTWORK")
  local prev
  for _, name in ipairs(MENU_BUTTONS) do
    local b = panelButton(a, name, menu)
    if prev then b:SetPoint("TOP", prev, "BOTTOM", 0, -1) end
    prev = b
  end
  a.logout = function() a.loggedOut = true end
  G.GameMenuButtonLogout:SetScript("OnClick", a.logout)
  G.GameMenuFrame_UpdateVisibleButtons = function(self) self:SetHeight(270) end
  G.HideUIPanel = function(f) a.hidden = f end
end

-- QuestFrame.xml / QuestFrameTemplates.xml / GossipFrame.xml.
local function scrollFrame(a, name, parent)
  local s = a.G.CreateFrame("ScrollFrame", name, parent)
  for _, part in ipairs({ "Top", "Middle", "Bottom" }) do s:CreateTexture(name .. part, "ARTWORK") end
  return s
end

local function titleButtons(a, prefix, suffix, parent)
  for i = 1, 32 do
    local b = a.G.CreateFrame("Button", prefix .. i, parent)
    local icon = b:CreateTexture(prefix .. i .. suffix, "BACKGROUND")
    icon:SetSize(16, 16)
    b:Hide()
  end
end

local function questFrames(a)
  local G = a.G
  G.MAX_NUM_QUESTS, G.NUMGOSSIPBUTTONS = 32, 32
  for _, stem in ipairs({ "Quest", "Gossip" }) do
    local f = buttonFrame(a, stem .. "Frame", 338, 496)
    local holder = G.CreateFrame("Frame", stem .. "NpcNameFrame", f)
    holder:SetPoint("TOP", f, "TOP", 0, -5)
    local label = a.world:MakeFontString(stem .. "FrameNpcNameText")
    label:SetFontObject("GameFontHighlight")
  end
  local quest = G.QuestFrame
  for _, p in ipairs({ { "Detail", "QuestDetailScrollFrame" }, { "Progress", "QuestProgressScrollFrame" },
    { "Reward", "QuestRewardScrollFrame" }, { "Greeting", "QuestGreetingScrollFrame" } }) do
    local panel = G.CreateFrame("Frame", "QuestFrame" .. p[1] .. "Panel", quest)
    panel:CreateTexture("QuestFrame" .. p[1] .. "PanelBg", "BACKGROUND")
    scrollFrame(a, p[2], panel)
  end
  for _, name in ipairs({ "QuestFrameAcceptButton", "QuestFrameDeclineButton", "QuestFrameCompleteButton",
    "QuestFrameGoodbyeButton", "QuestFrameCompleteQuestButton", "QuestFrameGreetingGoodbyeButton" }) do
    panelButton(a, name, quest):SetPoint("BOTTOMLEFT", quest, "BOTTOMLEFT", 0, 0)
  end
  titleButtons(a, "QuestTitleButton", "QuestIcon", G.QuestFrameGreetingPanel)
  local gossip = G.GossipFrame
  -- GossipFrame.xml names its QuestBG page GossipFrameBg, as ButtonFrameTemplate names the window's marble
  -- ground ($parentBg, parentKey Bg): in game the global ends on the ground.
  gossip.page = gossip:CreateTexture(nil, "BACKGROUND")
  gossip.page:SetTexture("Interface\\QuestFrame\\QuestBG")
  gossip.Bg = gossip:CreateTexture("GossipFrameBg", "BACKGROUND")
  gossip.Bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble")
  local panel = G.CreateFrame("Frame", "GossipFrameGreetingPanel", gossip)
  scrollFrame(a, "GossipGreetingScrollFrame", panel)
  panelButton(a, "GossipFrameGreetingGoodbyeButton", panel)
  titleButtons(a, "GossipTitleButton", "GossipIcon", panel)
  G.GossipFrameUpdate = function()
    G.GossipTitleButton1GossipIcon:SetTexture("Interface\\GossipFrame\\IncompleteQuestIcon")
    G.GossipTitleButton1:Show()
  end
end

-- QuestLogFrame.xml: both windows draw an unnamed BookIcon where the portrait would be.
local function questLog(a)
  local G = a.G
  for _, name in ipairs({ "QuestLogFrame", "QuestLogDetailFrame" }) do
    local f = buttonFrame(a, name, name == "QuestLogFrame" and 667 or 338, 496)
    local book = f:CreateTexture(nil, "BACKGROUND")
    book:SetTexture("Interface\\QuestFrame\\UI-QuestLog-BookIcon")
    book:SetSize(64, 64)
    book:SetPoint("TOPLEFT", f, "TOPLEFT", -9, 9)
    f.book = book
    f:CreateTexture(name .. "PageBg", "BACKGROUND")
  end
  a.world:MakeFontString("QuestLogTitleText"):SetPoint("TOP", G.QuestLogFrame, "TOP", 0, -3)
  scrollFrame(a, "QuestLogDetailScrollFrame", G.QuestLogDetailFrame)
  for _, name in ipairs({ "QuestLogFrameAbandonButton", "QuestLogFrameTrackButton", "QuestLogFramePushQuestButton",
    "QuestLogFrameCancelButton" }) do
    panelButton(a, name, G.QuestLogFrame)
  end
end

-- TaxiFrame.xml: BasicFrameTemplateWithInset, its border as parentKeys without names.
local TAXI_BORDER = { "TopLeftCorner", "TopRightCorner", "TopBorder", "BotLeftCorner", "BotRightCorner", "BottomBorder",
  "LeftBorder", "RightBorder" }
local function taxi(a)
  local G = a.G
  local f = a.world:MakeFrame("TaxiFrame")
  f:SetSize(590, 608)
  for _, key in ipairs(TAXI_BORDER) do f[key] = f:CreateTexture(nil, "BORDER") end
  f.Bg = f:CreateTexture(nil, "BACKGROUND")
  f.TitleText = f:CreateFontString(nil, "OVERLAY")
  f.TitleText:SetPoint("TOP", f, "TOP", -6, -4)
  f.CloseButton = G.CreateFrame("Button", nil, f)
  f.CloseButton:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  local map = G.CreateFrame("Frame", "TaxiRouteMap", f)
  G.NUM_TAXI_ROUTES = 2
  for i = 1, 2 do map:CreateTexture("TaxiRoute" .. i, "BACKGROUND") end
  G.DrawOneHopLines = function() end
  G.TaxiNodeOnButtonEnter = function() end
end

-- DressUpFrames.xml: the vanilla 384x512 window, unnamed art, race backdrop quarters.
local DRESS_QUARTERS = { "DressUpBackgroundTopLeft", "DressUpBackgroundTopRight", "DressUpBackgroundBotLeft",
  "DressUpBackgroundBotRight" }
local function dressUp(a)
  local G = a.G
  local f = a.world:MakeFrame("DressUpFrame")
  f:SetSize(384, 512)
  f:SetFrameLevel(5)
  local portrait = f:CreateTexture("DressUpFramePortrait", "BACKGROUND")
  portrait:SetSize(60, 60)
  portrait:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -6)
  for _, file in ipairs({ "UI-Character-General-TopLeft", "UI-Character-General-TopRight", "SkillFrame-BotLeft",
    "SkillFrame-BotRight" }) do
    f:CreateTexture(nil, "ARTWORK"):SetTexture("Interface\\PaperDollInfoFrame\\" .. file)
  end
  a.world:MakeFontString("DressUpFrameTitleText"):SetPoint("TOP", f, "TOP", 0, -16)
  for _, name in ipairs(DRESS_QUARTERS) do f:CreateTexture(name, "BACKGROUND") end
  local close = G.CreateFrame("Button", "DressUpFrameCloseButton", f)
  close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  panelButton(a, "DressUpFrameCancelButton", f)
  panelButton(a, "DressUpFrameResetButton", f)
end

-- TradeFrame.xml: a ButtonFrameTemplate with a second, recipient portrait and border on its right half.
local function trade(a)
  local G = a.G
  local f = buttonFrame(a, "TradeFrame", 344, 446)
  local mine = f:CreateTexture("TradeFramePlayerPortrait", "ARTWORK")
  mine:SetSize(60, 60)
  local theirs = f:CreateTexture("TradeFrameRecipientPortrait", "ARTWORK")
  theirs:SetSize(60, 60)
  theirs:SetPoint("TOPLEFT", f, "TOPRIGHT", -180, 7)
  for _, name in ipairs({ "TradeRecipientPortraitFrame", "TradeRecipientBotLeftCorner", "TradeRecipientLeftBorder",
    "TradeRecipientBG" }) do
    f:CreateTexture(name, "BORDER")
  end
  a.world:MakeFontString("TradeFramePlayerNameText"):SetPoint("TOPLEFT", f, "TOPLEFT", 65, -5)
  panelButton(a, "TradeFrameTradeButton", f)
  panelButton(a, "TradeFrameCancelButton", f)
end

-- MailFrame.xml / MailFrame.lua and the inbox C API, over a list of letters in a.letters.
local function mail(a)
  local G = a.G
  local f = buttonFrame(a, "MailFrame", 338, 424)
  local inbox = G.CreateFrame("Frame", "InboxFrame", f)
  inbox:SetSize(384, 512)
  a.world:MakeFrame("OpenMailFrame"):Hide()
  a.letters, a.free = {}, 10
  G.ATTACHMENTS_MAX_RECEIVE, G.NUM_BAG_SLOTS = 16, 4
  G.ERR_INV_FULL, G.ERR_ITEM_MAX_COUNT, G.ERR_TOO_MUCH_GOLD = "Inventory is full.", "Too many.", "Too much gold."
  G.GetInboxNumItems = function() return #a.letters, #a.letters + (a.onServer or 0) end
  G.GetInboxHeaderInfo = function(i)
    local l = a.letters[i]
    if not l then return end
    local count = 0
    for _ in pairs(l.items or {}) do count = count + 1 end
    return nil, nil, l.sender, l.subject, l.money or 0, l.cod or 0, 30, count, false, false, false, true, l.gm
  end
  G.GetInboxItem = function(i, slot) return a.letters[i] and a.letters[i].items and a.letters[i].items[slot] end
  local function tidy(i)
    local l = a.letters[i]
    if (l.money or 0) == 0 and not next(l.items or {}) then table.remove(a.letters, i) end
  end
  G.TakeInboxMoney = function(i)
    a.gold = (a.gold or 0) + a.letters[i].money
    a.letters[i].money = 0
    tidy(i)
  end
  G.TakeInboxItem = function(i, slot)
    a.taken = (a.taken or 0) + 1
    a.letters[i].items[slot] = nil
    tidy(i)
  end
  G.GetContainerNumFreeSlots = function(bag) return bag == 0 and a.free or 0, 0 end
  G.CheckInbox = function() a.checked = true end
  G.StaticPopup_Hide = function() end
end

-- MerchantFrame.xml / MerchantFrame.lua 18414 and the bag, repair and money C API, over a.bags and a.shop.
local function merchant(a)
  local G = a.G
  local f = buttonFrame(a, "MerchantFrame", 336, 444)
  f.selectedTab = 1
  for _, name in ipairs({ "MerchantRepairAllButton", "MerchantRepairItemButton", "MerchantGuildBankRepairButton" }) do
    G.CreateFrame("Button", name, f):SetSize(36, 36)
  end
  a.world:MakeFontString("MerchantRepairText")
  local buyback = G.CreateFrame("Frame", "MerchantBuyBackItem", f)
  G.CreateFrame("Button", "MerchantBuyBackItemItemButton", buyback)
  a.bags, a.sold = { [0] = {} }, {}
  a.shop = { repair = true, guild = false, cost = 0, money = 0, guildMoney = 0, allowance = 0, buyback = 0 }
  G.GetContainerNumSlots = function(bag) return a.bags[bag] and 16 or 0 end
  G.GetContainerItemLink = function(bag, slot) return a.bags[bag] and a.bags[bag][slot] and a.bags[bag][slot].link end
  G.GetContainerItemInfo = function(bag, slot) return nil, a.bags[bag][slot].count or 1 end
  G.GetItemInfo = function(link)
    for _, bag in pairs(a.bags) do
      for _, item in pairs(bag) do
        if item.link == link then return "x", link, 0, 1, 1, "", "", 1, "", "", item.price end
      end
    end
  end
  G.UseContainerItem = function(bag, slot)
    table.insert(a.sold, a.bags[bag][slot].link)
    a.bags[bag][slot] = nil
  end
  G.GetMoneyString = function(c) return c .. "c" end
  G.SetDesaturation = function(tex, on) tex.desaturated = on and true or false end
  G.GetNumBuybackItems = function() return a.shop.buyback end
  G.CanMerchantRepair = function() return a.shop.repair end
  G.CanGuildBankRepair = function() return a.shop.guild end
  G.GetRepairAllCost = function() return a.shop.cost, a.shop.cost > 0 end
  G.GetMoney = function() return a.shop.money end
  G.GetGuildBankMoney = function() return a.shop.guildMoney end
  G.GetGuildBankWithdrawMoney = function() return a.shop.allowance end
  G.RepairAllItems = function(guild)
    a.repairedWith = guild and "guild" or "own"
    a.shop.cost = 0
  end
  G.MerchantFrame_Update = function() end
  G.MerchantFrame_UpdateRepairButtons = function() a.blizzardLayout = (a.blizzardLayout or 0) + 1 end
end

local GREY_LINK = "|cff9d9d9d|Hitem:1:0|h[Junk]|h|r"
local WHITE_LINK = "|cffffffff|Hitem:2:0|h[Cloth]|h|r"

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  a.loaded = loaded
  a.G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) a.printed = (a.printed or "") .. text .. "\n" end }
  gameMenu(a)
  questFrames(a)
  questLog(a)
  taxi(a)
  dressUp(a)
  trade(a)
  mail(a)
  merchant(a)
  if opts.fakes then opts.fakes(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.before then opts.before(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function set(a, key, value) a.ns.UF:Set("dialogs", "windows." .. key, value, "look") end

function T.game_menu_dialog_chrome_and_red_buttons(load)
  local a = boot(load)
  local menu, D = a.G.GameMenuFrame, a.ns.DialogsUI
  assert(a.ns.Chrome.IsApplied(menu), "no retail dialog border on the game menu")
  assert(a.G.GameMenuFrameHeader:GetAlpha() == 0, "stock header art kept")
  assert(menu.backdrop == nil, "stock dialog border still drawn under the retail one")
  local fill
  for _, t in ipairs(menu.textures or {}) do
    if t.texture == "Interface\\DialogFrame\\UI-DialogBox-Background" then fill = t end
  end
  local _, _, _, x, y = fill:GetPoint(1)
  assert(x and x > 0 and y < 0, "background reaches past the retail rail")
  for _, name in ipairs(MENU_BUTTONS) do
    assert(D.IsRed(a.G[name]), name .. " not red")
    assert(a.G[name].Left:GetAlpha() == 0, name .. " stock art drawn under the red")
  end
  assert(a.G.GameMenuButtonLogout:GetScript("OnClick") == a.logout, "logout OnClick replaced")
end

function T.game_menu_button_opens_options(load)
  local a = boot(load)
  local b = a.G.BetterMoPFramesGameMenuButton
  assert(b, "no BetterMoPFrames button in the game menu")
  local _, rel = b:GetPoint(1)
  assert(rel == a.G.GameMenuButtonContinue, "button not under Return to Game")
  a.G.GameMenuFrame_UpdateVisibleButtons(a.G.GameMenuFrame)
  assert(a.G.GameMenuFrame:GetHeight() > 270, "menu not grown for the button")
  b:Click()
  assert(a.hidden == a.G.GameMenuFrame, "game menu not closed")
  assert(a.ns.Options.window and a.ns.Options.window:IsShown(), "options window not opened")
end

function T.game_menu_check_off_restores_stock(load)
  local a = boot(load)
  local menu, D = a.G.GameMenuFrame, a.ns.DialogsUI
  set(a, "gameMenu", false)
  assert(not a.ns.Chrome.IsApplied(menu), "dialog border kept")
  assert(a.G.GameMenuFrameHeader:GetAlpha() == 1, "header not back")
  assert(menu.backdrop and menu.backdrop.edgeFile:find("UI-DialogBox-Border", 1, true), "stock border not back")
  assert(not D.IsRed(a.G.GameMenuButtonQuit) and a.G.GameMenuButtonQuit.Left:GetAlpha() == 1, "quit button still red")
  assert(a.G.BetterMoPFramesGameMenuButton, "our button gone with the look")
  set(a, "gameMenu", true)
  assert(D.IsRed(a.G.GameMenuButtonQuit) and a.ns.Chrome.IsApplied(menu), "look not back with the check on")
end

function T.quest_and_gossip_retail_page_and_buttons(load)
  local a = boot(load)
  local G, D = a.G, a.ns.DialogsUI
  for _, f in ipairs({ G.QuestFrame, G.GossipFrame }) do
    assert(a.ns.Chrome.IsApplied(f), f:GetName() .. ": no retail chrome")
  end
  assert(G.QuestFrameDetailPanelBg:GetAlpha() == 0 and G.GossipFrame.page:GetAlpha() == 0, "stock QuestBG page kept")
  assert(G.GossipFrame.Bg:GetAlpha() == 1, "gossip window ground hidden: the window shows through")
  local found
  for _, t in ipairs(G.QuestFrameDetailPanel.textures) do
    if tostring(t:GetTexture()):find("Dialogs\\questbackgroundparchment", 1, true) and t:IsShown() then found = t end
  end
  assert(found, "no retail parchment on the detail page")
  assert(G.QuestDetailScrollFrameTop:GetAlpha() == 0, "scroll-bar stone trim kept")
  local p, rel, rp, x, y = G.QuestFrameAcceptButton:GetPoint(1)
  assert(p == "BOTTOMLEFT" and rel == G.QuestFrame and x == 6 and y == 4, "accept not at the bottom-left corner")
  p, rel, rp, x, y = G.QuestFrameDeclineButton:GetPoint(1)
  assert(p == "BOTTOMRIGHT" and x == -6 and y == 4, "decline not at the bottom-right corner")
  assert(D.IsRed(G.QuestFrameAcceptButton) and D.IsRed(G.GossipFrameGreetingGoodbyeButton), "buttons not red")
  assert(G.QuestFrameNpcNameText:GetFontObject() == G.GameFontNormal, "NPC name not gold")
end

function T.quest_icons_retail(load)
  local a = boot(load)
  local G = a.G
  G.GossipFrameUpdate()
  local icon = G.GossipTitleButton1GossipIcon
  assert(icon:GetTexture():find("Dialogs\\inprogressquesticons", 1, true), "gossip icon not retail")
  assert(icon:GetWidth() == 14 and select(1, icon:GetTexCoord()) == 0.578125, "in-progress crop not applied")
  icon:SetTexture("Interface\\AddOns\\Questie\\Icons\\available")
  assert(select(2, icon:GetTexCoord()) == 1 and icon:GetWidth() == 16, "foreign icon kept our sheet crop")
  local qicon = G.QuestTitleButton1QuestIcon
  qicon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
  G.QuestTitleButton1:Show()
  G.QuestFrameGreetingPanel:Hide()
  G.QuestFrameGreetingPanel:Show()
  assert(qicon:GetTexture():find("Dialogs\\availablequesticon", 1, true), "greeting icon not retail")
end

-- Owner 2026-12-23: after accepting quests the greeting's icons looked off until the window was reopened.
function T.stock_icon_stamped_later_is_restyled(load)
  local a = boot(load)
  local G = a.G
  local qicon = G.QuestTitleButton1QuestIcon
  G.QuestTitleButton1:Show()
  G.QuestFrameGreetingPanel:Hide()
  G.QuestFrameGreetingPanel:Show()
  qicon:SetTexture("Interface\\GossipFrame\\IncompleteQuestIcon")
  assert(qicon:GetTexture():find("Dialogs\\inprogressquesticons", 1, true), "stock icon stamped after OnShow kept")
  assert(qicon:GetWidth() == 14 and select(1, qicon:GetTexCoord()) == 0.578125, "in-progress crop not applied")
  G.GossipTitleButton1GossipIcon:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
  assert(G.GossipTitleButton1GossipIcon:GetTexture():find("Dialogs\\activequesticon", 1, true), "gossip stamp kept")
end

function T.quest_check_off_restores_stock(load)
  local a = boot(load)
  local G, D = a.G, a.ns.DialogsUI
  set(a, "quest", false)
  assert(not a.ns.Chrome.IsApplied(G.QuestFrame) and not a.ns.Chrome.IsApplied(G.GossipFrame), "chrome kept")
  assert(G.QuestFrameDetailPanelBg:GetAlpha() == 1 and G.GossipFrameBg:GetAlpha() == 1, "stock page not back")
  local p, _, _, x = G.QuestFrameAcceptButton:GetPoint(1)
  assert(p == "BOTTOMLEFT" and x == 0 and G.QuestFrameAcceptButton:GetNumPoints() == 1, "accept not put back")
  assert(not D.IsRed(G.QuestFrameAcceptButton), "accept still red")
  assert(G.QuestFrameNpcNameText:GetFontObject() == "GameFontHighlight", "NPC name font not back")
  G.GossipTitleButton1GossipIcon:SetTexture("Interface\\GossipFrame\\IncompleteQuestIcon")
  G.GossipFrameUpdate()
  assert(G.GossipTitleButton1GossipIcon:GetTexture():find("GossipFrame", 1, true), "icons restyled with the check off")
end

function T.quest_log_retail_chrome_book_and_page(load)
  local a = boot(load)
  local G, D = a.G, a.ns.DialogsUI
  for _, f in ipairs({ G.QuestLogFrame, G.QuestLogDetailFrame }) do
    assert(a.ns.Chrome.IsApplied(f), f:GetName() .. ": no retail chrome")
    assert(f.book:GetWidth() == 56, f:GetName() .. ": book icon not fitted into the ring")
    assert(G[f:GetName() .. "PageBg"]:GetAlpha() == 0, f:GetName() .. ": stock page kept")
  end
  local p, _, _, x, y = G.QuestLogTitleText:GetPoint(1)
  assert(p == "TOP" and y == -5 and G.QuestLogTitleText:GetNumPoints() == 3, "title not centred under the bar")
  assert(D.IsRed(G.QuestLogFrameAbandonButton) and D.IsRed(G.QuestLogFrameCancelButton), "buttons not red")
  set(a, "questLog", false)
  assert(not a.ns.Chrome.IsApplied(G.QuestLogFrame) and G.QuestLogFrame.book:GetWidth() == 64, "quest log not restored")
  assert(G.QuestLogFramePageBg:GetAlpha() == 1 and G.QuestLogTitleText:GetNumPoints() == 1, "page or title not back")
end

function T.taxi_retail_chrome_and_soft_routes(load)
  local a = boot(load)
  local G, f = a.G, a.G.TaxiFrame
  assert(a.ns.Chrome.IsApplied(f), "no retail chrome on the flight map")
  for _, key in ipairs(TAXI_BORDER) do assert(f[key]:GetAlpha() == 0, "stock " .. key .. " kept") end
  assert(f.Bg:GetAlpha() == 1, "rock background hidden")
  assert(f.CloseButton:GetNormalTexture():GetTexture():find("redbutton2x", 1, true), "close button not red")
  G.DrawOneHopLines()
  assert(G.TaxiRoute1:GetAlpha() == 0.85, "route lines not softened")
  set(a, "taxi", false)
  assert(not a.ns.Chrome.IsApplied(f) and f.TopBorder:GetAlpha() == 1, "stock flight map not back")
  assert(G.TaxiRoute1:GetAlpha() == 1, "route lines still soft")
  local p, _, _, x = f.TitleText:GetPoint(1)
  assert(p == "TOP" and x == -6, "title not put back")
end

function T.dressing_room_retail_chrome(load)
  local a = boot(load)
  local G, f = a.G, a.G.DressUpFrame
  for _, t in ipairs(f.textures) do
    if tostring(t:GetTexture()):find("PaperDollInfoFrame", 1, true) then assert(t:GetAlpha() == 0, "vanilla art kept") end
  end
  local holder
  for _, c in ipairs(f.children) do
    if a.ns.Chrome.IsApplied(c) then holder = c end
  end
  assert(holder and holder:IsShown(), "no retail chrome inside the dressing room")
  assert(holder:GetFrameLevel() < f:GetFrameLevel(), "chrome drawn over the model and race art")
  assert(G.DressUpFramePortrait:GetWidth() == 56, "portrait not in the ring")
  assert(a.ns.DialogsUI.IsRed(G.DressUpFrameResetButton), "reset not red")
  assert(G.DressUpBackgroundTopLeft:GetAlpha() == 1, "race art hidden by default")
  set(a, "dressUp", false)
  assert(not a.ns.Chrome.IsApplied(holder) and not holder:IsShown(), "chrome kept with the check off")
  assert(G.DressUpFramePortrait:GetWidth() == 60, "portrait not put back")
end

function T.dressing_room_class_backdrop(load)
  local a = boot(load)
  local G = a.G
  a.ns.UF:Set("dialogs", "options.dressUpBackdrop", "class", "look")
  for _, name in ipairs(DRESS_QUARTERS) do assert(G[name]:GetAlpha() == 0, name .. " race art over the class art") end
  local art
  for _, t in ipairs(G.DressUpFrame.textures) do
    if tostring(t:GetTexture()):find("DressingRoom\\dressingroomwarrior", 1, true) then art = t end
  end
  assert(art and art:IsShown(), "no warrior class art")
  a.ns.UF:Set("dialogs", "options.dressUpBackdrop", "race", "look")
  assert(G.DressUpBackgroundTopLeft:GetAlpha() == 1 and not art:IsShown(), "race art not back")
end

function T.dressing_room_monk_keeps_race_art(load)
  local a = boot(load, { fakes = function(a) a.G.UnitClass = function() return "Monk", "MONK" end end })
  a.ns.UF:Set("dialogs", "options.dressUpBackdrop", "class", "look")
  assert(a.G.DressUpBackgroundTopLeft:GetAlpha() == 1, "monk lost its backdrop: no retail monk art")
end

function T.inspect_styled_when_its_addon_loads(load)
  local a = boot(load)
  assert(a.G.InspectFrame == nil, "test setup")
  buttonFrame(a, "InspectFrame", 338, 424)
  a.loaded.Blizzard_InspectUI = true
  a.world:Fire("ADDON_LOADED", "Blizzard_InspectUI")
  assert(a.ns.Chrome.IsApplied(a.G.InspectFrame), "inspect window not styled on Blizzard_InspectUI load")
  assert(a.G.InspectFramePortrait:GetWidth() == 56, "portrait not in the ring")
  set(a, "inspect", false)
  assert(not a.ns.Chrome.IsApplied(a.G.InspectFrame), "inspect chrome kept with the check off")
end

function T.inspect_tabs_are_retail(load)
  local a = boot(load)
  local G = a.G
  G.PanelTemplates_TabResize = function() end
  G.PanelTemplates_SelectTab = function() end
  G.PanelTemplates_DeselectTab = function() end
  local f = buttonFrame(a, "InspectFrame", 338, 424)
  for i = 1, 4 do
    local name = "InspectFrameTab" .. i
    local t = G.CreateFrame("Button", name, f)
    for _, part in ipairs({ "Left", "Middle", "Right" }) do
      t:CreateTexture(name .. part, "BACKGROUND")
      t:CreateTexture(name .. part .. "Disabled", "BACKGROUND")
    end
    t:CreateFontString(name .. "Text"):SetText(name)
    if i == 1 then t:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 11, 2)
    else t:SetPoint("LEFT", G["InspectFrameTab" .. (i - 1)], "RIGHT", -16, 0) end
  end
  a.loaded.Blizzard_InspectUI = true
  a.world:Fire("ADDON_LOADED", "Blizzard_InspectUI")
  local p, rel, rp, x = G.InspectFrameTab3:GetPoint(1)
  assert(p == "TOPLEFT" and rel == G.InspectFrameTab2 and rp == "TOPRIGHT" and x == 1, "inspect tabs not chained retail")
  assert(tostring(G.InspectFrameTab3Left:GetTexture()):find("uiframetabs", 1, true), "inspect tabs kept stock art")
  set(a, "inspect", false)
  p, rel, rp, x = G.InspectFrameTab3:GetPoint(1)
  assert(p == "LEFT" and rel == G.InspectFrameTab2 and x == -16, "stock inspect chain not restored")
end

function T.inspect_loaded_before_login(load)
  local a = boot(load, { loaded = { Blizzard_InspectUI = true },
    fakes = function(a) buttonFrame(a, "InspectFrame", 338, 424) end })
  assert(a.ns.Chrome.IsApplied(a.G.InspectFrame), "inspect window loaded before login not styled")
end

function T.trade_window_two_retail_rings(load)
  local a = boot(load)
  local G, f = a.G, a.G.TradeFrame
  assert(a.ns.Chrome.IsApplied(f), "no retail chrome on the trade window")
  assert(G.TradeFramePlayerPortrait:GetWidth() == 56, "player portrait not in the ring")
  assert(G.TradeFrameRecipientPortrait:GetWidth() == 56, "recipient portrait not fitted")
  assert(G.TradeRecipientPortraitFrame:GetAlpha() == 0 and G.TradeRecipientLeftBorder:GetAlpha() == 0,
    "stock recipient ring kept")
  local ring
  for _, t in ipairs(f.textures) do
    if t:IsShown() and t:GetPoint(1) == "TOPLEFT" and select(2, t:GetPoint(1)) == G.TradeFrameRecipientPortrait then
      ring = t
    end
  end
  assert(ring and tostring(ring:GetTexture()):find("uiframemetal2x", 1, true), "no retail ring on the recipient")
  assert(a.ns.DialogsUI.IsRed(G.TradeFrameTradeButton), "trade button not red")
  set(a, "trade", false)
  assert(not ring:IsShown() and G.TradeRecipientPortraitFrame:GetAlpha() == 1, "recipient ring not put back")
  assert(G.TradeFrameRecipientPortrait:GetWidth() == 60, "recipient portrait size not back")
end

local function runMail(a)
  local driver = a.G.BetterMoPFramesOpenAllMailButton.children[1]
  for _ = 1, 200 do
    if not driver:IsShown() then return end
    driver.scripts.OnUpdate(driver, 0.1)
  end
end

function T.mail_open_all_takes_gold_and_items_skipping_cod_and_gm(load)
  local a = boot(load)
  a.letters = {
    { sender = "Ann", subject = "Gold", money = 500 },
    { sender = "Bob", subject = "COD", cod = 100, items = { [1] = "Sword" } },
    { sender = "GM", subject = "Note", money = 9, gm = true },
    { sender = "Cid", subject = "Stuff", items = { [1] = "Ore", [2] = "Herb" } },
  }
  local b = a.G.BetterMoPFramesOpenAllMailButton
  assert(b and b:IsShown() and b:GetText() == "Open All", "no Open All button on the inbox")
  assert(a.ns.DialogsUI.IsRed(b), "Open All not red")
  b:Click()
  assert(b:GetText() == "Opening..." and not b:IsEnabled(), "button not busy while opening")
  runMail(a)
  assert(a.gold == 500 and a.taken == 2, "not everything lootable was taken")
  assert(#a.letters == 2, "COD or GM letter touched")
  assert(b:IsEnabled() and b:GetText() == "Open All", "button not back after the run")
end

function T.mail_open_all_stops_on_full_bags_and_skips_capped_items(load)
  local a = boot(load)
  a.letters = { { sender = "Ann", subject = "Ore", items = { [1] = "Ore", [2] = "Gem" } } }
  a.free = 0
  a.G.BetterMoPFramesOpenAllMailButton:Click()
  runMail(a)
  assert(not a.taken, "took an item into full bags")
  a.free = 10
  local real = a.G.TakeInboxItem
  a.G.TakeInboxItem = function(i, slot)
    if a.letters[i].items[slot] == "Gem" then return a.world:Fire("UI_ERROR_MESSAGE", "Too many.") end
    real(i, slot)
  end
  a.G.BetterMoPFramesOpenAllMailButton:Click()
  runMail(a)
  assert(a.taken == 1 and a.letters[1].items[2] == "Gem", "capped item not skipped, or run stuck on it")
end

function T.mail_open_all_hidden_with_postal_or_check_off(load)
  local a = boot(load, { loaded = { Postal = true } })
  assert(not a.G.BetterMoPFramesOpenAllMailButton:IsShown(), "Open All shown next to Postal's")
  a = boot(load)
  set(a, "mail", false)
  assert(not a.G.BetterMoPFramesOpenAllMailButton:IsShown(), "Open All shown with the check off")
end

local function shop(a)
  a.G.MerchantFrame:Show()
  a.G.MerchantFrame_Update()
  a.world:Fire("MERCHANT_SHOW")
end

local function runTimer(a)
  local timer = a.ns.DialogsUI.timer
  for _ = 1, 100 do
    if not timer:IsShown() then return end
    timer.scripts.OnUpdate(timer, 0.3)
  end
end

function T.merchant_sell_junk_button_sells_only_grey(load)
  local a = boot(load)
  local G = a.G
  a.bags[0][1] = { link = GREY_LINK, price = 5, count = 3 }
  a.bags[0][2] = { link = WHITE_LINK, price = 50 }
  shop(a)
  local b = G.BetterMoPFramesSellJunkButton
  assert(b and b:IsShown(), "no sell-junk button on the merchant")
  local _, rel = b:GetPoint(1)
  assert(rel == G.MerchantRepairAllButton, "sell-junk button not beside the repair buttons")
  assert(G.MerchantRepairAllButton:GetWidth() == 32, "repair buttons not shrunk to make room")
  assert(b:IsEnabled() and not b.icon.desaturated, "button greyed with junk in the bags")
  G.StaticPopupDialogs.BETTERMOPFRAMES_SELL_ALL_JUNK.OnAccept()
  assert(#a.sold == 1 and a.sold[1] == GREY_LINK, "sold something other than the grey item")
  assert(a.printed:find("Selling 3 junk item(s) for 15c.", 1, true), "no sale summary")
  b.scripts.OnShow(b)
  assert(not b:IsEnabled() and b.icon.desaturated, "button live with no junk left")
end

function T.merchant_buyback_undo_arrow(load)
  local a = boot(load)
  local slot = a.G.MerchantBuyBackItemItemButton
  shop(a)
  local holder = slot.children[1]
  assert(holder and holder:IsShown() and holder.mouse == false, "undo arrow missing or eats clicks")
  local arrow = holder.textures[1]
  assert(tostring(arrow:GetTexture()):find("commonicons", 1, true) and arrow.desaturated, "arrow lit with no buyback")
  a.shop.buyback = 1
  a.G.MerchantFrame_Update()
  assert(not arrow.desaturated, "arrow grey with an item to buy back")
end

function T.merchant_auto_sell_and_repair(load)
  local a = boot(load)
  a.bags[0][1] = { link = GREY_LINK, price = 5 }
  a.shop.cost, a.shop.money = 100, 1000
  a.ns.UF:Set("dialogs", "options.autoSellJunk", false, "look")
  a.ns.UF:Set("dialogs", "options.autoRepair", false, "look")
  shop(a)
  assert(#a.sold == 0 and not a.repairedWith, "automation ran with the options off")
  a.ns.UF:Set("dialogs", "options.autoSellJunk", true, "look")
  a.ns.UF:Set("dialogs", "options.autoRepair", true, "look")
  shop(a)
  runTimer(a)
  assert(#a.sold == 1 and a.repairedWith == "own", "junk not sold or not repaired")
  assert(a.printed:find("Repaired all items for 100c.", 1, true), "no repair summary")
end

function T.merchant_guild_repair_falls_back_to_own_gold(load)
  local a = boot(load)
  a.ns.UF:Set("dialogs", "options.autoRepair", true, "look")
  a.ns.UF:Set("dialogs", "options.autoRepairGuild", true, "look")
  a.shop.guild, a.shop.cost, a.shop.money, a.shop.guildMoney, a.shop.allowance = true, 100, 1000, 5000, -1
  shop(a)
  runTimer(a)
  assert(a.repairedWith == "guild", "guild funds not used")
  a.shop.cost, a.shop.allowance, a.repairedWith = 100, 50, nil
  shop(a)
  runTimer(a)
  assert(a.repairedWith == "own", "guild allowance too small, own gold not used")
end

function T.merchant_check_off_restores_blizzard_layout(load)
  local a = boot(load)
  shop(a)
  local before = a.blizzardLayout or 0
  set(a, "merchant", false)
  assert(not a.G.BetterMoPFramesSellJunkButton:IsShown(), "sell-junk button kept with the check off")
  assert((a.blizzardLayout or 0) > before, "Blizzard's repair layout not re-run")
  assert(not a.G.MerchantBuyBackItemItemButton.children[1]:IsShown(), "undo arrow kept with the check off")
end

function T.module_off_leaves_windows_stock(load)
  local a = boot(load, { before = function(a) a.ns.DialogsUI.db.enabled = false end })
  assert(not a.ns.Chrome.IsApplied(a.G.GameMenuFrame), "game menu styled with the module off")
  assert(not a.ns.DialogsUI.IsRed(a.G.GameMenuButtonLogout), "red button with the module off")
end

function T.elvui_leaves_windows_stock(load)
  local a = boot(load, { loaded = { ElvUI = true } })
  assert(not a.ns.Chrome.IsApplied(a.G.GameMenuFrame), "game menu styled with ElvUI loaded")
end

-- Player request 2026-12-23: skip gossip. Blizzard already skips a lone vendor/taxi option (GossipFrame_OnEvent,
-- build 18414); ours also takes a lone talk option. Quests, several options or Shift keep the window.
local function gossip(a, opts)
  a.selected, a.shift, a.forced = nil, opts.shift, opts.forced
  a.G.GetNumGossipAvailableQuests = function() return opts.available or 0 end
  a.G.GetNumGossipActiveQuests = function() return opts.active or 0 end
  a.G.GetNumGossipOptions = function() return #opts.options end
  a.G.GetGossipOptions = function()
    local out = {}
    for _, o in ipairs(opts.options) do out[#out + 1] = o[1] out[#out + 1] = o[2] end
    return unpack(out)
  end
  a.G.SelectGossipOption = function(i) a.selected = i end
  a.G.IsShiftKeyDown = function() return a.shift end
  a.G.ForceGossip = function() return a.forced end
  a.world:Fire("GOSSIP_SHOW")
end

local TALK = { "Tell me about the Maizers.", "gossip" }

function T.gossip_skip_takes_a_lone_talk_option(load)
  local a = boot(load)
  gossip(a, { options = { TALK } })
  assert(a.selected == nil, "gossip skipped with the option off")
  a.ns.UF:Set("dialogs", "options.skipGossip", true, "look")
  gossip(a, { options = { TALK } })
  assert(a.selected == 1, "lone talk option not taken")
end

function T.gossip_skip_keeps_choices_quests_and_shift(load)
  local a = boot(load)
  a.ns.UF:Set("dialogs", "options.skipGossip", true, "look")
  gossip(a, { options = { TALK, { "Train me.", "trainer" } } })
  assert(a.selected == nil, "picked one of several options")
  gossip(a, { options = { TALK }, available = 1 })
  assert(a.selected == nil, "skipped past a quest")
  gossip(a, { options = { TALK }, active = 1 })
  assert(a.selected == nil, "skipped past a quest to turn in")
  gossip(a, { options = { TALK }, shift = true })
  assert(a.selected == nil, "Shift did not keep the window")
  gossip(a, { options = { TALK }, forced = true })
  assert(a.selected == nil, "skipped an NPC the client forces to talk")
  gossip(a, { options = { { "Show me your wares.", "vendor" } } })
  assert(a.selected == nil, "took Blizzard's own skip a second time")
end

-- Owner 2026-12-23: repair and junk selling on for new players; schema 2 keeps them off for existing ones.
local function opt(a, key) return a.ns.UF:Get("dialogs", "options." .. key) end

function T.new_players_repair_and_sell_junk(load)
  local a = boot(load)
  assert(opt(a, "autoRepair") == true and opt(a, "autoSellJunk") == true, "not on for a new player")
  assert(opt(a, "autoRepairGuild") == false, "guild funds used without asking")
  assert(a.G.BetterMoPFramesDB.schemaVersion == 2, "new account not on schema 2")
end

function T.existing_players_keep_repair_and_junk_off(load)
  local a = boot(load, { fakes = function(a)
    a.G.BetterMoPFramesDB = { schemaVersion = 1, profiles = { Default = { modules = {} },
      Tank = { modules = { UnitFrames = { overrides = { ["dialogs.options.autoRepair"] = true } } } } } }
  end })
  assert(opt(a, "autoRepair") == false and opt(a, "autoSellJunk") == false, "turned on for an existing player")
  local tank = a.G.BetterMoPFramesDB.profiles.Tank.modules.UnitFrames.overrides
  assert(tank["dialogs.options.autoRepair"] == true and tank["dialogs.options.autoSellJunk"] == false,
    "a player's own choice was overwritten")
  assert(a.G.BetterMoPFramesDB.schemaVersion == 2, "schema not bumped")
end

function T.old_export_keeps_repair_and_junk_off(load)
  local a = boot(load)
  local LibSerialize, LibDeflate = a.G.LibStub("LibSerialize"), a.G.LibStub("LibDeflate")
  local payload = { schemaVersion = 1, modules = {} }
  local text = "!BMF1!" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(LibSerialize:Serialize(payload)))
  assert(a.ns:ImportProfile(text, "Old"))
  local o = a.G.BetterMoPFramesDB.profiles.Old.modules.UnitFrames.overrides
  assert(o["dialogs.options.autoRepair"] == false and o["dialogs.options.autoSellJunk"] == false,
    "an old string turned repair and junk selling on")
end

return T
