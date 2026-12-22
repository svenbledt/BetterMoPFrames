local _, ns = ...

-- DragonUI's Bagster (modules/bagster/, MIT, NeticSoul; parts from Combuctor via KPack, MIT): all bags in one window,
-- the bank in one over BankFrame. Blizzard's bag windows still open, invisibly: docs/2026-12-22-bagster.md.
local Bagster = { buttons = {}, holders = {}, bagSlots = {} }
ns.Bagster = Bagster

local BANK, MAX_ITEMS, BANK_SLOTS = -1, 36, 28
local SLOT, GAP, INSET, TOP, BOTTOM, TOKENS = 37, 10, 12, 62, 34, 32
local BAGS = { 0, 1, 2, 3, 4 }
local BANK_BAGS = { BANK, 5, 6, 7, 8, 9, 10, 11 }
local QUEST_BANG = "Interface\\ContainerFrame\\UI-Icon-QuestBang"
local QUEST_BORDER = "Interface\\ContainerFrame\\UI-Icon-QuestBorder"

-- DragonUI's parent sets (bagster_sets.lua) and their icons; its sub-tabs are not ported.
local CATEGORIES = {
  { key = "all", label = "All", icon = "Interface\\Icons\\INV_Misc_EngGizmos_17" },
  { key = "equipment", label = "Equipment", icon = "Interface\\Icons\\INV_Chest_Chain_04" },
  { key = "usable", label = "Usable", icon = "Interface\\Icons\\INV_Potion_93" },
  { key = "quest", label = "Quest", icon = "Interface\\QuestFrame\\UI-QuestLog-BookIcon" },
  { key = "trade", label = "Trade goods", icon = "Interface\\Icons\\INV_Fabric_Silk_02" },
  { key = "misc", label = "Miscellaneous", icon = "Interface\\Icons\\INV_Misc_Rune_01" },
}
Bagster.CATEGORIES = CATEGORIES

local window = CreateFrame("Frame", "BetterMoPFramesBagster", UIParent)
window:Hide()
local bankWindow = CreateFrame("Frame", "BetterMoPFramesBagsterBank", UIParent)
bankWindow:Hide()
Bagster.window, Bagster.bankWindow = window, bankWindow

function Bagster:Active()
  return ns.Bags:Active() and ns.Bags.opt("combined") and true or false
end

ns.Settings:RegisterMovable({
  key = "bagster", module = "Bags", frame = "BetterMoPFramesBagster",
  editorWhen = function() return Bagster:Active() end,
  defaults = { point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -60, 100 },
    options = { columns = 10, bankColumns = 14, spacing = 2, bagBreak = "profession", qualityFilter = true } },
}, "screen", "Combined bags")
local function slider(key, label, min, max)
  return { key = key, kind = "slider", label = label, min = min, max = max, step = 1, group = "size", scope = "look" }
end
ns.Settings:Register("bagster", {
  slider("options.columns", "Bag columns", 6, 24),
  slider("options.bankColumns", "Bank columns", 8, 24),
  slider("options.spacing", "Space between slots", 0, 8),
  { key = "options.bagBreak", kind = "select", label = "Split bags", group = "features", scope = "look",
    choices = { { value = "none", label = "No" }, { value = "profession", label = "Profession bags apart" },
      { value = "every", label = "Every bag apart" } } },
  { key = "options.qualityFilter", kind = "check", label = "Quality filter", group = "features", scope = "look" },
})
local function opt(key) return ns.UF:Get("bagster", "options." .. key) end

-- Pure helpers (tested offline) ---------------------------------------------------------------------------------

function Bagster.Family(bag)
  if bag <= 0 then return 0 end
  return select(2, GetContainerNumFreeSlots(bag)) or 0
end

