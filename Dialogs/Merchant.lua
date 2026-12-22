-- Merchant: DragonUI's sell-all-junk button, the undo arrow over the buyback slot and its automatic junk
-- sale and repair (modules/merchant/sell_junk.lua, buyback_undo.lua, auto_services.lua; MIT, (c) NeticSoul).
-- The window's chrome comes from WindowsUI; Blizzard's item and repair buttons are only moved, never replaced.
local _, ns = ...

local DialogsUI = ns.DialogsUI

local DIALOG = "BETTERMOPFRAMES_SELL_ALL_JUNK"
local PACK, ICONS = "Dialogs\\merchant-pack", "Dialogs\\commonicons"
local JUNK_TC = { 0.001953, 0.142578, 0.250000, 0.531250 }
local UNDO_TC = { 70 / 256, 134 / 256, 70 / 256, 134 / 256 }
-- Grey links carry this colour code even while GetItemInfo knows nothing about the item.
local GREY = "|cff9d9d9d"
local CHECK_INTERVAL, CHECK_TRIES = 0.25, 20

local Merchant = {}
DialogsUI.Merchant = Merchant
local sell, undo

-- An unknown price (nil) still counts; only an explicit zero means the vendor refuses it.
local function isJunk(link)
  return link ~= nil and link:sub(1, 10) == GREY and select(11, GetItemInfo(link)) ~= 0
end

local function eachJunk(visit)
  for bag = 0, NUM_BAG_SLOTS or 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      if isJunk(link) then visit(bag, slot, link) end
    end
  end
end

function Merchant.CountJunk()
  local n = 0
  eachJunk(function() n = n + 1 end)
  return n
end

-- Counts calls that did not raise, not sales the server confirmed. Returns items, copper.
function Merchant.SellJunk()
  if not MerchantFrame:IsShown() or MerchantFrame.selectedTab ~= 1 then return 0, 0 end
  local items, copper = 0, 0
  eachJunk(function(bag, slot, link)
    local count = select(2, GetContainerItemInfo(bag, slot)) or 1
    local price = select(11, GetItemInfo(link)) or 0
    if pcall(UseContainerItem, bag, slot) then
      items, copper = items + count, copper + price * count
    end
  end)
  if items > 0 then
    DialogsUI:Print(("Selling %d junk item(s) for %s."):format(items, GetMoneyString(copper)))
  end
  return items, copper
end

local function junkState()
  if not (sell and sell:IsVisible()) then return end
  local any = Merchant.CountJunk() > 0
  SetDesaturation(sell.icon, not any)
  if any then sell:Enable() else sell:Disable() end
end

-- With the guild button shown, ours goes right of it; otherwise Blizzard's own guild-repair layout
-- (MerchantFrame_UpdateRepairButtons) makes room and ours takes the guild button's place.
local function arrange()
  if not (sell and DialogsUI:On("merchant")) then return end
  sell:ClearAllPoints()
  if MerchantFrame.selectedTab ~= 1 then
    sell:Hide()
    return
  end
  sell:Show()
  if not CanMerchantRepair() then
    sell:SetSize(36, 36)
    sell:SetPoint("BOTTOMRIGHT", MerchantFrame, "BOTTOMLEFT", 160, 32)
  elseif CanGuildBankRepair() then
    sell:SetSize(32, 32)
    sell:SetPoint("LEFT", MerchantGuildBankRepairButton, "RIGHT", 2, 0)
  else
    MerchantRepairAllButton:SetSize(32, 32)
    MerchantRepairItemButton:SetSize(32, 32)
    MerchantRepairItemButton:SetPoint("RIGHT", MerchantRepairAllButton, "LEFT", -4, 0)
    MerchantRepairAllButton:SetPoint("BOTTOMRIGHT", MerchantFrame, "BOTTOMLEFT", 100, 30)
    MerchantRepairText:ClearAllPoints()
    MerchantRepairText:SetPoint("CENTER", MerchantFrame, "BOTTOMLEFT", 80, 68)
    sell:SetSize(32, 32)
    sell:SetPoint("LEFT", MerchantRepairAllButton, "RIGHT", 4, 0)
  end
  junkState()
end

local function undoState()
  if undo then SetDesaturation(undo.arrow, GetNumBuybackItems() == 0) end
end

