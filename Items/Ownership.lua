local _, ns = ...

-- Item tooltips list how many of the item each character on this realm holds in bags, bank and gear.
-- Ported from DragonUI's itemownership.lua (MIT, NeticSoul). Counts are account data in BetterMoPFramesDB.owned.
local Ownership = ns:NewModule("ItemOwnership", { enabled = true })
ns.ItemOwnership = Ownership

local BLOCKERS = { "Altoholic", "DataStore", "BagSync", "Bagnon_Forever", "ElvUI" }
function Ownership:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function Ownership:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

local BANK_CONTAINER, NUM_BAGS = -1, 4

local function me()
  local owned = ns.db.owned or {}
  ns.db.owned = owned
  local realm = GetRealmName() or ""
  owned[realm] = owned[realm] or {}
  local name = UnitName("player")
  local data = owned[realm][name] or {}
  owned[realm][name] = data
  data.class = select(2, UnitClass("player"))
  return data, owned[realm], name
end

local function itemId(link) return link and tonumber(link:match("item:(%-?%d+)")) end

local function scanBag(counts, bag)
  for slot = 1, GetContainerNumSlots(bag) or 0 do
    local id = itemId(GetContainerItemLink(bag, slot))
    if id and id > 0 then
      local _, count = GetContainerItemInfo(bag, slot)
      counts[id] = (counts[id] or 0) + math.max(count or 1, 1)
    end
  end
end

function Ownership:ScanBags()
  local counts = {}
  for bag = 0, NUM_BAGS do scanBag(counts, bag) end
  me().bags = counts
end

function Ownership:ScanBank()
  if not self.bankOpen then return end
  local counts = {}
  scanBag(counts, BANK_CONTAINER)
  for bag = NUM_BAGS + 1, NUM_BAGS + (GetNumBankSlots() or 0) do scanBag(counts, bag) end
  me().bank = counts
end

function Ownership:ScanEquipment()
  local counts = {}
  for slot = 1, 19 do
    local id = itemId(GetInventoryItemLink("player", slot))
    if id then counts[id] = (counts[id] or 0) + 1 end
  end
  me().equipment = counts
end

-- BAG_UPDATE comes in bursts; one scan after the burst settles.
local pending = {}
local runner = CreateFrame("Frame")
runner:Hide()
runner:SetScript("OnUpdate", function(self, elapsed)
  self.wait = (self.wait or 0) - elapsed
  if self.wait > 0 then return end
  self:Hide()
  if pending.bags then Ownership:ScanBags() end
  if pending.bank then Ownership:ScanBank() end
  if pending.equipment then Ownership:ScanEquipment() end
  pending = {}
end)
function Ownership:Schedule(kind)
  pending[kind] = true
  runner.wait = 0.15
  runner:Show()
end

local function countText(bags, bank, equipped)
  local parts = {}
  if bags > 0 then parts[#parts + 1] = "Bags: " .. bags end
  if bank > 0 then parts[#parts + 1] = "Bank: " .. bank end
  if equipped > 0 then parts[#parts + 1] = "Equipped: " .. equipped end
  if #parts > 1 then return ("Total: %d (%s)"):format(bags + bank + equipped, table.concat(parts, ", ")) end
  return parts[1]
end

function Ownership:Lines(link)
  local id = itemId(link)
  if not id then return {} end
  local _, realm, current = me()
  local rows = {}
  for name, data in pairs(realm) do
    local bags = data.bags and data.bags[id] or 0
    local bank = data.bank and data.bank[id] or 0
    local equipped = data.equipment and data.equipment[id] or 0
    if bags + bank + equipped > 0 then
      rows[#rows + 1] = { name = name, class = data.class, text = countText(bags, bank, equipped) }
    end
  end
  table.sort(rows, function(a, b)
    if a.name == current or b.name == current then return a.name == current end
    return a.name:lower() < b.name:lower()
  end)
  return rows
end

local shown = setmetatable({}, { __mode = "k" })
local function onItem(tip)
  local _, link = tip:GetItem()
  local id = itemId(link)
  if not id or shown[tip] == id then return end
  shown[tip] = id
  for _, row in ipairs(Ownership:Lines(link)) do
    local c = row.class and _G["RAID_CLASS_COLORS"][row.class]
    tip:AddDoubleLine(row.name, row.text, c and c.r or 0.2, c and c.g or 1, c and c.b or 0.6, 1, 1, 1)
  end
  tip:Show()
end

function Ownership:Build()
  for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
    local tip = _G[name]
    if tip then
      tip:HookScript("OnTooltipSetItem", onItem)
      tip:HookScript("OnTooltipCleared", function(self) shown[self] = nil end)
    end
  end
  for _, event in ipairs({ "BAG_UPDATE", "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED" }) do
    ns:RegisterEvent(event, function(_, unit)
      if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
      Ownership:Schedule("bags")
      Ownership:Schedule("equipment")
    end)
  end
  ns:RegisterEvent("BANKFRAME_OPENED", function() Ownership.bankOpen = true Ownership:Schedule("bank") end)
  ns:RegisterEvent("BANKFRAME_CLOSED", function() Ownership.bankOpen = false end)
  for _, event in ipairs({ "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED" }) do
    ns:RegisterEvent(event, function() Ownership:Schedule("bank") end)
  end
  self:ScanBags()
  self:ScanEquipment()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if Ownership:Active() then Ownership:Build() end
end)
