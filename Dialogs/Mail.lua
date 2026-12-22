-- Mail: an Open All button on the inbox, DragonUI's sequential looter (modules/mail.lua, MIT,
-- (c) NeticSoul). It skips COD and GM letters, stops when the bags are full or the mailbox closes, and
-- steps aside for Postal. The window's chrome comes from WindowsUI.
local _, ns = ...

local DialogsUI = ns.DialogsUI

local STEP_DELAY, SERVER_TIMEOUT = 0.05, 2.0
local BUTTON_W, BUTTON_H = 120, 24

local Mail = {}
DialogsUI.Mail = Mail
local button, driver
local running, pending, wait = false, nil, 0
local skipped = {}

local function postal() return IsAddOnLoaded("Postal") end

-- 5.4.8 GetInboxHeaderInfo: ..., money, CODAmount, daysLeft, itemCount, wasRead, wasReturned, textCreated,
-- canReply, isGM (MailFrame.lua, build 18414).
local function header(index)
  local _, _, sender, subject, money, cod, _, itemCount, _, _, _, _, isGM = GetInboxHeaderInfo(index)
  return sender, subject, money or 0, cod or 0, itemCount or 0, isGM
end

local function freeBagSlots()
  local free = 0
  for bag = 0, NUM_BAG_SLOTS or 4 do
    local slots, family = GetContainerNumFreeSlots(bag)
    if slots and (family == 0 or family == nil) then free = free + slots end
  end
  return free
end

function Mail.Lootable()
  for i = 1, GetInboxNumItems() or 0 do
    local _, _, money, cod, items, isGM = header(i)
    if not isGM and cod == 0 and (money > 0 or items > 0) then return true end
  end
  return false
end

function Mail.UpdateButton()
  if not button then return end
  if postal() or not DialogsUI:On("mail") then
    button:Hide()
    return
  end
  button:Show()
  if running then
    button:Disable()
    button:SetText("Opening...")
  else
    button:Enable()
    button:SetText("Open All")
  end
end

function Mail.Stop()
  running, pending = false, nil
  if driver then driver:Hide() end
  Mail.UpdateButton()
end

-- Letters have no id and indexes shift when one is deleted, so failed takes are keyed by content.
local function key(sender, subject, slot, itemName)
  return (sender or "") .. "\031" .. (subject or "") .. "\031" .. (slot or "money") .. "\031" .. (itemName or "")
end

-- From the last letter up, so a finished letter that deletes itself never shifts the pending one.
local function nextTake()
  for index = GetInboxNumItems() or 0, 1, -1 do
    local sender, subject, money, cod, items, isGM = header(index)
    if not isGM and cod == 0 then
      if money > 0 and not skipped[key(sender, subject)] then
        return "money", index, nil, money, key(sender, subject)
      end
      for slot = items > 0 and (ATTACHMENTS_MAX_RECEIVE or 16) or 0, 1, -1 do
        local itemName = GetInboxItem(index, slot)
        if itemName and not skipped[key(sender, subject, slot, itemName)] then
          return "item", index, slot, itemName, key(sender, subject, slot, itemName)
        end
      end
    end
  end
end

local function takeNext()
  if not MailFrame:IsShown() then return Mail.Stop() end
  local kind, index, slot, value, k = nextTake()
  if not kind then
    Mail.Stop()
    local shown, total = GetInboxNumItems()
    if (total or 0) > (shown or 0) then CheckInbox() end
    return
  end
  if kind == "item" and freeBagSlots() == 0 then return Mail.Stop() end
  pending = { kind = kind, index = index, slot = slot, value = value, key = k, timeout = SERVER_TIMEOUT }
  if kind == "money" then TakeInboxMoney(index) else TakeInboxItem(index, slot) end
end

local function resolved()
  if pending.kind == "money" then return select(3, header(pending.index)) ~= pending.value end
  return GetInboxItem(pending.index, pending.slot) ~= pending.value
end

local function skip()
  skipped[pending.key] = true
  pending, wait = nil, STEP_DELAY
end

-- Polled rather than tied to MAIL_INBOX_UPDATE: a take is never resent while it may still land.
local function step(_, elapsed)
  if pending then
    if resolved() then
      pending, wait = nil, STEP_DELAY
    else
      pending.timeout = pending.timeout - elapsed
      if pending.timeout <= 0 then skip() end
    end
    return
  end
  wait = wait - elapsed
  if wait <= 0 then takeNext() end
end

function Mail.Start()
  if running then return end
  if not Mail.Lootable() then return Mail.UpdateButton() end
  for _, popup in ipairs({ "COD_CONFIRMATION", "COD_CONFIRMATION_AUTO_LOOT", "DELETE_MAIL", "DELETE_MONEY" }) do
    StaticPopup_Hide(popup)
  end
  if OpenMailFrame and OpenMailFrame:IsShown() then HideUIPanel(OpenMailFrame) end
  running, pending, wait = true, nil, 0
  wipe(skipped)
  Mail.UpdateButton()
  driver:Show()
end

ns:RegisterEvent("UI_ERROR_MESSAGE", function(_, message)
  if not (running and pending) then return end
  if message == ERR_INV_FULL then
    Mail.Stop()
  elseif (pending.kind == "item" and message == ERR_ITEM_MAX_COUNT)
    or (pending.kind == "money" and message == ERR_TOO_MUCH_GOLD) then
    skip()
  end
end)
ns:RegisterEvent("MAIL_CLOSED", function()
  if running then Mail.Stop() end
end)
ns:RegisterEvent("MAIL_INBOX_UPDATE", function() Mail.UpdateButton() end)

local function build()
  button = CreateFrame("Button", "BetterMoPFramesOpenAllMailButton", InboxFrame, "UIPanelButtonTemplate")
  button:SetSize(BUTTON_W, BUTTON_H)
  button:SetPoint("CENTER", InboxFrame, "BOTTOMLEFT", 168, 114)
  button:SetText("Open All")
  button:SetScript("OnClick", Mail.Start)
  -- Like retail's OpenAllMailMixin: leaving the inbox (tab switch, close) ends the run.
  button:SetScript("OnHide", function() if running then Mail.Stop() end end)
  button:Hide()
  driver = CreateFrame("Frame", nil, button)
  driver:Hide()
  driver:SetScript("OnUpdate", step)
end

DialogsUI.handlers.mail = function(ledger)
  if not button then build() end
  DialogsUI.RedButton(button, ledger)
  Mail.UpdateButton()
  ledger:Undo(function()
    if running then Mail.Stop() end
    button:Hide()
  end)
end
