local _, ns = ...

-- Sorts bags (and the bank while it is open) by type, quality, level and name; 5.4.8 has no SortBags.
-- Planner and move loop follow DragonUI's bagsort.lua (MIT, NeticSoul): plan on a snapshot, then one swap per step.
local BagSort = {}
ns.BagSort = BagSort

local BANK_CONTAINER, NUM_BAGS, NUM_BANK_BAGS = -1, 4, 7
local STEP = 0.05

local function itemId(link) return link and tonumber(link:match("item:(%-?%d+)")) end

local classRank
local function rankOf(class)
  if not classRank then
    classRank = {}
    for i, name in ipairs({ GetAuctionItemClasses() }) do classRank[name] = i end
  end
  return classRank[class or ""] or 99
end

function BagSort.Facts(id)
  local name, _, quality, level, _, class, subclass, stack = GetItemInfo(id)
  return { name = name or "", quality = quality or 1, level = level or 0, class = rankOf(class),
    subclass = subclass or "", stack = stack or 1 }
end

-- Junk last; then auction-house class order, quality, level, name. Same item: smaller stacks first.
function BagSort.Before(a, b, facts)
  if not b.item then return a.item ~= nil end
  if not a.item then return false end
  if a.item == b.item then
    if a.qty ~= b.qty then return a.qty < b.qty end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.slot < b.slot
  end
  local fa, fb = facts[a.item], facts[b.item]
  if (fa.quality == 0) ~= (fb.quality == 0) then return fb.quality == 0 end
  if fa.class ~= fb.class then return fa.class < fb.class end
  if fa.quality ~= fb.quality then return fa.quality > fb.quality end
  if fa.subclass ~= fb.subclass then return fa.subclass < fb.subclass end
  if fa.level ~= fb.level then return fa.level > fb.level end
  if fa.name ~= fb.name then return fa.name < fb.name end
  return a.item < b.item
end

