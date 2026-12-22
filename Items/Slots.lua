local _, ns = ...

-- One set of post-hooks on the 5.4.8 item-slot painters (bags, bank, character, merchant); the item
-- quality and item level overlays register here. Our state lives in side tables, never on Blizzard's buttons.
local Slots = { painters = {}, installed = false }
ns.ItemSlots = Slots

local BANK_CONTAINER, NUM_BAGS = -1, 4
local CHARACTER_SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist",
  "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand" }
Slots.CHARACTER_SLOTS = CHARACTER_SLOTS

-- painter(button, link, context); context is "bags", "bank", "character" or "merchant".
function Slots:Register(fn)
  self.painters[#self.painters + 1] = fn
end

local function paint(button, link, context)
  for _, fn in ipairs(Slots.painters) do fn(button, link, context) end
end
Slots.Paint = paint

function Slots.Context(bag)
  if bag == BANK_CONTAINER or bag > NUM_BAGS then return "bank" end
  return "bags"
end

function Slots.PaintContainer(frame)
  local bag, name = frame:GetID(), frame:GetName()
  for i = 1, frame.size or 0 do
    local button = _G[name .. "Item" .. i]
    if button then paint(button, GetContainerItemLink(bag, button:GetID()), Slots.Context(bag)) end
  end
end

local function paintBankButton(button)
  if button.isBag then return end
  paint(button, GetContainerItemLink(BANK_CONTAINER, button:GetID()), "bank")
end

local function paintCharacter(button)
  local id = button:GetID()
  if id < 1 or id > 19 then return end
  paint(button, GetInventoryItemLink("player", id), "character")
end

local function paintMerchant()
  for i = 1, _G["MERCHANT_ITEMS_PER_PAGE"] do
    local button = _G["MerchantItem" .. i .. "ItemButton"]
    if button then paint(button, button:IsShown() and button.link or nil, "merchant") end
  end
end

local function paintBuyback()
  for i = 1, _G["BUYBACK_ITEMS_PER_PAGE"] do
    local button = _G["MerchantItem" .. i .. "ItemButton"]
    if button then paint(button, GetBuybackItemLink(i), "merchant") end
  end
end

function Slots:Install()
  if self.installed then return end
  self.installed = true
  hooksecurefunc("ContainerFrame_Update", Slots.PaintContainer)
  hooksecurefunc("BankFrameItemButton_Update", paintBankButton)
  hooksecurefunc("PaperDollItemSlotButton_Update", paintCharacter)
  hooksecurefunc("MerchantFrame_UpdateMerchantInfo", paintMerchant)
  hooksecurefunc("MerchantFrame_UpdateBuybackInfo", paintBuyback)
  ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", function() Slots:Repaint() end)
end

-- Settings changed or an item finished loading: repaint what is on screen with our own handlers.
function Slots:Repaint()
  if not self.installed then return end
  if ns.Bagster then ns.Bagster:UpdateAll() end
  for i = 1, 13 do
    local frame = _G["ContainerFrame" .. i]
    if frame and frame:IsShown() then Slots.PaintContainer(frame) end
  end
  for _, slot in ipairs(CHARACTER_SLOTS) do
    local button = _G["Character" .. slot .. "Slot"]
    if button then paintCharacter(button) end
  end
  local bank = _G["BankFrame"]
  if bank and bank:IsShown() then
    for i = 1, 28 do
      local button = _G["BankFrameItem" .. i]
      if button then paintBankButton(button) end
    end
  end
  local merchant = _G["MerchantFrame"]
  if merchant and merchant:IsShown() then
    if merchant.selectedTab == 2 then paintBuyback() else paintMerchant() end
  end
end

local QUALITY_BY_COLOR = { ff9d9d9d = 0, ffffffff = 1, ff1eff00 = 2, ff0070dd = 3, ffa335ee = 4, ffff8000 = 5,
  ffe6cc80 = 6, ff00ccff = 7 }
-- An item the client has not cached yet still carries its colour in the link.
function Slots.Quality(link)
  if not link then return nil end
  local _, _, quality = GetItemInfo(link)
  if quality then return quality end
  local hex = link:match("|c(%x+)|")
  return hex and QUALITY_BY_COLOR[hex:lower()]
end