-- bags in display order -> lists of bags; mode "none", "profession" (DragonUI's bag_break 1) or "every".
function Bagster.Groups(bags, mode, family)
  local groups, byKey = {}, {}
  for _, bag in ipairs(bags) do
    local key = "all"
    if mode == "every" then
      key = bag
    elseif mode == "profession" then
      key = (family(bag) or 0) ~= 0 and "trade" or "normal"
    end
    local group = byKey[key]
    if not group then
      group = {}
      byKey[key] = group
      groups[#groups + 1] = group
    end
    group[#group + 1] = bag
  end
  return groups
end

-- groups of cells -> { cell, col, row, gap } in order, the row count and the number of breaks.
function Bagster.Layout(groups, columns)
  local placed, col, row, gaps, started = {}, 0, 0, 0, false
  for _, cells in ipairs(groups) do
    if #cells > 0 then
      if started then
        if col > 0 then row = row + 1 end
        gaps, col = gaps + 1, 0
      end
      started = true
      for _, cell in ipairs(cells) do
        if col == columns then col, row = 0, row + 1 end
        placed[#placed + 1] = { cell = cell, col = col, row = row, gap = gaps }
        col = col + 1
      end
    end
  end
  return placed, started and row + 1 or 0, gaps
end

-- 5.4.8's GetAuctionItemClasses order (3.3.5's without Projectile and Quiver, plus Battle Pets).
local CLASS_INDEX = { [1] = "equipment", [2] = "equipment", [4] = "usable", [6] = "trade", [7] = "trade",
  [8] = "trade", [9] = "misc", [10] = "quest" }
local classKind
function Bagster.Category(bag, slot, link)
  if not link then return nil end
  local isQuest, questId = GetContainerItemQuestInfo(bag, slot)
  if isQuest or questId then return "quest" end
  if not classKind then
    classKind = {}
    for i, name in ipairs({ GetAuctionItemClasses() }) do
      if CLASS_INDEX[i] then classKind[name] = CLASS_INDEX[i] end
    end
  end
  local _, _, _, _, _, class, _, _, equipLoc = GetItemInfo(link)
  local kind = class and classKind[class]
  if kind then return kind end
  if equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG" then return "equipment" end
  return nil
end

local function shows(win, cell)
  if win.category ~= "all" and Bagster.Category(cell.bag, cell.slot, cell.link) ~= win.category then return false end
  if next(win.qualities) and not (cell.quality and win.qualities[cell.quality]) then return false end
  return true
end

-- Item buttons ---------------------------------------------------------------------------------------------------

local function isBank(bag) return bag == BANK or bag > 4 end

-- Blizzard's OnClick, drag and tooltip read the bag from the parent's ID, so each bag has its own holder frame.
local function holder(bag)
  local h = Bagster.holders[bag]
  if h then return h end
  local win = isBank(bag) and bankWindow or window
  h = CreateFrame("Frame", nil, win)
  h:SetID(bag)
  h:SetSize(1, 1)
  h:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
  Bagster.holders[bag] = h
  return h
end

local function buttonName(bag, slot)
  return "BetterMoPFramesBagster" .. (bag == BANK and "Bank" or ("Bag" .. bag)) .. "Slot" .. slot
end

local function wanted(bag)
  local size = GetContainerNumSlots(bag) or 0
  return math.max(size, bag == BANK and BANK_SLOTS or MAX_ITEMS)
end

-- Template buttons are made only out of combat; in combat the window uses what exists and the rest waits.
function Bagster:Build(bags)
  local missing = false
  for _, bag in ipairs(bags) do
    if #(self.buttons[bag] or {}) < wanted(bag) then missing = true end
  end
  if not missing then return true end
  if InCombatLockdown() then
    ns.Secure:Run("bagster:build", function()
      Bagster:Prepare()
      Bagster:UpdateAll()
    end)
    return false
  end
  for _, bag in ipairs(bags) do
    local list = self.buttons[bag] or {}
    self.buttons[bag] = list
    local template = bag == BANK and "BankItemButtonGenericTemplate" or "ContainerFrameItemButtonTemplate"
    for slot = #list + 1, wanted(bag) do
      local b = CreateFrame("Button", buttonName(bag, slot), holder(bag), template)
      b:SetID(slot)
      b:Hide()
      list[slot] = b
    end
  end
  return true
end

-- The bank's bag slots, BankFrameBag1-7's template on our window (IDs 5-11, as BankFrame.xml sets them).
function Bagster:BuildBagSlots()
  if #self.bagSlots == 7 or InCombatLockdown() then return end
  for i = #self.bagSlots + 1, 7 do
    local b = CreateFrame("Button", "BetterMoPFramesBagsterBankBag" .. i, bankWindow, "BankItemButtonBagTemplate")
    b:SetID(4 + i)
    self.bagSlots[i] = b
  end
end

local decorate
function Bagster:Prepare()
  local combat = InCombatLockdown()
  if not combat then decorate(window, false) end
  self:Build(BAGS)
  local bank = _G["BankFrame"]
  if bank and bank:IsShown() then
    if not combat then decorate(bankWindow, true) end
    self:Build(BANK_BAGS)
    self:BuildBagSlots()
  end
end

local function paint(b, bag, slot, link)
  local name = b:GetName()
  local texture, count, locked, _, readable, _, _, filtered = GetContainerItemInfo(bag, slot)
  SetItemButtonTexture(b, texture)
  SetItemButtonCount(b, count)
  SetItemButtonDesaturated(b, locked)
  local quest = _G[name .. "IconQuestTexture"]
  if quest then
    local isQuest, questId, active = GetContainerItemQuestInfo(bag, slot)
    if questId and not active then
      quest:SetTexture(QUEST_BANG)
      quest:Show()
    elseif questId or isQuest then
      quest:SetTexture(QUEST_BORDER)
      quest:Show()
    else
      quest:Hide()
    end
  end
  local store = _G[name .. "NewItemTexture"]
  if store then
    if C_NewItems.IsNewItem(bag, slot) and IsBattlePayItem(bag, slot) then store:Show() else store:Hide() end
  end
  local cooldown = _G[name .. "Cooldown"]
  if texture then
    ContainerFrame_UpdateCooldown(bag, b)
  elseif cooldown then
    cooldown:Hide()
  end
  b.hasItem, b.readable = texture and 1 or nil, readable
  if b.searchOverlay then
    if filtered then b.searchOverlay:Show() else b.searchOverlay:Hide() end
  end
  if ns.BagItems and bag ~= BANK then ns.BagItems.PaintNew(b, bag) end
  ns.ItemSlots.Paint(b, link, ns.ItemSlots.Context(bag))
  local tip = _G["GameTooltip"]
  if tip and tip:GetOwner() == b and b.UpdateTooltip then b.UpdateTooltip(b) end
end

-- What BankFrameItemButton_Update does for BankFrameBag%d, which reads the slot name out of the button's name.
local function paintBagSlot(b, i)
  local texture = GetInventoryItemTexture("player", BankButtonIDToInvSlotID(b:GetID(), 1))
  if not texture then texture = select(2, GetInventorySlotInfo("Bag" .. i)) end
  SetItemButtonTexture(b, texture)
  local owned = i <= (GetNumBankSlots() or 0)
  SetItemButtonTextureVertexColor(b, 1, owned and 1 or 0.1, owned and 1 or 0.1)
  b.tooltipText = owned and BANK_BAG or BANK_BAG_PURCHASE
end

-- Window -----------------------------------------------------------------------------------------------------------

function Bagster:Update(win)
  if not win.built or not win:IsShown() then return end
  self:Build(win.bags)
  local filtering = win.category ~= "all" or next(win.qualities) ~= nil
  local groups = {}
  for gi, bags in ipairs(Bagster.Groups(win.bags, opt("bagBreak"), Bagster.Family)) do
    local list = {}
    for _, bag in ipairs(bags) do
      local size = GetContainerNumSlots(bag) or 0
      for slot, b in ipairs(self.buttons[bag] or {}) do
        local cell
        if slot <= size then
          local link = GetContainerItemLink(bag, slot)
          cell = { bag = bag, slot = slot, button = b, link = link, quality = ns.ItemSlots.Quality(link) }
        end
        if cell and (not filtering or shows(win, cell)) then list[#list + 1] = cell else b:Hide() end
      end
    end
    groups[gi] = list
  end
  local spacing = opt("spacing")
  local columns, pitch = win.bank and opt("bankColumns") or opt("columns"), SLOT + spacing
  local top = win.bank and TOP + SLOT + 8 or TOP
  local placed, rows, gaps = Bagster.Layout(groups, columns)
  for _, p in ipairs(placed) do
    local b = p.cell.button
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", win, "TOPLEFT", INSET + p.col * pitch, -(top + p.row * pitch + p.gap * GAP))
    b:Show()
    paint(b, p.cell.bag, p.cell.slot, p.cell.link)
  end
  if win.bank then
    local _, full = GetNumBankSlots()
    for i, b in ipairs(self.bagSlots) do
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", win, "TOPLEFT", INSET + (i - 1) * (SLOT + 4), -TOP + 4)
      paintBagSlot(b, i)
    end
    if full then win.purchase:Hide() else win.purchase:Show() end
  end
  local width = INSET * 2 + columns * pitch - spacing
  local height = top + math.max(rows, 1) * pitch - spacing + gaps * GAP + BOTTOM + (win.tokens and TOKENS or 0)
  local bank = _G["BankFrame"]
  if win.bank and bank then
    width, height = math.max(width, bank:GetWidth()), math.max(height, bank:GetHeight())
  end
  win:SetSize(width, height)
end

function Bagster:UpdateAll()
  self:Update(window)
  self:Update(bankWindow)
end

local function tip(frame, text)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(text)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", GameTooltip_Hide)
end

local function paintTabs(win)
  for _, tab in ipairs(win.tabs) do tab:SetChecked(tab.key == win.category) end
  local any = next(win.qualities) ~= nil
  for q, dot in pairs(win.dots) do dot:SetAlpha((not any or win.qualities[q]) and 1 or 0.35) end
end

-- DragonUI's side filter (one tab per set) and its rarity dots on the bottom band.
local function filters(win)
  win.tabs, win.dots = {}, {}
  for i, c in ipairs(CATEGORIES) do
    local tab = CreateFrame("CheckButton", nil, win)
    tab:SetSize(30, 30)
    tab:SetPoint("TOPLEFT", win, "TOPRIGHT", 2, -40 - (i - 1) * 36)
    tab:SetNormalTexture(c.icon)
    tab:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
    tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    tab.key = c.key
    tab:SetScript("OnClick", function()
      win.category = c.key
      paintTabs(win)
      Bagster:Update(win)
    end)
    tip(tab, c.label)
    win.tabs[i] = tab
  end
  for q = 0, 5 do
    local dot = CreateFrame("Button", nil, win)
    dot:SetSize(12, 12)
    dot:SetPoint("BOTTOM", win, "BOTTOM", (q - 2.5) * 16, 12)
    local tex = dot:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(dot)
    local r, g, b = GetItemQualityColor(q)
    tex:SetTexture(r, g, b, 1)
    dot:SetScript("OnClick", function()
      win.qualities[q] = not win.qualities[q] or nil
      paintTabs(win)
      Bagster:Update(win)
    end)
    win.dots[q] = dot
  end
  paintTabs(win)
end

local function closeBags() CloseAllBags() end
local function closeBank() CloseBankFrame() end

function decorate(win, bank)
  if win.built then return end
  win.built, win.bank, win.bags = true, bank, bank and BANK_BAGS or BAGS
  win.category, win.qualities = "all", {}
  local name = win:GetName()
  win:SetFrameStrata(bank and "HIGH" or "MEDIUM")
  win:SetToplevel(true)
  win:EnableMouse(true)
  win:SetClampedToScreen(true)
  local portrait = win:CreateTexture(name .. "Portrait", "ARTWORK")
  portrait:SetSize(56, 56)
  portrait:SetPoint("TOPLEFT", win, "TOPLEFT", -2, 4)
  SetPortraitToTexture(portrait, "Interface\\Buttons\\Button-Backpack-Up")
  local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", win, "TOP", 0, -6)
  title:SetText(bank and "Bank" or "Bags")
  local close = CreateFrame("Button", name .. "CloseButton", win, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", win, "TOPRIGHT", 4, 4)
  close:SetScript("OnClick", bank and closeBank or closeBags)
  local search = CreateFrame("EditBox", name .. "Search", win, "BagSearchBoxTemplate")
  search:SetSize(130, 20)
  search:SetPoint("TOPRIGHT", win, "TOPRIGHT", -14, -30)
  local sort = ns.BagSort
  if sort and ns.Bags.opt("sort") then
    win.sort = sort.Button(win, "Interface\\Icons\\INV_Pet_Broom", bank and "Sort bank" or "Sort bags",
      function() sort:Sort(bank) end)
    win.sort:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 12, 8)
    if not bank then
      win.junk = sort.Button(win, "Interface\\Icons\\INV_Misc_Coin_01", "Sell grey items", function() sort:SellJunk() end)
      win.junk:SetPoint("LEFT", win.sort, "RIGHT", 4, 0)
    end
  end
  if bank then
    win:SetPoint("TOPLEFT", _G["BankFrame"], "TOPLEFT", 0, 0)
    local buy = CreateFrame("Button", name .. "Purchase", win, "UIPanelButtonTemplate")
    buy:SetSize(124, 21)
    buy:SetText(BANKSLOTPURCHASE)
    buy:SetPoint("TOPRIGHT", win, "TOPRIGHT", -14, -TOP + 2)
    buy:SetScript("OnClick", function() StaticPopup_Show("CONFIRM_BUY_BANK_SLOT") end)
    win.purchase = buy
  else
    win.money = CreateFrame("Frame", name .. "Money", win, "SmallMoneyFrameTemplate")
    win.money:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -8, 12)
  end
  filters(win)
  if not opt("qualityFilter") then
    for _, dot in pairs(win.dots) do dot:Hide() end
  end
  ns.Bags.chrome(win)
  win:SetScript("OnUpdate", function(self)
    if self.dirty then
      self.dirty = nil
      Bagster:Update(self)
    end
  end)
end

-- Blizzard's bags ---------------------------------------------------------------------------------------------------

local stashed = setmetatable({}, { __mode = "k" })
Bagster.stashed = stashed

-- After every UpdateContainerFrameAnchors: the bags we show (and the bank's bags while the bank is open) go off
-- screen at alpha 0. Shown, so IsBagOpen, toggles, the bag buttons and ESC keep working as Blizzard wrote them.
function Bagster.Stash()
  if not Bagster:Active() then return end
  local bank = _G["BankFrame"]
  local bankOpen = bank and bank:IsShown()
  for i = 1, NUM_CONTAINER_FRAMES do
    local f = _G["ContainerFrame" .. i]
    local id = f and f:IsShown() and f:GetID()
    if id and ((id >= 0 and id <= 4) or (bankOpen and id >= 5 and id <= 11)) then
      f:SetAlpha(0)
      f:ClearAllPoints()
      f:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", -4000, 0)
      stashed[f] = true
    end
  end
end

function Bagster.Unstash()
  local any = false
  for f in pairs(stashed) do
    f:SetAlpha(1)
    f:ClearAllPoints()
    stashed[f] = nil
    any = true
  end
  if any then UpdateContainerFrameAnchors() end
end

local function anyBagOpen()
  for _, bag in ipairs(BAGS) do
    if IsBagOpen(bag) then return true end
  end
  return false
end

local function show(win, on)
  if on then
    decorate(win, win == bankWindow)
    if not win:IsShown() then win:Show() end
    Bagster:Update(win)
  elseif win:IsShown() then
    win:Hide()
  end
end

-- BackpackTokenFrame (Blizzard_TokenUI, on demand) follows the backpack; it sits on our bottom band instead.
function Bagster:PlaceTokens()
  local tokens = _G["BackpackTokenFrame"]
  if not tokens then return end
  local was = window.tokens
  if self:Active() and window:IsShown() and tokens:IsShown() then
    tokens:SetParent(window)
    tokens:ClearAllPoints()
    tokens:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 9, BOTTOM - 4)
    window.tokens = true
  else
    window.tokens = nil
  end
  if was ~= window.tokens then self:Update(window) end
end

function Bagster:Sync()
  if not self.installed then return end
  local active = self:Active()
  local bank = _G["BankFrame"]
  local bankOpen = active and bank ~= nil and bank:IsShown()
  if active then self:Prepare() end
  show(window, active and anyBagOpen())
  show(bankWindow, bankOpen)
  if bank then
    if bankOpen then
      bank:SetAlpha(0)
      self.bankHidden = true
    elseif self.bankHidden then
      bank:SetAlpha(1)
      self.bankHidden = nil
    end
  end
  self:PlaceTokens()
end

function Bagster:Refresh()
  if not self.installed then return end
  if self:Active() then
    self.Stash()
  else
    self.Unstash()
  end
  for _, win in ipairs({ window, bankWindow }) do
    if win.dots then
      for _, dot in pairs(win.dots) do
        if opt("qualityFilter") then dot:Show() else dot:Hide() end
      end
    end
  end
  self:Sync()
end

local function sync() Bagster:Sync() end
local function hookTokens()
  if Bagster.tokensHooked or type(_G["ManageBackpackTokenFrame"]) ~= "function" then return end
  Bagster.tokensHooked = true
  hooksecurefunc("ManageBackpackTokenFrame", function() Bagster:PlaceTokens() end)
end

function Bagster:Install()
  if self.installed then return end
  self.installed = true
  hooksecurefunc("UpdateContainerFrameAnchors", Bagster.Stash)
  for i = 1, NUM_CONTAINER_FRAMES do
    local f = _G["ContainerFrame" .. i]
    if f then
      f:HookScript("OnShow", sync)
      f:HookScript("OnHide", sync)
    end
  end
  local bank = _G["BankFrame"]
  if bank then
    bank:HookScript("OnShow", sync)
    bank:HookScript("OnHide", sync)
  end
  hookTokens()
  self:Refresh()
end

local function dirty()
  if not Bagster.installed then return end
  for _, win in ipairs({ window, bankWindow }) do
    if win:IsShown() then win.dirty = true end
  end
end
for _, event in ipairs({ "BAG_UPDATE", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "INVENTORY_SEARCH_UPDATE",
  "QUEST_ACCEPTED", "UNIT_QUEST_LOG_CHANGED", "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED" }) do
  ns:RegisterEvent(event, dirty)
end
ns:RegisterEvent("BANKFRAME_OPENED", sync)
ns:RegisterEvent("ADDON_LOADED", function(_, name)
  if name == "Blizzard_TokenUI" and Bagster.installed then hookTokens() end
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key)
    if key == "bagWindow" or key == "bagster" then Bagster:Refresh() end
  end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", function() Bagster:Refresh() end)