-- A merge tops the target up and leaves the rest behind, as the client's drop does.
local function queue(moves, from, to)
  if from.item and from.item == to.item and to.qty < to.cap then
    local total = from.qty + to.qty
    if total > to.cap then
      from.qty, to.qty = total - to.cap, to.cap
    else
      to.qty = total
      from.item, from.qty, from.cap = nil, nil, nil
    end
  else
    from.item, to.item = to.item, from.item
    from.qty, to.qty = to.qty, from.qty
    from.cap, to.cap = to.cap, from.cap
  end
  moves[#moves + 1] = { from.bag, from.slot, to.bag, to.slot }
end

local function topUp(cells, moves)
  local partial = {}
  for _, cell in ipairs(cells) do
    if cell.item and cell.qty < cell.cap then
      local list = partial[cell.item] or {}
      partial[cell.item] = list
      list[#list + 1] = cell
    end
  end
  for _, list in pairs(partial) do
    local first, last = 1, #list
    while first < last do
      queue(moves, list[last], list[first])
      if list[first].qty >= list[first].cap then first = first + 1 end
      if not list[last].item then last = last - 1 end
    end
  end
end

-- cells: one pool in slot order. Returns { fromBag, fromSlot, toBag, toSlot } moves.
function BagSort.Plan(cells, facts)
  local moves = {}
  topUp(cells, moves)
  local order, homes, at = {}, {}, {}
  for i, cell in ipairs(cells) do order[i], homes[i] = cell, cell end
  table.sort(order, function(a, b) return BagSort.Before(a, b, facts) end)
  for i, cell in ipairs(order) do at[cell] = i end
  for i = 1, #order do
    local holder, home = order[i], homes[i]
    if holder ~= home and holder.item and not (holder.item == home.item and holder.qty == home.qty) then
      queue(moves, holder, home)
      local displaced = at[home]
      order[displaced], at[holder] = holder, displaced
      order[i], at[home] = home, i
    end
  end
  return moves
end

-- Profession bags (herb, enchanting, ...) sort as their own pool.
local function pools(bags)
  local byFamily, facts = {}, {}
  for _, bag in ipairs(bags) do
    local family = 0
    if bag > 0 then family = select(2, GetContainerNumFreeSlots(bag)) or 0 end
    byFamily[family] = byFamily[family] or {}
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local cell = { bag = bag, slot = slot }
      local id = itemId(GetContainerItemLink(bag, slot))
      if id then
        facts[id] = facts[id] or BagSort.Facts(id)
        local _, count = GetContainerItemInfo(bag, slot)
        cell.item, cell.qty, cell.cap = id, count or 1, facts[id].stack
      end
      table.insert(byFamily[family], cell)
    end
  end
  return byFamily, facts
end

local function busy(bag, slot)
  local _, _, locked = GetContainerItemInfo(bag, slot)
  return locked
end

local runner = CreateFrame("Frame")
runner:Hide()
BagSort.runner = runner

function BagSort:Stop(message)
  self.moves, self.awaited = nil, nil
  runner:Hide()
  if message then print("|cff33ff99BetterMoPFrames|r: " .. message) end
end

-- One move per step: wait for the last drop to land and both slots to unlock before the next pickup.
function BagSort:Step()
  if CursorHasItem() then return self:Stop("sort stopped (item on the cursor).") end
  local awaited = self.awaited
  if awaited then
    if itemId(GetContainerItemLink(awaited[1], awaited[2])) ~= awaited[3] then return end
    self.awaited = nil
  end
  local move = self.moves[self.next]
  if not move then return self:Stop() end
  local fromBag, fromSlot, toBag, toSlot = move[1], move[2], move[3], move[4]
  if busy(fromBag, fromSlot) or busy(toBag, toSlot) then return end
  self.next = self.next + 1
  local id = itemId(GetContainerItemLink(fromBag, fromSlot))
  if not id then return self:Stop("sort stopped (bags changed).") end
  self.awaited = { toBag, toSlot, id }
  local stack = select(8, GetItemInfo(id)) or 1
  local _, have = GetContainerItemInfo(toBag, toSlot)
  local _, moving = GetContainerItemInfo(fromBag, fromSlot)
  if itemId(GetContainerItemLink(toBag, toSlot)) == id and have and have < stack and have + moving > stack then
    SplitContainerItem(fromBag, fromSlot, stack - have)
  else
    PickupContainerItem(fromBag, fromSlot)
  end
  if CursorHasItem() then PickupContainerItem(toBag, toSlot) end
end
runner:SetScript("OnUpdate", function(self, elapsed)
  self.wait = (self.wait or 0) - elapsed
  if self.wait > 0 then return end
  self.wait = STEP
  BagSort:Step()
end)

function BagSort:Sort(bank)
  if self.moves then return end
  local bags = {}
  if bank then
    bags[1] = BANK_CONTAINER
    for bag = NUM_BAGS + 1, NUM_BAGS + NUM_BANK_BAGS do bags[#bags + 1] = bag end
  else
    for bag = 0, NUM_BAGS do bags[#bags + 1] = bag end
  end
  local byFamily, facts = pools(bags)
  local moves = {}
  for _, cells in pairs(byFamily) do
    for _, move in ipairs(BagSort.Plan(cells, facts)) do moves[#moves + 1] = move end
  end
  if #moves == 0 then return end
  self.moves, self.next, self.awaited = moves, 1, nil
  runner.wait = 0
  runner:Show()
end

-- DragonUI's scrap button: sells grey items while a merchant is open.
function BagSort:SellJunk()
  local merchant = _G["MerchantFrame"]
  if not merchant or not merchant:IsShown() then return print("|cff33ff99BetterMoPFrames|r: open a merchant first.") end
  for bag = 0, NUM_BAGS do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local id = GetContainerItemID(bag, slot)
      local _, _, quality, _, _, _, _, _, _, _, price = GetItemInfo(id or 0)
      if id and quality == 0 and price and price > 0 then UseContainerItem(bag, slot) end
    end
  end
end

local function button(parent, icon, tip, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(20, 20)
  b:SetNormalTexture(icon)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  b:SetScript("OnClick", onClick)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(tip)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
  return b
end
BagSort.Button = button

local backpackButtons = setmetatable({}, { __mode = "k" })
BagSort.backpackButtons = backpackButtons
local function onGenerate(frame, _, id)
  local own = backpackButtons[frame]
  if id ~= 0 or not ns.Bags.opt("sort") then
    if own then own.sort:Hide() own.junk:Hide() end
    return
  end
  if not own then
    own = { sort = button(frame, "Interface\\Icons\\INV_Pet_Broom", "Sort bags", function() BagSort:Sort(false) end),
      junk = button(frame, "Interface\\Icons\\INV_Misc_Coin_01", "Sell grey items", function() BagSort:SellJunk() end) }
    own.sort:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 8)
    own.junk:SetPoint("LEFT", own.sort, "RIGHT", 4, 0)
    backpackButtons[frame] = own
  end
  own.sort:Show()
  own.junk:Show()
end

function BagSort:Install()
  if self.installed then return end
  self.installed = true
  hooksecurefunc("ContainerFrame_GenerateFrame", onGenerate)
  local bank, search = _G["BankFrame"], _G["BankItemSearchBox"]
  if bank and search and ns.Bags.opt("sort") then
    self.bankButton = button(bank, "Interface\\Icons\\INV_Pet_Broom", "Sort bank", function() BagSort:Sort(true) end)
    self.bankButton:SetPoint("RIGHT", search, "LEFT", -8, 0)
  end
end