local function buildSell()
  sell = CreateFrame("Button", "BetterMoPFramesSellJunkButton", MerchantFrame)
  sell.icon = sell:CreateTexture(nil, "BORDER")
  sell.icon:SetTexture(ns.UF.Media(PACK))
  sell.icon:SetTexCoord(unpack(JUNK_TC))
  sell.icon:SetAllPoints(sell)
  sell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  sell:GetHighlightTexture():SetBlendMode("ADD")
  sell:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
  sell:SetScript("OnClick", function()
    GameTooltip:Hide()
    StaticPopup_Show(DIALOG)
  end)
  sell:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Sell all junk items")
    GameTooltip:Show()
  end)
  sell:SetScript("OnLeave", GameTooltip_Hide)
  sell:SetScript("OnShow", junkState)
  sell:Hide()
  -- A truthy return from OnAccept keeps the popup open, so the sale totals are dropped.
  StaticPopupDialogs[DIALOG] = {
    text = "You are about to sell all junk items and will not be able to buy them back.\n\nAre you sure you want to proceed?",
    button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnAccept = function() Merchant.SellJunk() end,
  }
end

-- Mouse stays off, so clicks fall through to the buyback button underneath.
local function buildUndo()
  local slot = MerchantBuyBackItemItemButton
  undo = CreateFrame("Frame", nil, slot)
  undo:EnableMouse(false)
  undo:SetAllPoints(slot)
  undo:SetFrameLevel(slot:GetFrameLevel() + 2)
  undo.arrow = undo:CreateTexture(nil, "ARTWORK")
  undo.arrow:SetTexture(ns.UF.Media(ICONS))
  undo.arrow:SetTexCoord(unpack(UNDO_TC))
  undo.arrow:SetSize(20, 20)
  undo.arrow:SetPoint("CENTER", undo, "CENTER", 0, -1)
  undo:Hide()
end

local function blizzardLayout()
  if MerchantFrame:IsShown() then MerchantFrame_UpdateRepairButtons() end
end

local hooked
DialogsUI.handlers.merchant = function(ledger)
  if not sell then
    buildSell()
    buildUndo()
  end
  if not hooked then
    hooked = true
    hooksecurefunc("MerchantFrame_Update", function()
      arrange()
      undoState()
    end)
  end
  ledger:Own(undo)
  undoState()
  arrange()
  ledger:Undo(function()
    sell:Hide()
    blizzardLayout()
  end)
end

-- Bumped on every vendor open and close, so checks left from an earlier visit give up.
local visit = 0

local function waitFor(check, onTimeout)
  local thisVisit, tries = visit, CHECK_TRIES
  local function step()
    if thisVisit ~= visit or check() then return end
    tries = tries - 1
    if tries > 0 then DialogsUI:After(CHECK_INTERVAL, step) elseif onTimeout then onTimeout() end
  end
  DialogsUI:After(CHECK_INTERVAL, step)
end

local function repairCost()
  local cost, canRepair = GetRepairAllCost()
  if not canRepair then return 0 end
  return cost or 0
end

-- Blizzard's guild repair tooltip reads -1 as "no daily cap" (guild master).
local function guildFunds()
  local allowance, bank = GetGuildBankWithdrawMoney() or 0, GetGuildBankMoney() or 0
  if allowance == -1 then return bank end
  return math.min(allowance, bank)
end

local function repair(cost, guild, onFailure)
  RepairAllItems(guild and 1 or nil)
  waitFor(function()
    if repairCost() > 0 then return false end
    DialogsUI:Print(("Repaired all items for %s%s."):format(GetMoneyString(cost), guild and " using guild funds" or ""))
    return true
  end, onFailure)
end

local function repairOwnGold()
  local cost = repairCost()
  if cost <= 0 then return end
  if GetMoney() < cost then return DialogsUI:Print("Not enough gold to repair all items.") end
  repair(cost, false)
end

-- incoming: copper from junk just sold, which GetMoney() only shows once the server pays out.
function Merchant.AutoRepair(incoming)
  if not CanMerchantRepair() then return end
  local cost = repairCost()
  if cost <= 0 then return end
  if DialogsUI:Option("autoRepairGuild") and CanGuildBankRepair() and guildFunds() >= cost then
    -- The client's guild figures can be stale; whatever the guild leaves unpaid falls to the player.
    repair(cost, true, repairOwnGold)
  elseif GetMoney() >= cost or GetMoney() + incoming < cost then
    repairOwnGold()
  else
    waitFor(function()
      if GetMoney() < cost then return false end
      repairOwnGold()
      return true
    end, repairOwnGold)
  end
end

ns:RegisterEvent("MERCHANT_SHOW", function()
  visit = visit + 1
  if not DialogsUI:On("merchant") then return end
  local incoming = 0
  if DialogsUI:Option("autoSellJunk") then incoming = select(2, Merchant.SellJunk()) end
  if DialogsUI:Option("autoRepair") then Merchant.AutoRepair(incoming) end
end)
ns:RegisterEvent("MERCHANT_CLOSED", function() visit = visit + 1 end)
ns:RegisterEvent("BAG_UPDATE", junkState)
